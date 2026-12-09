# Deterministically builds docs/index.html (GitHub Pages ready): a Spanish, reader-first page of
# confirmed findings and formal proofs from Mexican Law in Lean 4. Stdlib only, zero mock data.
# Every number on the page comes from summary.json, data/laws.csv, reviews/official_verifications.json
# or the four Level-2 Lean modules; a changed field or count crashes the build instead of drifting.
import csv
import html
import json
import re
from collections import defaultdict
from pathlib import Path

root = Path(__file__).resolve().parent.parent
docs_dir = root / "docs"
docs_dir.mkdir(parents=True, exist_ok=True)


def read_csv(rel):
    with (root / rel).open(encoding="utf8", newline="") as handle:
        return list(csv.DictReader(handle))


def spanish_list(parts):
    return ", ".join(parts[:-1]) + " y " + parts[-1]


summary = json.loads((root / "summary.json").read_text("utf8"))
laws = {r["law_id"]: r for r in read_csv("data/laws.csv")}
verifications = json.loads((root / "reviews/official_verifications.json").read_text("utf8"))["entries"]

# ---------------------------------------------------------------------------------------------
# Hallazgo 1: confirmed defects only, grouped by family
# ---------------------------------------------------------------------------------------------

fam_groups = defaultdict(list)
for e in verifications:
    if e["status"] == "confirmed_defect":
        fam_groups[e["family"]].append(e)

EDITORIAL_ORDER = [
    "cpeum_art79_repealed_95_ii",
    "lfce_art138_repealed_12_xxii",
    "lgdnna_nonexistent_art_157",
    "cff_82_orphan_sanctions",
    "rlopsrm_art61_missing_lopsrm_37_iii",
    "risat_art31_missing_12_xlv",
    "lissfam_stale_lisr_77_v",
    "guardia_nacional_outdated_numbering",
    "ags_cp_nonexistent_163_ter",
    "edomex_cp_art9_stale_crimes",
    "cdmx_cp_71ter_stale_tortura",
    "cdmx_cp_art76_repealed_259_iv",
    "coahuila_cp_art286_repealed_284_vii",
    "colima_cp_119_stale_calumnia",
    "state_cc_marriage_nullity_repealed_fracs",
    "puebla_cc_missing_frac_off_by_one",
    "rlisr_stale_lisr",
    "rliva_stale_liva_5e",
    "rlan_stale_lan_27",
    "rglv_stale_lgv_175_177",
    "rlgs_publicidad_art100_repealed_86",
    "rlfprh_art120a_repealed_107_viii",
    "lvgc_stale_102_103",
    "sonora_cc_family_split",
    "hidalgo_cc_family_split",
]
FEATURED = set(EDITORIAL_ORDER[:8])

# The cited target was repealed, or it never existed: one filter each (fault_kind of generate.py).
FAULT_GROUP = {
    "repealed_targets": "repealed",
    "repealed_fracciones": "repealed",
    "unresolved": "missing",
    "missing_fracciones": "missing",
}
NUMBER_WORD = {2: "Dos", 8: "Ocho"}

# {n} = confirmed references in the family ({n_word} spelled out), {units} = distinct citing articles, {states} and
# {y0}/{y1} = jurisdictions and first/last repeal year of a multi-state family (all computed).
# "quote_law" picks which law's citing quote the card shows when the first entry is not the clearest.
EDITORIAL_COPY = {
    "cpeum_art79_repealed_95_ii": {
        "tag": "Fracción derogada",
        "headline": "La Constitución exige al titular de la Auditoría Superior cumplir un requisito derogado en 2024",
        "takeaway": "El artículo 79 pide a quien encabece la Auditoría Superior de la Federación cumplir las fracciones I, II, IV, V y VI del artículo 95. La reforma judicial de septiembre de 2024 derogó la fracción II.",
        "where": "Constitución Política de los Estados Unidos Mexicanos, art. 79",
        "reality": "Fracción II del art. 95 derogada en el DOF del 15 de septiembre de 2024.",
    },
    "lfce_art138_repealed_12_xxii": {
        "tag": "Fracción derogada",
        "headline": "La ley de competencia ordena consultar y revisar sus guías técnicas conforme a una fracción derogada en 2025",
        "takeaway": "El artículo 138 remite {n_word} veces al artículo 12, fracción XXII: para la consulta pública de las guías técnicas y para su revisión cada cinco años. La reforma de julio de 2025 derogó esa fracción.",
        "where": "Ley Federal de Competencia Económica, art. 138",
        "reality": "Fracción XXII del art. 12 derogada en el DOF del 16 de julio de 2025.",
    },
    "rlopsrm_art61_missing_lopsrm_37_iii": {
        "tag": "Fracción inexistente",
        "headline": "El reglamento de obras públicas cita la fracción III de un artículo que ahora solo tiene dos",
        "takeaway": "El artículo 61 del reglamento remite a la fracción III del artículo 37 de la Ley de Obras Públicas. La reforma de abril de 2025 digitalizó las licitaciones y dejó ese artículo con las fracciones I y II.",
        "where": "Reglamento de la Ley de Obras Públicas y Servicios Relacionados con las Mismas, art. 61",
        "reality": "Art. 37 de la ley reformado en el DOF del 16 de abril de 2025. Solo contiene las fracciones I y II.",
    },
    "risat_art31_missing_12_xlv": {
        "tag": "Fracción inexistente",
        "headline": "El Reglamento Interior del SAT delega una fracción XLV que su artículo 12 no tiene",
        "takeaway": "El artículo 31 asigna a la Administración General de Hidrocarburos las facultades de las fracciones VI, XLIII y XLV del artículo 12. Ese artículo termina en la fracción XLIV.",
        "where": "Reglamento Interior del Servicio de Administración Tributaria, art. 31",
        "reality": "El art. 12 va de la fracción I a la XLIV en el reglamento publicado en el DOF el 24 de agosto de 2015.",
    },
    "rlgs_publicidad_art100_repealed_86": {
        "tag": "Fracciones derogadas",
        "headline": "El reglamento de publicidad sanitaria exenta de aviso a tres supuestos que ya no existen",
        "takeaway": "El artículo 100 libera de aviso a la publicidad del artículo 86, fracciones II, III y V. Las tres fracciones se derogaron: dos en 2006 y una en 2014.",
        "where": "Reglamento de la Ley General de Salud en Materia de Publicidad, art. 100",
        "reality": "Fracciones II y V derogadas en el DOF del 6 de abril de 2006. Fracción III derogada en el DOF del 14 de febrero de 2014.",
    },
    "rlfprh_art120a_repealed_107_viii": {
        "tag": "Fracción derogada",
        "headline": "El reglamento de presupuesto remite a una fracción derogada en 2009",
        "takeaway": "El artículo 120-A regula el registro de los adeudos de ejercicios fiscales anteriores conforme al artículo 107, fracción VIII, del propio reglamento. Esa fracción se derogó en 2009.",
        "where": "Reglamento de la Ley Federal de Presupuesto y Responsabilidad Hacendaria, art. 120-A",
        "reality": "Fracción VIII del art. 107 derogada en el DOF del 4 de septiembre de 2009.",
    },
    "cdmx_cp_art76_repealed_259_iv": {
        "tag": "Fracción derogada",
        "headline": "El catálogo de delitos culposos de la Ciudad de México incluye una fracción derogada en 2021",
        "takeaway": "El artículo 76 cita {n_word} veces la fracción IV del artículo 259, sobre el ejercicio ilegal del servicio público. La fracción se derogó en junio de 2021.",
        "where": "Código Penal para el Distrito Federal, art. 76",
        "reality": "Fracción IV del art. 259 derogada en la Gaceta Oficial del 7 de junio de 2021.",
    },
    "coahuila_cp_art286_repealed_284_vii": {
        "tag": "Fracción derogada",
        "headline": "El Código Penal de Coahuila cita una modalidad de robo derogada en 2020",
        "takeaway": "El artículo 286 remite a las fracciones I, II, V, VI, VII y VIII del artículo 284. La fracción VII, sobre el robo en paraje solitario, se derogó en febrero de 2020.",
        "where": "Código Penal de Coahuila de Zaragoza, art. 286",
        "reality": "Fracción VII del art. 284 derogada en el Periódico Oficial del 28 de febrero de 2020.",
    },
    "state_cc_marriage_nullity_repealed_fracs": {
        "tag": "Fracciones derogadas",
        "headline": "{states_word} códigos civiles estatales conservan acciones de nulidad matrimonial por impedimentos derogados",
        "takeaway": "En {states}, {units} artículos regulan quién puede pedir la nulidad del matrimonio por un impedimento que el propio código ya derogó.",
        "where": "Códigos civiles de {states_n} estados, {units} artículos",
        "reality": "Fracciones derogadas en los periódicos oficiales de cada estado entre {y0} y {y1}.",
        "quote_law": "guerrero-codigo-civil",
    },
    "puebla_cc_missing_frac_off_by_one": {
        "tag": "Fracciones inexistentes",
        "headline": "El Código Civil de Puebla cita fracciones que sus artículos 31 y 298 no tienen",
        "takeaway": "El artículo 415 remite a la fracción XI del artículo 298, que regula el concubinato y solo tiene cuatro fracciones. Los artículos 717 y 718 citan la fracción IX del artículo 31, que termina en la VIII.",
        "where": "Código Civil para el Estado Libre y Soberano de Puebla, arts. 415, 717 y 718",
        "reality": "El art. 298 tiene cuatro fracciones y el art. 31, ocho. Los impedimentos para el matrimonio están en el art. 299.",
    },
    "lgdnna_nonexistent_art_157": {
        "tag": "Artículo inexistente",
        "headline": "La ley de derechos de la niñez sanciona conforme a su artículo 157, pero termina en el 154",
        "takeaway": "El artículo 135 Ter regula el Registro Nacional de Obligaciones Alimentarias y castiga los informes falsos u omitidos sobre los ingresos del deudor con base en un artículo que no existe.",
        "where": "Ley General de los Derechos de Niñas, Niños y Adolescentes, art. 135 Ter",
        "reality": "La ley consta de 154 artículos. El 135 Ter se adicionó en el DOF del 8 de mayo de 2023.",
    },
    "lissfam_stale_lisr_77_v": {
        "tag": "Fracción inexistente",
        "headline": "La exención fiscal del seguro militar apunta a una fracción que ya no existe en la Ley del ISR",
        "takeaway": "El artículo 94 exenta del ISR la suma asegurada con base en el artículo 77, fracción V, de la LISR. Desde 2014, ese artículo regula la cuenta de utilidad fiscal neta (CUFIN) de las empresas y solo tiene tres fracciones.",
        "where": "Ley del ISSFAM, art. 94",
        "reality": "Las exenciones pasaron al art. 93 de la LISR publicada en el DOF el 11 de diciembre de 2013.",
    },
    "guardia_nacional_outdated_numbering": {
        "tag": "Artículos inexistentes",
        "headline": "El reglamento de la Guardia Nacional cita los artículos 100 a 105 de una ley que ahora tiene 96",
        "takeaway": "El reglamento de 2019 remite {n} veces a los artículos 100, 103, 104 y 105 «de la Ley». La nueva Ley de la Guardia Nacional, de julio de 2025, termina en el artículo 96.",
        "where": "Reglamento de la Ley de la Guardia Nacional, arts. 19, 23, 33 y 259",
        "reality": "Nueva ley publicada en el DOF el 16 de julio de 2025, con 96 artículos.",
    },
    "ags_cp_nonexistent_163_ter": {
        "tag": "Artículo inexistente",
        "headline": "El Código Penal de Aguascalientes ordena a los jueces aplicar un artículo que no existe",
        "takeaway": "El artículo 163-A, reformado en enero de 2024, remite al artículo 163 Ter. El capítulo se numera 163-A, 163-B, 163-C y 164.",
        "where": "Código Penal para el Estado de Aguascalientes, art. 163-A",
        "reality": "No existe un artículo 163 Ter. Los criterios de sanción están en el 163-B.",
    },
    "edomex_cp_art9_stale_crimes": {
        "tag": "Delitos derogados",
        "headline": "El catálogo de delitos graves del Estado de México cita un artículo de feminicidio derogado en 2016",
        "takeaway": "El artículo 9 se reformó el 4 de febrero de 2026. Aún remite al feminicidio del artículo 242 Bis, que pasó al 281 en 2016, y a seis artículos derogados en 2017.",
        "where": "Código Penal del Estado de México, art. 9",
        "reality": "Art. 242 Bis derogado el 14 de marzo de 2016. Arts. 129 a 131, 136, 137 y 140 derogados el 30 de mayo de 2017.",
    },
    "cdmx_cp_71ter_stale_tortura": {
        "tag": "Delito derogado",
        "headline": "El Código Penal de la Ciudad de México remite a los artículos de tortura derogados en 2012",
        "takeaway": "El artículo 71 Ter se reformó en 2021 y todavía menciona la tortura de los artículos 294 y 295. Ambos se derogaron en 2012 y desde 2017 la tortura se rige por una ley general.",
        "where": "Código Penal para el Distrito Federal, art. 71 Ter",
        "reality": "Arts. 294 a 298 derogados en la Gaceta Oficial del 6 de junio de 2012.",
    },
    "colima_cp_119_stale_calumnia": {
        "tag": "Delito derogado",
        "headline": "El Código Penal de Colima, reformado en 2025, todavía lista la calumnia del artículo 222",
        "takeaway": "El artículo 119 enumera los delitos de querella necesaria y aún incluye la calumnia del artículo 222, derogado en 2018.",
        "where": "Código Penal para el Estado de Colima, art. 119",
        "reality": "Art. 222 derogado por el Decreto 536, Periódico Oficial del 29 de septiembre de 2018.",
    },
    "rlisr_stale_lisr": {
        "tag": "Reglamento desactualizado",
        "headline": "El Reglamento del ISR se apoya en artículos de la ley derogados en 2020 y 2021",
        "takeaway": "Los artículos 133, 141 y 186 del reglamento invocan el artículo 84 de la LISR y el 111, que regulaba el Régimen de Incorporación Fiscal.",
        "where": "Reglamento de la Ley del ISR, arts. 133, 141 y 186",
        "reality": "Art. 84 derogado en el DOF del 8 de diciembre de 2020. Art. 111 derogado en el DOF del 12 de noviembre de 2021, con un transitorio para quienes ya tributaban en ese régimen.",
    },
    "rliva_stale_liva_5e": {
        "tag": "Reglamento desactualizado",
        "headline": "El Reglamento del IVA, sin reformas desde 2014, cita un artículo derogado en 2021",
        "takeaway": "Los artículos 1 y 22-B del reglamento remiten al artículo 5o.-E de la Ley del IVA, que desapareció junto con el Régimen de Incorporación Fiscal.",
        "where": "Reglamento de la Ley del IVA, arts. 1 y 22-B",
        "reality": "Art. 5o.-E derogado en el DOF del 12 de noviembre de 2021, con efectos desde el 1 de enero de 2022.",
    },
    "rlan_stale_lan_27": {
        "tag": "Reglamento desactualizado",
        "headline": "El Reglamento de Aguas Nacionales aplica un artículo de la ley derogado en 2004",
        "takeaway": "Los artículos 46 a 49 del reglamento regulan las concesiones de agua con base en las fracciones II, III y V del artículo 27 de la Ley de Aguas Nacionales. Ese artículo ya no existe.",
        "where": "Reglamento de la Ley de Aguas Nacionales, arts. 46 a 49",
        "reality": "Art. 27 de la LAN derogado en el DOF del 29 de abril de 2004.",
    },
    "rglv_stale_lgv_175_177": {
        "tag": "Reglamento desactualizado",
        "headline": "El Reglamento de la Ley General de Víctimas organiza una Junta Directiva suprimida en 2017",
        "takeaway": "Los artículos 29 y 32 del reglamento regulan la Junta Directiva con base en los artículos 175, 176 y 177 de la ley. Los tres se derogaron en enero de 2017.",
        "where": "Reglamento de la Ley General de Víctimas, arts. 29 y 32",
        "reality": "Arts. 175 a 177 de la LGV derogados en el DOF del 3 de enero de 2017.",
    },
    "lvgc_stale_102_103": {
        "tag": "Artículos derogados",
        "headline": "La Ley de Vías Generales de Comunicación, reformada en 2025, cita artículos derogados en 1993",
        "takeaway": "La fracción X del artículo 29 se reformó en julio de 2025. Aún vincula la caducidad de las concesiones con los artículos 102 y 103, derogados 32 años antes.",
        "where": "Ley de Vías Generales de Comunicación, art. 29, fracción X",
        "reality": "Arts. 102 y 103 derogados por un transitorio de la Ley de Caminos, Puentes y Autotransporte Federal, DOF del 22 de diciembre de 1993.",
    },
    "sonora_cc_family_split": {
        "tag": "Código dividido",
        "headline": "El Código Civil de Sonora conserva {n} remisiones a artículos de familia derogados",
        "takeaway": "Cuando Sonora trasladó el derecho de familia a su Código de Familia (Ley 261), {units} artículos del Código Civil quedaron apuntando a la numeración anterior.",
        "where": "Código Civil para el Estado de Sonora, {units} artículos",
        "reality": "Libro de familia derogado por la Ley 261, Boletín Oficial del 15 de octubre de 2009, vigente desde el 1 de abril de 2011.",
    },
    "hidalgo_cc_family_split": {
        "tag": "Código dividido",
        "headline": "El Código Civil de Hidalgo conserva {n} remisiones a artículos derogados, la mayoría desde 1983",
        "takeaway": "Hidalgo separó el derecho de familia de su Código Civil en 1983, pero dejó {units} artículos vigentes apuntando a la numeración derogada.",
        "where": "Código Civil para el Estado de Hidalgo, {units} artículos",
        "reality": "Artículos de familia derogados desde el Periódico Oficial del 8 de noviembre de 1983. El art. 2476 se derogó en 2017.",
    },
}

# ---------------------------------------------------------------------------------------------
# Hallazgo 5: CFF arts. 81-82, parsed from the Lean module that proves the orphan sanctions
# (MxLaw/CffArt81_82.lean: art81Fractions, art82Brackets, exact_orphan_sanctions)
# ---------------------------------------------------------------------------------------------

cff_src = (root / "MxLaw/CffArt81_82.lean").read_text("utf8")
art81 = [(m, rep == "true") for m, rep in re.findall(r'\{ marker := "([IVXL]+)", repealed := (true|false) \}', cff_src)]
brackets = [
    {"fraction": frac, "unit": unit, "lo": int(lo), "hi": int(hi), "targets": re.findall(r'"([IVXL]+)"', targets)}
    for frac, unit, lo, hi, targets in re.findall(
        r'art82Fraction := "([IVXL]+)".*?unit := BracketUnit\.(\w+), minVal := (\d+), maxVal := (\d+), targetArt81 := \[([^\]]*)\]',
        cff_src,
    )
]
repealed_81 = {m for m, rep in art81 if rep}
orphan_brackets = [b for b in brackets if repealed_81 & set(b["targets"])]
assert len(art81) == 46 and len(brackets) == 59, (len(art81), len(brackets))
assert [b["fraction"] for b in orphan_brackets] == ["XIII", "XV"], orphan_brackets
assert all(b["unit"] == "mxnCentavos" and b["targets"] == [b["fraction"]] for b in orphan_brackets)

# DOF 2013-12-09 repeal and RMF 2026 Anexo 5 amounts, per the module docstring of CffArt81_82.lean.
CFF_REPEAL_YEAR, CFF_RMF_YEAR = 2013, 2026
CFF_REPEAL_DATE = "9 de diciembre de 2013"
assert "9 December 2013" in cff_src and "RMF 2026 Anexo 5" in cff_src
cff_years = CFF_RMF_YEAR - CFF_REPEAL_YEAR


def pesos(centavos):
    assert centavos % 100 == 0, centavos
    return f"${centavos // 100:,}"


orphans = {b["fraction"]: {"lo": pesos(b["lo"]), "hi": pesos(b["hi"])} for b in orphan_brackets}
cff_tiles = []
for marker, rep in art81:
    n_brackets = sum(marker in b["targets"] for b in brackets)
    state = "orphan" if marker in orphans else ("repealed" if rep else "active")
    assert (state == "active") == (not rep) and (state == "repealed") == (rep and n_brackets == 0), marker
    assert state != "active" or n_brackets > 0, marker
    cff_tiles.append({"m": marker, "s": state, "n": n_brackets})
cff_counts = {s: sum(t["s"] == s for t in cff_tiles) for s in ("active", "repealed", "orphan")}

# ---------------------------------------------------------------------------------------------
# Hallazgo 2: jornada 2026-2030, parsed from MxLaw/Jornada2027.lean
# ---------------------------------------------------------------------------------------------

jornada_src = (root / "MxLaw/Jornada2027.lean").read_text("utf8")


def lean_year_table(name):
    block = re.search(rf"def {name} : TransitionYear → HalfHours\n((?:  \| \.y\d{{4}} => \d+.*\n)+)", jornada_src).group(1)
    table = {int(y): int(v) for y, v in re.findall(r"\.y(\d{4}) => (\d+)", block)}
    assert all(v % 2 == 0 for v in table.values()), table
    return {y: v // 2 for y, v in table.items()}


ordinary = lean_year_table("segundoWeeklyOrdinary")
cuarto = lean_year_table("cuartoWeeklyOvertime")
literal_66 = int(re.search(r"def art66LiteralWeekly : HalfHours := (\d+)", jornada_src).group(1)) // 2
years = sorted(ordinary)
assert years == [2026, 2027, 2028, 2029, 2030] and sorted(cuarto) == years
reform_years = years[1:]
# 2026 is the pre-reform year: the reformed art. 66 enters into force on 2027-01-01, so both
# readings share the transitorio Cuarto figure there.
literal_path = [cuarto[2026]] + [literal_66] * len(reform_years)
ambiguous_years = [y for y in reform_years if cuarto[y] != literal_66]
assert ambiguous_years == [2027, 2028, 2029] and cuarto[2030] == literal_66

# Witness weeks of art68_threshold_ambiguity_2027/_2028/_2029 (overtime hours in each schedule).
WITNESS_OVERTIME = {2027: 10, 2028: 12, 2029: 12}
for y, ot in WITNESS_OVERTIME.items():
    assert f"witness{y}Overtime{ot}h" in jornada_src, (y, ot)
# art58_distribution_ambiguity_2027: 4x10 h + 6 h gives 8 h or 0 h of overtime.
assert "totalOvertime w .y2027 .dailyCapBinds = 16" in jornada_src
assert "totalOvertime w .y2027 .agreementRedistributes = 0" in jornada_src


def overtime_pay(hours, double_cap):
    return 2 * min(hours, double_cap) + 3 * max(hours - double_cap, 0)


def spread_pct(y):
    # transitorio Séptimo divisors: daily wage / 8 against seven daily wages / weekly cap
    return f"{(7 * 8 / ordinary[y] - 1) * 100:.1f}"


JORNADA_COPY = {
    2027: {
        "lead": "2027, primer año de la reforma.",
        "callout": "En una semana de 56 horas (46 ordinarias y 10 extra), las dos lecturas del artículo 68 difieren en una hora de salario. Esa misma semana arroja tres bases distintas de cotización ante el IMSS, según cómo se interprete el artículo 27, fracción IX, de la Ley del Seguro Social.",
        "pay": "La décima hora extra se paga al triple si rige el tope de 9 horas del transitorio Cuarto, o al doble si prevalece el de 12 del artículo 66.",
    },
    2028: {
        "lead": "2028, la brecha en el pago se duplica.",
        "callout": "La semana ordinaria baja a 44 horas y el tope transitorio sube a 10. En una semana con 12 horas extra, ambas lecturas se separan por dos horas de salario.",
        "pay": "Las horas extra 11 y 12 se pagan al triple con el tope transitorio de 10 horas, o al doble con el límite de 12 del artículo 66.",
    },
    2029: {
        "lead": "2029, último año de transición.",
        "callout": "La semana ordinaria baja a 42 horas y el tope transitorio sube a 11. Solo la duodécima hora extra queda en disputa, pero sigue pagándose distinto según la lectura.",
        "pay": "La hora extra número 12 se paga al triple con el tope transitorio de 11 horas, o al doble con el límite de 12.",
    },
    2030: {
        "lead": "2030, las dos lecturas coinciden.",
        "callout": "El tope transitorio alcanza las 12 horas —el mismo límite que fija el artículo 66. Lean demuestra que, para cualquier horario posible, ambas lecturas pagan exactamente lo mismo.",
        "pay": "Sin brecha. El transitorio Cuarto y el artículo 66 fijan el mismo tope de 12 horas, así que cualquier semana se paga igual.",
    },
}

jornada = {}
for y in reform_years:
    ot = WITNESS_OVERTIME.get(y, literal_66)
    pay_a, pay_b = overtime_pay(ot, cuarto[y]), overtime_pay(ot, literal_66)
    jornada[str(y)] = {**JORNADA_COPY[y], "ot": ot, "pay_a": pay_a, "pay_b": pay_b, "spread": spread_pct(y)}
# README / theorem statements: +1, +2, +1 hourly wages in 2027-2029, none in 2030.
assert [jornada[str(y)]["pay_a"] - jornada[str(y)]["pay_b"] for y in reform_years] == [1, 2, 1, 0]
assert [jornada[str(y)]["spread"] for y in reform_years] == ["21.7", "27.3", "33.3", "40.0"]

# ---------------------------------------------------------------------------------------------
# Hallazgo 3: ISR 2026 and the Subsidio para el Empleo, parsed from MxLaw/IsrTarifas.lean
# (bracketAt, subsidio_empleo_cliff_2026, dead_zone_theorem_2026, subsidy_effective_zero_tax_band,
# rmf_2026_b9_b10_micro_cliff). The model below mirrors the Lean definitions in integer centavos
# and must reproduce every value the kernel proved.
# ---------------------------------------------------------------------------------------------

isr_src = (root / "MxLaw/IsrTarifas.lean").read_text("utf8")


def lean_nat(src, name):
    return int(re.search(rf"^def {name} : \w+ := (\d+)$", src, re.M).group(1))


isr_brackets = [
    {"lower": int(lo), "upper": None if up == "none" else int(up.split()[1]), "fee": int(fee), "bps": int(bps)}
    for lo, up, fee, bps in re.findall(
        r"\{ lower := (\d+),\s+upper := (none|some \d+),\s+fixedFee := (\d+),\s+rateBps := (\d+) \}", isr_src
    )
]
assert len(isr_brackets) == 11 and isr_brackets[0]["lower"] == 1 and isr_brackets[-1]["upper"] is None
assert all(a["upper"] + 1 == b["lower"] for a, b in zip(isr_brackets, isr_brackets[1:]))

subsidy_limit = lean_nat(isr_src, "subsidyLimit2026")
flat_subsidy = lean_nat(isr_src, "flatSubsidy2026")
break_even_minus_1 = lean_nat(isr_src, "breakEvenMinus1")
first_break_even = lean_nat(isr_src, "firstBreakEven")
zero_tax_ceiling = lean_nat(isr_src, "zeroTaxCeiling2026")
assert (subsidy_limit, flat_subsidy) == (1149266, 53565), (subsidy_limit, flat_subsidy)
assert (break_even_minus_1, first_break_even, zero_tax_ceiling) == (1209369, 1209370, 822283)


def isr_bracket(g):
    return next(b for b in isr_brackets if b["lower"] <= g and (b["upper"] is None or g <= b["upper"]))


def isr_scaled(g):
    b = isr_bracket(g)
    return 10000 * b["fee"] + (g - b["lower"]) * b["bps"]


def isr_tariff(g):
    return isr_scaled(g) // 10000


def isr_subsidy(g):
    return flat_subsidy if 1 <= g <= subsidy_limit else 0


def isr_withheld(g):
    return max(isr_tariff(g) - isr_subsidy(g), 0)


def net_pay(g):
    return g - isr_withheld(g)


step_gross = subsidy_limit + 1
# each tuple: the statement as the Lean kernel checked it, and the same value from the model above
ISR_PROVEN = [
    ("grossIsrCentavos 1149266 = 89141", isr_tariff(subsidy_limit)),
    ("subsidy2026 1149266 = 53565", isr_subsidy(subsidy_limit)),
    ("netIsrWithSubsidy 1149266 = 35576", isr_withheld(subsidy_limit)),
    ("netPayWithSubsidy 1149266 = 1113690", net_pay(subsidy_limit)),
    ("grossIsrCentavos 1149267 = 89141", isr_tariff(step_gross)),
    ("subsidy2026 1149267 = 0", isr_subsidy(step_gross)),
    ("netIsrWithSubsidy 1149267 = 89141", isr_withheld(step_gross)),
    ("netPayWithSubsidy 1149267 = 1060126", net_pay(step_gross)),
    ("netPayWithSubsidy 1149266 - netPayWithSubsidy 1149267 = 53564", net_pay(subsidy_limit) - net_pay(step_gross)),
    ("breakEvenMinus1 - subsidyLimit2026 = 60103", break_even_minus_1 - subsidy_limit),
    ("netPayWithSubsidy (breakEvenMinus1 + 1) = 1113690", net_pay(first_break_even)),
    ("netIsrWithSubsidy (zeroTaxCeiling2026 + 1) = 1", isr_withheld(zero_tax_ceiling + 1)),
    ("grossIsrCentavos (upperOf ⟨8, by decide⟩) = 3700967", isr_tariff(isr_brackets[8]["upper"])),
    ("grossIsrCentavos (bracketAt ⟨9, by decide⟩).lower = 3700969", isr_tariff(isr_brackets[9]["lower"])),
    ("netPayArt96 14188066 = 10487099", isr_brackets[8]["upper"] - isr_tariff(isr_brackets[8]["upper"])),
    ("netPayArt96 14188067 = 10487098", isr_brackets[9]["lower"] - isr_tariff(isr_brackets[9]["lower"])),
]
for statement, value in ISR_PROVEN:
    assert statement in isr_src, statement
    assert value == int(statement.rsplit("= ", 1)[1]), (statement, value)
for theorem in ("dead_zone_theorem_2026", "subsidy_effective_zero_tax_band", "pure_art96_net_pay_almost_monotone"):
    assert f"theorem {theorem}" in isr_src, theorem

cliff_drop = net_pay(subsidy_limit) - net_pay(step_gross)
dead_zone = break_even_minus_1 - subsidy_limit
assert first_break_even == break_even_minus_1 + 1 and step_gross == 1149267
assert net_pay(break_even_minus_1) < net_pay(subsidy_limit) == net_pay(first_break_even)
assert isr_withheld(zero_tax_ceiling) == 0 and isr_tariff(zero_tax_ceiling) == flat_subsidy

micro_lo, micro_hi = isr_brackets[8]["upper"], isr_brackets[9]["lower"]
assert (micro_lo, micro_hi) == (14188066, 14188067)
# cuota fija of the tenth bracket if the ninth were continued exactly, in 1/10000 of a centavo
micro_exact_scaled = 10000 * isr_brackets[8]["fee"] + (micro_hi - isr_brackets[8]["lower"]) * isr_brackets[8]["bps"]
assert micro_exact_scaled == 37009681200 and isr_brackets[9]["fee"] == 3700969
assert "DOF 2025-12-28" in isr_src and "RMF 2026 Anexo 8" in isr_src and "Feb–Dec 2026" in isr_src


def money(centavos):
    return f"${centavos // 100:,}.{centavos % 100:02d}"


assert micro_exact_scaled % 100 == 0
micro_exact = f"${micro_exact_scaled // 10**6:,}.{micro_exact_scaled % 10**6 // 100:04d}"
assert [money(v) for v in (subsidy_limit, flat_subsidy, net_pay(subsidy_limit), net_pay(step_gross), cliff_drop)] == [
    "$11,492.66", "$535.65", "$11,136.90", "$10,601.26", "$535.64"]
assert [money(v) for v in (dead_zone, first_break_even, zero_tax_ceiling, micro_lo, micro_hi)] == [
    "$601.03", "$12,093.70", "$8,222.83", "$141,880.66", "$141,880.67"]
assert (money(isr_brackets[9]["fee"]), micro_exact) == ("$37,009.69", "$37,009.6812")

# Chart window: $10,800 to $12,400 gross lies inside one bracket, so the net-pay line is straight
# between the plotted points (up to centavo truncation).
ISR_X0, ISR_X1, ISR_XSTEP = 1080000, 1240000, 40000
ISR_Y0, ISR_Y1, ISR_YSTEP = 1040000, 1150000, 20000
assert isr_bracket(ISR_X0) is isr_bracket(ISR_X1)
isr_points = {
    name: {"g": g, "net": net_pay(g)}
    for name, g in (("start", ISR_X0), ("top", subsidy_limit), ("bottom", step_gross), ("be", first_break_even), ("end", ISR_X1))
}
assert all(ISR_Y0 < pt["net"] < ISR_Y1 for pt in isr_points.values()), isr_points

ISR_PRESETS = [
    ("cero", "Cero ISR", zero_tax_ceiling,
     "Hasta {g}, el ISR queda en cero.",
     "El subsidio de {subsidy} cubre completo el impuesto que marca la tarifa. Un centavo más arriba empieza la retención."),
    ("tope", "Tope", subsidy_limit,
     "{g}, el último sueldo con subsidio.",
     "La tarifa marca {tariff} de ISR y el subsidio lo baja a {withheld}. Quedan {net} netos."),
    ("escalon", "Escalón", step_gross,
     "{g}, un centavo más.",
     "El subsidio desaparece y se retienen los {tariff} completos. Quedan {net} netos: {drop} menos por ganar un centavo más."),
    ("equilibrio", "Equilibrio", first_break_even,
     "{g}, el punto de equilibrio.",
     "Es el primer sueldo que vuelve a dejar {net} netos. Todos los sueldos intermedios, una franja de {dead}, dejan menos que el tope."),
]
isr_presets = {}
for key, name, g, lead, callout in ISR_PRESETS:
    fmt = {
        "g": money(g), "tariff": money(isr_tariff(g)), "subsidy": money(isr_subsidy(g)),
        "withheld": money(isr_withheld(g)), "net": money(net_pay(g)),
        "drop": money(cliff_drop), "dead": money(dead_zone),
    }
    isr_presets[key] = {
        "gc": g, "netc": net_pay(g), "pill": f"{name} ({fmt['g']})",
        "lead": lead.format(**fmt), "callout": callout.format(**fmt),
        **{k: fmt[k] for k in ("g", "tariff", "subsidy", "withheld", "net")},
    }
ISR_DEFAULT = "escalon"

# ---------------------------------------------------------------------------------------------
# Hallazgo 4: CPEUM art. 54 fr. V, parsed from MxLaw/Art54Pluris.lean
# (coalition_per_party_supermajority, coalition_per_coalition_cap,
# coalition_vs_party_supermajority_divergence, coalition_bonus_scales_with_party_count)
# ---------------------------------------------------------------------------------------------

a54_src = (root / "MxLaw/Art54Pluris.lean").read_text("utf8")
chamber = lean_nat(a54_src, "chamberSize")
two_thirds = lean_nat(a54_src, "supermajorityThreshold")
party_max = lean_nat(a54_src, "maxSeatsPerParty")
margin_pct = lean_nat(a54_src, "overrepMarginPct")
assert (chamber, two_thirds, party_max, margin_pct) == (500, 334, 300, 8)
assert 3 * two_thirds >= 2 * chamber > 3 * (two_thirds - 1)
margin_seats = chamber * margin_pct // 100
assert margin_seats == 40 and "(500 * partyVne + 40 * vne) / vne" in a54_src

witness = {
    name: {"votes": int(v), "seats": int(mr) + int(rp)}
    for name, v, mr, rp in re.findall(r"^def witness(\w+) : PartyAllocation := ⟨(\d+), (\d+), (\d+)⟩$", a54_src, re.M)
}
assert sorted(witness) == ["A", "B", "C", "Opposition"], sorted(witness)
vne = sum(w["votes"] for w in witness.values())
assert vne == 1000 and sum(w["seats"] for w in witness.values()) == chamber


def overrep_cap(votes):
    return (chamber * votes + margin_seats * vne) // vne


coalition = [dict(witness[k], name=k) for k in "ABC"]
for party in coalition:
    assert (party["votes"] * 100) % vne == 0
    party["pct"] = party["votes"] * 100 // vne
    party["cap"] = overrep_cap(party["votes"])
    assert party["seats"] <= party["cap"] and party["seats"] <= party_max, party
coalition_votes = sum(p["votes"] for p in coalition)
coalition_seats = sum(p["seats"] for p in coalition)
coalition_cap = overrep_cap(coalition_votes)
assert (coalition_votes * 100) % vne == 0
coalition_pct = coalition_votes * 100 // vne
seat_gap = coalition_seats - coalition_cap
assert (coalition_votes, coalition_pct, coalition_seats, coalition_cap, seat_gap) == (540, 54, 334, 310, 24)
assert coalition_seats >= two_thirds > coalition_cap
assert [(p["pct"], p["seats"], p["cap"]) for p in coalition] == [(41, 220, 245), (8, 60, 80), (5, 54, 65)]
for statement in ("/ 1000 = 310", "- 310 ≥ 24", "40 * 3 = 120", "≥ supermajorityThreshold",
                  "takes no position on which interpretation is legally"):
    assert statement in a54_src, statement
assert margin_seats * len(coalition) == 120

# ---------------------------------------------------------------------------------------------
# Corpus of Lean modules and edition notes
# ---------------------------------------------------------------------------------------------

FORMAL_MODULES = ["Jornada2027", "IsrTarifas", "ImssNomina2026", "Resico", "Art54Pluris", "CffArt81_82"]
for module in FORMAL_MODULES:
    code = re.sub(r"`[^`\n]*`", "", (root / f"MxLaw/{module}.lean").read_text("utf8"))
    assert not re.search(r"\bsorry\b", code), module
n_modules = len(list((root / "MxLaw").rglob("*.lean")))
# one generated module per law, the shared Basic module and the six formal analyses
assert n_modules == summary["laws"] + 1 + len(FORMAL_MODULES) == 594, n_modules
lean_version = re.fullmatch(r"leanprover/lean4:v(\d+\.\d+\.\d+)", (root / "lean-toolchain").read_text("utf8").strip()).group(1)
assert lean_version == "4.36.0", lean_version

# Complementary UMA desindexación scan (live articles referencing «veces/días de salario mínimo»).
uma_audit = json.loads((root / "reviews/uma_desindexacion_audit.json").read_text("utf8"))
UMA_SCAN_ARTICLES = uma_audit["active_articles"]
UMA_SCAN_LAWS = uma_audit["laws_affected"]
assert UMA_SCAN_ARTICLES == 498 and UMA_SCAN_LAWS == 134, (UMA_SCAN_ARTICLES, UMA_SCAN_LAWS)

# ---------------------------------------------------------------------------------------------
# Cards
# ---------------------------------------------------------------------------------------------

cards = []
for fam in EDITORIAL_ORDER:
    if fam == "cff_82_orphan_sanctions":
        xiii, xv = orphans["XIII"], orphans["XV"]
        cards.append({
            "family": fam,
            "level": "federal",
            "kind": "repealed",
            "jurisdiction": "Federal",
            "tag": "Multas sin infracción",
            "count": len(orphans),
            "count_noun": "multas",
            "headline": f"El Código Fiscal conserva multas de hasta {xv['hi']} para dos infracciones derogadas en {CFF_REPEAL_YEAR}",
            "takeaway": f"El artículo 82 multa las fracciones XIII ({xiii['lo']} a {xiii['hi']}) y XV ({xv['lo']} a {xv['hi']}) del artículo 81. Las dos fracciones se derogaron en diciembre de {CFF_REPEAL_YEAR} y sus montos se han seguido actualizando por inflación.",
            "where": "Código Fiscal de la Federación, art. 82, fracciones XIII y XV",
            "quote": f"De {xv['lo']}.00 a {xv['hi']}.00, para la establecida en la fracción XV.",
            "reality": f"Fracciones XIII y XV del art. 81 derogadas en el DOF del {CFF_REPEAL_DATE}.",
        })
        continue
    items = fam_groups[fam]
    assert items, fam
    levels = {laws[i["law_id"]]["level"] for i in items}
    kinds = {FAULT_GROUP[i["fault_kind"]] for i in items}
    assert len(levels) == 1 and len(kinds) == 1, (fam, levels, kinds)
    level = {"federal": "federal", "estatal": "state"}[levels.pop()]
    places = sorted({laws[i["law_id"]]["jurisdiction"] for i in items})
    fmt = {"n": len(items), "units": len({(i["law_id"], i["unit_id"]) for i in items})}
    fmt["n_word"] = NUMBER_WORD.get(fmt["n"], str(fmt["n"])).lower()
    if len(places) > 1:
        # one family spread over several state codes: the pill counts them instead of naming one
        assert level == "state", fam
        repeal_years = sorted(int(re.search(r"(\d{4})-\d{2}-\d{2}", d).group(1)) for i in items for d in i["official_dates"])
        fmt.update({
            "states": spanish_list(places),
            "states_n": NUMBER_WORD[len(places)].lower(),
            "states_word": NUMBER_WORD[len(places)],
            "y0": repeal_years[0],
            "y1": repeal_years[-1],
        })
        jurisdiction = f"{len(places)} estados"
    else:
        jurisdiction = places[0]
    copy = {k: v.format(**fmt) for k, v in EDITORIAL_COPY[fam].items()}
    quote_law = copy.pop("quote_law", items[0]["law_id"])
    quoted = next(i for i in items if i["law_id"] == quote_law)
    cards.append({
        "family": fam,
        "level": level,
        "kind": kinds.pop(),
        "jurisdiction": jurisdiction,
        "count": len(items),
        "count_noun": "remisiones",
        "quote": quoted["citing_quote"],
        **copy,
    })
assert len(cards) == len(EDITORIAL_ORDER) and set(fam_groups) | {"cff_82_orphan_sanctions"} == set(EDITORIAL_ORDER)
assert set(EDITORIAL_COPY) == set(fam_groups), set(EDITORIAL_COPY) ^ set(fam_groups)

confirmed_total = summary["confirmed_defects"] + len(orphans)
assert confirmed_total == sum(c["count"] for c in cards), confirmed_total
assert summary["confirmed_defect_families"] == len(fam_groups) and len(cards) == len(fam_groups) + 1
# this edition: 113 structural references in 24 families plus the 2 orphan CFF fines
assert (summary["laws"], confirmed_total, len(cards)) == (587, 115, 25), (summary["laws"], confirmed_total, len(cards))
assert summary["fraction_references_checked"] == 9022
n_featured = sum(c["family"] in FEATURED for c in cards)
n_federal = sum(c["level"] == "federal" for c in cards)
n_state = sum(c["level"] == "state" for c in cards)
n_repealed = sum(c["kind"] == "repealed" for c in cards)
n_missing = sum(c["kind"] == "missing" for c in cards)
assert n_featured == len(FEATURED) == 8 and n_federal + n_state == n_repealed + n_missing == len(cards)
# distinct instruments that carry at least one confirmed defect (the CFF is one of them)
n_instruments = len({i["law_id"] for items in fam_groups.values() for i in items} | {"cff"})
assert "cff" in laws

esc = html.escape


def card_html(c):
    featured = c["family"] in FEATURED
    count = f'<span class="count">{c["count"]} {c["count_noun"]}</span>' if c["count"] > 1 else ""
    return (
        f'<article class="card" data-level="{c["level"]}" data-kind="{c["kind"]}" data-featured="{str(featured).lower()}"'
        f'{"" if featured else " hidden"}>'
        f'<p class="card-top"><span class="tag">{esc(c["tag"])}</span>'
        f'<span class="where-pill">{esc(c["jurisdiction"])}</span>{count}</p>'
        f'<h3>{esc(c["headline"])}</h3>'
        f'<p class="card-body">{esc(c["takeaway"])}</p>'
        f'<blockquote lang="es">«{esc(c["quote"])}»</blockquote>'
        f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div>'
        f'<div><dt>Estado actual</dt><dd>{esc(c["reality"])}</dd></div></dl>'
        f"</article>"
    )


payload = {
    "years": years,
    "ordinary": [ordinary[y] for y in years],
    "cuarto": [cuarto[y] for y in years],
    "literal": literal_path,
    "jornada": jornada,
    "isr": {
        "x0": ISR_X0, "x1": ISR_X1, "xstep": ISR_XSTEP, "y0": ISR_Y0, "y1": ISR_Y1, "ystep": ISR_YSTEP,
        **isr_points,
        "labels": {
            "limit": money(subsidy_limit), "top": money(net_pay(subsidy_limit)), "bottom": money(net_pay(step_gross)),
            "drop": money(cliff_drop), "dead": money(dead_zone), "be": money(first_break_even),
        },
        "presets": isr_presets,
        "initial": ISR_DEFAULT,
    },
    "a54": {
        "chamber": chamber, "two_thirds": two_thirds, "parties": coalition,
        "seats": coalition_seats, "cap": coalition_cap, "gap": seat_gap, "pct": coalition_pct,
        "margin": margin_seats,
    },
    "tiles": cff_tiles,
    "orphans": orphans,
    "repeal_date": CFF_REPEAL_DATE,
    "rmf_year": CFF_RMF_YEAR,
}
data_json = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")

CSS = r"""
:root {
  color-scheme: light;
  --paper: #FAF9F5; --surface: #F5F4ED; --white: #FFFFFF;
  --line: #E8E6DC; --line-2: #D1CFC5;
  --ink: #141413; --body: #30302E; --muted: #6B6A64; --faint: #87867F;
  --rose: #C96A76; --rose-2: #D9778A; --rose-ink: #A24857;
  --sage: #788C5D; --sage-2: #8AA16D; --sage-ink: #55683D;
  --blue: #5B8AB8; --blue-2: #6A9BCC; --blue-ink: #3D6A96;
  --ochre: #C89446; --ochre-2: #D4A359; --stone: #C8C5BA;
  --serif: "Newsreader", "Source Serif 4", Georgia, "Times New Roman", serif;
  --sans: "Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  --gutter: 32px; --page: 1200px;
}
* { box-sizing: border-box; }
html { scroll-behavior: smooth; -webkit-text-size-adjust: 100%; }
body {
  margin: 0; background: var(--paper); color: var(--body);
  font-family: var(--serif); font-size: 18px; line-height: 1.5;
  font-variant-numeric: lining-nums; font-optical-sizing: auto;
  -webkit-font-smoothing: antialiased; text-rendering: optimizeLegibility;
}
h1, h2, h3, p, dl, dd, blockquote, figure { margin: 0; }
h1, h2, h3 { font-family: var(--serif); font-weight: 400; color: var(--ink); text-wrap: balance; }
strong { font-weight: 500; color: var(--ink); }
.shell { max-width: var(--page); margin: 0 auto; padding: 0 var(--gutter); }
:focus-visible { outline: 2px solid var(--blue); outline-offset: 3px; border-radius: 4px; }

/* pills */
.pill {
  display: inline-flex; align-items: center; gap: 7px; height: 34px; padding: 0 14px;
  border-radius: 10px; background: var(--surface); border: 1px solid var(--line);
  font: 500 13.5px/1 var(--sans); color: var(--body); letter-spacing: -.003em;
  text-decoration: none; cursor: pointer; white-space: nowrap;
  transition: background-color .16s, border-color .16s, color .16s;
}
.pill:hover { background: #EFEDE3; border-color: var(--line-2); color: var(--ink); }
.pill[aria-pressed="true"] { background: var(--ink); border-color: var(--ink); color: var(--paper); }
.pills { display: flex; flex-wrap: wrap; gap: 8px; }

/* nav */
.nav { display: flex; align-items: center; justify-content: space-between; gap: 16px; height: 68px; }
.wordmark { font: 600 16.5px/1 var(--sans); letter-spacing: -.012em; color: var(--ink); text-decoration: none; }
.wordmark i { font-style: normal; color: var(--faint); font-weight: 500; }

/* hero */
.hero {
  display: grid; align-items: center;
  grid-template-columns: minmax(0, 1fr) calc(min(100vw, var(--page)) * 0.39 + max(0px, (100vw - var(--page)) / 2));
  min-height: clamp(430px, 43vw, 570px); overflow-x: clip;
}
.hero-art { position: relative; align-self: stretch; min-width: 0; }
.hero-plot { position: absolute; inset: 0; }
.hero-plot svg { position: absolute; inset: 0; width: 100%; height: 100%; display: block; overflow: visible; }
.hero-art figcaption {
  position: absolute; left: var(--gutter); top: 22px; max-width: 250px;
  font: 400 12.5px/1.45 var(--sans); color: var(--muted);
}
.hero-text {
  padding: 20px max(var(--gutter), calc((100vw - var(--page)) / 2 + var(--gutter))) 20px 44px;
}
h1 { font-size: clamp(30px, 2.75vw, 40px); line-height: 1.14; letter-spacing: -.014em; margin-bottom: 22px; }
.hero-text p { font-size: clamp(16.5px, 1.4vw, 18.5px); line-height: 1.5; color: var(--body); }
.hero-text p + p { margin-top: 14px; }
.hero-text .pills { margin-top: 26px; }

/* headline numbers */
.strip {
  display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 0 28px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.strip > div { padding: 20px 0 21px; }
.strip .n { font: 400 36px/1.05 var(--serif); color: var(--ink); letter-spacing: -.012em; white-space: nowrap; }
.strip .l { font: 400 13.5px/1.4 var(--sans); color: var(--muted); margin-top: 8px; max-width: 25ch; }

/* sections */
.finding { padding-top: 128px; scroll-margin-top: -64px; }
.head { max-width: 700px; margin: 0 auto 44px; }
.kicker { font-size: 26px; line-height: 1.25; color: var(--faint); }
h2 { font-size: 26px; line-height: 1.25; letter-spacing: -.006em; }
.stand { margin-top: 22px; font-size: 19px; line-height: 1.5; color: var(--body); }
.head .pills { margin-top: 30px; }

/* cards */
.cards { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px; }
.card {
  display: flex; flex-direction: column; gap: 14px; padding: 28px 30px 24px;
  background: var(--white); border: 1px solid var(--line); border-radius: 14px;
  transition: border-color .18s, box-shadow .18s;
}
.card[hidden] { display: none; }
.card:hover { border-color: var(--line-2); box-shadow: 0 14px 30px -24px rgba(20, 20, 19, .28); }
.card-top { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 10px; font: 500 12.5px/1 var(--sans); }
.tag { color: var(--rose-ink); }
.where-pill {
  padding: 5px 9px; border-radius: 7px; background: var(--surface); border: 1px solid var(--line);
  color: var(--body); font-weight: 500;
}
.count { margin-left: auto; color: var(--muted); font-weight: 400; }
.card h3 { font-size: 22px; line-height: 1.26; letter-spacing: -.006em; }
.card-body { font-size: 16.5px; line-height: 1.52; }
.card blockquote {
  padding: 1px 0 1px 16px; border-left: 1px solid var(--rose-2);
  font-size: 16px; line-height: 1.5; font-style: italic; color: var(--body);
}
.card dl {
  margin-top: auto; padding-top: 16px; border-top: 1px solid var(--line);
  display: grid; gap: 7px; font: 400 13px/1.45 var(--sans);
}
.card dl div { display: grid; grid-template-columns: 96px minmax(0, 1fr); gap: 10px; }
.card dt { color: var(--muted); }
.card dd { color: var(--ink); }

/* graph-paper canvases */
.canvas { position: relative; padding: 44px 52px 40px; }
.canvas > .paper { position: absolute; inset: 0; width: 100%; height: 100%; pointer-events: none; }
.canvas > :not(.paper) { position: relative; }
.fig-title { font: 600 14px/1.4 var(--sans); color: var(--ink); letter-spacing: -.004em; }
.legend { display: flex; flex-wrap: wrap; gap: 6px 20px; margin-top: 10px; font: 400 13px/1.4 var(--sans); color: var(--muted); }
.legend span { display: inline-flex; align-items: center; gap: 8px; }
.dab { width: 13px; height: 9px; border-radius: 3px 4px 3px 5px; display: inline-block; flex: none; }
.dab.rose { background: var(--rose-2); } .dab.blue { background: var(--blue-2); }
.dab.sage { background: var(--sage-2); } .dab.stone { background: var(--stone); }
.dab.ochre { background: var(--ochre-2); }
.dash { width: 16px; height: 0; border-top: 1.5px dashed var(--muted); display: inline-block; flex: none; }
.fig-note { margin-top: 14px; font: 400 13px/1.5 var(--sans); color: var(--muted); max-width: 78ch; }

/* jornada */
.year-row { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 16px 28px; }
#chart, .plot { margin-top: 18px; }
#chart svg, .plot svg { display: block; width: 100%; overflow: visible; }
#chart text, .plot text, .hero-art text { font-family: var(--sans); paint-order: stroke; stroke: var(--paper); stroke-width: 5px; stroke-linejoin: round; }
.veil { transition: opacity .4s ease; }
.col-hit { cursor: pointer; }
.note { animation: note-in .38s ease both; }
@keyframes note-in { from { opacity: 0; } to { opacity: 1; } }
.callout { max-width: 700px; margin: 40px auto 0; font-size: 20px; line-height: 1.48; color: var(--body); }
.metrics {
  display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); margin-top: 48px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.metric { padding: 26px 30px 28px; border-left: 1px solid var(--line); }
.metric:first-child { border-left: 0; padding-left: 0; }
.metric:last-child { padding-right: 0; }
.metric .k { display: flex; align-items: center; gap: 9px; font: 500 13px/1.35 var(--sans); color: var(--muted); }
.metric .v { margin-top: 14px; font-size: 44px; line-height: 1.02; color: var(--ink); letter-spacing: -.018em; white-space: nowrap; }
.metric .v small { font: 400 14px/1 var(--sans); color: var(--muted); letter-spacing: 0; margin: 0 .5em; vertical-align: .5em; }
.metric .u { margin-top: 8px; font: 400 13px/1.4 var(--sans); color: var(--muted); }
.metric .d { margin-top: 14px; font-size: 16px; line-height: 1.5; }
.steps { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; margin-top: 18px; align-items: end; }
.steps button {
  all: unset; cursor: pointer; display: grid; gap: 6px; font: 400 12px/1.2 var(--sans); color: var(--muted);
  font-variant-numeric: tabular-nums;
}
.steps button:focus-visible { outline: 2px solid var(--blue); outline-offset: 3px; border-radius: 4px; }
.steps i { display: block; border-radius: 3px 4px 2px 3px; background: var(--ochre-2); opacity: .32; transition: opacity .3s; }
.steps [aria-current="true"] { color: var(--ink); font-weight: 500; }
.steps [aria-current="true"] i { opacity: 1; }

/* isr */
.readout {
  display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); margin-top: 48px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.readout > div { padding: 22px 24px 24px; border-left: 1px solid var(--line); }
.readout > div:first-child { border-left: 0; padding-left: 0; }
.readout .k { display: flex; align-items: center; gap: 9px; font: 500 13px/1.35 var(--sans); color: var(--muted); }
.readout .v { margin-top: 12px; font-size: 32px; line-height: 1.05; color: var(--ink); letter-spacing: -.014em; white-space: nowrap; }
.readout .u { margin-top: 8px; font: 400 13px/1.4 var(--sans); color: var(--muted); }
.aside {
  max-width: 700px; margin: 40px auto 0; padding: 1px 0 1px 18px; border-left: 1px solid var(--ochre-2);
  font-size: 16.5px; line-height: 1.52; color: var(--body);
}

/* cff */
.cff { display: grid; grid-template-columns: minmax(0, 1.28fr) minmax(0, 1fr); gap: 56px; align-items: center; }
#waffle { margin-top: 22px; }
#waffle svg { display: block; overflow: visible; max-width: 100%; }
.tile { cursor: pointer; outline: none; }
.tile text { font-family: var(--serif); font-size: 13px; text-anchor: middle; pointer-events: none; }
.tile .ring { fill: none; stroke: var(--ink); stroke-width: 1.2; opacity: 0; transition: opacity .15s; }
.tile:hover .ring { opacity: .3; }
.tile:focus-visible .ring { opacity: .6; stroke: var(--blue); stroke-width: 2; }
.tile[aria-pressed="true"] .ring { opacity: 1; }
.inspect { min-height: 228px; }
.inspect .k { font: 500 13px/1.35 var(--sans); color: var(--muted); display: flex; align-items: center; gap: 9px; }
.inspect .s { margin-top: 12px; font-size: 26px; line-height: 1.22; color: var(--ink); letter-spacing: -.006em; text-wrap: balance; }
.inspect .v { margin-top: 18px; font-size: 38px; line-height: 1.05; color: var(--ink); letter-spacing: -.018em; }
.inspect .v small { font: 400 14px/1 var(--sans); color: var(--muted); letter-spacing: 0; margin-left: .45em; }
.inspect .d { margin-top: 12px; font: 400 14px/1.5 var(--sans); color: var(--muted); max-width: 40ch; }
.takeaways {
  display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); margin-top: 48px;
  border-top: 1px solid var(--line); border-bottom: 1px solid var(--line);
}
.takeaways > div { padding: 28px 40px 30px 0; }
.takeaways > div + div { padding: 28px 0 30px 40px; border-left: 1px solid var(--line); }
.takeaways h3 { font-size: 22px; line-height: 1.26; }
.takeaways p { margin-top: 12px; font-size: 17px; line-height: 1.52; }

/* colophon */
.colophon {
  margin-top: 136px; padding: 26px 0 56px; border-top: 1px solid var(--line);
  display: grid; grid-template-columns: minmax(0, 1.6fr) minmax(0, 1fr); gap: 16px 56px;
  font: 400 13px/1.6 var(--sans); color: var(--muted);
}
.colophon p + p { margin-top: 4px; }
.colophon .right { text-align: right; }
.colophon code { font: inherit; }

@media (max-width: 900px) {
  :root { --gutter: 20px; }
  .nav { height: auto; padding-block: 16px; flex-wrap: wrap; }
  .hero { grid-template-columns: minmax(0, 1fr); min-height: 0; }
  .hero-plot { position: relative; inset: auto; height: 62vw; min-height: 240px; max-height: 420px; }
  .hero-art figcaption { position: static; max-width: none; padding: 6px var(--gutter) 0; }
  .hero-text { padding: 20px var(--gutter) 36px; max-width: 640px; }
  .strip { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .strip > div:nth-child(-n+2) { border-bottom: 1px solid var(--line); }
  .finding { padding-top: 88px; }
  .cards { grid-template-columns: 1fr; }
  .canvas { padding: 28px 0 28px; }
  .metrics, .takeaways { grid-template-columns: 1fr; }
  .readout { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .readout > div, .readout > div:first-child { padding: 20px 0 22px; border-left: 0; }
  .readout > div:nth-child(even) { padding-left: 20px; border-left: 1px solid var(--line); }
  .readout > div:nth-child(n+3) { border-top: 1px solid var(--line); }
  .metric, .metric:first-child, .metric:last-child { padding: 24px 0 26px; border-left: 0; }
  .metric + .metric { border-top: 1px solid var(--line); }
  .takeaways > div, .takeaways > div + div { padding: 24px 0 26px; border-left: 0; }
  .takeaways > div + div { border-top: 1px solid var(--line); }
  .cff { grid-template-columns: minmax(0, 1fr); gap: 32px; }
  .inspect { min-height: 0; }
  .colophon { grid-template-columns: 1fr; margin-top: 96px; }
  .colophon .right { text-align: left; }
}
@media (max-width: 560px) {
  body { font-size: 17px; }
  .kicker, h2 { font-size: 23px; }
  .card { padding: 22px 20px 20px; }
  .card h3 { font-size: 20px; }
  .card dl div { grid-template-columns: 1fr; gap: 1px; }
  .count { margin-left: 0; }
  .metric .v { font-size: 38px; }
  .readout .v { font-size: 25px; }
  .strip { gap: 0 20px; }
  .strip .n { font-size: 29px; }
  .inspect .v { font-size: 30px; }
  .inspect .v small { display: block; margin: 8px 0 0; }
  .pill { height: 38px; }
  .nav .pill { height: 34px; padding: 0 11px; }
}
@media (prefers-reduced-motion: reduce) {
  html { scroll-behavior: auto; }
  *, *::before, *::after { transition: none !important; animation: none !important; }
}
"""

JS = r"""
const D = __DATA__;
const NS = 'http://www.w3.org/2000/svg';
const INK = '#141413', PAPER = '#FAF9F5', MUTED = '#6B6A64';
const TINT = {
  rose: ['#C96A76', '#D9778A', '#E6A6B1'],
  sage: ['#788C5D', '#8AA16D', '#B1C19B'],
  blue: ['#5B8AB8', '#6A9BCC', '#A9C6E2'],
  ochre: ['#C89446', '#D4A359', '#E6CA9B'],
  stone: ['#B8B5A9', '#C8C5BA', '#D9D6CC'],
};
const TEXT = { rose: '#A24857', sage: '#55683D', blue: '#3D6A96', ochre: '#8A6223' };
const $ = (s, root) => (root || document).querySelector(s);
const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
const n1 = v => Math.round(v * 10) / 10;

// mulberry32: every drawing below is a pure function of its seed and the container size
function prng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6D2B79F5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
function el(tag, attrs, parent) {
  const n = document.createElementNS(NS, tag);
  for (const k in attrs) n.setAttribute(k, attrs[k]);
  if (parent) parent.appendChild(n);
  return n;
}
function label(parent, x, y, str, attrs) {
  const t = el('text', Object.assign({ x: n1(x), y: n1(y), 'font-size': 12.5, fill: MUTED, 'text-anchor': 'middle' }, attrs || {}), parent);
  t.textContent = str;
  return t;
}

// Hand-ruled graph paper: 24px cells, ragged line ends, a few skipped and doubled rules.
function drawPaper(parent, W, H, seed, cell) {
  const r = prng(seed), d = ['', ''];
  const rule = (vertical, pos, i) => {
    const span = vertical ? H : W;
    if (r() < 0.1) return;
    const a = span * 0.24 * r() * r(), b = span - span * 0.24 * r() * r();
    const p = Math.round(pos) + 0.5, k = i % 4 === 0 ? 1 : 0;
    d[k] += vertical ? `M${p} ${n1(a)}V${n1(b)}` : `M${n1(a)} ${p}H${n1(b)}`;
    if (r() < 0.09) {
      const a2 = a + span * 0.1 * r(), b2 = b - span * 0.2 * r();
      d[0] += vertical ? `M${p + 2} ${n1(a2)}V${n1(b2)}` : `M${n1(a2)} ${p + 2}H${n1(b2)}`;
    }
  };
  let i = 0;
  for (let x = cell * 0.5; x < W; x += cell) rule(true, x, i++);
  i = 2;
  for (let y = cell * 0.5; y < H; y += cell) rule(false, y, i++);
  el('path', { d: d[0], fill: 'none', stroke: INK, 'stroke-opacity': 0.075 }, parent);
  el('path', { d: d[1], fill: 'none', stroke: INK, 'stroke-opacity': 0.13 }, parent);
}

// Dabs are short pastel strokes, batched into one path per tint, width and opacity.
function Dabs() { this.buckets = new Map(); }
Dabs.prototype.add = function (color, width, opacity, x1, y1, x2, y2) {
  const key = color + '|' + width + '|' + opacity;
  this.buckets.set(key, (this.buckets.get(key) || '') + `M${n1(x1)} ${n1(y1)}L${n1(x2)} ${n1(y2)}`);
};
Dabs.prototype.render = function (parent) {
  const g = el('g', { fill: 'none', 'stroke-linecap': 'round', filter: 'url(#crayon)' }, parent);
  for (const [key, d] of this.buckets) {
    const [color, width, opacity] = key.split('|');
    el('path', { d, stroke: color, 'stroke-width': width, 'stroke-opacity': opacity }, g);
  }
  return g;
};
const WIDTHS = [0.78, 1, 1.24], ALPHAS = [0.58, 0.76, 0.93];

// One stream: `n` parallel strands of dabs following y = f(x).
// alive(x) thins a stream where another takes over; sparse(x) opens the gaps between dabs.
function stream(dabs, r, o) {
  for (let s = 0; s < o.n; s++) {
    const off = (o.n === 1 ? 0 : (s / (o.n - 1) - 0.5) * o.thick) + (o.shift || 0);
    let x = o.x0 - r() * o.len;
    while (x < o.x1) {
      const len = o.len * (0.62 + 0.76 * r());
      const sp = o.sparse ? o.sparse(x) : 0;
      const keep = o.alive ? o.alive(x) : 1;
      const a = r(), b = r(), c = r(), e = r(), f = r(), g = r();
      if (a < keep && b >= sp * 0.5) {
        const j = o.jit * (1 + sp * 2.2);
        const tint = o.tint[c < 0.46 ? 0 : (c < 0.82 ? 1 : 2)];
        dabs.add(tint, n1(o.w * WIDTHS[Math.floor(e * 3)]), ALPHAS[Math.floor(f * 3)],
          x, o.f(x) + off + (g - 0.5) * j, x + len, o.f(x + len) + off + (r() - 0.5) * j);
      }
      x += len + o.gap * (0.35 + 1.3 * r()) * (1 + sp * 3.4);
    }
  }
}

// A year-by-year series as a path: flat inside each year, eased across each 1 January.
function stepped(vals, xs, soft) {
  const step = xs[1] - xs[0];
  return x => {
    let v = vals[0];
    for (let k = 0; k < vals.length - 1; k++) {
      const t = clamp((x - (xs[k] + xs[k + 1]) / 2) / (step * soft) + 0.5, 0, 1);
      v += (vals[k + 1] - vals[k]) * t * t * (3 - 2 * t);
    }
    return v;
  };
}

// The two readings of LFT art. 68: one sage stream while they agree (2026 and 2030),
// a blue and a rose stream while they differ (2027-2029).
function readings(dabs, r, g) {
  const fB = x => g.y(stepped(D.literal, g.xs, g.soft)(x));
  const fR = x => g.y(stepped(D.cuarto, g.xs, g.soft)(x));
  const step = g.xs[1] - g.xs[0];
  const xSplit = (g.xs[0] + g.xs[1]) / 2 - step * g.soft / 2;
  const xJoin = (g.xs[3] + g.xs[4]) / 2 + step * g.soft / 2;
  const mIn = step * g.blend, mOut = step * 0.09;
  const apart = x => clamp((x - xSplit + mIn) / (2 * mIn), 0, 1) * clamp((xJoin + mOut - x) / (2 * mOut), 0, 1);
  const base = { n: g.n, thick: g.thick, w: g.w, len: g.len, gap: g.gap, jit: g.jit };
  if (g.between) {
    for (let k = 1; k <= g.between; k++) {
      const t = k / (g.between + 1);
      const tint = t < 0.36 ? [TINT.blue[2], TINT.blue[2], TINT.blue[1]]
        : t > 0.64 ? [TINT.rose[2], TINT.rose[2], TINT.rose[1]] : [TINT.ochre[2], TINT.ochre[1], TINT.ochre[2]];
      const edge = Math.abs(t - 0.5) * 2;
      stream(dabs, r, Object.assign({}, base, {
        n: 1, f: x => fB(x) * (1 - t) + fR(x) * t, x0: xSplit, x1: xJoin, tint,
        w: g.w * 0.9, jit: g.jit * 2.6,
        alive: x => clamp((fR(x) - fB(x) - g.thick * 1.1) / (g.thick * 1.4), 0, 1) * apart(x),
        sparse: () => g.betweenSparse * (1 - 0.45 * edge * edge),
      }));
    }
  }
  const lean = g.thick * g.lean;
  stream(dabs, r, Object.assign({}, base, { f: fR, x0: xSplit - mIn, x1: xJoin + mOut, tint: TINT.rose, alive: apart, shift: lean }));
  stream(dabs, r, Object.assign({}, base, { f: fB, x0: xSplit - mIn, x1: xJoin + mOut, tint: TINT.blue, alive: apart, shift: -lean }));
  stream(dabs, r, Object.assign({}, base, {
    f: fB, x0: g.x0, x1: g.x1, tint: TINT.sage, thick: g.thick * (1 + 2 * g.lean),
    alive: x => 1 - apart(x), sparse: g.tail,
  }));
  return { fB, fR, xJoin };
}

function drawHero() {
  const box = $('#hero-plot'), svg = $('svg', box);
  const W = box.clientWidth, H = box.clientHeight;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.replaceChildren();
  drawPaper(svg, W * 0.97, H, 11, 24);
  const k = clamp(W / 780, 0.5, 1.5);
  const xs = D.years.map((_, i) => W * (0.14 + 0.172 * i));
  const y = v => H * 0.74 - (v - D.cuarto[0]) / (D.literal[4] - D.cuarto[0]) * H * 0.44;
  const thick = 46 * k, dabs = new Dabs();
  const tailFrom = xs[4] + 0.05 * W, tailTo = W;
  const { fB, fR } = readings(dabs, prng(2027), {
    xs, y, soft: 0.96, blend: 0.2, lean: 0.2, n: 12, thick, w: 3.6 * k, len: 13 * k, gap: 4 * k, jit: 2.6 * k,
    x0: -12, x1: tailTo, between: 11, betweenSparse: 0.6,
    tail: x => Math.pow(clamp((x - tailFrom) / (tailTo - tailFrom), 0, 1), 1.3) * 0.95,
  });
  dabs.render(svg);
  const small = W < 520, yAxis = H - (small ? 12 : 22);
  D.years.forEach((yr, i) => {
    el('path', { d: `M${n1(xs[i])} ${yAxis - 20}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    label(svg, xs[i], yAxis, yr, { 'font-size': small ? 11 : 12.5 });
  });
  const fs = small ? 11 : 12.5;
  label(svg, xs[2], fB(xs[2]) - thick * 0.7 - 13 * k, small ? 'Art. 66 literal' : 'Lectura literal del art. 66', { fill: TEXT.blue, 'font-size': fs, 'font-weight': 500 });
  label(svg, xs[2] + (xs[1] - xs[0]) * 0.36, fR(xs[2]) + thick * 0.7 + 26 * k, small ? 'Transitorio Cuarto' : 'Lectura del transitorio Cuarto', { fill: TEXT.rose, 'font-size': fs, 'font-weight': 500 });
  label(svg, xs[4] - (xs[1] - xs[0]) * 0.05, fB(xs[4]) - thick * 0.7 - 13 * k, small ? 'Coinciden' : 'En 2030 coinciden', { fill: TEXT.sage, 'font-size': fs, 'font-weight': 500 });
}

// ---- Hallazgo 1: filters --------------------------------------------------------------------
const cards = [...document.querySelectorAll('#cards .card')];
document.querySelectorAll('#filters .pill').forEach(btn => btn.addEventListener('click', () => {
  document.querySelectorAll('#filters .pill').forEach(b => b.setAttribute('aria-pressed', b === btn));
  const f = btn.dataset.filter;
  cards.forEach(c => {
    c.hidden = !(f === 'all' || (f === 'featured' ? c.dataset.featured === 'true' : c.dataset.level === f || c.dataset.kind === f));
  });
}));

// ---- Hallazgo 2: jornada --------------------------------------------------------------------
let year = 2027;
let chart = null;

function drawChart() {
  const box = $('#chart'), svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 330 : 430;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 30 : 58, mR = small ? 2 : 18, mT = 34, mB = small ? 52 : 62;
  const colW = (W - mL - mR) / 5;
  const xs = D.years.map((_, i) => mL + colW * (i + 0.5));
  const lo = D.cuarto[0] - 0.8, hi = D.literal[4] + 0.75;
  const y = v => mT + (hi - v) / (hi - lo) * (H - mT - mB);
  const thick = small ? 15 : 23;
  for (let v = D.cuarto[0]; v <= D.literal[4]; v++) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    label(svg, mL - 10, y(v) + 4, v + ' h', { 'text-anchor': 'end', 'font-size': small ? 11.5 : 12.5 });
  }
  const dabs = new Dabs();
  const geo = readings(dabs, prng(68), {
    xs, y, soft: 0.5, n: small ? 6 : 8, thick, w: small ? 2.5 : 3.1, len: small ? 8 : 11, gap: small ? 3 : 3.8, jit: small ? 1.6 : 2.2,
    x0: mL + 6, x1: W - mR + 2, blend: 0.07, lean: 0, between: 0,
  });
  dabs.render(svg);
  const veils = D.years.map((_, i) => el('rect', {
    class: 'veil', x: n1(mL + colW * i), y: 0, width: n1(colW), height: H - mB + 12, fill: PAPER,
  }, svg));
  const axis = el('g', {}, svg), notes = el('g', {}, svg);
  D.years.forEach((yr, i) => {
    if (i === 0) return;
    const hit = el('rect', { class: 'col-hit', x: n1(mL + colW * i), y: 0, width: n1(colW), height: H, fill: 'transparent' }, svg);
    hit.addEventListener('click', () => setYear(yr));
  });
  chart = { xs, y, thick, H, mB, mL, mR, W, colW, small, veils, axis, notes };
  paintYear();
}

function paintYear() {
  if (!chart) return;
  const c = chart, sel = D.years.indexOf(year);
  c.veils.forEach((v, i) => v.setAttribute('opacity', i === sel ? 0 : 0.44));
  c.axis.replaceChildren();
  D.years.forEach((yr, i) => {
    const on = i === sel;
    label(c.axis, c.xs[i], c.H - c.mB + 32, yr, { fill: on ? INK : MUTED, 'font-weight': on ? 600 : 400, 'font-size': c.small ? 12 : 13.5 });
    label(c.axis, c.xs[i], c.H - c.mB + 50, (c.small ? '' : 'semana de ') + D.ordinary[i] + ' h', { fill: on ? INK : '#87867F', 'font-size': c.small ? 11 : 12.5 });
  });
  c.notes.replaceChildren();
  const g = el('g', { class: 'note' }, c.notes);
  const x = c.xs[sel], vB = D.literal[sel], vR = D.cuarto[sel];
  const tx = (str) => clamp(x, c.mL + str.length * 3.4, c.W - c.mR - str.length * 3.4);
  const fs = c.small ? 12 : 13.5;
  if (vB !== vR) {
    const top = c.y(vB) + c.thick / 2 + 9, bot = c.y(vR) - c.thick / 2 - 9;
    el('path', { d: `M${n1(x - 5)} ${n1(top)}h10M${n1(x)} ${n1(top)}V${n1(bot)}M${n1(x - 5)} ${n1(bot)}h10`, fill: 'none', stroke: INK, 'stroke-width': 1.1 }, g);
    const gap = vB - vR, mid = (top + bot) / 2 + 4;
    const right = x + 12 + 80 < c.W - c.mR;
    label(g, right ? x + 12 : x - 12, mid, `brecha de ${gap} h`, { fill: INK, 'font-weight': 600, 'font-size': fs, 'text-anchor': right ? 'start' : 'end' });
    const a = c.small ? `Art. 66: ${vB} h` : `Art. 66 literal: ${vB} h al doble`;
    const b = c.small ? `Cuarto: ${vR} h` : `Transitorio Cuarto: ${vR} h al doble`;
    label(g, tx(a), c.y(vB) - c.thick / 2 - 12, a, { fill: TEXT.blue, 'font-weight': 600, 'font-size': fs });
    label(g, tx(b), c.y(vR) + c.thick / 2 + 23, b, { fill: TEXT.rose, 'font-weight': 600, 'font-size': fs });
  } else {
    const a = c.small ? `Ambas: ${vB} h` : `Ambas lecturas: ${vB} h al doble`;
    label(g, tx(a), c.y(vB) - c.thick / 2 - 12, a, { fill: TEXT.sage, 'font-weight': 600, 'font-size': fs });
    label(g, tx('sin brecha'), c.y(vB) + c.thick / 2 + 23, 'sin brecha', { fill: INK, 'font-weight': 600, 'font-size': fs });
  }
}

function paintMetrics() {
  const j = D.jornada[year];
  $('#callout').innerHTML = `<strong>${j.lead}</strong> ${j.callout}`;
  const gap = j.pay_a - j.pay_b;
  $('#m-pay-dab').className = 'dab ' + (gap ? 'rose' : 'sage');
  $('#m-pay-v').innerHTML = gap ? `${j.pay_a}<small>frente a</small>${j.pay_b}` : '0';
  $('#m-pay-u').textContent = gap
    ? `horas de salario por una semana con ${j.ot} horas extra, en ${year}`
    : `horas de salario de diferencia, en ${year}`;
  $('#m-pay-d').textContent = j.pay;
  $('#m-spread-v').textContent = `+${j.spread}%`;
  $('#m-spread-u').textContent = `entre el valor más bajo y el más alto de una hora de trabajo, en ${year}`;
  document.querySelectorAll('#m-spread-steps button').forEach(b => b.setAttribute('aria-current', +b.dataset.year === year));
}

function setYear(yr) {
  year = yr;
  document.querySelectorAll('#year-pills .pill').forEach(b => b.setAttribute('aria-pressed', +b.dataset.year === yr));
  paintYear();
  paintMetrics();
}
document.querySelectorAll('[data-year]').forEach(b => b.addEventListener('click', () => setYear(+b.dataset.year)));
{
  const steps = $('#m-spread-steps'), max = Math.max(...Object.values(D.jornada).map(j => +j.spread));
  steps.querySelectorAll('button').forEach(b => { $('i', b).style.height = Math.round(+D.jornada[b.dataset.year].spread / max * 44) + 'px'; });
}

// ---- Hallazgo 3: ISR 2026 and the subsidio al empleo ----------------------------------------
let preset = D.isr.initial;
let isr = null;
const peso = c => '$' + Math.round(c / 100).toLocaleString('en-US');

// Dabs along one straight or flat run, cut cleanly at both ends.
function run(svg, id, seed, x0, x1, f, tint, o) {
  const clip = el('clipPath', { id }, svg);
  el('rect', { x: n1(x0), y: -40, width: n1(Math.max(0, x1 - x0)), height: 4000 }, clip);
  const dabs = new Dabs();
  stream(dabs, prng(seed), Object.assign({ x0, x1, f, tint }, o));
  el('g', { 'clip-path': `url(#${id})` }, svg).appendChild(dabs.render(svg));
}

function drawIsr() {
  const box = $('#isr-chart'), svg = $('svg', box), I = D.isr, L = I.labels;
  const W = box.clientWidth, small = W < 640, H = small ? 340 : 440;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 52 : 70, mR = small ? 6 : 22, mT = 26, mB = small ? 40 : 46;
  const x = c => mL + (c - I.x0) / (I.x1 - I.x0) * (W - mL - mR);
  const y = c => mT + (I.y1 - c) / (I.y1 - I.y0) * (H - mT - mB);
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5;
  for (let v = I.y0; v <= I.y1; v += I.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v > I.y0) label(svg, mL - 10, y(v) + 4, peso(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  const xT = x(I.top.g), xB = x(I.be.g), yTop = y(I.top.net), yBot = y(I.bottom.net), yAxis = H - mB;
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  el('rect', { x: n1(xT), y: mT, width: n1(xB - xT), height: n1(yAxis - mT), fill: TINT.ochre[2], 'fill-opacity': 0.24 }, wash);
  el('path', { d: `M${n1(xT)} ${n1(yTop)}H${n1(xB)}L${n1(xT)} ${n1(yBot)}Z`, fill: TINT.ochre[1], 'fill-opacity': 0.4 }, wash);
  for (let v = I.x0; v <= I.x1; v += I.xstep) {
    el('path', { d: `M${n1(x(v))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && ((v - I.x0) / I.xstep) % 2) continue;
    label(svg, x(v), yAxis + 27, peso(v), { 'font-size': fs, 'text-anchor': v === I.x1 ? 'end' : (v === I.x0 ? 'start' : 'middle') });
  }
  el('path', { d: `M${n1(xT)} ${n1(yTop)}H${n1(xB)}`, stroke: INK, 'stroke-opacity': 0.5, 'stroke-dasharray': '4 4' }, svg);
  const line = (a, b) => { const xa = x(a.g), xb = x(b.g), ya = y(a.net), yb = y(b.net); return px => ya + (yb - ya) * (px - xa) / (xb - xa); };
  const o = { n: small ? 4 : 5, thick: small ? 7 : 10, w: small ? 2.5 : 3.1, len: small ? 8 : 11, gap: small ? 3 : 3.8, jit: small ? 1.4 : 2 };
  run(svg, 'isr-a', 96, x(I.start.g), xT, line(I.start, I.top), TINT.sage, o);
  run(svg, 'isr-b', 106, xT, xB, line(I.bottom, I.be), TINT.rose, o);
  run(svg, 'isr-c', 116, xB, x(I.end.g), line(I.be, I.end), TINT.sage, o);
  el('path', {
    d: `M${n1(xT)} ${n1(yTop + 7)}V${n1(yBot - 9)}M${n1(xT - 4.5)} ${n1(yBot - 15)}L${n1(xT)} ${n1(yBot - 8)}L${n1(xT + 4.5)} ${n1(yBot - 15)}`,
    fill: 'none', stroke: INK, 'stroke-width': 1.3, 'stroke-linejoin': 'round',
  }, svg);
  [[xT, yTop], [xT, yBot], [xB, yTop]].forEach(([cx, cy]) => el('circle', { cx: n1(cx), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, svg));
  label(svg, xT - 10, yTop - 28, 'Tope: ' + L.limit, { 'text-anchor': 'end', 'font-size': fs });
  label(svg, xT - 10, yTop - 11, L.top + ' netos', { 'text-anchor': 'end', fill: TEXT.sage, 'font-weight': 600, 'font-size': fb });
  if (small) label(svg, xT + 12, yBot + 19, L.bottom + ' netos', { 'text-anchor': 'start', fill: TEXT.rose, 'font-weight': 600, 'font-size': fb });
  else label(svg, xT - 10, yBot + 5, L.bottom + ' netos', { 'text-anchor': 'end', fill: TEXT.rose, 'font-weight': 600, 'font-size': fb });
  const yDrop = yTop + (yBot - yTop) * (small ? 0.22 : 0.3);
  label(svg, xT + 11, yDrop, '−' + L.drop, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': small ? 13 : 15.5 });
  if (!small) label(svg, xT + 11, yDrop + 17, 'por ganar $0.01 más', { 'text-anchor': 'start', fill: INK, 'font-size': fs });
  const mid = (xT + xB) / 2;
  if (small) {
    label(svg, mid, mT + 15, 'Zona muerta', { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
    label(svg, mid, mT + 30, L.dead, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, mid, mT + 17, 'Zona muerta: ' + L.dead + ' de sueldo bruto', { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fb });
  }
  const be = small ? L.be : L.be + ', punto de equilibrio';
  const half = be.length * (small ? 3.3 : 3.6);
  label(svg, clamp(xB + (small ? 0 : half + 12), mL + half, W - mR - half), yTop - (small ? 13 : 12), be, { fill: INK, 'font-weight': 600, 'font-size': fb });
  isr = { svg, x, y, mL, yAxis, small, fs, mark: el('g', {}, svg) };
  paintIsr();
}

function paintIsr() {
  const P = D.isr.presets[preset];
  document.querySelectorAll('#isr-pills .pill').forEach(b => b.setAttribute('aria-pressed', b.dataset.preset === preset));
  $('#isr-callout').innerHTML = `<strong>${P.lead}</strong> ${P.callout}`;
  $('#isr-g').textContent = P.g;
  $('#isr-t').textContent = P.tariff;
  $('#isr-s').textContent = P.subsidy;
  $('#isr-n').textContent = P.net;
  $('#isr-w').textContent = `ISR retenido: ${P.withheld}`;
  if (!isr) return;
  const c = isr;
  c.mark.replaceChildren();
  const g = el('g', { class: 'note' }, c.mark);
  if (P.gc < D.isr.x0 || P.gc > D.isr.x1) {
    label(g, c.mL + 8, c.yAxis - 9, '← ' + P.g + (c.small ? '' : ', a la izquierda de esta escala'), { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': c.fs });
    return;
  }
  const px = c.x(P.gc), py = c.y(P.netc);
  el('path', { d: `M${n1(px)} ${n1(py + 9)}V${c.yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.55, 'stroke-dasharray': '2 4', 'stroke-linecap': 'round' }, g);
  el('circle', { cx: n1(px), cy: n1(py), r: 9, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, g);
  el('circle', { cx: n1(px), cy: n1(py), r: 4.5, fill: INK }, g);
}
document.querySelectorAll('#isr-pills .pill').forEach(b => b.addEventListener('click', () => { preset = b.dataset.preset; paintIsr(); }));

// ---- Hallazgo 4: CPEUM art. 54, fraction V --------------------------------------------------
let reading = 'both';
let seats = null;

function drawSeats() {
  const box = $('#a54-chart'), svg = $('svg', box), A = D.a54;
  const W = box.clientWidth, small = W < 640, barH = small ? 26 : 34;
  const mL = 1, mR = small ? 6 : 22, mT = 34;
  const yA = mT + 34, yB = yA + barH + (small ? 66 : 72), H = yB + barH + 46;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const x = s => mL + s / A.chamber * (W - mL - mR);
  const fs = small ? 11.5 : 12.5, fb = small ? 12.5 : 14;
  const tracks = el('g', { filter: 'url(#crayon)' }, svg);
  [yA, yB].forEach(yy => el('rect', { x: n1(x(0)), y: yy, width: n1(x(A.chamber) - x(0)), height: barH, rx: 4, fill: TINT.stone[2], 'fill-opacity': 0.5 }, tracks));
  const o = { n: small ? 6 : 8, thick: barH - 7, w: small ? 2.6 : 3.2, len: small ? 9 : 12, gap: small ? 3 : 3.6, jit: small ? 1.5 : 2.1 };
  run(svg, 'a54-a', 54, x(0), x(A.seats), () => yA + barH / 2, TINT.blue, o);
  run(svg, 'a54-b', 64, x(0), x(A.cap), () => yB + barH / 2, TINT.ochre, o);
  let acc = 0;
  A.parties.forEach((pt, i) => {
    const a = acc; acc += pt.seats;
    if (i) el('path', { d: `M${n1(x(a))} ${yA - 3}V${yA + barH + 3}`, stroke: PAPER, 'stroke-width': 3 }, svg);
    label(svg, (x(a) + x(acc)) / 2, yA + barH + 18, (small || i ? '' : 'Partido ') + pt.name + (small ? ' ' : ' · ') + pt.seats, { 'font-size': small ? 11 : fs });
  });
  const title = (yy, n, name, more, tint) => {
    const t = label(svg, x(0) + 1, yy - 11, '', { 'text-anchor': 'start', 'font-size': fb });
    const add = (str, attrs) => { const s = el('tspan', attrs, t); s.textContent = str; };
    add(n + ' curules', { fill: INK, 'font-weight': 600 });
    add(name, { fill: tint, 'font-weight': 600, dx: 7 });
    if (!small) add(more, { fill: MUTED, dx: 7 });
  };
  title(yA, A.seats, 'Lectura por partido individual', `tres registros, hasta +8% cada uno`, TEXT.blue);
  title(yB, A.cap, 'Lectura por coalición', `un solo tope de +8% para el bloque`, TEXT.ochre);
  const veils = [yA, yB].map(yy => el('rect', { class: 'veil', x: 0, y: yy - 30, width: W, height: barH + (yy === yA ? 56 : 36), fill: PAPER, opacity: 0 }, svg));
  const xQ = x(A.two_thirds), yAxis = yB + barH + 8;
  el('path', { d: `M${n1(xQ)} ${mT - 6}V${yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.6, 'stroke-dasharray': '4 4' }, svg);
  const q = small ? A.two_thirds + ' · dos tercios' : A.two_thirds + ' curules: dos tercios de la Cámara';
  label(svg, clamp(xQ, q.length * 3.5, W - mR - q.length * 3.5), mT - 14, q, { fill: INK, 'font-weight': 600, 'font-size': fs });
  for (let s = 0; s <= A.chamber; s += 100) {
    el('path', { d: `M${n1(x(s))} ${yAxis}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    label(svg, x(s), yAxis + 24, s === A.chamber && !small ? s + ' curules' : s, { 'font-size': fs, 'text-anchor': s === A.chamber ? 'end' : (s ? 'middle' : 'start') });
  }
  seats = { x, yB, barH, veils, fb, small, notes: el('g', {}, svg) };
  paintSeats();
}

function paintSeats() {
  const A = D.a54, P = A.parties;
  document.querySelectorAll('#a54-pills .pill').forEach(b => b.setAttribute('aria-pressed', b.dataset.reading === reading));
  $('#a54-note').textContent = reading === 'party'
    ? `Cada partido tiene su propio tope: ${P.map(p => p.cap).join(', ').replace(/, (\d+)$/, ' y $1')} curules. Los tres lo cumplen con ${P.map(p => p.seats).join(', ').replace(/, (\d+)$/, ' y $1')}, que suman ${A.seats}.`
    : reading === 'coalition'
      ? `Un solo tope para el bloque: ${A.pct}% de ${A.chamber} curules más ${A.margin} da ${A.cap}, ${A.gap} menos que los dos tercios.`
      : `Con la misma votación, una lectura permite ${A.seats} curules y la otra ${A.cap}. Entre ambas queda el umbral de dos tercios.`;
  if (!seats) return;
  const c = seats;
  c.veils[0].setAttribute('opacity', reading === 'coalition' ? 0.62 : 0);
  c.veils[1].setAttribute('opacity', reading === 'party' ? 0.62 : 0);
  c.notes.replaceChildren();
  if (reading === 'party') return;
  const g = el('g', { class: 'note' }, c.notes);
  const a = c.x(A.cap) + 3, b = c.x(A.two_thirds) - 3, yy = c.yB + c.barH / 2;
  el('path', { d: `M${n1(a)} ${yy - 6}v12M${n1(a)} ${yy}H${n1(b)}M${n1(b)} ${yy - 6}v12`, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, g);
  const wide = !c.small;
  const str = reading === 'both'
    ? `+${A.gap} curules` + (wide ? ' en la lectura por partido' : '')
    : `faltan ${A.gap}` + (wide ? ' para los dos tercios' : '');
  label(g, b + 12, yy + 5, str, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': c.fb });
}
document.querySelectorAll('#a54-pills .pill').forEach(b => b.addEventListener('click', () => { reading = b.dataset.reading; paintSeats(); }));

// ---- Hallazgo 5: CFF art. 81 waffle ---------------------------------------------------------
let fraction = 'XV';
const TILE = {
  active: { tint: TINT.sage, text: '#27311A' },
  repealed: { tint: TINT.stone, text: '#5E5D57' },
  orphan: { tint: TINT.rose, text: INK },
};

function drawWaffle() {
  const box = $('#waffle'), svg = $('svg', box);
  const W = box.clientWidth, cols = W >= 440 ? 8 : 6, gap = W >= 440 ? 11 : 8;
  const size = Math.min(58, (W - gap * (cols - 1)) / cols);
  const rows = Math.ceil(D.tiles.length / cols), H = rows * size + (rows - 1) * gap;
  const width = cols * size + (cols - 1) * gap;
  svg.setAttribute('viewBox', `-4 -4 ${width + 8} ${H + 8}`);
  svg.setAttribute('width', width + 8);
  svg.setAttribute('height', H + 8);
  svg.replaceChildren();
  const fills = el('g', { filter: 'url(#crayon)' }, svg), r = prng(81);
  D.tiles.forEach((t, i) => {
    const x = (i % cols) * (size + gap), y = Math.floor(i / cols) * (size + gap);
    const st = TILE[t.s], j = () => (r() - 0.5) * 2.4;
    const cx = x + size / 2, cy = y + size / 2;
    el('rect', {
      x: n1(x + j()), y: n1(y + j()), width: n1(size + j()), height: n1(size + j()), rx: 4.5,
      fill: st.tint[t.s === 'orphan' ? 1 : Math.floor(r() * 2)], 'fill-opacity': t.s === 'active' ? n1(0.66 + 0.3 * r()) : 0.97,
      transform: `rotate(${n1((r() - 0.5) * 3)} ${n1(cx)} ${n1(cy)})`,
    }, fills);
    const g = el('g', { class: 'tile', tabindex: 0, role: 'button', 'aria-pressed': t.m === fraction, 'aria-label': 'Fracción ' + t.m + ', ' + tileStatus(t).s }, svg);
    el('rect', { x, y, width: size, height: size, fill: 'transparent' }, g);
    el('rect', { class: 'ring', x: x - 3.5, y: y - 3.5, width: size + 7, height: size + 7, rx: 8 }, g);
    const text = el('text', { x: n1(cx), y: n1(cy + 4.5), fill: st.text, 'font-weight': t.s === 'orphan' ? 600 : 400 }, g);
    text.textContent = t.m;
    const fit = (size - 6) / (t.m.length * 0.69);
    if (fit < 13) text.setAttribute('font-size', n1(Math.max(9, fit)));
    const pick = () => { fraction = t.m; svg.querySelectorAll('.tile').forEach(n => n.setAttribute('aria-pressed', n === g)); paintInspector(); };
    g.addEventListener('click', pick);
    g.addEventListener('keydown', e => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); pick(); } });
  });
}

function tileStatus(t) {
  if (t.s === 'orphan') return { dab: 'rose', s: `Derogada el ${D.repeal_date}. Su multa sigue en el artículo 82.` };
  if (t.s === 'repealed') return { dab: 'stone', s: 'Derogada. El artículo 82 ya no prevé multa para ella.' };
  return { dab: 'sage', s: 'Infracción vigente, con multa en el artículo 82.' };
}

function paintInspector() {
  const t = D.tiles.find(x => x.m === fraction), st = tileStatus(t), o = D.orphans[t.m];
  let more = '';
  if (o) {
    more = `<p class="v">${o.lo} a ${o.hi}<small>MXN</small></p>
      <p class="d">Multa vigente en ${D.rmf_year} por una infracción que ya no existe en el artículo 81.</p>`;
  } else if (t.s === 'active') {
    more = `<p class="d">El artículo 82 le asigna ${t.n === 1 ? 'un rango de multa' : t.n + ' rangos de multa'}.</p>`;
  }
  $('#inspect').innerHTML = `<p class="k"><i class="dab ${st.dab}"></i>Artículo 81, fracción ${t.m}</p><p class="s">${st.s}</p>${more}`;
}

// ---- paper backgrounds and layout -----------------------------------------------------------
function drawCanvasPaper() {
  document.querySelectorAll('.canvas').forEach((c, i) => {
    const svg = $('.paper', c), W = c.clientWidth, H = c.clientHeight;
    svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
    svg.replaceChildren();
    drawPaper(svg, W, H, 31 + i * 7, 24);
  });
}
function drawAll() {
  drawHero();
  drawChart();
  drawIsr();
  drawSeats();
  drawWaffle();
  paintInspector();
  paintMetrics();
  drawCanvasPaper();
}
let lastW = window.innerWidth, timer = 0;
window.addEventListener('resize', () => {
  clearTimeout(timer);
  timer = setTimeout(() => {
    if (window.innerWidth === lastW && window.innerWidth > 900) { drawHero(); return; }
    lastW = window.innerWidth;
    drawAll();
  }, 120);
});
drawAll();
"""

year_pills = "".join(
    f'<button class="pill" type="button" data-year="{y}" aria-pressed="{str(y == reform_years[0]).lower()}">'
    f"{y} · {ordinary[y]} h</button>"
    for y in reform_years
)
spread_steps = "".join(
    f'<button type="button" data-year="{y}" aria-label="{y}: más {spread_pct(y)} por ciento"><i></i>{y}<br>+{spread_pct(y)}%</button>'
    for y in reform_years
)
isr_pills = "".join(
    f'<button class="pill" type="button" data-preset="{key}" aria-pressed="{str(key == ISR_DEFAULT).lower()}">'
    f'{esc(v["pill"])}</button>'
    for key, v in isr_presets.items()
)
xiii, xv = orphans["XIII"], orphans["XV"]
window_label = f"{ambiguous_years[0]}–{ambiguous_years[-1]}"

PAGE = """<!DOCTYPE html>
<html lang="es-MX">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Derecho mexicano en Lean: hallazgos y pruebas formales</title>
<meta name="description" content="__LAWS__ leyes y códigos mexicanos verificados, __DEFECTS__ errores confirmados en el texto vigente y __N_FORMAL__ análisis formales en Lean 4: jornada laboral 2027, ISR 2026, artículo 54 constitucional y Código Fiscal.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&amp;family=Newsreader:ital,opsz,wght@0,6..72,400;0,6..72,500;1,6..72,400&amp;display=swap" rel="stylesheet">
<style>__CSS__</style>
</head>
<body>
<svg width="0" height="0" style="position:absolute" aria-hidden="true" focusable="false">
  <defs>
    <filter id="crayon" x="-4%" y="-12%" width="108%" height="124%" color-interpolation-filters="sRGB">
      <feTurbulence type="fractalNoise" baseFrequency="0.09" numOctaves="2" seed="7" result="wobble"/>
      <feDisplacementMap in="SourceGraphic" in2="wobble" scale="4.5" xChannelSelector="R" yChannelSelector="G" result="rough"/>
      <feTurbulence type="fractalNoise" baseFrequency="0.62" numOctaves="2" seed="3" result="grain"/>
      <feColorMatrix in="grain" type="matrix" values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  0 0 0 -2.1 2.0" result="speckle"/>
      <feComposite in="rough" in2="speckle" operator="in"/>
    </filter>
  </defs>
</svg>

<header class="shell nav">
  <a class="wordmark" href="#top">Derecho mexicano <i>en Lean</i></a>
  <nav class="pills" aria-label="Secciones">
    <a class="pill" href="#hallazgos">Hallazgos</a>
    <a class="pill" href="#jornada">Jornada 2027</a>
    <a class="pill" href="#isr">ISR 2026</a>
    <a class="pill" href="#art54">Artículo 54</a>
    <a class="pill" href="#cff">Código Fiscal</a>
  </nav>
</header>

<main id="top">
  <section class="hero">
    <figure class="hero-art">
      <div class="hero-plot" id="hero-plot"><svg role="img" aria-label="Dos lecturas del pago de horas extra parten juntas en 2026, se separan de 2027 a 2029 y vuelven a coincidir en 2030."></svg></div>
      <figcaption>Horas extra por semana que se pagan al doble, según dos lecturas literales de la Ley Federal del Trabajo.</figcaption>
    </figure>
    <div class="hero-text">
      <h1>Verificamos __LAWS__ leyes mexicanas. Esto fue lo que encontramos.</h1>
      <p>Cotejamos el texto vigente de __LAWS__ leyes, reglamentos y códigos —federales y estatales— con las normas a las que remiten. Confirmamos __DEFECTS__ errores activos: remisiones a artículos y fracciones derogados o que nunca existieron, una de ellas en la propia Constitución.</p>
      <p>Además, formalizamos en Lean 4 —un verificador de demostraciones matemáticas— la reforma laboral que arranca en 2027, el subsidio al empleo del ISR, el tope de sobrerrepresentación del artículo 54 constitucional y las multas del Código Fiscal. Las pruebas señalan dónde el texto admite dos lecturas incompatibles, dónde un centavo más de sueldo deja menos dinero y dónde se sanciona una falta que dejó de existir.</p>
      <div class="pills">
        <a class="pill" href="#hallazgos">Ver los hallazgos ↓</a>
        <a class="pill" href="#jornada">Explorar Jornada 2027</a>
      </div>
    </div>
  </section>

  <div class="shell">
    <div class="strip">
      <div><p class="n">__LAWS__</p><p class="l">leyes y códigos verificados, federales y estatales</p></div>
      <div><p class="n">__DEFECTS__</p><p class="l">errores confirmados en el texto vigente</p></div>
      <div><p class="n">__N_FORMAL__</p><p class="l">análisis formales: jornada laboral, ISR, artículo 54 y Código Fiscal</p></div>
      <div><p class="n">__N_MODULES__</p><p class="l">módulos en Lean 4, uno por cada ley y análisis</p></div>
    </div>
  </div>

  <section class="finding shell" id="hallazgos">
    <div class="head">
      <p class="kicker">Hallazgo 1: Remisiones rotas</p>
      <h2>Leyes vigentes remiten a artículos derogados o que nunca existieron</h2>
      <p class="stand">Son __DEFECTS__ errores en __N_INSTRUMENTS__ leyes, reglamentos y códigos, agrupados en __N_ALL__ casos. Cada uno fue cotejado contra el texto oficial y el decreto que derogó o reformó la norma citada.</p>
      <div class="pills" id="filters" role="group" aria-label="Filtrar hallazgos">
        <button class="pill" type="button" data-filter="featured" aria-pressed="true">Destacados (__N_FEATURED__)</button>
        <button class="pill" type="button" data-filter="all" aria-pressed="false">Todos (__N_ALL__)</button>
        <button class="pill" type="button" data-filter="federal" aria-pressed="false">Federales (__N_FEDERAL__)</button>
        <button class="pill" type="button" data-filter="state" aria-pressed="false">Estatales (__N_STATE__)</button>
        <button class="pill" type="button" data-filter="repealed" aria-pressed="false">Derogados (__N_REPEALED_FAM__)</button>
        <button class="pill" type="button" data-filter="missing" aria-pressed="false">Inexistentes (__N_MISSING_FAM__)</button>
      </div>
    </div>
    <div class="cards" id="cards">__CARDS__</div>
  </section>

  <section class="finding shell" id="jornada">
    <div class="head">
      <p class="kicker">Hallazgo 2: Jornada laboral 2027–2030</p>
      <h2>Dos lecturas literales del artículo 68 de la Ley Federal del Trabajo se separan en 2027 y vuelven a coincidir en 2030</h2>
      <p class="stand">Entre 2027 y 2030, la semana ordinaria baja gradualmente de __ORD_FIRST__ a __ORD_LAST__ horas. El artículo 68 ordena pagar al triple el tiempo extra que exceda «lo establecido en el artículo 66»: ese artículo fija __LITERAL__ horas, pero el transitorio Cuarto fija __CUARTO_SEQ__.</p>
    </div>
    <div class="canvas">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title">Horas extra por semana que se pagan al doble antes de pagarse al triple</p>
          <p class="legend">
            <span><i class="dab blue"></i>Lectura literal del art. 66</span>
            <span><i class="dab rose"></i>Lectura del transitorio Cuarto</span>
            <span><i class="dab sage"></i>Ambas coinciden</span>
          </p>
        </div>
        <div class="pills" id="year-pills" role="group" aria-label="Elegir año">__YEAR_PILLS__</div>
      </div>
      <figure id="chart"><svg role="img" aria-label="Tope semanal de horas extra a pago doble según cada lectura, de 2026 a 2030. La lectura literal fija __LITERAL__ horas desde 2027. La del transitorio Cuarto fija __CUARTO_SEQ__."></svg></figure>
    </div>
    <p class="callout" id="callout" aria-live="polite"></p>
    <div class="metrics">
      <div class="metric">
        <p class="k"><i class="dab rose" id="m-pay-dab"></i>Brecha en pago de horas extra</p>
        <p class="v" id="m-pay-v"></p>
        <p class="u" id="m-pay-u"></p>
        <p class="d" id="m-pay-d"></p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab stone"></i>Semana comprimida, 4×10 h + 6 h</p>
        <p class="v">8<small>frente a</small>0</p>
        <p class="u">horas extra en una misma semana de 46 horas, en 2027</p>
        <p class="d">Cuatro días de 10 horas y uno de 6 no generan tiempo extra si un acuerdo del artículo 58 redistribuye la semana. Si prevalece el tope diario del artículo 61, generan 8 horas extra.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Dispersión del salario por hora</p>
        <p class="v" id="m-spread-v"></p>
        <p class="u" id="m-spread-u"></p>
        <p class="d">El transitorio Séptimo protege el salario, pero no define cómo calcular la tarifa por hora. Dividir el salario diario entre 8 da un valor; dividir el pago de seis o siete días entre el tope semanal da otros dos. La brecha crece cada año y no desaparece en 2030.</p>
        <div class="steps" id="m-spread-steps">__SPREAD_STEPS__</div>
      </div>
    </div>
  </section>

  <section class="finding shell" id="isr">
    <div class="head">
      <p class="kicker">Hallazgo 3: ISR y subsidio al empleo 2026</p>
      <h2>Un centavo más de sueldo bruto reduce el sueldo neto en __ISR_DROP__</h2>
      <p class="stand">En 2026, el subsidio para el empleo descuenta __ISR_SUBSIDY__ del ISR mensual a quien gana hasta __ISR_LIMIT__. Con un centavo más, el descuento desaparece completo. Lean demuestra que todo sueldo entre __ISR_STEP__ y __ISR_DEAD_END__ deja menos dinero neto que el tope.</p>
    </div>
    <div class="canvas">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title">Sueldo neto mensual después de ISR y subsidio al empleo, según el sueldo bruto</p>
          <p class="legend">
            <span><i class="dab sage"></i>Ganar más deja más</span>
            <span><i class="dab rose"></i>Ganar más deja menos que el tope</span>
            <span><i class="dab ochre"></i>Zona muerta</span>
          </p>
        </div>
        <div class="pills" id="isr-pills" role="group" aria-label="Elegir sueldo bruto">__ISR_PILLS__</div>
      </div>
      <figure id="isr-chart" class="plot"><svg role="img" aria-label="Sueldo neto mensual para sueldos brutos de __ISR_X0__ a __ISR_X1__ pesos. El neto sube hasta __ISR_TOP__ con un bruto de __ISR_LIMIT__, cae a __ISR_BOTTOM__ con un centavo más y no se recupera hasta un bruto de __ISR_BE__."></svg></figure>
      <p class="fig-note">Pesos mensuales con la tarifa y el subsidio vigentes de febrero a diciembre de 2026. El sueldo neto solo descuenta ISR, no las cuotas de seguridad social.</p>
    </div>
    <p class="callout" id="isr-callout" aria-live="polite"></p>
    <div class="readout">
      <div><p class="k">Sueldo bruto mensual</p><p class="v" id="isr-g"></p></div>
      <div><p class="k">ISR según la tarifa</p><p class="v" id="isr-t"></p></div>
      <div><p class="k"><i class="dab ochre"></i>Subsidio al empleo</p><p class="v" id="isr-s"></p></div>
      <div><p class="k"><i class="dab sage"></i>Sueldo neto</p><p class="v" id="isr-n"></p><p class="u" id="isr-w"></p></div>
    </div>
    <p class="aside">Lean encontró además un escalón de un centavo en la tarifa mensual del Anexo 8 de la Resolución Miscelánea Fiscal 2026: al pasar de __MICRO_LO__ a __MICRO_HI__ de sueldo bruto, el sueldo neto baja un centavo. La cuota fija del décimo renglón se publicó redondeada a __MICRO_FEE__, cuando la continuación exacta del renglón anterior da __MICRO_EXACT__; es la única inversión de ese tipo en toda la tarifa.</p>
  </section>

  <section class="finding shell" id="art54">
    <div class="head">
      <p class="kicker">Hallazgo 4: Artículo 54 constitucional</p>
      <h2>El tope de 8% de sobrerrepresentación da __A54_SEATS__ o __A54_CAP__ curules, según a quién se aplique</h2>
      <p class="stand">La fracción V del artículo 54 impide que un partido tenga un porcentaje de la Cámara de Diputados que exceda en más de ocho puntos su porcentaje de votación nacional. Aplicado a cada partido de una coalición o a la coalición entera, el mismo tope da cifras distintas para la misma votación.</p>
    </div>
    <div class="canvas">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title">Curules que alcanza una coalición de tres partidos con __A54_PCT__% de la votación</p>
          <p class="legend">
            <span><i class="dab blue"></i>Lectura por partido individual</span>
            <span><i class="dab ochre"></i>Lectura por coalición</span>
            <span><i class="dash"></i>Dos tercios de la Cámara</span>
          </p>
        </div>
        <div class="pills" id="a54-pills" role="group" aria-label="Elegir lectura">
          <button class="pill" type="button" data-reading="both" aria-pressed="true">Ambas lecturas</button>
          <button class="pill" type="button" data-reading="party" aria-pressed="false">Por partido</button>
          <button class="pill" type="button" data-reading="coalition" aria-pressed="false">Por coalición</button>
        </div>
      </div>
      <figure id="a54-chart" class="plot"><svg role="img" aria-label="Escala de __A54_CHAMBER__ curules con una línea en __A54_TWO_THIRDS__, los dos tercios. Con la lectura por partido individual la coalición alcanza __A54_SEATS__ curules; con la lectura por coalición, __A54_CAP__."></svg></figure>
      <p class="fig-note" id="a54-note" aria-live="polite"></p>
    </div>
    <p class="callout"><strong>Un cálculo, no una postura.</strong> Lean demuestra la consecuencia aritmética de las dos lecturas literales de la fracción V y no toma posición jurídica ni política sobre cuál debe aplicarse. El ejemplo es un reparto construido para la prueba, con tres partidos que reúnen __A54_PCT__% de la votación (__A54_PCTS__); no corresponde a ninguna elección real.</p>
    <div class="metrics">
      <div class="metric">
        <p class="k"><i class="dab blue"></i>Misma votación, dos resultados</p>
        <p class="v">__A54_SEATS__<small>frente a</small>__A54_CAP__</p>
        <p class="u">curules para una coalición con __A54_PCT__% de la votación</p>
        <p class="d">Con un tope por partido, los tres partidos obtienen __A54_PARTY_SEATS__ curules sin que ninguno rebase su límite individual. Con un solo tope para el bloque, el máximo es __A54_CAP__: __A54_GAP__ curules menos, por debajo de los dos tercios.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Margen por partido registrado</p>
        <p class="v">__A54_MARGIN__ × k</p>
        <p class="u">curules de margen para una coalición de k partidos</p>
        <p class="d">El 8% de __A54_CHAMBER__ curules son __A54_MARGIN__. En la lectura por partido, cada registro aporta su propio margen: __A54_MARGIN__ curules con un partido, __A54_MARGIN_3__ con tres. En la lectura por coalición, el margen es de __A54_MARGIN__ sin importar cuántos partidos la integren.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab stone"></i>Tope absoluto por partido</p>
        <p class="v">__A54_PARTY_MAX__</p>
        <p class="u">curules por ambos principios, según la fracción IV</p>
        <p class="d">Ninguna de las dos lecturas permite que un solo partido rebase __A54_PARTY_MAX__ curules. En el ejemplo, el partido más grande obtiene __A54_LARGEST__.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="cff">
    <div class="head">
      <p class="kicker">Hallazgo 5: Código Fiscal de la Federación</p>
      <h2>__CFF_YEARS_WORD__ años de multas para infracciones que ya no existen</h2>
      <p class="stand">El artículo 81 del Código Fiscal enumera __N_TILES__ infracciones y el artículo 82 fija sus multas. Dos infracciones se derogaron en __CFF_REPEAL_YEAR__. Sus multas siguen en el texto y sus montos se actualizan por inflación.</p>
    </div>
    <div class="canvas">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="cff">
        <div>
          <p class="fig-title">Las __N_TILES__ fracciones del artículo 81 del Código Fiscal</p>
          <p class="legend">
            <span><i class="dab sage"></i>Vigentes y con multa (__N_ACTIVE__)</span>
            <span><i class="dab stone"></i>Derogadas, sin multa (__N_REPEALED__)</span>
            <span><i class="dab rose"></i>Derogadas, con multa vigente (__N_ORPHAN__)</span>
          </p>
          <div id="waffle"><svg role="group" aria-label="Fracciones del artículo 81. Elige una para ver su estado."></svg></div>
        </div>
        <div class="inspect" id="inspect" aria-live="polite"></div>
      </div>
    </div>
    <div class="takeaways">
      <div>
        <h3>Dos multas vigentes, sin infracción que sancionar</h3>
        <p>De los __N_BRACKETS__ rangos de multa del artículo 82, exactamente dos castigan fracciones que el artículo 81 derogó el __CFF_REPEAL_DATE__: la fracción XIII conserva una multa de __XIII_LO__ a __XIII_HI__ MXN y la XV, de __XV_LO__ a __XV_HI__ MXN.</p>
      </div>
      <div>
        <h3>Actualizar los montos nunca corregirá el error</h3>
        <p>El Anexo 5 de la Resolución Miscelánea Fiscal ajusta las cantidades por inflación. Lean demuestra que ninguna actualización de montos, sin importar sus cifras, elimina estas dos multas huérfanas: solo una reforma del Congreso puede hacerlo.</p>
      </div>
    </div>
  </section>

  <footer class="shell">
    <div class="colophon">
      <div>
        <p>Fuentes: textos consolidados de la Suprema Corte de Justicia de la Nación, decretos publicados en el Diario Oficial de la Federación y en los periódicos oficiales de los estados, y anexos de la Resolución Miscelánea Fiscal 2026.</p>
        <p>Los __N_MODULES__ módulos compilan en Lean __LEAN_VERSION__ sin ningún «sorry» (paso pendiente de demostrar) ni axiomas adicionales. Un barrido complementario contó además __UMA_ARTICLES__ artículos vigentes en __UMA_LAWS__ leyes que aún remiten al salario mínimo en lugar de la UMA.</p>
        <p>Proyecto en desarrollo: comentarios, correcciones y sugerencias son bienvenidos en <a href="https://github.com/CoyStan/lean-mexican-law" style="color:var(--ink);text-decoration-color:var(--line-2);text-underline-offset:3px;">el repositorio</a>, donde seguimos ampliando la cobertura de leyes y análisis formales.</p>
      </div>
      <p class="right">Investigación en curso con fines informativos. No constituye asesoría legal ni fiscal, ni una determinación sobre la vigencia de ninguna norma.</p>
    </div>
  </footer>
</main>
<script>__JS__</script>
</body>
</html>
"""

assert cff_years == 13 and window_label == "2027–2029"
tokens = {
    "__CSS__": CSS,
    "__JS__": JS.replace("__DATA__", data_json),
    "__CARDS__": "".join(card_html(c) for c in cards),
    "__YEAR_PILLS__": year_pills,
    "__SPREAD_STEPS__": spread_steps,
    "__LAWS__": str(summary["laws"]),
    "__DEFECTS__": str(confirmed_total),
    "__N_FORMAL__": str(len(FORMAL_MODULES)),
    "__N_MODULES__": str(n_modules),
    "__LEAN_VERSION__": lean_version,
    "__UMA_ARTICLES__": str(UMA_SCAN_ARTICLES),
    "__UMA_LAWS__": str(UMA_SCAN_LAWS),
    "__N_INSTRUMENTS__": str(n_instruments),
    "__N_REPEALED_FAM__": str(n_repealed),
    "__N_MISSING_FAM__": str(n_missing),
    "__ISR_PILLS__": isr_pills,
    "__ISR_DROP__": money(cliff_drop),
    "__ISR_SUBSIDY__": money(flat_subsidy),
    "__ISR_LIMIT__": money(subsidy_limit),
    "__ISR_STEP__": money(step_gross),
    "__ISR_DEAD_END__": money(break_even_minus_1),
    "__ISR_TOP__": money(net_pay(subsidy_limit)),
    "__ISR_BOTTOM__": money(net_pay(step_gross)),
    "__ISR_BE__": money(first_break_even),
    "__ISR_X0__": f"{ISR_X0 // 100:,}",
    "__ISR_X1__": f"{ISR_X1 // 100:,}",
    "__MICRO_LO__": money(micro_lo),
    "__MICRO_HI__": money(micro_hi),
    "__MICRO_FEE__": money(isr_brackets[9]["fee"]),
    "__MICRO_EXACT__": micro_exact,
    "__A54_SEATS__": str(coalition_seats),
    "__A54_CAP__": str(coalition_cap),
    "__A54_GAP__": str(seat_gap),
    "__A54_PCT__": str(coalition_pct),
    "__A54_PCTS__": spanish_list([f"{p['pct']}%" for p in coalition]),
    "__A54_PARTY_SEATS__": spanish_list([str(p["seats"]) for p in coalition]),
    "__A54_CHAMBER__": str(chamber),
    "__A54_TWO_THIRDS__": str(two_thirds),
    "__A54_MARGIN__": str(margin_seats),
    "__A54_MARGIN_3__": str(margin_seats * len(coalition)),
    "__A54_PARTY_MAX__": str(party_max),
    "__A54_LARGEST__": str(max(p["seats"] for p in coalition)),
    "__CFF_YEARS_WORD__": "Trece",
    "__CFF_REPEAL_YEAR__": str(CFF_REPEAL_YEAR),
    "__CFF_REPEAL_DATE__": CFF_REPEAL_DATE,
    "__N_ALL__": str(len(cards)),
    "__N_FEATURED__": str(n_featured),
    "__N_FEDERAL__": str(n_federal),
    "__N_STATE__": str(n_state),
    "__ORD_FIRST__": str(ordinary[2026]),
    "__ORD_LAST__": str(ordinary[2030]),
    "__LITERAL__": str(literal_66),
    "__CUARTO_SEQ__": ", ".join(str(cuarto[y]) for y in reform_years[:-1]) + f" y {cuarto[reform_years[-1]]}",
    "__N_TILES__": str(len(cff_tiles)),
    "__N_ACTIVE__": str(cff_counts["active"]),
    "__N_REPEALED__": str(cff_counts["repealed"]),
    "__N_ORPHAN__": str(cff_counts["orphan"]),
    "__N_BRACKETS__": str(len(brackets)),
    "__XIII_LO__": xiii["lo"], "__XIII_HI__": xiii["hi"],
    "__XV_LO__": xv["lo"], "__XV_HI__": xv["hi"],
}
page = PAGE
for token, value in tokens.items():
    assert token in page, token
    page = page.replace(token, value)
leftover = re.findall(r"__[A-Z0-9_]+__", page)
assert not leftover, leftover

out = docs_dir / "index.html"
out.write_text(page, "utf8")
print(f"Wrote {out} ({out.stat().st_size:,} bytes)")

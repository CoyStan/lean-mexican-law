# Deterministically builds docs/index.html (GitHub Pages ready): a Spanish, reader-first page of
# confirmed findings and formal proofs from Mexican Law in Lean 4. Stdlib only, zero mock data.
# Every number on the page comes from summary.json, data/laws.csv, faults/confirmed_defects.csv,
# reviews/official_verifications.json, reviews/uma_desindexacion_audit.json, reviews/parches_legislativos.json,
# reviews/zombie_organs_audit.json, reviews/level0_dof_audit.json, reviews/cpeum_audit.json,
# reviews/cpeum_rules.jsonl, reviews/amparo_audit.json, reviews/cnpp_audit.json,
# reviews/zombie_laws_audit.json, reviews/duplicate_keys_audit.json,
# reviews/salario_minimo_260_leyes.json or the seventeen formal Lean
# modules (ten statutory analyses, two of SCJN jurisprudence, the bill linter, the audits of the
# Constitution, of the Ley de Amparo and of the Código Nacional de Procedimientos Penales, and the
# verified patch proposals); a changed field or count crashes the build instead of drifting.
# v11: the Level-1 corpus of 758 laws (462 federal, 296 state constitutions, codes and everyday laws).
# reviews/zombie_organs_audit.json was triaged on the earlier 587-law snapshot and keeps its own total.
# v12: Level-1 closure. Every confirmed family gets a card: the curated ones below, and the rest are
# written from the fields of reviews/official_verifications.json, so a new confirmed family needs no
# copy here. Adds the abrogated laws still cited, the confirmed gazette duplicates, the mutation
# tests (MxLaw/Mutation.lean) and the axiom audit (Audit.lean, tools/audit.sh).
# v13: Hallazgo 10, the minimum-wage cascade (MxLaw/SalarioMinimoCascada.lean and
# reviews/salario_minimo_260_leyes.json), and the level-0 forensics rerun on all 758 laws.
import csv
import datetime
import difflib
import html
import itertools
import json
import re
from collections import Counter, defaultdict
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
    "guanajuato_constitucion_art66_art85_ii",
    "lfce_art138_repealed_12_xxii",
    "lgdnna_nonexistent_art_157",
    "cff_82_orphan_sanctions",
    "campeche_constitucion_art71_57bis",
    "rlopsrm_art61_missing_lopsrm_37_iii",
    "risat_art31_missing_12_xlv",
    "lissfam_stale_lisr_77_v",
    "guardia_nacional_outdated_numbering",
    "rlfppi_lfppi_405",
    "ags_cp_nonexistent_163_ter",
    "edomex_cp_art9_stale_crimes",
    "cdmx_cp_71ter_stale_tortura",
    "cdmx_cp_art76_repealed_259_iv",
    "coahuila_cp_art286_repealed_284_vii",
    "colima_cp_119_stale_calumnia",
    "state_cc_marriage_nullity_repealed_fracs",
    "puebla_cc_missing_frac_off_by_one",
    "oaxaca_cc_art102_repealed_100_iii",
    "jalisco_cc_art653sexies_missing_648_iii",
    "tabasco_cf_art50bis_missing_42_ix",
    "zacatecas_cf_art271_missing_272_iii",
    "sonora_cf_art173_missing_194_iii",
    "cdmx_cpc_art59_repealed_62_iv",
    "colima_cpc_art441_repealed_429_viii",
    "durango_cc_art323_repealed_262_ii",
    "queretaro_cc_art405_repealed_386_iii",
    "tabasco_cpc_art30_repealed_81_v",
    "tlaxcala_cpc_art565_repealed_554_ii",
    "nayarit_cpc_art352_missing_68_viii",
    "colima_movilidad_art305_279_vii",
    "sinaloa_hacienda_muni_art19_15_ii",
    "rlisr_stale_lisr",
    "rliva_stale_liva_5e",
    "rlan_stale_lan_27",
    "rglv_stale_lgv_175_177",
    "rlgs_publicidad_art100_repealed_86",
    "rlfprh_art120a_repealed_107_viii",
    "lvgc_stale_102_103",
    "sonora_cc_family_split",
    "hidalgo_cc_family_split",
    "lge_to_cpeum",
    "sonora_constitucion_to_cpeum",
    "tabasco_constitucion_art_61",
    "cff_to_lisr",
    "ley_reglamentaria_de_las_fracciones_i_y_ii_del_articulo_105_de_la_constitucion_p_to_cpeum",
    "rlisr_to_lisr",
    "ley_organica_de_la_procuraduria_de_la_defensa_del_contribuyente_to_cff",
]
# the curated families of the Level-1 closure: citations to the federal Constitution, between tax
# statutes and inside a state constitution
V12_FAMILIES = EDITORIAL_ORDER[42:]
# the order of the featured view; every other card follows in EDITORIAL_ORDER, then the synthesized ones
FEATURED_ORDER = (
    EDITORIAL_ORDER[:2] + V12_FAMILIES[:3] + EDITORIAL_ORDER[2:3] + V12_FAMILIES[3:4] + EDITORIAL_ORDER[3:5]
    + V12_FAMILIES[4:5] + EDITORIAL_ORDER[5:11]
)
FEATURED = set(FEATURED_ORDER)
# Families shown inside another family's card: the same regulation citing a second batch of repealed
# articles, and two state revenue laws with the same defect. Counts stay per reference.
CARD_MERGE = {
    "rlan_lan_34_35_2025": "rlan_stale_lan_27",
    "rlgv_fideicomiso_2020": "rglv_stale_lgv_175_177",
    "sonora_hacienda_art83_69_iv": "sinaloa_hacienda_muni_art19_15_ii",
    # the same repealed target cited from a second instrument, or a second repealed target of the same citing text
    "ley_reglamentaria_del_articulo_3_de_la_constitucion_politica_de_los_estados_unid_to_cpeum": "lge_to_cpeum",
    "tamaulipas_constitucion_to_cpeum": "sonora_constitucion_to_cpeum",
    "tabasco_constitucion_art_69": "tabasco_constitucion_art_61",
    "cff_to_liva": "cff_to_lisr",
}
# the Level-1 expansion to state constitutions and everyday laws, and to regulation-to-statute citations
L1_FAMILIES = EDITORIAL_ORDER[1:2] + EDITORIAL_ORDER[5:6] + EDITORIAL_ORDER[10:11] + EDITORIAL_ORDER[31:33]

# The cited target was repealed, or it never existed: one filter each (fault_kind of generate.py).
FAULT_GROUP = {
    "repealed_targets": "repealed",
    "repealed_fracciones": "repealed",
    "unresolved": "missing",
    "missing_fracciones": "missing",
}
NUMBER_WORD = {2: "Dos", 8: "Ocho"}
MONTHS = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
# the twelve single-reference state families confirmed for this edition
V4_FAMILIES = EDITORIAL_ORDER[19:31]

# {n} = confirmed references in the family ({n_word} spelled out), {units} = distinct citing articles, {states} and
# {y0}/{y1} = jurisdictions and first/last repeal year of a multi-state family (all computed).
# {date}/{month_year}/{year} = the single official date of a family (repeal, or the consolidated text checked).
# "quote_law" picks which law's citing quote the card shows when the first entry is not the clearest.
# "evidence" lists the official dates a card states in words; each must appear in the verification
# entries of its family, so a changed finding crashes the build.
EDITORIAL_COPY = {
    "cpeum_art79_repealed_95_ii": {
        "tag": "Fracción derogada",
        "headline": "La Constitución exige al titular de la Auditoría Superior cumplir un requisito derogado en 2024",
        "takeaway": "El artículo 79 pide a quien encabece la Auditoría Superior de la Federación cumplir las fracciones I, II, IV, V y VI del artículo 95. La reforma judicial de septiembre de 2024 derogó la fracción II.",
        "where": "Constitución Política de los Estados Unidos Mexicanos, art. 79",
        "reality": "Fracción II del art. 95 derogada en el DOF del 15 de septiembre de 2024.",
    },
    "guanajuato_constitucion_art66_art85_ii": {
        "tag": "Fracción derogada",
        "headline": "La Constitución de Guanajuato repite el error de la federal: exige al auditor superior un requisito derogado en 2025",
        "takeaway": "El artículo 66 pide a quien encabece la Auditoría Superior del Estado cumplir las fracciones I, II, V y VI del artículo 85. La reforma judicial local de agosto de 2025 derogó la fracción II, como la reforma federal de 2024 derogó la que cita el artículo 79 de la Constitución federal.",
        "where": "Constitución Política del Estado Libre y Soberano de Guanajuato, art. 66",
        "reality": "Fracción II del art. 85 derogada en el Periódico Oficial del 15 de agosto de 2025.",
    },
    "campeche_constitucion_art71_57bis": {
        "tag": "Artículo inexistente",
        "headline": "La Constitución de Campeche fija la entrega del presupuesto con el plazo de un artículo 57 bis que no existe",
        "takeaway": "La fracción XXXV del artículo 71 ordena al Ejecutivo presentar las iniciativas de Ley de Ingresos y de Presupuesto de Egresos en el plazo del artículo 57 bis. La Constitución pasa del artículo 57 al 58, y el plazo del 19 de noviembre está en el artículo 54 Bis.",
        "where": "Constitución Política del Estado de Campeche, art. 71, fracción XXXV",
        "reality": "No existe un artículo 57 bis en el texto consolidado al {date}. El plazo presupuestal está en el art. 54 Bis.",
    },
    "rlfppi_lfppi_405": {
        "tag": "Reglamento desactualizado",
        "headline": "El reglamento de propiedad industrial regula un dictamen técnico cuyo artículo se derogó en {month_year}",
        "takeaway": "Los artículos 182 y 183 del reglamento regulan el dictamen técnico del Instituto Mexicano de la Propiedad Industrial previsto en el artículo 405 de la ley. Ese artículo se derogó el {date} y el reglamento no se ha ajustado.",
        "where": "Reglamento de la Ley Federal de Protección a la Propiedad Industrial, arts. 182 y 183",
        "reality": "Art. 405 de la Ley Federal de Protección a la Propiedad Industrial derogado en el DOF del {date}.",
    },
    "colima_movilidad_art305_279_vii": {
        "tag": "Fracción inexistente",
        "headline": "La Ley de Movilidad de Colima exceptúa una fracción VII que su artículo 279 no tiene",
        "takeaway": "El artículo 305 hace una excepción con la fracción VII del artículo 279 para los permisos emergentes. Ese artículo termina en la fracción V.",
        "where": "Ley de Movilidad Sustentable para el Estado de Colima, art. 305",
        "reality": "El art. 279 va de la fracción I a la V en el texto consolidado al {date}.",
    },
    "sinaloa_hacienda_muni_art19_15_ii": {
        "tag": "Fracciones derogadas",
        "headline": "{states_word} leyes de hacienda estatales calculan impuestos con fracciones derogadas en 1979 y 2016",
        "takeaway": "En Sinaloa, el artículo 19 de la Ley de Hacienda Municipal fija el plazo para pagar el impuesto de las fracciones I y II del artículo 15, y la fracción II se derogó en 2016. En Sonora, el artículo 83 de la Ley de Hacienda niega deducciones a los ingresos de la fracción IV del artículo 69, derogada en 1979.",
        "where": "Ley de Hacienda Municipal del Estado de Sinaloa, art. 19, y Ley de Hacienda del Estado de Sonora, art. 83",
        "reality": "Fracción II del art. 15 de Sinaloa derogada en el Periódico Oficial del 13 de diciembre de 2016. Fracción IV del art. 69 de Sonora derogada en el Boletín Oficial del 31 de diciembre de 1979.",
        "quote_law": "sinaloa-ley-de-hacienda-municipal",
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
    "oaxaca_cc_art102_repealed_100_iii": {
        "tag": "Fracción derogada",
        "headline": "El Código Civil de Oaxaca pide ratificar a los testigos de una fracción derogada en {month_year}",
        "takeaway": "El artículo 102 regula la ratificación de las declaraciones de los testigos previstos en la fracción III del artículo 100. Esa fracción se derogó el {date} y la remisión sigue en el texto vigente.",
        "where": "Código Civil para el Estado de Oaxaca, art. 102",
        "reality": "Fracción III del art. 100 derogada en el Periódico Oficial del {date}.",
    },
    "jalisco_cc_art653sexies_missing_648_iii": {
        "tag": "Fracción inexistente",
        "headline": "El Código Civil de Jalisco regula la autotutela con una fracción III que su artículo 648 no tiene",
        "takeaway": "El artículo 653-Sexies impone obligaciones al tutor de la fracción III del artículo 648. Ese artículo solo tiene las fracciones I y II, y la autotutela está en la I.",
        "where": "Código Civil del Estado de Jalisco, art. 653-Sexies",
        "reality": "El art. 648 solo contiene las fracciones I y II en el texto consolidado al {date}.",
    },
    "tabasco_cf_art50bis_missing_42_ix": {
        "tag": "Fracción inexistente",
        "headline": "El Código Fiscal de Tabasco remite a una fracción IX que su artículo 42 no tiene",
        "takeaway": "El artículo 50-Bis habla de las facultades de comprobación de la fracción IX del artículo 42. El artículo 42 de Tabasco termina en la fracción VIII; la fracción IX existe en el artículo 42 del Código Fiscal de la Federación.",
        "where": "Código Fiscal del Estado de Tabasco, art. 50-Bis",
        "reality": "El art. 42 va de la fracción I a la VIII en el texto consolidado al {date}.",
    },
    "zacatecas_cf_art271_missing_272_iii": {
        "tag": "Fracción inexistente",
        "headline": "El Código Fiscal de Zacatecas cita una fracción III que se publicó como «II (SIC)»",
        "takeaway": "El artículo 271 remite al acta de la fracción III del artículo 272. Ese artículo se publicó con las fracciones I, II y una segunda «II (SIC)» en el lugar de la III.",
        "where": "Código Fiscal del Estado de Zacatecas y sus Municipios, art. 271",
        "reality": "El art. 272 enumera «I», «II» y «II (SIC)» en el texto consolidado al {date}.",
    },
    "sonora_cf_art173_missing_194_iii": {
        "tag": "Fracción inexistente",
        "headline": "El Código Fiscal de Sonora fija un plazo conforme a una fracción III que no existe",
        "takeaway": "El artículo 173 remite al plazo para proponer comprador de la fracción III del artículo 194. Ese artículo solo tiene las fracciones I y II, y la propuesta de comprador está en la I.",
        "where": "Código Fiscal del Estado de Sonora, art. 173",
        "reality": "El art. 194 solo contiene las fracciones I y II en el texto consolidado al {date}.",
    },
    "cdmx_cpc_art59_repealed_62_iv": {
        "tag": "Fracción derogada",
        "headline": "El código procesal civil de la Ciudad de México corrige a testigos y peritos conforme a una fracción derogada en {year}",
        "takeaway": "El artículo 59 ordena corregir a testigos y peritos en los términos de la fracción IV del artículo 62. Esa fracción se derogó en {month_year}.",
        "where": "Código de Procedimientos Civiles para el Distrito Federal, art. 59",
        "reality": "Fracción IV del art. 62 derogada en la Gaceta Oficial del {date}.",
    },
    "colima_cpc_art441_repealed_429_viii": {
        "tag": "Fracción derogada",
        "headline": "El código procesal civil de Colima declara inapelables las resoluciones de una fracción derogada en {year}",
        "takeaway": "El artículo 441 declara inapelables las resoluciones dictadas en los casos de la fracción VIII del artículo 429. Esa fracción se derogó en {month_year}.",
        "where": "Código de Procedimientos Civiles para el Estado de Colima, art. 441",
        "reality": "Fracción VIII del art. 429 derogada en el Periódico Oficial del {date}.",
    },
    "durango_cc_art323_repealed_262_ii": {
        "tag": "Fracción derogada",
        "headline": "El Código Civil de Durango conserva una excepción ligada a una causal de divorcio derogada en {year}",
        "takeaway": "El artículo 323 mantiene una excepción para los efectos de la fracción II del artículo 262, que enumeraba causales de divorcio. Esa fracción se derogó en {month_year}.",
        "where": "Código Civil del Estado de Durango, art. 323",
        "reality": "Fracción II del art. 262 derogada en el Periódico Oficial del {date}.",
    },
    "queretaro_cc_art405_repealed_386_iii": {
        "tag": "Fracción derogada",
        "headline": "El Código Civil de Querétaro remite a un supuesto de adopción derogado en {year}",
        "takeaway": "El artículo 405 remite a las fracciones II y III del artículo 386, sobre el consentimiento para la adopción. La fracción III se derogó en {month_year}.",
        "where": "Código Civil del Estado de Querétaro, art. 405",
        "reality": "Fracción III del art. 386 derogada en el Periódico Oficial del {date}.",
    },
    "tabasco_cpc_art30_repealed_81_v": {
        "tag": "Fracción derogada",
        "headline": "El código procesal civil de Tabasco ordena proceder conforme a una fracción derogada en {year}",
        "takeaway": "El artículo 30 ordena proceder en la forma que indica la fracción V del artículo 81. Esa fracción se derogó en {month_year}.",
        "where": "Código de Procedimientos Civiles para el Estado de Tabasco, art. 30",
        "reality": "Fracción V del art. 81 derogada en el Periódico Oficial del {date}.",
    },
    "tlaxcala_cpc_art565_repealed_554_ii": {
        "tag": "Fracción derogada",
        "headline": "El código procesal civil de Tlaxcala fija plazos para un supuesto derogado en {year}",
        "takeaway": "El artículo 565 ordena al tribunal fijar el término en el caso de la fracción II del artículo 554. La Ley Orgánica del Poder Judicial del estado derogó esa fracción en {month_year}.",
        "where": "Código de Procedimientos Civiles para el Estado Libre y Soberano de Tlaxcala, art. 565",
        "reality": "Fracción II del art. 554 derogada por un transitorio de la Ley Orgánica del Poder Judicial, Periódico Oficial del {date}.",
    },
    "nayarit_cpc_art352_missing_68_viii": {
        "tag": "Fracción inexistente",
        "headline": "El código procesal civil de Nayarit condiciona los lanzamientos a una fracción VIII que no existe",
        "takeaway": "El artículo 352 regula el lanzamiento en las sentencias de la fracción VIII del artículo 68. Ese artículo termina en la fracción IV.",
        "where": "Código de Procedimientos Civiles para el Estado de Nayarit, art. 352",
        "reality": "El art. 68 va de la fracción I a la IV en el texto consolidado al {date}.",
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
        "headline": "El Reglamento de Aguas Nacionales aplica artículos de la ley derogados en 2004 y 2025",
        "takeaway": "Los artículos 46 a 49 del reglamento regulan las concesiones de agua con base en las fracciones II, III y V del artículo 27 de la Ley de Aguas Nacionales, derogado en 2004. Los artículos 66 y 72 regulan la transmisión de derechos de agua conforme a los artículos 34 y 35, derogados en la reforma hídrica de diciembre de 2025.",
        "where": "Reglamento de la Ley de Aguas Nacionales, arts. 46 a 49, 66 y 72",
        "reality": "Art. 27 de la LAN derogado en el DOF del 29 de abril de 2004. Arts. 34 y 35 derogados en el DOF del 11 de diciembre de 2025.",
    },
    "rglv_stale_lgv_175_177": {
        "tag": "Reglamento desactualizado",
        "headline": "El Reglamento de la Ley General de Víctimas organiza una Junta Directiva suprimida en 2017 y un fideicomiso extinguido en 2020",
        "takeaway": "Los artículos 29 y 32 del reglamento regulan la Junta Directiva con base en los artículos 175, 176 y 177 de la ley, derogados en enero de 2017. Los artículos 72, 74 y 75 ordenan constituir y operar el fideicomiso del Fondo de Ayuda conforme a los artículos 135, 137 y 138, derogados con la extinción de fideicomisos de noviembre de 2020.",
        "where": "Reglamento de la Ley General de Víctimas, arts. 29, 32, 72, 74 y 75",
        "reality": "Arts. 175 a 177 de la LGV derogados en el DOF del 3 de enero de 2017. Arts. 135, 137 y 138 derogados en el DOF del 6 de noviembre de 2020.",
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
    "lge_to_cpeum": {
        "tag": "Fracción derogada",
        "headline": "Dos leyes educativas se apoyan en una fracción del artículo 3o. constitucional derogada en 2024",
        "takeaway": "El artículo 111 de la Ley General de Educación y los artículos 3, 31 y 43 de la ley reglamentaria de mejora continua de la educación remiten a la fracción IX del artículo 3o. de la Constitución, que creaba el sistema y el organismo de mejora continua. La reforma que extinguió a MEJOREDU derogó esa fracción.",
        "where": "Ley General de Educación, art. 111; Ley Reglamentaria del Artículo 3o. de la Constitución en Materia de Mejora Continua de la Educación, arts. 3, 31 y 43",
        "reality": "Fracción IX del art. 3o. constitucional derogada en el DOF del 20 de diciembre de 2024.",
        "evidence": ["article:3o fr. IX: (DEROGADA, D.O.F. 20 DE DICIEMBRE DE 2024)"],
    },
    "sonora_constitucion_to_cpeum": {
        "tag": "Fracción derogada",
        "headline": "Las constituciones de Sonora y Tamaulipas invocan una fracción de la Constitución federal derogada en 2019",
        "takeaway": "El artículo 64 de la Constitución de Sonora y el 91 de la de Tamaulipas facultan a sus autoridades con sujeción a la fracción XV del artículo 73 de la Constitución federal, sobre la antigua Guardia Nacional. Esa fracción se derogó con la reforma que creó la Guardia Nacional actual.",
        "where": "Constitución Política del Estado de Sonora, art. 64; Constitución Política del Estado de Tamaulipas, art. 91",
        "reality": "Fracción XV del art. 73 constitucional derogada en el DOF del 26 de marzo de 2019.",
        "evidence": ["article:73 fr. XV: (DEROGADA, D.O.F. 26 DE MARZO DE 2019)"],
    },
    "tabasco_constitucion_art_61": {
        "tag": "Artículos derogados",
        "headline": "La Constitución de Tabasco remite a dos de sus propios artículos, derogados en 2018 y 2024",
        "takeaway": "El artículo 36 faculta al Congreso local para expedir la ley reglamentaria del artículo 61, derogado en diciembre de 2024. El artículo 72, reformado en 2023, remite a los encargos del artículo 69, derogado desde 2018.",
        "where": "Constitución Política del Estado Libre y Soberano de Tabasco, arts. 36 y 72",
        "reality": "Art. 61 derogado en el Periódico Oficial del 16 de diciembre de 2024. Art. 69 derogado en el del 13 de octubre de 2018.",
        "evidence": ["el art. 61 fue derogado (P.O. 16/12/2024)", "el art. 69 fue derogado (P.O. 13/10/2018)", "reformado P.O. 04/11/2023"],
    },
    "cff_to_lisr": {
        "tag": "Artículos derogados",
        "headline": "El Código Fiscal remite a cinco artículos del ISR y a una fracción del IVA que ya se derogaron",
        "takeaway": "Los artículos 36 Bis y 81 del Código citan los artículos 59, 63, 66 y 68 de la Ley del ISR, del régimen opcional para grupos de sociedades, derogados en noviembre de 2026. El artículo 81 cita además la fracción VIII del artículo 29 de la Ley del IVA, derogada en 2002, y los artículos 83 y 84 conservan la remisión al artículo 84 de la Ley del ISR, derogado en 2020.",
        "where": "Código Fiscal de la Federación, arts. 36 Bis, 81, 83 y 84",
        "reality": "Arts. 59, 63, 66 y 68 de la LISR derogados en el DOF del 13 de noviembre de 2026. Art. 84 de la LISR, en el del 8 de diciembre de 2020. Fracción VIII del art. 29 de la LIVA, en el del 30 de diciembre de 2002.",
        "quote_unit": "article:81",
        "quote_key": "66",
        "evidence": ["(DEROGADO, D.O.F. 13 DE NOVIEMBRE DE 2026)", "(DEROGADO, D.O.F. 8 DE DICIEMBRE DE 2020)", "article:29 fr. VIII: (DEROGADA, D.O.F. 30 DE DICIEMBRE DE 2002)"],
    },
    "ley_reglamentaria_de_las_fracciones_i_y_ii_del_articulo_105_de_la_constitucion_p_to_cpeum": {
        "tag": "Fracción derogada",
        "headline": "La ley de las controversias constitucionales fija un plazo a partir de una fracción derogada en 2005",
        "takeaway": "El artículo 21 de la Ley Reglamentaria del Artículo 105 constitucional da sesenta días para demandar en los conflictos de límites «distintos de los previstos en el artículo 73, fracción IV», de la Constitución. Esa fracción se derogó en 2005.",
        "where": "Ley Reglamentaria de las Fracciones I y II del Artículo 105 de la Constitución, art. 21",
        "reality": "Fracción IV del art. 73 constitucional derogada en el DOF del 8 de diciembre de 2005.",
        "evidence": ["article:73 fr. IV: (DEROGADA, D.O.F. 8 DE DICIEMBRE DE 2005)"],
    },
    "rlisr_to_lisr": {
        "tag": "Reglamento desactualizado",
        "headline": "El Reglamento del ISR regula a las sociedades integradoras con cuatro artículos de la ley derogados en 2026",
        "takeaway": "Los artículos 20 y 97 del reglamento remiten a los artículos 61, 63, 68 y 69 de la Ley del ISR, del régimen opcional para grupos de sociedades. Los cuatro se derogaron en noviembre de 2026.",
        "where": "Reglamento de la Ley del ISR, arts. 20 y 97",
        "reality": "Arts. 61, 63, 68 y 69 de la LISR derogados en el DOF del 13 de noviembre de 2026.",
        "evidence": ["Artículo 61. (DEROGADO, D.O.F. 13 DE NOVIEMBRE DE 2026)", "Artículo 69. (DEROGADO, D.O.F. 13 DE NOVIEMBRE DE 2026)"],
    },
    "ley_organica_de_la_procuraduria_de_la_defensa_del_contribuyente_to_cff": {
        "tag": "Artículo derogado",
        "headline": "La ley de la PRODECON ordena valorar pruebas conforme a un artículo del Código Fiscal derogado en 2005",
        "takeaway": "El artículo 21 de la Ley Orgánica de la Procuraduría de la Defensa del Contribuyente remite a «los artículos 130 y 234 del Código Fiscal de la Federación». El 234 se derogó cuando el juicio contencioso pasó a la Ley Federal de Procedimiento Contencioso Administrativo.",
        "where": "Ley Orgánica de la Procuraduría de la Defensa del Contribuyente, art. 21",
        "reality": "Art. 234 derogado por el segundo transitorio de la Ley Federal de Procedimiento Contencioso Administrativo, DOF del 1 de diciembre de 2005.",
        "evidence": ["SEGUNDO TRANSITORIO DE LA LEY FEDERAL DE PROCEDIMIENTO CONTENCIOSO ADMINISTRATIVO, D.O.F. 1 DE DICIEMBRE DE 2005"],
    },
}

# ---------------------------------------------------------------------------------------------
# Hallazgo 8: CFF arts. 81-82, parsed from the Lean module that proves the orphan sanctions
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

ISR_LABELS = {
    "cap": f"Tope: {money(subsidy_limit)}", "top": f"{money(net_pay(subsidy_limit))} netos",
    "bottom": f"{money(net_pay(step_gross))} netos", "drop": f"−{money(cliff_drop)}", "sub": "por ganar $0.01 más",
    "dead": f"Zona muerta: {money(dead_zone)} de sueldo bruto", "dead_short": money(dead_zone),
    "be": money(first_break_even),
}

# ---------------------------------------------------------------------------------------------
# Hallazgo 3, second view: worker IMSS quotas on top of ISR, parsed from MxLaw/ImssNomina2026.lean
# (workerImssMonthlyFromGross, realNetPayMonthly, lss_art36_smg_cliff_2026, lss_art36_dead_zone_2026,
# combined_subsidio_cliff_2026, combined_subsidio_dead_zone_2026, cap_25_uma_marginal_zero).
# ---------------------------------------------------------------------------------------------

imss_src = (root / "MxLaw/ImssNomina2026.lean").read_text("utf8")
uma_daily = lean_nat(imss_src, "umaDaily2026")
smg_daily = lean_nat(imss_src, "smgDaily2026")
month_days = lean_nat(imss_src, "monthDays")
integration_bps = lean_nat(imss_src, "minIntegrationFactorBps")
# worker rates in 1/100000 of the contribution base (LSS arts. 25, 106, 107, 147 and 168)
imss_base_parts = [lean_nat(imss_src, n) for n in ("emWorkerRate", "gmPensionWorkerRate", "ivWorkerRate", "cesantiaVejezWorkerRate")]
imss_base_rate = sum(imss_base_parts)
imss_excess_rate = lean_nat(imss_src, "excess3UmaWorkerRate")
assert (uma_daily, smg_daily, month_days, integration_bps) == (11731, 31504, 30, 10493)
assert (imss_base_parts, imss_base_rate, imss_excess_rate) == ([250, 375, 625, 1125], 2375, 400)
assert "def baseWorkerRate : Nat := emWorkerRate + gmPensionWorkerRate + ivWorkerRate + cesantiaVejezWorkerRate" in imss_src
assert "250 + 375 + 625 + 1125 = 2375 ∧ 2375 + 400 = 2775" in imss_src
for definition in ("def threeUmaDaily2026 : Centavos := 3 * umaDaily2026", "def cap25UmaDaily2026 : Centavos := 25 * umaDaily2026",
                   "def smgMonthly30 : Centavos := monthDays * smgDaily2026", "open MxLaw.IsrTarifas",
                   "min (g * minIntegrationFactorBps / 10000) (monthDays * cap25UmaDaily2026)",
                   "g - netIsrWithSubsidy g - workerImssMonthlyFromGross g"):
    assert definition in imss_src, definition
smg_monthly = month_days * smg_daily
three_uma_monthly = month_days * 3 * uma_daily
cap_sbc_monthly = month_days * 25 * uma_daily
assert (smg_monthly, three_uma_monthly, cap_sbc_monthly) == (945120, 1055790, 8798250)


def sbc_monthly(g):
    return min(g * integration_bps // 10000, cap_sbc_monthly)


def worker_imss(g):
    if g <= smg_monthly:
        return 0
    sbc = sbc_monthly(g)
    return sbc * imss_base_rate // 100000 + max(sbc - three_uma_monthly, 0) * imss_excess_rate // 100000


def real_net(g):
    return g - isr_withheld(g) - worker_imss(g)


smg_step = smg_monthly + 1
imss_max = worker_imss(10 * cap_sbc_monthly)
imss_cap_gross = 8384876
imss_be1, imss_be2 = 972308, 1211401
IMSS_PROVEN = [
    ("maxWorkerImss30 = 239927", imss_max),
    ("netIsrWithSubsidy 945120 = 13365", isr_withheld(smg_monthly)),
    ("workerImssMonthlyFromGross 945120 = 0", worker_imss(smg_monthly)),
    ("realNetPayMonthly 945120 = 931755", real_net(smg_monthly)),
    ("netIsrWithSubsidy 945121 = 13365", isr_withheld(smg_step)),
    ("workerImssMonthlyFromGross 945121 = 23553", worker_imss(smg_step)),
    ("realNetPayMonthly 945121 = 908203", real_net(smg_step)),
    ("realNetPayMonthly 945120 - realNetPayMonthly 945121 = 23552", real_net(smg_monthly) - real_net(smg_step)),
    ("realNetPayMonthly 972308 = 931755", real_net(imss_be1)),
    ("972307 - 945120 = 27187", imss_be1 - 1 - smg_monthly),
    ("netIsrWithSubsidy 1149266 = 35576", isr_withheld(subsidy_limit)),
    ("workerImssMonthlyFromGross 1149266 = 29240", worker_imss(subsidy_limit)),
    ("realNetPayMonthly 1149266 = 1084450", real_net(subsidy_limit)),
    ("netIsrWithSubsidy 1149267 = 89141", isr_withheld(step_gross)),
    ("workerImssMonthlyFromGross 1149267 = 29240", worker_imss(step_gross)),
    ("realNetPayMonthly 1149267 = 1030886", real_net(step_gross)),
    ("realNetPayMonthly 1149266 - realNetPayMonthly 1149267 = 53564", real_net(subsidy_limit) - real_net(step_gross)),
    ("realNetPayMonthly 1211401 = 1084450", real_net(imss_be2)),
    ("1211400 - 1149266 = 62134", imss_be2 - 1 - subsidy_limit),
]
for statement, value in IMSS_PROVEN:
    assert statement in imss_src, statement
    assert value == int(statement.rsplit("= ", 1)[1]), (statement, value)
for theorem in ("lss_art36_dead_zone_2026", "combined_subsidio_dead_zone_2026", "cap_25_uma_marginal_zero", "two_cliffs_in_2026_payroll"):
    assert f"theorem {theorem}" in imss_src, theorem
# the two universally quantified dead zones, re-checked centavo by centavo against the model
assert "945121 ≤ g → g ≤ 972307 → realNetPayMonthly g < realNetPayMonthly 945120" in imss_src
assert "1149267 ≤ g → g ≤ 1211400 → realNetPayMonthly g < realNetPayMonthly 1149266" in imss_src
assert all(real_net(g) < real_net(smg_monthly) for g in range(smg_step, imss_be1))
assert all(real_net(g) < real_net(subsidy_limit) for g in range(step_gross, imss_be2))
# 25-UMA ceiling: the contribution base stops growing at exactly this gross
assert "(h₁ : 8384876 ≤ g₁)" in imss_src and "∀ g : Nat, 8384876 ≤ g → workerImssMonthlyFromGross g = 239927" in imss_src
assert sbc_monthly(imss_cap_gross) == cap_sbc_monthly > sbc_monthly(imss_cap_gross - 1)
assert worker_imss(imss_cap_gross) == imss_max

imss_drop1 = real_net(smg_monthly) - real_net(smg_step)
imss_drop2 = real_net(subsidy_limit) - real_net(step_gross)
imss_dead1 = imss_be1 - 1 - smg_monthly
imss_dead2 = imss_be2 - 1 - subsidy_limit
assert imss_drop2 == cliff_drop and imss_dead2 > dead_zone


def ppm10_pct(rate):
    return f"{rate // 1000}.{rate % 1000:03d}%"


def bps_factor(bps):
    return f"{bps // 10000}.{bps % 10000:04d}"


assert [money(v) for v in (uma_daily, smg_daily, smg_monthly, imss_max, imss_cap_gross)] == [
    "$117.31", "$315.04", "$9,451.20", "$2,399.27", "$83,848.76"]
assert [ppm10_pct(r) for r in (imss_base_rate, imss_excess_rate, imss_base_rate + imss_excess_rate)] == ["2.375%", "0.400%", "2.775%"]
assert bps_factor(integration_bps) == "1.0493"
assert [money(v) for v in (smg_step, real_net(smg_monthly), real_net(smg_step), worker_imss(smg_step), imss_drop1, imss_dead1, imss_be1 - 1, imss_be1)] == [
    "$9,451.21", "$9,317.55", "$9,082.03", "$235.53", "$235.52", "$271.87", "$9,723.07", "$9,723.08"]
assert [money(v) for v in (real_net(subsidy_limit), real_net(step_gross), isr_withheld(subsidy_limit), isr_withheld(step_gross),
                           worker_imss(step_gross), imss_drop2, imss_dead2, imss_be2 - 1, imss_be2)] == [
    "$10,844.50", "$10,308.86", "$355.76", "$891.41", "$292.40", "$535.64", "$621.34", "$12,114.00", "$12,114.01"]

# Chart window: $9,200 to $12,400 gross lies inside one ISR bracket. Net pay is straight between the
# plotted points; the only bend is where the contribution base passes three UMAs and the 0.400% applies.
NOM_X0, NOM_X1, NOM_XSTEP = 920000, 1240000, 40000
NOM_Y0, NOM_Y1, NOM_YSTEP = 860000, 1140000, 40000
assert isr_bracket(NOM_X0) is isr_bracket(NOM_X1)
nom_kink = -(-three_uma_monthly * 10000 // integration_bps)
assert sbc_monthly(nom_kink) >= three_uma_monthly > sbc_monthly(nom_kink - 1)
nom_order = [("start", NOM_X0), ("top1", smg_monthly), ("bottom1", smg_step), ("be1", imss_be1), ("kink", nom_kink),
             ("top2", subsidy_limit), ("bottom2", step_gross), ("be2", imss_be2), ("end", NOM_X1)]
assert [g for _, g in nom_order] == sorted(g for _, g in nom_order)
nom_points = {name: {"g": g, "net": real_net(g)} for name, g in nom_order}
assert all(NOM_Y0 < pt["net"] < NOM_Y1 for pt in nom_points.values()), nom_points

NOM_PRESETS = [
    ("smg", "SMG", smg_monthly,
     "{g}, el salario mínimo de 30 días.",
     "A quien gana el salario mínimo no se le descuenta cuota del IMSS: el artículo 36 de la Ley del Seguro Social la carga completa al patrón. Después de {isr} de ISR quedan {net} de bolsillo."),
    ("imss", "Escalón IMSS", smg_step,
     "{g}, un centavo arriba del mínimo.",
     "El patrón deja de cubrir la cuota obrera y al trabajador se le descuentan {imss}. Quedan {net} de bolsillo: {drop1} menos por ganar un centavo más. Lean demuestra que ningún sueldo hasta {dead1_end} deja más que el salario mínimo."),
    ("subsidio", "Escalón Subsidio", step_gross,
     "{g}, el escalón del subsidio.",
     "El subsidio al empleo desaparece y el ISR sube de {isr_before} a {isr}; la cuota del IMSS sigue en {imss}. Quedan {net} de bolsillo, {drop2} menos. Con el IMSS, la zona muerta crece de {dead_isr} a {dead2} y llega hasta {dead2_end}."),
    ("tope", "Tope 25 UMAs", imss_cap_gross,
     "{g}, el tope de 25 UMA.",
     "Desde este sueldo la base de cotización deja de crecer: la cuota obrera se queda en {imss} al mes, por alto que sea el sueldo."),
]
nom_presets = {}
for key, name, g, lead, callout in NOM_PRESETS:
    fmt = {
        "g": money(g), "isr": money(isr_withheld(g)), "imss": money(worker_imss(g)), "net": money(real_net(g)),
        "isr_before": money(isr_withheld(g - 1)), "drop1": money(imss_drop1), "drop2": money(imss_drop2),
        "dead1_end": money(imss_be1 - 1), "dead2_end": money(imss_be2 - 1),
        "dead_isr": money(dead_zone), "dead2": money(imss_dead2),
    }
    nom_presets[key] = {
        "gc": g, "netc": real_net(g), "pill": f"{name} ({fmt['g']})",
        "lead": lead.format(**fmt), "callout": callout.format(**fmt),
        **{k: fmt[k] for k in ("g", "isr", "imss", "net")},
    }
NOM_DEFAULT = "imss"
assert [v["pill"] for v in nom_presets.values()] == [
    "SMG ($9,451.20)", "Escalón IMSS ($9,451.21)", "Escalón Subsidio ($11,492.67)", "Tope 25 UMAs ($83,848.76)"]

ISR_VIEWS = {
    "isr": {
        "title": "Sueldo neto mensual después de ISR y subsidio al empleo, según el sueldo bruto",
        "note": "Pesos mensuales con la tarifa y el subsidio vigentes de febrero a diciembre de 2026. Esta vista solo descuenta ISR; la vista «Nómina real» resta además la cuota obrera del IMSS.",
        "aria": f"Sueldo neto mensual para sueldos brutos de {ISR_X0 // 100:,} a {ISR_X1 // 100:,} pesos. El neto sube hasta {money(net_pay(subsidy_limit))} con un bruto de {money(subsidy_limit)}, cae a {money(net_pay(step_gross))} con un centavo más y no se recupera hasta un bruto de {money(first_break_even)}.",
    },
    "nomina": {
        "title": "Sueldo de bolsillo mensual después de ISR, subsidio al empleo y cuota obrera del IMSS",
        "note": f"La cuota obrera es de {ppm10_pct(imss_base_rate)} del salario base de cotización, más {ppm10_pct(imss_excess_rate)} sobre lo que exceda de tres UMA ({ppm10_pct(imss_base_rate + imss_excess_rate)} en total). El salario base se calcula con el factor de integración mínimo del primer año de trabajo ({bps_factor(integration_bps)}), que suma aguinaldo y prima vacacional de ley. UMA 2026: {money(uma_daily)} diarios. Salario mínimo general: {money(smg_daily)} diarios, {money(smg_monthly)} por 30 días. Con el tope de 25 UMA, la cuota máxima es de {money(imss_max)} al mes desde un sueldo bruto de {money(imss_cap_gross)}.",
        "aria": f"Sueldo de bolsillo mensual para sueldos brutos de {NOM_X0 // 100:,} a {NOM_X1 // 100:,} pesos, con dos escalones. Al pasar de {money(smg_monthly)} a {money(smg_step)} el neto cae {money(imss_drop1)} y no se recupera hasta {money(imss_be1)}. Al pasar de {money(subsidy_limit)} a {money(step_gross)} cae {money(imss_drop2)} y no se recupera hasta {money(imss_be2)}.",
    },
}
nom_cliffs = [
    {"top": "top1", "bottom": "bottom1", "be": "be1", "drop": f"−{money(imss_drop1)}", "dead": money(imss_dead1),
     "range": f"{money(smg_step)} a {money(imss_be1 - 1)}"},
    {"top": "top2", "bottom": "bottom2", "be": "be2", "drop": f"−{money(imss_drop2)}", "dead": money(imss_dead2),
     "range": f"{money(step_gross)} a {money(imss_be2 - 1)}"},
]

# ---------------------------------------------------------------------------------------------
# Hallazgo 4: RESICO personas físicas, parsed from MxLaw/Resico.lean
# (resico_monthly_four_cliffs, resico_annual_four_cliffs, resico_monthly_top_dead_zone,
# resico_annual_top_dead_zone, resico_lumpiness_penalty, resico_vs_art152_low_expense_advantage,
# resico_vs_art152_high_expense_crossover). The rate applies to the whole revenue, not to the excess.
# ---------------------------------------------------------------------------------------------

resico_src = (root / "MxLaw/Resico.lean").read_text("utf8")
resico_ceiling = {
    int(y): int(v)
    for y, v in re.findall(r"^  \| \.y(\d{4}) => (\d+)$", re.search(r"def resicoCeiling : ResicoYear → Centavos\n((?:  \|.*\n)+)", resico_src).group(1), re.M)
}
assert resico_ceiling == {2026: 350000000, 2027: 500000000}, resico_ceiling
assert "DOF `2026-11-13`" in resico_src and "effective `2027-01-01`" in resico_src
RESICO_DOF_DATE = "13 de noviembre de 2026"


def resico_table(period):
    block = re.search(
        rf"def resico{period}RateBps \(yr : ResicoYear\) \(g : Centavos\) : BasisPoints :=\n  if g = 0 then 0\n"
        r"((?:  else if g ≤ \d+ then \d+\n)+)  else if g ≤ resicoCeiling yr then (\d+)\n  else 0\n", resico_src)
    bands = [(int(up), int(bps)) for up, bps in re.findall(r"g ≤ (\d+) then (\d+)", block.group(1))]
    assert f"def resico{period}Tax (yr : ResicoYear) (g : Centavos) : Centavos :=\n  (g * resico{period}RateBps yr g) / 10000" in resico_src
    assert f"def resico{period}Net (yr : ResicoYear) (g : Centavos) : Centavos :=\n  g - resico{period}Tax yr g" in resico_src
    return bands, int(block.group(2))


resico_bands = {}
resico_bands["annual"], resico_top_bps = resico_table("Annual")
resico_bands["monthly"], monthly_top_bps = resico_table("Monthly")
assert resico_bands["annual"] == [(30000000, 100), (60000000, 110), (100000000, 150), (250000000, 200)]
assert resico_bands["monthly"] == [(2500000, 100), (5000000, 110), (8333333, 150), (20833333, 200)]
assert resico_top_bps == monthly_top_bps == 250


def resico_bps(period, g):
    # every amount handled here is positive and under both ceilings
    assert 0 < g <= resico_ceiling[2026], g
    return next((bps for up, bps in resico_bands[period] if g <= up), resico_top_bps)


def resico_tax(period, g):
    return g * resico_bps(period, g) // 10000


def resico_net(period, g):
    return g - resico_tax(period, g)


def bps_pct(bps):
    return f"{bps / 100:g}%"


def has_statement(src, statement):
    # the statement as written in a theorem, with its number complete (not a prefix of a longer one)
    return re.search(re.escape(statement) + r"(?!\d)", src) is not None


RESICO_LEAN = {"annual": "Annual", "monthly": "Monthly"}
resico_cliffs = {}
for period, lean_name in RESICO_LEAN.items():
    resico_cliffs[period] = []
    for (g, bps), bps_next in zip(resico_bands[period], [b for _, b in resico_bands[period][1:]] + [resico_top_bps]):
        drop = resico_net(period, g) - resico_net(period, g + 1)
        for statement, value in (
            (f"resico{lean_name}Tax yr {g} = ", resico_tax(period, g)),
            (f"resico{lean_name}Tax yr {g + 1} = ", resico_tax(period, g + 1)),
            (f"resico{lean_name}Net yr {g} = ", resico_net(period, g)),
            (f"resico{lean_name}Net yr {g + 1} = ", resico_net(period, g + 1)),
            (f"resico{lean_name}Net yr {g} - resico{lean_name}Net yr {g + 1} = ", drop),
        ):
            assert has_statement(resico_src, f"{statement}{value}"), (statement, value)
        resico_cliffs[period].append({"g": g, "drop": drop, "from": bps_pct(bps), "to": bps_pct(bps_next)})
assert [money(c["g"]) + " −" + money(c["drop"]) for c in resico_cliffs["monthly"]] == [
    "$25,000.00 −$24.99", "$50,000.00 −$199.99", "$83,333.33 −$416.66", "$208,333.33 −$1,041.66"]
assert [money(c["g"]) + " −" + money(c["drop"]) for c in resico_cliffs["annual"]] == [
    "$300,000.00 −$299.99", "$600,000.00 −$2,399.99", "$1,000,000.00 −$4,999.99", "$2,500,000.00 −$12,499.99"]
assert [(c["from"], c["to"]) for c in resico_cliffs["annual"]] == [("1%", "1.1%"), ("1.1%", "1.5%"), ("1.5%", "2%"), ("2%", "2.5%")]

resico_top = {}
for period, lean_name, dead_expected in (("annual", "annual", 1282050), ("monthly", "monthly", 106837)):
    threshold = lean_nat(resico_src, f"{lean_name}TopThreshold")
    break_even = lean_nat(resico_src, f"{lean_name}TopBreakEven")
    assert threshold == resico_bands[period][-1][0]
    dead = break_even - 1 - threshold
    assert f"({lean_name}TopBreakEven - 1 - {lean_name}TopThreshold = {dead})" in resico_src and dead == dead_expected
    assert f"theorem resico_{lean_name}_top_dead_zone" in resico_src
    assert f"{threshold + 1} ≤ g ∧ g ≤ {break_even - 1} →" in resico_src
    target = resico_net(period, threshold)
    assert has_statement(resico_src, f"resico{RESICO_LEAN[period]}Net yr {lean_name}TopBreakEven = {target}")
    # the universally quantified dead zone, re-checked centavo by centavo against the model
    assert all(resico_net(period, g) < target for g in range(threshold + 1, break_even))
    assert resico_net(period, break_even) == target
    resico_top[period] = {"threshold": threshold, "be": break_even, "dead": dead, "drop": resico_cliffs[period][-1]["drop"]}
assert [money(resico_top[p][k]) for p in ("annual", "monthly") for k in ("dead", "be")] == [
    "$12,820.50", "$2,512,820.51", "$1,068.37", "$209,401.71"]

# resico_lumpiness_penalty: same annual revenue and annual ISR, different provisional payments
steady_months, steady_each = map(int, re.search(r"def steadyMonthlySchedule : List Centavos :=\n  List\.replicate (\d+) (\d+)\n", resico_src).groups())
lumpy_one, lumpy_zero_months = map(int, re.search(r"def lumpyMonthlySchedule : List Centavos :=\n  (\d+) :: List\.replicate (\d+) 0\n", resico_src).groups())
assert (steady_months, steady_each, lumpy_one, lumpy_zero_months) == (12, 2000000, 24000000, 11)
lumpy_revenue = steady_months * steady_each
assert lumpy_revenue == lumpy_one and 1 + lumpy_zero_months == steady_months
steady_provisional = steady_months * resico_tax("monthly", steady_each)
lumpy_provisional = resico_tax("monthly", lumpy_one)
lumpy_annual_tax = resico_tax("annual", lumpy_revenue)
for statement, value in (
    ("annualProvisionalMonthlyTax yr steadyMonthlySchedule = 240000", steady_provisional),
    ("annualProvisionalMonthlyTax yr lumpyMonthlySchedule = 600000", lumpy_provisional),
    ("resicoAnnualTax yr (listSum lumpyMonthlySchedule) = 240000", lumpy_annual_tax),
    ("annualProvisionalMonthlyTax yr steadyMonthlySchedule = 360000", lumpy_provisional - steady_provisional),
):
    assert statement in resico_src, statement
    assert value == int(statement.rsplit("= ", 1)[1]), (statement, value)
assert "2 * annualProvisionalMonthlyTax yr lumpyMonthlySchedule =\n      5 * annualProvisionalMonthlyTax yr steadyMonthlySchedule" in resico_src
assert 2 * lumpy_provisional == 5 * steady_provisional
LUMPY_RATIO = "2.5×"

# LISR art. 152 annual tariff (RMF 2026 Anexo 8), for the comparison with the general regime
art152_brackets = [
    {"lower": int(lo), "upper": None if up == "none" else int(up.split()[1]), "fee": int(fee), "bps": int(bps)}
    for lo, up, fee, bps in re.findall(
        r"\{ lower := (\d+),\s+upper := (none|some \d+),\s+fixedFee := (\d+),\s+rateBps := (\d+) \}", resico_src
    )
]
assert len(art152_brackets) == 11 and art152_brackets[0]["lower"] == 1 and art152_brackets[-1]["upper"] is None
assert all(a["upper"] + 1 == b["lower"] for a, b in zip(art152_brackets, art152_brackets[1:]))


def art152_tax(profit):
    b = next(b for b in art152_brackets if b["lower"] <= profit and (b["upper"] is None or profit <= b["upper"]))
    return (10000 * b["fee"] + (profit - b["lower"]) * b["bps"]) // 10000


def resico_cap_tax(year):
    # at the ceiling the top rate applies to the whole revenue (resicoAnnualTax .y2026 350000000 = 8750000)
    return resico_ceiling[year] * resico_top_bps // 10000


resico_vs = {}
for year, revenue in resico_ceiling.items():
    low_expenses, high_expenses = revenue * 20 // 100, revenue * 90 // 100
    saves = art152_tax(revenue - low_expenses) - resico_cap_tax(year)
    costs = resico_cap_tax(year) - art152_tax(revenue - high_expenses)
    for statement in (
        f"resicoAnnualTax .y{year} {revenue} = {resico_cap_tax(year)}",
        f"art152AnnualTax ({revenue} - {low_expenses}) = {art152_tax(revenue - low_expenses)}",
        f"art152AnnualTax ({revenue} - {low_expenses}) - resicoAnnualTax .y{year} {revenue} = {saves}",
        f"art152AnnualTax ({revenue} - {high_expenses}) = {art152_tax(revenue - high_expenses)}",
        f"resicoAnnualTax .y{year} {revenue} - art152AnnualTax ({revenue} - {high_expenses}) = {costs}",
    ):
        assert has_statement(resico_src, statement), statement
    resico_vs[year] = {"saves": saves, "costs": costs}
assert [money(resico_vs[y][k]) for k in ("saves", "costs") for y in (2026, 2027)] == [
    "$729,743.11", "$1,100,243.11", "$35,400.10", "$39,226.14"]
assert "resico_vs_art152_low_expense_advantage" in resico_src and "resico_vs_art152_high_expense_crossover" in resico_src
assert resico_vs[2027]["saves"] // 10**6 == 110
RESICO_SAVES_MILLIONS = f"{resico_vs[2027]['saves'] // 10**6 // 100}.{resico_vs[2027]['saves'] // 10**6 % 100:02d}"

# Zoomed chart windows around the highest step of each table (inside the 2% and 2.5% bands only).
RESICO_WINDOWS = {
    "annual": (248500000, 252000000, 500000, 243000000, 246000000, 500000),
    "monthly": (20650000, 21050000, 50000, 20200000, 20550000, 50000),
}
RESICO_COPY = {
    "annual": {
        "tab": "Escalón anual en $2.5M",
        "title": "Ingreso neto anual después del ISR de RESICO, según los ingresos facturados en el año",
        "sub": "por facturar $0.01 más",
        "unit": "de ingresos",
        "what": "ISR anual",
        "span": "en el año",
        "noun": "ingreso anual",
    },
    "monthly": {
        "tab": "Escalón mensual en $208k",
        "title": "Ingreso neto mensual después del pago provisional de RESICO, según los ingresos del mes",
        "sub": "por facturar $0.01 más",
        "unit": "de ingresos",
        "what": "pago provisional",
        "span": "en el mes",
        "noun": "ingreso mensual",
    },
}
resico_views = {}
for period, (x0, x1, xstep, y0, y1, ystep) in RESICO_WINDOWS.items():
    t, copy = resico_top[period], RESICO_COPY[period]
    top, step, be = t["threshold"], t["threshold"] + 1, t["be"]
    assert resico_bands[period][-2][0] < x0 < top < be < x1 <= resico_ceiling[2026]
    points = {name: {"g": g, "net": resico_net(period, g)} for name, g in (("start", x0), ("top", top), ("bottom", step), ("be", be), ("end", x1))}
    assert all(y0 < pt["net"] < y1 for pt in points.values()), points
    last = resico_cliffs[period][-1]
    resico_views[period] = {
        "x0": x0, "x1": x1, "xstep": xstep, "y0": y0, "y1": y1, "ystep": ystep, **points,
        "labels": {
            "cap": f"Límite de {last['from']}: {money(top)}", "top": f"{money(points['top']['net'])} netos",
            "top_short": money(points["top"]["net"]),
            "bottom": f"{money(points['bottom']['net'])} netos", "drop": f"−{money(t['drop'])}", "sub": copy["sub"],
            "dead": f"Zona muerta: {money(t['dead'])} {copy['unit']}", "dead_short": money(t["dead"]), "be": money(be),
        },
        "title": copy["title"],
        "callout": (
            f"<strong>La tasa se aplica al total, no al excedente.</strong> Al facturar {money(step)} {copy['span']}, la tasa pasa de "
            f"{last['from']} a {last['to']} sobre todos los ingresos: el {copy['what']} sube de {money(resico_tax(period, top))} a "
            f"{money(resico_tax(period, step))} y quedan {money(t['drop'])} menos. Lean demuestra que todo {copy['noun']} entre "
            f"{money(step)} y {money(be - 1)} deja menos que facturar exactamente {money(top)}."
        ),
        "aria": (
            f"Ingreso neto para ingresos de {x0 // 100:,} a {x1 // 100:,} pesos. El neto sube hasta {money(points['top']['net'])} con "
            f"ingresos de {money(top)}, cae a {money(points['bottom']['net'])} con un centavo más y no se recupera hasta {money(be)}."
        ),
    }
RESICO_DEFAULT = "annual"

# ---------------------------------------------------------------------------------------------
# Hallazgo 7: CPEUM art. 54 fr. V, parsed from MxLaw/Art54Pluris.lean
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
# Hallazgo 5: aguinaldo, prima vacacional and PTU 2026, parsed from MxLaw/AguinaldoPtu2026.lean
# (uma_drift_aguinaldo_2026, aguinaldo_taxable_for_all_above_smg, prima_vacacional_uma_threshold,
# ptu_new_hire_vs_senior_divergence, ptu_cap_monotone_in_history). The model mirrors the Lean
# definitions in integer centavos and must reproduce every value the kernel proved.
# ---------------------------------------------------------------------------------------------

agui_src = (root / "MxLaw/AguinaldoPtu2026.lean").read_text("utf8")
uma, smg, smg_zlfn = (lean_nat(agui_src, name) for name in ("uma2026", "smgGeneral2026", "smgZlfn2026"))
assert (uma, smg, smg_zlfn) == (11731, 31504, 44087), (uma, smg, smg_zlfn)
for definition in (
    "def aguinaldoExemptUma : Centavos := 30 * uma2026",
    "def aguinaldoExemptLiteralGeneral : Centavos := 30 * smgGeneral2026",
    "def aguinaldoExemptLiteralZlfn : Centavos := 30 * smgZlfn2026",
    "def ptuPrimaExemptUma : Centavos := 15 * uma2026",
    "def minAguinaldo (dailyWage : Centavos) : Centavos := 15 * dailyWage",
    "def taxablePart (amount exempt : Centavos) : Centavos := amount - exempt",
    "def minPrimaVacacional (dailyWage : Centavos) (years : Nat) : Centavos :=\n  (dailyWage * vacationDays years) / 4",
    "def threeMonthsSalary (monthlySalary : Centavos) : Centavos := 3 * monthlySalary",
    "def avg3Years (p1 p2 p3 : Centavos) : Centavos := (p1 + p2 + p3) / 3",
    "  max (threeMonthsSalary monthlySalary) (avg3Years p1 p2 p3)",
    "  min uncapped (ptuCap monthlySalary p1 p2 p3)",
    "vacationDays 1 = 12", "vacationDays 5 = 20",
    "LISR Art. 96 ¶1 prohibits monthly ISR *withholding*", "INEGI UMA 2026", "CONASAMI SMG 2026",
    "theorem aguinaldo_taxable_for_all_above_smg", "theorem prima_vacacional_uma_threshold",
    "theorem ptu_new_hire_vs_senior_divergence", "theorem ptu_cap_monotone_in_history",
):
    assert definition in agui_src, definition
AGUI_DAYS, AGUI_EXEMPT_UNITS, PRIMA_EXEMPT_UNITS = 15, 30, 15
agui_exempt = AGUI_EXEMPT_UNITS * uma
prima_exempt = PRIMA_EXEMPT_UNITS * uma
VACATION_DAYS = {1: 12, 5: 20}


def taxable_part(amount, exempt):
    # Nat subtraction saturates at zero
    return max(amount - exempt, 0)


def min_prima_vacacional(wage, year):
    return wage * VACATION_DAYS[year] // 4


agui = {}
for zone, lean_wage, lean_literal, wage in (
    ("general", "smgGeneral2026", "aguinaldoExemptLiteralGeneral", smg),
    ("zlfn", "smgZlfn2026", "aguinaldoExemptLiteralZlfn", smg_zlfn),
):
    amount, literal = AGUI_DAYS * wage, AGUI_EXEMPT_UNITS * wage
    days_covered = agui_exempt // wage
    for statement in (
        f"minAguinaldo {lean_wage} = {amount}",
        f"{lean_literal} = {literal}",
        f"taxablePart (minAguinaldo {lean_wage}) aguinaldoExemptUma = {taxable_part(amount, agui_exempt)}",
        f"taxablePart (minAguinaldo {lean_wage}) {lean_literal} = {taxable_part(amount, literal)}",
        f"({days_covered} * {lean_wage} < aguinaldoExemptUma ∧ aguinaldoExemptUma < {days_covered + 1} * {lean_wage})",
    ):
        assert has_statement(agui_src, statement), statement
    agui[zone] = {"wage": wage, "amount": amount, "literal": literal, "taxable": taxable_part(amount, agui_exempt), "days": days_covered}
assert has_statement(agui_src, f"aguinaldoExemptUma = {agui_exempt}") and has_statement(agui_src, f"ptuPrimaExemptUma = {prima_exempt}")
assert [money(v) for v in (uma, smg, smg_zlfn, agui_exempt, prima_exempt)] == ["$117.31", "$315.04", "$440.87", "$3,519.30", "$1,759.65"]
assert [money(agui[z][k]) for z in ("general", "zlfn") for k in ("amount", "taxable", "literal")] == [
    "$4,725.60", "$1,206.30", "$9,451.20", "$6,613.05", "$3,093.75", "$13,226.10"]
assert (agui["general"]["days"], agui["zlfn"]["days"]) == (11, 7)
# 30 UMA measured in days of the general minimum wage, to one decimal
agui_days_tenths = (10 * agui_exempt + smg // 2) // smg
assert agui_days_tenths == 112
AGUI_DAYS_GENERAL = f"{agui_days_tenths // 10}.{agui_days_tenths % 10}"

# universally quantified thresholds: the first daily wage with a taxable base, re-checked against the model
agui_floor = 23463
assert f"{agui_floor} ≤ w → 0 < taxablePart (minAguinaldo w) aguinaldoExemptUma" in agui_src
assert taxable_part(AGUI_DAYS * (agui_floor - 1), agui_exempt) == 0 < taxable_part(AGUI_DAYS * agui_floor, agui_exempt)
assert f"smgGeneral2026 ≤ w → {agui['general']['taxable']} ≤ taxablePart (minAguinaldo w) aguinaldoExemptUma" in agui_src
assert agui_floor < smg
prima_floor = {1: 58656, 5: 35194}
for year, floor in prima_floor.items():
    assert f"{floor} ≤ w → 0 < taxablePart (minPrimaVacacional w {year}) ptuPrimaExemptUma" in agui_src, year
    assert taxable_part(min_prima_vacacional(floor - 1, year), prima_exempt) == 0 < taxable_part(min_prima_vacacional(floor, year), prima_exempt)
assert [money(agui_floor), money(prima_floor[1]), money(prima_floor[5])] == ["$234.63", "$586.56", "$351.94"]
prima_ratio_cents = (100 * prima_floor[5] + smg // 2) // smg
assert prima_ratio_cents == 112
PRIMA_RATIO = f"{prima_ratio_cents // 100}.{prima_ratio_cents % 100:02d}"

ptu_sal, ptu_uncapped, *ptu_history = map(int, re.search(
    r"let sal : Centavos := (\d+)\n\s+let uncapped : Centavos := (\d+)\n\s+let newHirePtu := cappedPtu uncapped sal 0 0 0\n"
    r"\s+let seniorPtu := cappedPtu uncapped sal (\d+) (\d+) (\d+)\n", agui_src).groups())


def capped_ptu(uncapped, salary, history):
    return min(uncapped, max(3 * salary, sum(history) // 3))


ptu_new, ptu_senior = capped_ptu(ptu_uncapped, ptu_sal, [0, 0, 0]), capped_ptu(ptu_uncapped, ptu_sal, ptu_history)
ptu_average = sum(ptu_history) // 3
for statement in (f"newHirePtu = {ptu_new}", f"seniorPtu = {ptu_senior}", f"seniorPtu - newHirePtu = {ptu_senior - ptu_new}"):
    assert has_statement(agui_src, statement), statement
assert ptu_new == 3 * ptu_sal and ptu_senior == ptu_average < ptu_uncapped
assert [pesos(v) for v in (ptu_sal, ptu_uncapped, ptu_new, ptu_senior, ptu_senior - ptu_new)] == [
    "$20,000", "$90,000", "$60,000", "$85,000", "$25,000"]
ptu_gap = ptu_senior - ptu_new

ag_g, ag_z = agui["general"], agui["zlfn"]
AGUI_SCALE, PTU_SCALE = 1400000, 10000000
assert ag_z["literal"] < AGUI_SCALE and ptu_uncapped < PTU_SCALE


def agui_row(name, z):
    return {
        "title": [[name, None, True], [money(z["amount"]), None, True], ["de aguinaldo mínimo, 15 días de salario mínimo", None, False]],
        "track": z["literal"],
        "segs": [[0, agui_exempt, "sage"], [agui_exempt, z["amount"], "rose"]],
        "below": [[f"{money(agui_exempt)} exentos", "sage", True], [f"{money(z['taxable'])} gravados", "rose", True]],
        "mark": {"v": z["literal"], "text": f"30 salarios mínimos: {money(z['literal'])}", "small": f"Texto literal, 30 salarios mínimos: {money(z['literal'])}"},
    }


agui_views = {
    "uma": {
        "tab": "Aguinaldo en UMA",
        "title": "Aguinaldo mínimo de quien gana el salario mínimo, frente a la exención de 30 UMA",
        "note": (
            f"Pesos de 2026: UMA de {money(uma)} diarios (INEGI) y salario mínimo de {money(smg)}, o {money(smg_zlfn)} en la Zona Libre de la "
            "Frontera Norte (CONASAMI). El artículo 96, primer párrafo, de la Ley del ISR impide retener el impuesto a quien en el mes solo "
            "percibe un salario mínimo general; la prueba mide la base gravable del artículo 93, fracción XIV, no la retención."
        ),
        "callout": (
            f"<strong>Las 30 UMA cubren {AGUI_DAYS_GENERAL} días de salario mínimo, no 30.</strong> Lean demuestra que todo salario desde "
            f"{money(agui_floor)} diarios, menos que el salario mínimo, deja una parte del aguinaldo de ley fuera de la exención. "
            f"En la frontera norte, las 30 UMA no alcanzan ni {ag_z['days'] + 1} días de salario."
        ),
        "aria": (
            f"Dos barras. En la zona general, el aguinaldo mínimo de {money(ag_g['amount'])} tiene {money(agui_exempt)} exentos y "
            f"{money(ag_g['taxable'])} gravados. En la frontera norte, el aguinaldo de {money(ag_z['amount'])} tiene {money(agui_exempt)} "
            f"exentos y {money(ag_z['taxable'])} gravados. Con 30 salarios mínimos, la exención sería de {money(ag_g['literal'])} y "
            f"{money(ag_z['literal'])}."
        ),
        "seed": 501,
        "chart": {"max": AGUI_SCALE, "step": 200000, "rows": [agui_row("Zona general", ag_g), agui_row("Frontera norte", ag_z)]},
    },
    "ptu": {
        "tab": "Tope de PTU",
        "title": f"Reparto de utilidades de dos trabajadores con el mismo sueldo de {pesos(ptu_sal)} al mes",
        "note": (
            "Pesos. El artículo 127, fracción VIII, de la Ley Federal del Trabajo limita el reparto al monto más favorable para el "
            "trabajador entre tres meses de salario y el promedio de la participación recibida en los últimos tres años."
        ),
        "callout": (
            f"<strong>Mismo sueldo, mismas utilidades, {pesos(ptu_gap)} de diferencia.</strong> Con {pesos(ptu_sal)} al mes y una "
            f"participación de {pesos(ptu_uncapped)} antes del tope, un trabajador recién ingresado recibe {pesos(ptu_new)}: sus tres meses "
            f"de salario. Un compañero que promedió {pesos(ptu_average)} de utilidades en los últimos tres años recibe {pesos(ptu_senior)}. "
            "Lean demuestra además que un mejor historial nunca reduce el reparto."
        ),
        "aria": (
            f"Dos barras. El trabajador recién ingresado recibe {pesos(ptu_new)} y el trabajador con historial, {pesos(ptu_senior)}. "
            f"A los dos les correspondían {pesos(ptu_uncapped)} antes del tope."
        ),
        "seed": 541,
        "chart": {
            "max": PTU_SCALE, "step": 2000000,
            "mark": {"v": ptu_uncapped, "text": f"Participación sin tope: {pesos(ptu_uncapped)}", "small": f"Sin tope: {pesos(ptu_uncapped)}"},
            "rows": [
                {
                    "title": [["Recién ingresado", None, True], [pesos(ptu_new), "blue", True], ["sin utilidades en años anteriores", None, False]],
                    "track": ptu_uncapped, "segs": [[0, ptu_new, "blue"]],
                    "below": [["Tope: tres meses de salario", None, False]],
                    "bracket": {"a": ptu_new, "b": ptu_senior, "text": f"+{pesos(ptu_gap)} con historial", "small": f"+{pesos(ptu_gap)}"},
                },
                {
                    "title": [["Con historial", None, True], [pesos(ptu_senior), "sage", True], [f"promedió {pesos(ptu_average)} en tres años", None, False]],
                    "track": ptu_uncapped, "segs": [[0, ptu_senior, "sage"]],
                    "below": [["Tope: promedio de los últimos tres años", None, False]],
                },
            ],
        },
    },
}
AGUI_DEFAULT = "uma"

# ---------------------------------------------------------------------------------------------
# Hallazgo 6: prima de antigüedad, severance exemption and back pay, parsed from MxLaw/LiquidacionLft.lean
# (voluntary_resignation_15yr_cliff_general/_zlfn, prima_antiguedad_general_exempt_vs_zlfn_taxable,
# art48_backpay_cap_vs_uncapped, severance_uma_erosion_2026)
# ---------------------------------------------------------------------------------------------

liq_src = (root / "MxLaw/LiquidacionLft.lean").read_text("utf8")
assert tuple(lean_nat(liq_src, name) for name in ("uma2026", "smgGeneral2026", "smgZlfn2026")) == (uma, smg, smg_zlfn)
for definition in (
    "def zoneSmg : WageZone → Centavos\n  | .general => smgGeneral2026\n  | .zlfn => smgZlfn2026\n",
    "def primaCapDaily (z : WageZone) : Centavos :=\n  2 * zoneSmg z\n",
    "def cappedPrimaDaily (z : WageZone) (dailyWage : Centavos) : Centavos :=\n  min dailyWage (primaCapDaily z)\n",
    "  | .voluntaryResignation =>\n    if years < 15 then 0 else 12 * years * cappedPrimaDaily z dailyWage\n",
    "  | .unjustifiedDismissal => 12 * years * cappedPrimaDaily z dailyWage\n",
    "def backPayArt48 (monthlySalary : Centavos) (months : Nat) : Centavos :=\n  min months 12 * monthlySalary + ((months - 12) * 15 * monthlySalary * 2) / 100\n",
    "def severanceExemptUma (years : Nat) : Centavos :=\n  90 * uma2026 * years\n",
    "def severanceExemptLiteral (z : WageZone) (years : Nat) : Centavos :=\n  90 * zoneSmg z * years\n",
    "theorem prima_antiguedad_cap_universal", "theorem prima_antiguedad_general_exempt_vs_zlfn_taxable",
    "theorem art48_backpay_cap_vs_uncapped", "theorem severance_uma_erosion_2026",
    "(∀ w y : Nat, primaAntiguedad .general .unjustifiedDismissal w y ≤ severanceExemptUma y)",
    "(∀ sal m : Nat, m ≤ 12 → backPayArt48 sal m = m * sal)",
):
    assert definition in liq_src, definition
LIQ_CLIFF, LIQ_YEARS, PRIMA_DAYS, SEVERANCE_UNITS = 15, 20, 12, 90
severance_exempt = SEVERANCE_UNITS * uma


def prima_resignation(cap, years):
    # at or above the daily cap of two minimum wages (LFT art. 486)
    return 0 if years < LIQ_CLIFF else PRIMA_DAYS * years * cap


liq = {}
for zone, wage in (("general", smg), ("zlfn", smg_zlfn)):
    cap = 2 * wage
    jump, per_year, literal = prima_resignation(cap, LIQ_CLIFF), PRIMA_DAYS * cap, SEVERANCE_UNITS * wage
    for statement in (
        f"primaAntiguedad .{zone} .voluntaryResignation w {LIQ_CLIFF - 1} = {prima_resignation(cap, LIQ_CLIFF - 1)}",
        f"({cap} ≤ w → primaAntiguedad .{zone} .voluntaryResignation w {LIQ_CLIFF} = {jump})",
        f"{PRIMA_DAYS} * y * {cap} = {per_year} * y",
        f"severanceExemptLiteral .{zone} 1 = {literal}",
        f"severanceExemptLiteral .{zone} 1 - severanceExemptUma 1 = {literal - severance_exempt}",
    ):
        assert has_statement(liq_src, statement), statement
    liq[zone] = {"cap": cap, "jump": jump, "per_year": per_year, "literal": literal, "erosion": literal - severance_exempt,
                 "vals": [prima_resignation(cap, y) for y in range(LIQ_YEARS + 1)]}
lq_g, lq_z = liq["general"], liq["zlfn"]
assert has_statement(liq_src, f"severanceExemptUma 1 = {severance_exempt}")
zlfn_excess = lq_z["per_year"] - severance_exempt
assert lq_g["per_year"] <= severance_exempt < lq_z["per_year"]
assert f"primaAntiguedad .zlfn .unjustifiedDismissal w y - severanceExemptUma y = {zlfn_excess} * y" in liq_src
assert f"{lq_z['cap']} ≤ w → 1 ≤ y →" in liq_src
assert [money(liq[z][k]) for z in ("general", "zlfn") for k in ("cap", "jump", "per_year", "literal", "erosion")] == [
    "$630.08", "$113,414.40", "$7,560.96", "$28,353.60", "$17,795.70",
    "$881.74", "$158,713.20", "$10,580.88", "$39,678.30", "$29,120.40"]
assert (money(severance_exempt), money(zlfn_excess)) == ("$10,557.90", "$22.98")
assert all(v == 0 for z in liq.values() for v in z["vals"][:LIQ_CLIFF]) and lq_z["vals"][LIQ_YEARS] == 21161760


def back_pay(salary, months):
    return min(months, 12) * salary + max(months - 12, 0) * 15 * salary * 2 // 100


bp_salary, bp_months = 1500000, 24
bp_capped, bp_full = back_pay(bp_salary, bp_months), bp_months * bp_salary
bp_base = 12 * bp_salary
for statement in (
    f"backPayArt48 {bp_salary} {bp_months} = {bp_capped}",
    f"{bp_months} * {bp_salary} = {bp_full}",
    f"{bp_months} * {bp_salary} - backPayArt48 {bp_salary} {bp_months} = {bp_full - bp_capped}",
):
    assert has_statement(liq_src, statement), statement
assert all(back_pay(bp_salary, m) == m * bp_salary for m in range(13))
assert [pesos(v) for v in (bp_salary, bp_capped, bp_full, bp_full - bp_capped, bp_base)] == [
    "$15,000", "$234,000", "$360,000", "$126,000", "$180,000"]
bp_cut = bp_full - bp_capped
assert bp_cut * 100 == 35 * bp_full
BP_CUT_PCT = 35
# after month 12 each month adds 2% of 15 monthly salaries
BP_EXTRA_PCT = 15 * 2

LIQ_Y1, LIQ_YSTEP, SEVERANCE_SCALE = 24000000, 4000000, 1400000
assert lq_z["vals"][LIQ_YEARS] < LIQ_Y1 and lq_z["per_year"] < SEVERANCE_SCALE
liq_views = {
    "step": {
        "tab": "Escalón de 15 años",
        "title": "Prima de antigüedad al renunciar, según los años de servicio cumplidos",
        "note": (
            f"Pesos de 2026, para un salario diario igual o mayor al tope de dos salarios mínimos: {money(lq_g['cap'])} en la zona general y "
            f"{money(lq_z['cap'])} en la Zona Libre de la Frontera Norte. En un despido, la prima se paga desde el primer año "
            "(artículos 162 y 486 de la Ley Federal del Trabajo)."
        ),
        "callout": (
            f"<strong>Un día más de antigüedad vale {money(lq_g['jump'])}.</strong> Quien renuncia con {LIQ_CLIFF - 1} años cumplidos no recibe "
            f"prima de antigüedad, sin importar su salario. Al cumplir {LIQ_CLIFF} recibe de golpe los {LIQ_CLIFF} años completos, "
            f"{PRIMA_DAYS * LIQ_CLIFF} días de salario topado: {money(lq_g['jump'])} en la zona general y {money(lq_z['jump'])} en la frontera norte."
        ),
        "aria": (
            f"La prima de antigüedad por renuncia es de cero pesos del año 1 al {LIQ_CLIFF - 1}. En el año {LIQ_CLIFF} salta a "
            f"{money(lq_g['jump'])} en la zona general y a {money(lq_z['jump'])} en la frontera norte, y después sube cada año."
        ),
        "chart": {
            "years": LIQ_YEARS, "cliff": LIQ_CLIFF, "y1": LIQ_Y1, "ystep": LIQ_YSTEP,
            "zones": [
                {"name": "Frontera norte", "tint": "rose", "vals": lq_z["vals"], "jump": f"+{money(lq_z['jump'])}"},
                {"name": "Zona general", "tint": "blue", "vals": lq_g["vals"], "jump": f"+{money(lq_g['jump'])}"},
            ],
            "sub": "por un día más de antigüedad",
            "zero": f"Renunciar con {LIQ_CLIFF - 1} años o menos: $0 de prima",
            "zero_small": [f"Hasta {LIQ_CLIFF - 1} años:", "$0 al renunciar"],
        },
    },
    "cruce": {
        "tab": "Cruce fiscal ZLFN y salarios caídos",
        "title": "Prima de antigüedad topada por cada año de servicio, frente a la exención de 90 UMA",
        "note": (
            "Pesos de 2026. La comparación con las 90 UMA considera solo la prima de antigüedad (artículo 93, fracción XIII, de la Ley del "
            f"ISR). Después del mes 12, el artículo 48 de la Ley Federal del Trabajo paga un interés de 2% mensual sobre 15 meses de salario."
        ),
        "callout": (
            "<strong>La misma prima queda exenta en el país y gravada en la frontera.</strong> En la zona general, la prima topada de "
            f"{money(lq_g['per_year'])} por año cabe siempre en las 90 UMA exentas. En la Zona Libre de la Frontera Norte (ZLFN) suma "
            f"{money(lq_z['per_year'])} y las rebasa por {money(zlfn_excess)} cada año de servicio. Aparte, en un juicio de {bp_months} "
            f"meses, el tope del artículo 48 paga {pesos(bp_capped)} de salarios caídos en lugar de {pesos(bp_full)}."
        ),
        "charts": [
            {
                "aria": (
                    f"Dos barras frente a la exención de {money(severance_exempt)} por año. En el resto del país la prima topada es de "
                    f"{money(lq_g['per_year'])}, toda exenta. En la frontera norte es de {money(lq_z['per_year'])}: {money(zlfn_excess)} quedan gravados."
                ),
                "seed": 601, "max": SEVERANCE_SCALE, "step": 200000,
                "mark": {"v": severance_exempt, "text": f"Exención de 90 UMA: {money(severance_exempt)}", "small": f"90 UMA: {money(severance_exempt)}"},
                "rows": [
                    {
                        "title": [["Resto del país", None, True], [money(lq_g["per_year"]), "sage", True], ["por año de servicio", None, False]],
                        "segs": [[0, lq_g["per_year"], "sage"]],
                        "after": {"v": lq_g["per_year"], "text": "100% exenta", "small": "exenta", "tint": "sage"},
                        "below": [[f"12 días con tope de {money(lq_g['cap'])} diarios", None, False]],
                    },
                    {
                        "title": [["Frontera norte", None, True], [money(lq_z["per_year"]), "rose", True], ["por año de servicio", None, False]],
                        "segs": [[0, severance_exempt, "sage"], [severance_exempt, lq_z["per_year"], "rose"]],
                        "after": {"v": lq_z["per_year"], "text": f"+{money(zlfn_excess)} al año gravables", "small": f"+{money(zlfn_excess)}", "tint": "rose"},
                        "below": [[f"12 días con tope de {money(lq_z['cap'])} diarios", None, False]],
                    },
                ],
            },
            {
                "aria": (
                    f"Dos barras. Sin tope, {bp_months} meses de salarios caídos suman {pesos(bp_full)}. Con el tope del artículo 48 suman "
                    f"{pesos(bp_capped)}: {pesos(bp_cut)} menos."
                ),
                "seed": 641, "max": bp_full, "step": 6000000,
                "rows": [
                    {
                        "title": [["Sin tope", None, True], [pesos(bp_full), None, True], [f"{bp_months} meses de salario completo", None, False]],
                        "segs": [[0, bp_full, "stone"]],
                        "below": [["Regla anterior a la reforma de 2012", None, False]],
                    },
                    {
                        "title": [["Con el tope del artículo 48", None, True], [pesos(bp_capped), "sage", True]],
                        "segs": [[0, bp_base, "sage"], [bp_base, bp_capped, "ochre"]],
                        "below": [["12 meses de salario", "sage", True], ["más intereses", "ochre", True]],
                        "bracket": {"a": bp_capped, "b": bp_full, "text": f"−{pesos(bp_cut)} (−{BP_CUT_PCT}%)", "small": f"−{pesos(bp_cut)}"},
                    },
                ],
            },
        ],
    },
}
LIQ_DEFAULT = "step"
LIQ_SUBTITLE = f"Salarios caídos en un juicio de {bp_months} meses, con un sueldo de {pesos(bp_salary)} al mes"
assert "2012 Reform" in liq_src

# ---------------------------------------------------------------------------------------------
# Apartado especial («Frontera judicial y origen oficial»), bloque A: the «error de salto» criterion
# of SCJN P./J. 90/99 against the four regimes above, parsed from MxLaw/ErrorDeSaltoScjn.lean
# (pure_art96_satisfies_on_clean_range_and_unique_rounding_micro_cliff, subsidio_empleo_2026_has_jump_error,
# imss_nomina_2026_has_two_distinct_jump_errors, resico_violates_no_jump_error_all_years,
# marginal_bracket_structure_prevents_jump_error, whole_base_rate_jump_forces_jump_error).
# The module only restates drops proved in IsrTarifas, ImssNomina2026 and Resico, so every witness
# below is rebuilt from the models of Hallazgos 3 and 4.
# ---------------------------------------------------------------------------------------------

salto_src = (root / "MxLaw/ErrorDeSaltoScjn.lean").read_text("utf8")
for needle in (
    "- **CPEUM Art. 31 fr. IV** (*principios de proporcionalidad y equidad tributarias*).",
    "- **SCJN Pleno Jurisprudencia `P./J. 90/99`** (Registro digital `193366`, Novena Época):",
    "SON VIOLATORIAS DE LOS PRINCIPIOS DE\n  PROPORCIONALIDAD Y EQUIDAD TRIBUTARIOS.»*",
    "def SatisfiesNoJumpError (net : Nat → Nat) (lo : Nat) : Prop :=\n  ∀ x y : Nat, lo ≤ x → x < y → net x ≤ net y\n",
    "def HasJumpError (net : Nat → Nat) (lo : Nat) : Prop :=\n  ∃ x y : Nat, lo ≤ x ∧ x < y ∧ net y < net x\n",
    "theorem no_jump_error_iff_not_has_jump",
    "theorem pure_art96_satisfies_on_clean_range_and_unique_rounding_micro_cliff",
    "theorem subsidio_empleo_2026_has_jump_error",
    "theorem imss_nomina_2026_has_two_distinct_jump_errors",
    "theorem resico_violates_no_jump_error_all_years (yr : MxLaw.Resico.ResicoYear) :",
    "def exactMarginalNetScaled (t r₁ r₂ g : Nat) : Nat :=\n  if g ≤ t then 10000 * g - r₁ * g\n  else 10000 * g - (r₁ * t + r₂ * (g - t))\n",
    "def wholeBaseNetScaled (t r₁ r₂ g : Nat) : Nat :=\n  if g ≤ t then 10000 * g - r₁ * g\n  else 10000 * g - r₂ * g\n",
    "theorem marginal_bracket_structure_prevents_jump_error (t r₁ r₂ : Nat)\n    (hr₁ : r₁ < 10000) (hr₂ : r₂ < 10000) :\n"
    "    SatisfiesNoJumpError (exactMarginalNetScaled t r₁ r₂) 0 := by",
    "theorem whole_base_rate_jump_forces_jump_error (t r₁ r₂ : Nat)\n    (hr : r₁ < r₂) (hr₂ : r₂ ≤ 10000) (hgap : 10000 < (r₂ - r₁) * t) :\n"
    "    HasJumpError (wholeBaseNetScaled t r₁ r₂) 0 := by",
    "refine ⟨t, t + 1, Nat.zero_le t, Nat.lt_succ_self t, ?_⟩",
    "is a **judicial (Level-4) judgment**, not an automated legal advice\ndetermination.",
):
    assert needle in salto_src, needle
SALTO_TESIS, SALTO_REGISTRO = "P./J. 90/99", "193366"
(rt_m_threshold, rt_m_drop), (rt_a_threshold, rt_a_drop) = ((resico_top[p]["threshold"], resico_top[p]["drop"]) for p in ("monthly", "annual"))


def net_art96(g):
    return g - isr_tariff(g)


# LISR art. 96 alone: of the ten changes of bracket, only the ninth loses a centavo
art96_boundaries = [b["upper"] for b in isr_brackets[:-1]]
art96_drops = [net_art96(g) - net_art96(g + 1) for g in art96_boundaries]
assert [d > 0 for d in art96_drops] == [i == 8 for i in range(10)], art96_drops
assert art96_drops[8] == 1 and art96_boundaries[8] == micro_lo and all(b["bps"] < 10000 for b in isr_brackets)
art96_clean = sum(d <= 0 for d in art96_drops)
assert art96_clean == 9
for statement in (
    f"MxLaw.IsrTarifas.netPayArt96 {micro_lo} = {net_art96(micro_lo)}",
    f"MxLaw.IsrTarifas.netPayArt96 {micro_hi} = {net_art96(micro_hi)}",
    f"MxLaw.IsrTarifas.netPayArt96 {micro_lo} - MxLaw.IsrTarifas.netPayArt96 {micro_hi} = {art96_drops[8]}",
    f"(∀ x y : Nat, 1 ≤ x → x < y → y ≤ {micro_lo} →\n      MxLaw.IsrTarifas.netPayArt96 x ≤ MxLaw.IsrTarifas.netPayArt96 y)",
    f"MxLaw.IsrTarifas.netPayArt96 y < MxLaw.IsrTarifas.netPayArt96 x →\n      x = {micro_lo} ∧ y = {micro_hi})",
    f"(1 ≤ {subsidy_limit} ∧ {subsidy_limit} < {step_gross} ∧",
    f"MxLaw.IsrTarifas.netPayWithSubsidy {subsidy_limit} - MxLaw.IsrTarifas.netPayWithSubsidy {step_gross} = {cliff_drop}",
    f"(1 ≤ {smg_monthly} ∧ {smg_monthly} < {smg_step} ∧",
    f"MxLaw.ImssNomina2026.realNetPayMonthly {smg_monthly} - MxLaw.ImssNomina2026.realNetPayMonthly {smg_step} = {imss_drop1}",
    f"MxLaw.ImssNomina2026.realNetPayMonthly {subsidy_limit} - MxLaw.ImssNomina2026.realNetPayMonthly {step_gross} = {imss_drop2}",
    f"1 ≤ {rt_m_threshold} ∧ {rt_m_threshold} < {rt_m_threshold + 1} ∧",
    f"MxLaw.Resico.resicoMonthlyNet yr {rt_m_threshold} - MxLaw.Resico.resicoMonthlyNet yr {rt_m_threshold + 1} = {rt_m_drop}",
    f"1 ≤ {rt_a_threshold} ∧ {rt_a_threshold} < {rt_a_threshold + 1} ∧",
    f"MxLaw.Resico.resicoAnnualNet yr {rt_a_threshold} - MxLaw.Resico.resicoAnnualNet yr {rt_a_threshold + 1} = {rt_a_drop}",
):
    assert has_statement(salto_src, statement), statement
assert "For both `ResicoYear.y2026` and `ResicoYear.y2027`" in salto_src and sorted(resico_ceiling) == [2026, 2027]


def marginal_net_scaled(t, r1, r2, g):
    return 10000 * g - r1 * g if g <= t else 10000 * g - (r1 * t + r2 * (g - t))


def whole_base_net_scaled(t, r1, r2, g):
    return 10000 * g - r1 * g if g <= t else 10000 * g - r2 * g


# Each of the eight RESICO steps meets the hypotheses of whole_base_rate_jump_forces_jump_error, and the
# same threshold and rates under a marginal tariff do not lose income (marginal_bracket_structure_prevents_jump_error).
resico_steps_checked = 0
for period, bands in resico_bands.items():
    for (t, r1), r2 in zip(bands, [b for _, b in bands[1:]] + [resico_top_bps]):
        assert r1 < r2 <= 10000 and 10000 < (r2 - r1) * t, (period, t)
        assert whole_base_net_scaled(t, r1, r2, t + 1) < whole_base_net_scaled(t, r1, r2, t), (period, t)
        assert marginal_net_scaled(t, r1, r2, t) <= marginal_net_scaled(t, r1, r2, t + 1), (period, t)
        resico_steps_checked += 1
assert resico_steps_checked == 8

SALTO_LOG_TENTHS = 62
salto_rows = [
    {
        "group": {"text": "Tarifa marginal: la tasa nueva solo grava el excedente", "small": "Tarifa marginal, sobre el excedente", "tint": "sage"},
        "name": "ISR puro, artículo 96", "design": "sin subsidio ni cuotas",
        "lo": micro_lo, "drop": art96_drops[8],
        "steps": {"n": len(art96_boundaries), "bad": 8, "text": f"{art96_clean} de {len(art96_boundaries)} cambios de renglón sin salto; el único es un redondeo de la cuota fija",
                  "small": f"{art96_clean} de {len(art96_boundaries)} sin salto"},
    },
    {
        "group": {"text": "Monto o tasa que cambia sobre el total", "small": "Monto o tasa sobre el total", "tint": "rose"},
        "name": "Nómina con cuota del IMSS", "design": "artículo 36 de la Ley del Seguro Social: por encima del salario mínimo, la cuota obrera se cobra completa",
        "lo": smg_monthly, "drop": imss_drop1,
    },
    {"name": "Subsidio al empleo 2026", "design": "descuento fijo que desaparece completo", "lo": subsidy_limit, "drop": cliff_drop},
    {"name": "RESICO, pago mensual", "design": f"la tasa pasa de {resico_cliffs['monthly'][-1]['from']} a {resico_cliffs['monthly'][-1]['to']} sobre el ingreso total", "lo": rt_m_threshold, "drop": rt_m_drop},
    {"name": "RESICO, cálculo anual", "design": f"la tasa pasa de {resico_cliffs['annual'][-1]['from']} a {resico_cliffs['annual'][-1]['to']} sobre el ingreso total", "lo": rt_a_threshold, "drop": rt_a_drop},
]
assert [(money(r["lo"]), money(r["lo"] + 1), "−" + money(r["drop"])) for r in salto_rows] == [
    ("$141,880.66", "$141,880.67", "−$0.01"), ("$9,451.20", "$9,451.21", "−$235.52"), ("$11,492.66", "$11,492.67", "−$535.64"),
    ("$208,333.33", "$208,333.34", "−$1,041.66"), ("$2,500,000.00", "$2,500,000.01", "−$12,499.99")]
assert [r["drop"] for r in salto_rows] == [1, 23552, 53564, 104166, 1249999]
# the log scale starts at one centavo and ends just past the largest drop
assert max(r["drop"] for r in salto_rows) ** 10 < 10 ** SALTO_LOG_TENTHS < (10 * max(r["drop"] for r in salto_rows)) ** 10
salto_chart = {
    "log_tenths": SALTO_LOG_TENTHS,
    "ticks": [{"k": k, "text": money(10**k) if k < 2 else pesos(10**k)} for k in range(SALTO_LOG_TENTHS // 10 + 1)],
    "rows": [
        {**{k: r[k] for k in ("name", "design", "drop") if k in r}, "group": r.get("group"), "steps": r.get("steps"),
         "value": "−" + money(r["drop"]), "witness": f"de {money(r['lo'])} a {money(r['lo'] + 1)}", "witness_small": f"{money(r['lo'])} → {money(r['lo'] + 1)}"}
        for r in salto_rows
    ],
}
SALTO_ARIA = (
    "Caída del ingreso neto por un centavo más de ingreso, en escala logarítmica. "
    + spanish_list([f"{r['name']}: {money(r['drop'])}" for r in salto_rows]) + "."
)

# ---------------------------------------------------------------------------------------------
# Apartado especial, bloque B: binding labour and social-security jurisprudence against the literal
# text, parsed from MxLaw/JurisprudenciaLaboral.lean (art48_readings_agree_up_to_13_months,
# art48_compound_ge_simple, art48_scjn_vs_compound_witnesses_15k,
# art48_compound_overtakes_uncapped_at_month_118, issste_2026_cap_divergence,
# issste_uma_cap_universal_impact). The model below mirrors the Lean definitions in integer centavos.
# ---------------------------------------------------------------------------------------------

juris_src = (root / "MxLaw/JurisprudenciaLaboral.lean").read_text("utf8")
juris_flat = re.sub(r"\s+", " ", juris_src)
assert tuple(lean_nat(juris_src, name) for name in ("uma2026", "smgGeneral2026", "smgZlfn2026")) == (uma, smg, smg_zlfn)
for needle in (
    "def backPayScjnSimple (monthlySal months : Nat) : Centavos :=\n  if months ≤ 12 then months * monthlySal\n"
    "  else 12 * monthlySal + ((months - 12) * 15 * monthlySal * 2) / 100\n",
    "def compoundMonthly (base : Centavos) : Nat → Centavos\n  | 0 => base\n  | k + 1 =>\n      let prev := compoundMonthly base k\n"
    "      prev + (prev * 2) / 100\n",
    "def backPayLiteralCompound (monthlySal months : Nat) : Centavos :=\n  if months ≤ 12 then months * monthlySal\n  else\n"
    "    let base0 := 15 * monthlySal\n    12 * monthlySal + (compoundMonthly base0 (months - 12) - base0)\n",
    "def backPayUncapped (monthlySal months : Nat) : Centavos :=\n  months * monthlySal\n",
    "theorem art48_readings_agree_up_to_13_months :\n    ∀ sal m : Nat, m ≤ 13 → backPayScjnSimple sal m = backPayLiteralCompound sal m := by",
    "theorem art48_compound_ge_simple :\n    ∀ pesos m : Nat,\n      backPayScjnSimple (100 * pesos) m ≤ backPayLiteralCompound (100 * pesos) m := by",
    "theorem art48_scjn_vs_compound_witnesses_15k", "theorem art48_compound_overtakes_uncapped_at_month_118",
    "def isssteCapDailyUma : Centavos := 10 * uma2026\n", "def isssteCapDailySmg : Centavos := 10 * smgGeneral2026\n",
    "def issstePensionDailyUma (dailyWage : Centavos) : Centavos := min dailyWage isssteCapDailyUma\n",
    "def issstePensionDailySmg (dailyWage : Centavos) : Centavos := min dailyWage isssteCapDailySmg\n",
    "theorem issste_2026_cap_divergence", "theorem issste_uma_cap_universal_impact",
    "(w ≤ isssteCapDailyUma → issstePensionDailyUma w = issstePensionDailySmg w) ∧",
    "(isssteCapDailyUma < w → issstePensionDailyUma w < issstePensionDailySmg w) ∧",
):
    assert needle in juris_src, needle
for needle in (
    "**Statutory text (reformed DOF `2012-11-30`):**",
    "**SCJN Segunda Sala Jurisprudencia `2a./J. 28/2016 (10a.)` (Registro digital `2011180`):**",
    "**SCJN Segunda Sala Jurisprudencia `2a./J. 165/2016 (10a.)` (Registro digital `2013286`):**",
    "does **not** mean monthly compound interest",
    "**SCJN Segunda Sala Jurisprudencia `2a./J. 30/2021 (10a.)` (Contradicción de Tesis `200/2020`, Registro digital `2023299`):**",
    "DEBE CUANTIFICARSE CON BASE EN EL VALOR DE LA UNIDAD DE MEDIDA Y ACTUALIZACIÓN (UMA) Y NO EN EL SALARIO MÍNIMO.",
    "Constitutional UMA de-indexation reform (DOF `2016-01-27`)",
    "does not calculate individual case awards",
):
    assert needle in juris_flat, needle


def bp_simple(salary, months):
    return months * salary if months <= 12 else 12 * salary + (months - 12) * 15 * salary * 2 // 100


def compound_monthly(base, k):
    for _ in range(k):
        base += base * 2 // 100
    return base


def bp_compound(salary, months):
    if months <= 12:
        return months * salary
    base0 = 15 * salary
    return 12 * salary + (compound_monthly(base0, months - 12) - base0)


def bp_uncapped(salary, months):
    return months * salary


JL_SALARY, JL_M0, JL_M1, JL_CROSS, JL_FIVE_YEARS = bp_salary, 12, 120, 118, 60
JL_PICKS = [24, 36, 60, 118]
assert JL_SALARY == 1500000 and JL_SALARY % 100 == 0
jl = {m: {"simple": bp_simple(JL_SALARY, m), "compound": bp_compound(JL_SALARY, m), "uncapped": bp_uncapped(JL_SALARY, m)} for m in range(JL_M1 + 1)}
for m in (24, 36, 60):
    for statement in (
        f"backPayScjnSimple {JL_SALARY} {m} = {jl[m]['simple']}",
        f"backPayLiteralCompound {JL_SALARY} {m} = {jl[m]['compound']}",
        f"backPayLiteralCompound {JL_SALARY} {m} - backPayScjnSimple {JL_SALARY} {m} = {jl[m]['compound'] - jl[m]['simple']}",
        f"backPayUncapped {JL_SALARY} {m} = {jl[m]['uncapped']}",
    ):
        assert has_statement(juris_src, statement), statement
for statement in (
    f"backPayLiteralCompound {JL_SALARY} {JL_CROSS - 1} = {jl[JL_CROSS - 1]['compound']}",
    f"backPayUncapped {JL_SALARY} {JL_CROSS - 1} = {jl[JL_CROSS - 1]['uncapped']}",
    f"backPayLiteralCompound {JL_SALARY} {JL_CROSS - 1} ≤ backPayUncapped {JL_SALARY} {JL_CROSS - 1}",
    f"backPayLiteralCompound {JL_SALARY} {JL_CROSS} = {jl[JL_CROSS]['compound']}",
    f"backPayUncapped {JL_SALARY} {JL_CROSS} = {jl[JL_CROSS]['uncapped']}",
    f"backPayUncapped {JL_SALARY} {JL_CROSS} < backPayLiteralCompound {JL_SALARY} {JL_CROSS}",
    f"backPayLiteralCompound {JL_SALARY} {JL_CROSS} - backPayUncapped {JL_SALARY} {JL_CROSS} = {jl[JL_CROSS]['compound'] - jl[JL_CROSS]['uncapped']}",
    f"backPayScjnSimple {JL_SALARY} {JL_CROSS} = {jl[JL_CROSS]['simple']}",
):
    assert has_statement(juris_src, statement), statement
# the universally quantified statements, re-checked month by month at this salary
assert all(jl[m]["simple"] == jl[m]["compound"] for m in range(14)) and jl[14]["simple"] < jl[14]["compound"]
assert all(jl[m]["simple"] <= jl[m]["compound"] for m in jl) and all(jl[m]["simple"] == back_pay(JL_SALARY, m) for m in jl)
assert all(jl[m]["compound"] <= jl[m]["uncapped"] for m in range(JL_CROSS)) and all(jl[m]["compound"] > jl[m]["uncapped"] for m in range(JL_CROSS, JL_M1 + 1))
assert jl[JL_M0]["simple"] == jl[JL_M0]["compound"] == jl[JL_M0]["uncapped"] == bp_base
jl_cross_gap = jl[JL_CROSS]["compound"] - jl[JL_CROSS]["uncapped"]
jl_five_gap = jl[JL_FIVE_YEARS]["compound"] - jl[JL_FIVE_YEARS]["simple"]
assert [money(jl[m][k]) for k in ("uncapped", "compound", "simple") for m in (12, 24, 36, 60, 118)] == [
    "$180,000.00", "$360,000.00", "$540,000.00", "$900,000.00", "$1,770,000.00",
    "$180,000.00", "$240,354.36", "$316,898.25", "$537,090.44", "$1,790,693.98",
    "$180,000.00", "$234,000.00", "$288,000.00", "$396,000.00", "$657,000.00"]
assert (money(jl_five_gap), money(jl_cross_gap)) == ("$141,090.44", "$20,693.98")
JL_Y1, JL_YSTEP = 200000000, 50000000
assert max(v for row in jl.values() for v in row.values()) < JL_Y1

issste_uma, issste_smg = 10 * uma, 10 * smg
issste_gap = issste_smg - issste_uma
ISSSTE_MONTH, ISSSTE_YEAR, ISSSTE_YEARS = 30, 360, 20
issste_days = ISSSTE_YEAR * ISSSTE_YEARS
for statement in (
    f"isssteCapDailyUma = {issste_uma}",
    f"isssteCapDailySmg = {issste_smg}",
    f"isssteCapDailySmg - isssteCapDailyUma = {issste_gap}",
    f"{ISSSTE_MONTH} * isssteCapDailyUma = {ISSSTE_MONTH * issste_uma}",
    f"{ISSSTE_MONTH} * isssteCapDailySmg = {ISSSTE_MONTH * issste_smg}",
    f"{ISSSTE_MONTH} * isssteCapDailySmg - {ISSSTE_MONTH} * isssteCapDailyUma = {ISSSTE_MONTH * issste_gap}",
    f"{ISSSTE_YEAR} * (isssteCapDailySmg - isssteCapDailyUma) = {ISSSTE_YEAR * issste_gap}",
    f"{issste_days} * isssteCapDailyUma = {issste_days * issste_uma}",
    f"{issste_days} * isssteCapDailySmg = {issste_days * issste_smg}",
    f"{issste_days} * isssteCapDailySmg - {issste_days} * isssteCapDailyUma = {issste_days * issste_gap}",
    f"(isssteCapDailySmg ≤ w → issstePensionDailySmg w - issstePensionDailyUma w = {issste_gap})",
):
    assert has_statement(juris_src, statement), statement
assert "(62 * isssteCapDailySmg < 100 * (isssteCapDailySmg - isssteCapDailyUma) ∧\n     100 * (isssteCapDailySmg - isssteCapDailyUma) < 63 * isssteCapDailySmg)" in juris_src
assert 62 * issste_smg < 100 * issste_gap < 63 * issste_smg
# issste_uma_cap_universal_impact, re-checked centavo by centavo up to twice the literal cap
for w in range(2 * issste_smg + 1):
    by_uma, by_smg = min(w, issste_uma), min(w, issste_smg)
    assert (by_uma == by_smg) if w <= issste_uma else (by_uma < by_smg), w
    assert w < issste_smg or by_smg - by_uma == issste_gap, w
issste_m_uma, issste_m_smg, issste_m_gap = (ISSSTE_MONTH * v for v in (issste_uma, issste_smg, issste_gap))
issste_pct_tenths = (1000 * issste_gap + issste_smg // 2) // issste_smg
ISSSTE_PCT = f"{issste_pct_tenths // 10}.{issste_pct_tenths % 10}"
issste_total_gap = issste_days * issste_gap
ISSSTE_GAP_MILLIONS = f"{(issste_total_gap // 100 + 5000) // 10**6}.{(issste_total_gap // 100 + 5000) // 10**4 % 100:02d}"
assert [pesos(v) for v in (issste_m_smg, issste_m_uma, issste_m_gap, issste_days * issste_smg, issste_days * issste_uma, issste_total_gap)] == [
    "$94,512", "$35,193", "$59,319", "$22,682,880", "$8,446,320", "$14,236,560"]
assert (ISSSTE_PCT, ISSSTE_GAP_MILLIONS, money(issste_uma), money(issste_smg), money(issste_gap)) == ("62.8", "14.24", "$1,173.10", "$3,150.40", "$1,977.30")
ISSSTE_SCALE = 10000000
assert issste_m_smg < ISSSTE_SCALE

jl_picks = {}
for m in JL_PICKS:
    v, gap = jl[m], jl[m]["compound"] - jl[m]["simple"]
    assert m % 12 == 0 or m == JL_CROSS
    span = f"{m // 12} años" if m % 12 == 0 else f"{m} meses"
    jl_picks[str(m)] = {
        "pill": f"{m} meses", "m": m, "uncapped": money(v["uncapped"]), "compound": money(v["compound"]), "simple": money(v["simple"]),
        "gap": "+" + money(gap), "gap_u": f"de más con la lectura compuesta, a los {span} de juicio",
    }
JL_DEFAULT_PICK = str(JL_FIVE_YEARS)
juris_views = {
    "interes": {
        "tab": "Intereses art. 48 LFT (2a./J. 165/2016)",
        "title": f"Salarios vencidos acumulados según los meses que dura el juicio, con un sueldo de {pesos(JL_SALARY)} al mes",
        "note": (
            "Pesos. Hasta el mes 12 las tres reglas pagan el salario completo. Después, el artículo 48 de la Ley Federal del Trabajo "
            "paga intereses de 2% mensual sobre 15 meses de salario, «capitalizable al momento del pago». La jurisprudencia 2a./J. 28/2016 "
            f"(registro digital 2011180) validó el tope de 12 meses y la 2a./J. 165/2016 (registro digital 2013286) fijó que el interés es simple."
        ),
        "callout": (
            "<strong>Capitalizar cada mes haría que el tope pagara más que no tener tope.</strong> Leída como interés compuesto mensual, la "
            f"frase «capitalizable al momento del pago» rebasa en el mes {JL_CROSS} al salario completo sin tope: {money(jl[JL_CROSS]['compound'])} "
            f"frente a {money(jl[JL_CROSS]['uncapped'])}, {money(jl_cross_gap)} de más. La reforma de 2012 buscaba limitar esos pagos; con el interés "
            f"simple que fijó la Segunda Sala, el mismo juicio suma {money(jl[JL_CROSS]['simple'])}."
        ),
        "aria": (
            f"Tres curvas del mes {JL_M0} al {JL_M1}. Sin tope, el salario acumulado crece en línea recta hasta {money(jl[JL_CROSS]['uncapped'])} en el mes {JL_CROSS}. "
            f"Con interés compuesto mensual crece cada vez más rápido: {money(jl[JL_FIVE_YEARS]['compound'])} en el mes {JL_FIVE_YEARS} y {money(jl[JL_CROSS]['compound'])} en el mes {JL_CROSS}, "
            f"donde rebasa a la línea sin tope. Con interés simple llega a {money(jl[JL_FIVE_YEARS]['simple'])} en el mes {JL_FIVE_YEARS} y a {money(jl[JL_CROSS]['simple'])} en el mes {JL_CROSS}."
        ),
        "chart": {
            "m0": JL_M0, "m1": JL_M1, "mstep": 12, "y1": JL_Y1, "ystep": JL_YSTEP,
            "simple": [jl[m]["simple"] for m in range(JL_M0, JL_M1 + 1)],
            "compound": [jl[m]["compound"] for m in range(JL_M0, JL_M1 + 1)],
            "uncapped": [jl[m]["uncapped"] for m in range(JL_M0, JL_M1 + 1)],
            "five": {"m": JL_FIVE_YEARS, "text": f"+{money(jl_five_gap)} a 5 años (mes {JL_FIVE_YEARS})", "small": f"+{money(jl_five_gap)} (mes {JL_FIVE_YEARS})"},
            "cross": {
                "m": JL_CROSS, "text": f"Mes {JL_CROSS}: el compuesto rebasa el salario sin tope",
                "sub": f"{money(jl[JL_CROSS]['compound'])} frente a {money(jl[JL_CROSS]['uncapped'])}: +{money(jl_cross_gap)}",
                "small": [f"Mes {JL_CROSS}: el compuesto", "rebasa el salario sin tope"],
            },
            "names": {
                "uncapped": "Sin tope (antes de 2012)",
                "compound": "Compuesto mensual: lectura literal rechazada",
                "simple": "Interés simple: jurisprudencia 2a./J. 165/2016",
            },
        },
        "picks": jl_picks,
    },
    "issste": {
        "tab": "Pensión ISSSTE en UMA (2a./J. 30/2021)",
        "title": "Tope mensual de una pensión del ISSSTE en 2026, según la unidad con que se mida",
        "note": (
            f"Pesos de 2026, por meses de {ISSSTE_MONTH} días: UMA diaria de {money(uma)} (INEGI) y salario mínimo general de {money(smg)} (CONASAMI). "
            "Aplica a la Ley del ISSSTE abrogada y al régimen del artículo décimo transitorio de la ley vigente. Jurisprudencia 2a./J. 30/2021, "
            "contradicción de tesis 200/2020, registro digital 2023299."
        ),
        "callout": (
            f"<strong>Una palabra del texto vale {pesos(issste_m_gap)} al mes.</strong> La ley fija el tope en «diez veces el salario mínimo»: "
            f"{pesos(issste_m_smg)} al mes en 2026. La Segunda Sala resolvió que debe medirse en UMA: {pesos(issste_m_uma)}, {ISSSTE_PCT}% menos. "
            f"El cambio solo alcanza a las pensiones superiores a {money(issste_uma)} diarios (10 UMA); por debajo de esa cifra, las dos lecturas pagan lo mismo."
        ),
        "aria": (
            f"Dos barras. Con el texto literal de diez salarios mínimos, el tope es de {pesos(issste_m_smg)} al mes. Con la jurisprudencia, de diez UMA, "
            f"es de {pesos(issste_m_uma)} al mes: {pesos(issste_m_gap)} menos, {ISSSTE_PCT} por ciento."
        ),
        "chart": {
            "seed": 733, "max": ISSSTE_SCALE, "step": 2000000,
            "rows": [
                {
                    "title": [["Texto literal", None, True], [f"{pesos(issste_m_smg)} al mes", None, True], ["tope de 10 salarios mínimos", None, False]],
                    "segs": [[0, issste_m_smg, "stone"]],
                    "below": [[f"{pesos(issste_days * issste_smg)} en {ISSSTE_YEARS} años", None, False]],
                },
                {
                    "title": [["Jurisprudencia", None, True], [f"{pesos(issste_m_uma)} al mes", "sage", True], ["tope de 10 UMA", None, False]],
                    "segs": [[0, issste_m_uma, "sage"]],
                    "below": [[f"{pesos(issste_days * issste_uma)} en {ISSSTE_YEARS} años", None, False]],
                    "bracket": {"a": issste_m_uma, "b": issste_m_smg, "text": f"−{pesos(issste_m_gap)} al mes (−{ISSSTE_PCT}%)", "small": f"−{pesos(issste_m_gap)} (−{ISSSTE_PCT}%)"},
                },
            ],
        },
    },
}
JURIS_DEFAULT = "interes"

# ---------------------------------------------------------------------------------------------
# Apartado especial, bloque C: provenance of the texts (reviews/level0_dof_audit.json). Two pinned
# DOF decrees compared clause by clause with the consolidated text, and the editorial marks,
# edition dates and documented divergences of the captures. Since v13 the forensics cover the whole
# corpus, so L0_LAWS must equal summary["laws"].
# ---------------------------------------------------------------------------------------------

level0 = json.loads((root / "reviews/level0_dof_audit.json").read_text("utf8"))
L0_LAWS = level0["laws_scanned"]
assert L0_LAWS == summary["laws"] == 758
l0_dof, l0_corpus = level0["dof_to_scjn_verification"], level0["corpus_level0_forensics"]
l0_decrees = {d["dof_codigo"]: d["dof_date"] for d in l0_dof["pinned_decrees"]}
assert l0_decrees == {"5781417": "2026-03-03", "5786537": "2026-05-01"}, l0_decrees
assert all(re.fullmatch(r"[0-9a-f]{64}", d["sha256"]) and d["title"].startswith("DECRETO por el que se reforman") for d in l0_dof["pinned_decrees"])
l0_clauses = l0_dof["clauses"]
assert len(l0_clauses) == l0_dof["substantive_clauses_checked"] == l0_dof["substantive_clauses_exact_match"] == 11
assert all(c["exact_match"] is True and l0_decrees[c["dof_codigo"]] == c["dof_date"] and c["law_id"] in laws for c in l0_clauses)
assert sorted({c["law_id"] for c in l0_clauses}) == ["cpeum", "reforma-laboral"]
assert l0_dof["transitional_articles_checked"] == l0_dof["transitional_articles_exact_match"] == 11
l0_trap = l0_dof["vacatio_legis_trap"]
assert l0_trap["law_id"] == "reforma-laboral" and l0_trap["articles"] == ["article:59", "article:66"]
assert laws["reforma-laboral"]["short_title"] == "Ley Federal del Trabajo"
# the gradual schedules named by the audit are the ones Hallazgo 2 parses from Jornada2027.lean
l0_schedule = "->".join(str(ordinary[y]) for y in years) + " h and " + "->".join(str(cuarto[y]) for y in years) + " h"
assert l0_schedule == "48->46->44->42->40 h and 9->9->10->11->12 h" and f"({l0_schedule})" in l0_trap["finding"]
for needle in ("Art. 59 ('cuarenta horas')", "Art. 66 ('doce horas')", "immediately upon publication (2026-05-01)", "transitories Segundo and Cuarto"):
    assert needle in l0_trap["finding"], needle
assert (ordinary[2030], literal_66) == (40, 12)

L0_SIC, L0_SIC_LAWS, L0_NDE, L0_NDE_LAWS = (l0_corpus[k] for k in ("sic_articles", "sic_laws", "nde_articles", "nde_laws"))
L0_RECENT, L0_OLD = l0_corpus["editions_2025_2026"], l0_corpus["editions_pre_2020"]
assert (L0_SIC, L0_SIC_LAWS, L0_NDE, L0_NDE_LAWS, L0_RECENT, L0_OLD) == (4999, 516, 6430, 176, 410, 194)
l0_sic_tenths = (1000 * L0_SIC_LAWS + L0_LAWS // 2) // L0_LAWS
assert l0_corpus["sic_share_pct"] == 68.1 and l0_sic_tenths == 681
L0_SIC_PCT = f"{l0_sic_tenths // 10}.{l0_sic_tenths % 10}"
for rows, key, total in ((l0_corpus["top_sic_laws"], "articles_with_sic", L0_SIC), (l0_corpus["top_nde_laws"], "articles_with_nde", L0_NDE)):
    assert all(r["law_id"] in laws for r in rows) and [r[key] for r in rows] == sorted((r[key] for r in rows), reverse=True) and sum(r[key] for r in rows) < total
# the audit and data/laws.csv describe the same 758 editions, so the edition counts must match exactly
edition_years = [int(r["edition_published_at"][:4]) for r in laws.values()]
assert len(edition_years) == L0_LAWS and L0_RECENT == sum(y in (2025, 2026) for y in edition_years)
assert L0_OLD == sum(y < 2020 for y in edition_years)
l0_oldest = l0_corpus["oldest_editions"][0]
assert l0_oldest["edition_published_at"] == min(r["edition_published_at"] for r in laws.values()) == laws[l0_oldest["law_id"]]["edition_published_at"]
L0_OLDEST_ISO, L0_OLDEST_TITLE = l0_oldest["edition_published_at"], l0_oldest["title"]
assert (L0_OLDEST_ISO, L0_OLDEST_TITLE) == ("1927-03-26", "Ley de Reclamaciones por Daños Provenientes de la Revolución")


def spanish_date(iso):
    y, m, d = (int(part) for part in iso.split("-"))
    return f"{d} de {MONTHS[m - 1]} de {y}"


l0_cases = {d["id"]: d for d in level0["documented_level0_divergences"]}
assert [(d["id"], d["kind"], d["law_id"]) for d in level0["documented_level0_divergences"]] == [
    ("zacatecas_cf_272_sic", "official_gazette_typo", "zacatecas-codigo-fiscal"),
    ("campeche_cp_219_quater_dot", "compilation_formatting_glitch", "campeche-codigo-penal"),
    ("lisr_2026_11_13_vacatio", "premature_consolidation_overwrite", "lisr"),
    ("sinaloa_cc_1975_lag", "stale_state_capture", "sinaloa-codigo-civil"),
]
assert all(d["law_id"] in laws for d in l0_cases.values())
for case, needles in (
    ("zacatecas_cf_272_sic", ("'II (SIC).'", "fracción III", "'artículo 272 fracción III'", "Art. 272 (cited by Art. 271)")),
    ("campeche_cp_219_quater_dot", ("'Artículo. 219 Quáter.-'", "broke automated article splitting", "P.O. 2019-06-10")),
    ("lisr_2026_11_13_vacatio", ("cinco millones de pesos", "2027-01-01", "Artículo Segundo", "DOF 2026-11-13")),
    ("sinaloa_cc_1975_lag", ("2013 Código Familiar", "corpus_gap", "capture 1975-08-15", "Art. 625")),
):
    for needle in needles:
        assert needle in l0_cases[case]["summary"] + " " + l0_cases[case]["provision"], (case, needle)
l0_lisr_dof, l0_lisr_eff = re.fullmatch(r".*\(DOF (\d{4}-\d{2}-\d{2}), effective (\d{4}-\d{2}-\d{2})\)", l0_cases["lisr_2026_11_13_vacatio"]["provision"]).groups()
assert spanish_date(l0_lisr_dof) == RESICO_DOF_DATE and laws["lisr"]["edition_published_at"] == l0_lisr_dof and pesos(resico_ceiling[2027]) == "$5,000,000"
assert laws["sinaloa-codigo-civil"]["edition_published_at"] == "1975-08-15"
l0_dates = [spanish_date(d) for d in sorted(l0_decrees.values())]
assert l0_dates == ["3 de marzo de 2026", "1 de mayo de 2026"]
L0_CODES = spanish_list(sorted(l0_decrees))

level0_cards = [
    {
        "tag": "Trampa de vigencia", "place": "Federal",
        "headline": "La Ley Federal del Trabajo consolidada ya dice «cuarenta horas», pero esa cifra todavía no rige",
        "body": (
            f"Desde el {spanish_date(l0_decrees['5786537'])}, los artículos 59 y 66 del texto consolidado dicen «cuarenta horas» de jornada y «doce horas» "
            f"extra. El calendario que obliga de {years[0]} a {years[-2]} —{spanish_list([str(ordinary[y]) for y in years[:-1]])} horas de jornada; "
            f"{spanish_list([str(cuarto[y]) for y in years[:-1]])} horas extra— está solo en los transitorios Segundo y Cuarto del decreto."
        ),
        "where": "Ley Federal del Trabajo, artículos 59 y 66, y transitorios del decreto de reforma",
        "lesson": f"Leer el artículo consolidado sin los transitorios da la regla equivocada para {years[0]}–{years[-2]}.",
    },
    {
        "tag": "Errata oficial «(SIC)»", "place": laws["zacatecas-codigo-fiscal"]["jurisdiction"],
        "headline": "Un numeral repetido en el periódico oficial dejó rota una cita del Código Fiscal de Zacatecas",
        "body": (
            "El artículo 272 se publicó con «II (SIC).» en el lugar que corresponde a la fracción III. La Suprema Corte conservó la errata tal como "
            "se imprimió, y la remisión del artículo 271 al «artículo 272 fracción III» quedó sin destino."
        ),
        "where": f"{laws['zacatecas-codigo-fiscal']['short_title']}, artículos 271 y 272",
        "lesson": "La errata nació en la publicación oficial; el texto consolidado la reproduce con fidelidad.",
    },
    {
        "tag": "Reforma adelantada", "place": "Federal",
        "headline": "La Ley del ISR consolidada ya muestra el tope de $5 millones en RESICO antes de que entre en vigor",
        "body": (
            f"Tras el decreto del {spanish_date(l0_lisr_dof)}, el texto consolidado sustituyó de inmediato el artículo 113-E por «cinco millones de pesos», "
            f"aunque ese tope entra en vigor el {spanish_date(l0_lisr_eff)}. Además, el bloque del decreto en el texto consolidado arranca en el Artículo Segundo, "
            "sin reproducir el transitorio de entrada en vigor."
        ),
        "where": f"{laws['lisr']['short_title']}, artículo 113-E y decreto del {spanish_date(l0_lisr_dof)}",
        "lesson": "El texto consolidado puede adelantarse a la vigencia real igual que puede atrasarse.",
    },
    {
        "tag": "Punto intruso y edición histórica", "place": spanish_list([laws["campeche-codigo-penal"]["jurisdiction"], laws["sinaloa-codigo-civil"]["jurisdiction"]]),
        "headline": "Un punto de más ocultó un artículo vigente, y una captura de 1975 obligó a descartar un falso defecto",
        "body": (
            "En el Código Penal de Campeche, el encabezado «Artículo. 219 Quáter.-» rompió la división automática del texto: el artículo parecía "
            "no existir hasta cotejarlo con el Periódico Oficial del 10 de junio de 2019. En Sinaloa, la captura del Código Civil es de 1975, "
            "anterior al Código Familiar de 2013: lo registramos como hueco del corpus, no como error de la ley."
        ),
        "where": "Código Penal de Campeche, artículo 219 Quáter; Código Civil de Sinaloa, artículo 625",
        "lesson": "Antes de reportar un defecto hay que descartar que venga de la captura.",
    },
]
assert spanish_date("2019-06-10") == "10 de junio de 2019"

# ---------------------------------------------------------------------------------------------
# Apartado especial, bloque D: the bill linter, parsed from MxLaw/BillLinter.lean and the three
# patches in examples/bills (replay_dof_2024_09_15_cpeum_art95_caught,
# replay_dof_2025_04_16_lopsrm_art37_caught, lint_aguinaldo_30d_tax_explosion,
# lint_aguinaldo_30d_universal_threshold, lint_aguinaldo_30d_imss_ripple,
# lint_aguinaldo_30d_companion_fix). The model mirrors lintBill and the payroll definitions and
# must reproduce every value the kernel proved.
# ---------------------------------------------------------------------------------------------

bl_src = (root / "MxLaw/BillLinter.lean").read_text("utf8")
bl_flat = re.sub(r"\s+", " ", bl_src)
assert re.findall(r"^import (\S+)$", bl_src, re.M) == ["MxLaw.Basic", "MxLaw.AguinaldoPtu2026", "MxLaw.IsrTarifas", "MxLaw.ImssNomina2026"]
BL_THEOREMS = [
    "applyBill_nil", "applyBill_append", "lintBill_empty_is_clean",
    "replay_dof_2024_09_15_cpeum_art95_caught", "replay_dof_2025_04_16_lopsrm_art37_caught",
    "lint_aguinaldo_30d_tax_explosion", "lint_aguinaldo_30d_universal_threshold",
    "lint_aguinaldo_30d_imss_ripple", "lint_aguinaldo_30d_companion_fix",
]
assert re.findall(r"^theorem (\w+)", bl_src, re.M) == BL_THEOREMS
for definition in (
    "def applyBill (cs : CorpusSlice) (ops : List AmendmentOp) : CorpusSlice := ops.foldl applyOp cs",
    "newlyBrokenFracs := (brokenFracRefs after).filter (fun x => !bFracBefore.contains x)",
    "if u.repealedFracciones.contains f || !u.fracciones.contains f then some (r.site, r.citedKey, f)",
    "def aguinaldoForDays (days dailyWage : Nat) : Nat := days * dailyWage",
    "def integrationFactor10000 (aguinaldoDays : Nat) : Nat := ((365 + aguinaldoDays + 3) * 10000) / 365",
    "if g ≤ 945120 then 0 else let sbcMonth := min ((g * factor10000) / 10000) 8798250 let baseQ := (sbcMonth * 2375) / 100000 "
    "let exc := sbcMonth - 1055790 let excQ := (exc * 400) / 100000 baseQ + excQ",
    "g - MxLaw.IsrTarifas.netIsrWithSubsidy g - workerImssWithFactor factor10000 g",
    "makes no predictions of legislative passage",
):
    assert definition in bl_flat, definition

bills_dir = root / "examples/bills"
BILL_IDS = ["iniciativa_aguinaldo_30_dias", "replay_dof_2024_09_15_reforma_judicial_art95", "replay_dof_2025_04_16_lopsrm_art37"]
assert sorted(p.name for p in bills_dir.iterdir()) == [f"{b}.json" for b in BILL_IDS]
bills = {b: json.loads((bills_dir / f"{b}.json").read_text("utf8")) for b in BILL_IDS}
assert all(bill["bill_id"] == b for b, bill in bills.items())
assert [bill["status"] for bill in bills.values()] == ["pending_in_congress", "historical_replay", "historical_replay"]
assert [bill["expected_min_findings"] for bill in bills.values()] == [2, 1, 1]


def lean_strings(body):
    return re.findall(r'"([^"]*)"', body)


def lean_slice(name):
    # a CorpusSlice literal: the articles of one law and the citations that arrive at them
    block = re.search(rf"^def {name} : CorpusSlice :=\n(.*?)\n\n", bl_src, re.M | re.S).group(1)
    arts = {
        key: {"fracs": lean_strings(fracs), "repealed_fracs": lean_strings(gone), "repealed": rep == "true"}
        for key, rep, fracs, gone in re.findall(
            r'key := "([^"]+)"\s+repealed := (false|true)\s+fracciones := \[(.*?)\]\s+repealedFracciones := \[(.*?)\]', block)
    }
    refs = [
        {"site": site, "key": key, "fracs": lean_strings(fracs)}
        for site, key, fracs in re.findall(r'site := "([^"]+)"\s+citedKey := "([^"]+)"\s+citedFracs := \[(.*?)\]', block)
    ]
    (law_id,) = re.findall(r'\bid := "([^"]+)"', block)
    assert block.count("key :=") == len(arts) and block.count("site :=") == len(refs) and arts and refs, name
    return {"law": law_id, "arts": arts, "refs": refs}


def broken_frac_refs(cs):
    return [
        (r["site"], r["key"], f)
        for r in cs["refs"] if r["key"] in cs["arts"]
        for f in r["fracs"]
        if f in cs["arts"][r["key"]]["repealed_fracs"] or f not in cs["arts"][r["key"]]["fracs"]
    ]


def broken_article_refs(cs):
    return [(r["site"], r["key"]) for r in cs["refs"] if r["key"] not in cs["arts"] or cs["arts"][r["key"]]["repealed"]]


def apply_bill(cs, ops):
    arts = {k: {**u, "fracs": list(u["fracs"]), "repealed_fracs": list(u["repealed_fracs"])} for k, u in cs["arts"].items()}
    refs = [dict(r) for r in cs["refs"]]
    for op in ops:
        if op[0] == "repeal_fraccion":
            _, key, frac = op
            if key in arts:
                arts[key]["fracs"] = [f for f in arts[key]["fracs"] if f != frac]
                if frac not in arts[key]["repealed_fracs"]:
                    arts[key]["repealed_fracs"].append(frac)
        else:
            assert op[0] == "replace_cited_fracs", op
            _, site, key, fracs = op
            for r in refs:
                if (r["site"], r["key"]) == (site, key):
                    r["fracs"] = list(fracs)
    return {"law": cs["law"], "arts": arts, "refs": refs}


def lint_bill(cs, ops):
    after = apply_bill(cs, ops)
    before_fracs, before_arts = broken_frac_refs(cs), broken_article_refs(cs)
    return ([x for x in broken_frac_refs(after) if x not in before_fracs], [x for x in broken_article_refs(after) if x not in before_arts])


def lean_list(items):
    return "[" + ", ".join(f'"{i}"' for i in items) + "]"


def lean_triples(rows):
    return "[" + ", ".join("(" + ", ".join(f'"{v}"' for v in row) + ")" for row in rows) + "]"


# (bill, Lean slice, Lean theorem, family of the confirmed defect in Hallazgo 1, law of the slice in the corpus)
BL_REPLAYS = [
    ("replay_dof_2024_09_15_reforma_judicial_art95", "cpeumPre20240915", "replay_dof_2024_09_15_cpeum_art95_caught", "cpeum_art79_repealed_95_ii", "cpeum"),
    ("replay_dof_2025_04_16_lopsrm_art37", "lopsrmPre20250416", "replay_dof_2025_04_16_lopsrm_art37_caught", "rlopsrm_art61_missing_lopsrm_37_iii",
     "ley-de-obras-publicas-y-servicios-relacionados-con-las-mismas"),
]
bl_replays = {}
for bill_id, slice_name, theorem, family, law_id in BL_REPLAYS:
    (op,) = bills[bill_id]["operations"]
    assert op["op"] == "repeal_fraccion" and op["law_id"] == law_id and law_id in laws, op
    cs = lean_slice(slice_name)
    assert f"let pre := {slice_name}" in bl_flat and f"theorem {theorem}" in bl_flat
    assert broken_frac_refs(cs) == [] and broken_article_refs(cs) == []
    assert "(brokenArticleRefs pre = [] ∧ brokenFracRefs pre = [])" in bl_flat
    found, found_arts = lint_bill(cs, [("repeal_fraccion", op["article_key"], op["fraccion"])])
    statement = f'(lintBill pre [.repealFraccion "{op["article_key"]}" "{op["fraccion"]}"]).newlyBrokenFracs = {lean_triples(found)}'
    assert statement in bl_flat and len(found) == bills[bill_id]["expected_min_findings"] == 1 and found_arts == [], statement
    # the citation the replay breaks is the one Hallazgo 1 confirmed in the text in force
    (defect,) = fam_groups[family]
    (site, key, frac), = found
    assert (key, frac) == (defect["cited_key"], defect["cited_fraccion"]) == (op["article_key"], op["fraccion"]), defect
    assert site.split("/")[1] == defect["unit_id"] and defect["target_law_id"] == law_id, defect
    dof_date = re.fullmatch(r"replay_dof_(\d{4})_(\d{2})_(\d{2})_\w+", bill_id).groups()
    assert defect["official_dates"][0].startswith("D.O.F. " + "-".join(dof_date)), defect
    assert slice_name.endswith("Pre" + "".join(dof_date)) and theorem.startswith("replay_dof_" + "_".join(dof_date))
    bl_replays[family] = {"cs": cs, "op": op, "found": found, "date": spanish_date("-".join(dof_date)), "defect": defect}

rp_cpeum, rp_lopsrm = (bl_replays[f] for f in ("cpeum_art79_repealed_95_ii", "rlopsrm_art61_missing_lopsrm_37_iii"))
assert (rp_cpeum["date"], rp_lopsrm["date"]) == ("15 de septiembre de 2024", "16 de abril de 2025")
assert rp_cpeum["found"] == [("cpeum/article:79", "95", "II")] and rp_cpeum["cs"]["law"] == "cpeum" == rp_cpeum["defect"]["law_id"]
assert rp_lopsrm["found"] == [("reglamento-lopsrm/article:61", "37", "III")] and rp_lopsrm["cs"]["law"] == "lopsrm"
# the regulation is a different instrument from the law the decree reformed
assert rp_lopsrm["defect"]["law_id"] == "reglamento-ley-obras-publicas-servicios-relacionados-con-mismas" != rp_lopsrm["defect"]["target_law_id"]
# the constitutional replay also proves the joint patch: art. 79 stops citing the repealed fracción
(cpeum_ref,) = rp_cpeum["cs"]["refs"]
cpeum_fix_fracs = [f for f in cpeum_ref["fracs"] if f != rp_cpeum["op"]["fraccion"]]
assert cpeum_ref["fracs"] == ["I", "II", "IV", "V", "VI"] and cpeum_fix_fracs == ["I", "IV", "V", "VI"]
assert spanish_list(cpeum_ref["fracs"]) in rp_cpeum["defect"]["citing_quote"]
cpeum_fix = lint_bill(rp_cpeum["cs"], [
    ("repeal_fraccion", "95", "II"),
    ("replace_cited_fracs", cpeum_ref["site"], cpeum_ref["key"], cpeum_fix_fracs),
])
assert cpeum_fix == ([], [])
assert (
    f'[ .repealFraccion "95" "II" , .replaceCitedFracs "{cpeum_ref["site"]}" "{cpeum_ref["key"]}" {lean_list(cpeum_fix_fracs)} ] '
    "fix.newlyBrokenFracs = [] ∧ fix.newlyBrokenArticles = [] ∧ fix.newlyIntroducedDups = [])"
) in bl_flat
BL_FIX_BROKEN = len(cpeum_fix[0]) + len(cpeum_fix[1])
assert BL_FIX_BROKEN == 0
assert "replaceCitedFracs" not in bl_flat.split("theorem replay_dof_2025_04_16_lopsrm_art37_caught")[1]
assert rp_lopsrm["cs"]["arts"]["37"]["fracs"] == ["I", "II", "III"]

# the pending bill: LFT art. 87 from 15 to 30 days, with LISR art. 93 fr. XIV and the LSS untouched
bl_modify, bl_param = bills["iniciativa_aguinaldo_30_dias"]["operations"]
assert (bl_modify["op"], bl_param["op"]) == ("modify_article", "set_parameter")
assert all((o["law_id"], o["article_key"]) == ("reforma-laboral", "87") for o in (bl_modify, bl_param))
assert "equivalente a treinta días de salario, por lo menos" in bl_modify["text"]
assert (bl_param["parameter"], bl_param["from"], bl_param["to"]) == ("aguinaldo_days", AGUI_DAYS, 30)
assert "sin reforma simultánea al art. 93 fr. XIV LISR ni a la LSS" in bills["iniciativa_aguinaldo_30_dias"]["source_note"]
BILL_DAYS = bl_param["to"]


def integration_factor(aguinaldo_days):
    # one year of service: 12 vacation days at a 25% premium are 3 days of salary
    return (365 + aguinaldo_days + 3) * 10000 // 365


bl_factor = {d: integration_factor(d) for d in (AGUI_DAYS, BILL_DAYS)}
assert has_statement(bl_flat, f"integrationFactor10000 {AGUI_DAYS} = {bl_factor[AGUI_DAYS]} ∧ integrationFactor10000 {BILL_DAYS} = {bl_factor[BILL_DAYS]}")
assert bl_factor == {15: 10493, 30: 10904} and bl_factor[AGUI_DAYS] == integration_bps
assert (smg_monthly, cap_sbc_monthly, three_uma_monthly, imss_base_rate, imss_excess_rate) == (945120, 8798250, 1055790, 2375, 400)

bill = {}
for zone, lean_wage, lean_literal, times, pct in (
    ("general", "smgGeneral2026", "aguinaldoExemptLiteralGeneral", 49, 62),
    ("zlfn", "smgZlfn2026", "aguinaldoExemptLiteralZlfn", 31, 73),
):
    wage, now, taxable_now = agui[zone]["wage"], agui[zone]["amount"], agui[zone]["taxable"]
    amount = BILL_DAYS * wage
    taxable = taxable_part(amount, agui_exempt)
    for statement in (
        f"aguinaldoForDays {AGUI_DAYS} MxLaw.AguinaldoPtu2026.{lean_wage} = {now}",
        f"MxLaw.AguinaldoPtu2026.taxablePart {now} MxLaw.AguinaldoPtu2026.aguinaldoExemptUma = {taxable_now}",
        f"aguinaldoForDays {BILL_DAYS} MxLaw.AguinaldoPtu2026.{lean_wage} = {amount}",
        f"MxLaw.AguinaldoPtu2026.taxablePart {amount} MxLaw.AguinaldoPtu2026.aguinaldoExemptUma = {taxable}",
        f"{times} * {taxable_now} < 10 * {taxable}",
        f"{pct} * {amount} < 100 * {taxable} ∧ 100 * {taxable} < {pct + 1} * {amount}",
        f"MxLaw.AguinaldoPtu2026.taxablePart (aguinaldoForDays {BILL_DAYS} MxLaw.AguinaldoPtu2026.{lean_wage}) MxLaw.AguinaldoPtu2026.{lean_literal} = 0",
    ):
        assert has_statement(bl_flat, statement), statement
    # the companion fix: with 30 minimum wages exempt, the 30-day aguinaldo leaves no taxable base
    assert amount == agui[zone]["literal"] and taxable_part(amount, agui[zone]["literal"]) == 0
    assert times * taxable_now < 10 * taxable < (times + 1) * taxable_now and pct * amount < 100 * taxable < (pct + 1) * amount
    ratio_cents = (100 * taxable + taxable_now // 2) // taxable_now
    share_now, share = ((1000 * t + a // 2) // a for t, a in ((taxable_now, now), (taxable, amount)))
    bill[zone] = {
        "now": now, "taxable_now": taxable_now, "amount": amount, "taxable": taxable,
        "times": f"{times // 10}.{times % 10}×", "ratio_cents": ratio_cents,
        "share_now": f"{share_now // 10}.{share_now % 10}%", "share": f"{share // 10}.{share % 10}%",
    }
bill_g, bill_z = bill["general"], bill["zlfn"]
assert [money(bill[z][k]) for z in ("general", "zlfn") for k in ("now", "amount", "taxable_now", "taxable")] == [
    "$4,725.60", "$9,451.20", "$1,206.30", "$5,931.90", "$6,613.05", "$13,226.10", "$3,093.75", "$9,706.80"]
assert [(bill[z]["ratio_cents"], bill[z]["times"], bill[z]["share_now"], bill[z]["share"]) for z in ("general", "zlfn")] == [
    (492, "4.9×", "25.5%", "62.8%"), (314, "3.1×", "46.8%", "73.4%")]

# every daily wage from one UMA plus a centavo leaves a taxable base under the bill
bill_floor = uma + 1
assert f"(w ≤ {bill_floor - 1} → MxLaw.AguinaldoPtu2026.taxablePart (aguinaldoForDays {BILL_DAYS} w) MxLaw.AguinaldoPtu2026.aguinaldoExemptUma = 0)" in bl_flat
assert f"({bill_floor} ≤ w → 0 < MxLaw.AguinaldoPtu2026.taxablePart (aguinaldoForDays {BILL_DAYS} w) MxLaw.AguinaldoPtu2026.aguinaldoExemptUma)" in bl_flat
assert taxable_part(BILL_DAYS * (bill_floor - 1), agui_exempt) == 0 < taxable_part(BILL_DAYS * bill_floor, agui_exempt)
assert (bill_floor, money(bill_floor)) == (11732, "$117.32") and bill_floor < agui_floor < smg


def worker_imss_factor(factor, g):
    if g <= smg_monthly:
        return 0
    sbc = min(g * factor // 10000, cap_sbc_monthly)
    return sbc * imss_base_rate // 100000 + max(sbc - three_uma_monthly, 0) * imss_excess_rate // 100000


def real_net_factor(factor, g):
    return g - isr_withheld(g) - worker_imss_factor(factor, g)


def cap_gross(factor):
    # first monthly gross whose integrated salary reaches the 25-UMA ceiling
    g = cap_sbc_monthly * 10000 // factor
    while g * factor // 10000 < cap_sbc_monthly:
        g += 1
    assert (g - 1) * factor // 10000 < cap_sbc_monthly
    return g


assert all(worker_imss_factor(bl_factor[AGUI_DAYS], g) == worker_imss(g) for g in (smg_monthly, smg_step, subsidy_limit, imss_cap_gross, 10 * cap_sbc_monthly))
bl_quota = {d: worker_imss_factor(f, smg_step) for d, f in bl_factor.items()}
bl_cliff = {d: real_net_factor(f, smg_monthly) - real_net_factor(f, smg_step) for d, f in bl_factor.items()}
bl_cap = {d: cap_gross(f) for d, f in bl_factor.items()}
for d, f in bl_factor.items():
    for statement in (
        f"workerImssWithFactor {f} {smg_step} = {bl_quota[d]}",
        f"realNetPayWithFactor {f} {smg_monthly} - realNetPayWithFactor {f} {smg_step} = {bl_cliff[d]}",
        f"({bl_cap[d] - 1} * {f} / 10000 < {cap_sbc_monthly} ∧ {bl_cap[d]} * {f} / 10000 ≥ {cap_sbc_monthly})",
    ):
        assert has_statement(bl_flat, statement), statement
bl_cap_shift = bl_cap[AGUI_DAYS] - bl_cap[BILL_DAYS]
bl_cliff_deeper = bl_cliff[BILL_DAYS] - bl_cliff[AGUI_DAYS]
assert has_statement(bl_flat, f"{bl_cap[AGUI_DAYS]} - {bl_cap[BILL_DAYS]} = {bl_cap_shift}")
assert bl_cap[AGUI_DAYS] == imss_cap_gross and bl_cliff[AGUI_DAYS] == real_net(smg_monthly) - real_net(smg_step)
assert [money(v) for v in (smg_step, bl_cliff[AGUI_DAYS], bl_cliff[BILL_DAYS], bl_cliff_deeper, bl_cap[AGUI_DAYS], bl_cap[BILL_DAYS], bl_cap_shift)] == [
    "$9,451.21", "$235.52", "$244.74", "$9.22", "$83,848.76", "$80,688.28", "$3,160.48"]
BL_FACTOR_NOW, BL_FACTOR_BILL = (f"{f // 10000}.{f % 10000:04d}" for f in (bl_factor[AGUI_DAYS], bl_factor[BILL_DAYS]))
assert (BL_FACTOR_NOW, BL_FACTOR_BILL) == ("1.0493", "1.0904")
# the withholding caveat the page repeats is the one documented in AguinaldoPtu2026.lean
assert "LISR Art. 96 ¶1 prohibits monthly ISR *withholding*" in agui_src


def bill_row(name, days, amount, taxable, share, times=None, gap=0):
    below = [[f"{money(agui_exempt)} exentos", "sage", True], [f"{money(taxable)} gravados ({share})", "rose", True]]
    below_small = [[f"{money(agui_exempt)} exentos", "sage", True], [f"{money(taxable)} gravados", "rose", True]]
    if times:
        below.append([f"{times} la base gravable actual", None, True])
        below_small.append([times, None, True])
    return {
        "title": [[name, None, True], [money(amount), None, True], [f"{days} días de salario mínimo", None, False]],
        "track": amount, "gap": gap,
        "segs": [[0, agui_exempt, "sage"], [agui_exempt, amount, "rose"]],
        "below": below, "below_small": below_small,
    }


assert bill_z["amount"] < AGUI_SCALE
linter_views = {
    "aguinaldo": {
        "tab": f"Iniciativa: aguinaldo de {BILL_DAYS} días",
        "title": f"Aguinaldo de quien gana el salario mínimo: ley actual ({AGUI_DAYS} días) e iniciativa en comisiones ({BILL_DAYS} días, sin tocar la Ley del ISR)",
        "note": (
            f"Pesos de 2026: UMA de {money(uma)} diarios y salario mínimo de {money(smg)}, o {money(smg_zlfn)} en la Zona Libre de la Frontera Norte. "
            "La iniciativa reforma el artículo 87 de la Ley Federal del Trabajo sin modificar el artículo 93, fracción XIV, de la Ley del ISR ni la "
            "Ley del Seguro Social. El cálculo no predice si se aprobará ni en qué términos."
        ),
        "callout": (
            f"<strong>El aguinaldo se duplica; la exención de {AGUI_EXEMPT_UNITS} UMA no se mueve.</strong> Con {BILL_DAYS} días, queda gravado el "
            f"{bill_g['share']} del aguinaldo de quien gana el salario mínimo general y el {bill_z['share']} en la frontera norte. Lean demuestra que "
            f"todo salario desde {money(bill_floor)} diarios, una UMA más un centavo, generaría base gravable, y que actualizar la exención a "
            f"{AGUI_EXEMPT_UNITS} salarios mínimos regresa esa base a $0 con el salario mínimo."
        ),
        "aria": (
            f"Cuatro barras. En la zona general, el aguinaldo pasa de {money(bill_g['now'])} a {money(bill_g['amount'])} y la base gravable, de "
            f"{money(bill_g['taxable_now'])} a {money(bill_g['taxable'])}. En la frontera norte, el aguinaldo pasa de {money(bill_z['now'])} a "
            f"{money(bill_z['amount'])} y la base gravable, de {money(bill_z['taxable_now'])} a {money(bill_z['taxable'])}. "
            f"En las cuatro, la parte exenta es de {money(agui_exempt)}."
        ),
        "seed": 581,
        "chart": {
            "max": AGUI_SCALE, "step": 200000,
            "mark": {
                "v": agui_exempt, "under": True,
                "text": f"Exención vigente: {AGUI_EXEMPT_UNITS} UMA, {money(agui_exempt)}",
                "small": f"{AGUI_EXEMPT_UNITS} UMA: {money(agui_exempt)}",
            },
            "rows": [
                bill_row("Zona general, ley actual", AGUI_DAYS, bill_g["now"], bill_g["taxable_now"], bill_g["share_now"]),
                bill_row("Zona general, iniciativa", BILL_DAYS, bill_g["amount"], bill_g["taxable"], bill_g["share"], bill_g["times"]),
                bill_row("Frontera norte, ley actual", AGUI_DAYS, bill_z["now"], bill_z["taxable_now"], bill_z["share_now"], gap=14),
                bill_row("Frontera norte, iniciativa", BILL_DAYS, bill_z["amount"], bill_z["taxable"], bill_z["share"], bill_z["times"]),
            ],
        },
    },
    "replays": {
        "tab": "Errores que se habrían evitado (DOF 2024 y 2025)",
        "title": "Dos reformas ya publicadas, repetidas en Lean sobre el texto anterior a cada decreto",
        "note": (
            "Cada repetición parte de un texto sin citas rotas, aplica solo la derogación que publicó el Diario Oficial de la Federación y compara "
            "las citas antes y después. El resultado está demostrado en Lean, no estimado."
        ),
        "callout": (
            f"<strong>Las dos citas siguen rotas en el texto vigente.</strong> Son parte de los {summary['confirmed_defects'] + len(orphans)} errores "
            "confirmados del Hallazgo 1. El linter las habría señalado al revisar la iniciativa, antes de la votación y de la publicación."
        ),
    },
}
LINTER_DEFAULT = "aguinaldo"
assert rp_cpeum["date"].endswith("2024") and rp_lopsrm["date"].endswith("2025")

linter_cards = [
    {
        "tag": "Reforma judicial", "pill": f"DOF del {rp_cpeum['date']}",
        "headline": "Derogar la fracción II del artículo 95 constitucional habría encendido una alerta en el artículo 79",
        "body": (
            "El artículo 79 exige a quien encabece la Auditoría Superior de la Federación cumplir cinco fracciones del artículo 95. "
            "El decreto derogó una de ellas y no tocó el artículo que la cita."
        ),
        "steps": [
            ("stone", "Parche del decreto", "Se deroga la fracción II del artículo 95."),
            ("rose", "Alerta del linter: 1 cita rota", "El artículo 79 sigue citando la fracción II del artículo 95."),
            ("sage", f"Con parche conjunto: {BL_FIX_BROKEN} citas rotas",
             f"Si el artículo 79 cita solo las fracciones {spanish_list(cpeum_fix_fracs)}, la revisión queda limpia."),
        ],
        "quote": rp_cpeum["defect"]["citing_quote"],
        "where": "Constitución Política de los Estados Unidos Mexicanos, artículos 79 y 95",
        "scope": "Misma norma",
    },
    {
        "tag": "Reforma de obras públicas", "pill": f"DOF del {rp_lopsrm['date']}",
        "headline": "Eliminar la fracción III del artículo 37 de la ley habría encendido una alerta en su reglamento",
        "body": (
            "El artículo 61 del Reglamento de la Ley de Obras Públicas remite a la fracción III del artículo 37 de la ley. "
            "El decreto reformó la ley; el reglamento, que es otro instrumento, quedó igual."
        ),
        "steps": [
            ("stone", "Parche del decreto", "Se elimina la fracción III del artículo 37 de la ley."),
            ("rose", "Alerta del linter: 1 cita rota", "El artículo 61 del reglamento sigue citando la fracción III del artículo 37."),
            ("ochre", "Daño colateral entre ley y reglamento", "La cita rota está fuera de la ley reformada: solo aparece al revisar el corpus completo."),
        ],
        "quote": rp_lopsrm["defect"]["citing_quote"],
        "where": "Ley de Obras Públicas y Servicios Relacionados con las Mismas, artículo 37; su reglamento, artículo 61",
        "scope": "Ley y reglamento",
    },
]
assert rp_lopsrm["defect"]["citing_quote"].startswith("fracción III del artículo 37 de la Ley")
assert laws["ley-de-obras-publicas-y-servicios-relacionados-con-las-mismas"]["title"].startswith("Ley de Obras Públicas y Servicios Relacionados con las Mismas")

# ---------------------------------------------------------------------------------------------
# Apartado especial, bloque E: full reading of the Constitution. reviews/cpeum_rules.jsonl holds the
# typed rules (one per line, each with its quote), reviews/cpeum_audit.json the findings that survived
# a second reading, and MxLaw/CpeumAuditoria.lean the kernel-checked arithmetic. The three files must
# agree on every count shown.
# ---------------------------------------------------------------------------------------------

cpeum_src = (root / "MxLaw/CpeumAuditoria.lean").read_text("utf8")
cpeum_audit = json.loads((root / "reviews/cpeum_audit.json").read_text("utf8"))
cpeum_rule_lines = (root / "reviews/cpeum_rules.jsonl").read_text("utf8").splitlines()
cpeum_rules = [json.loads(line) for line in cpeum_rule_lines]


def cpeum_nat(name):
    return int(re.search(rf"^def {name} : Nat := (\d+)\b", cpeum_src, re.M).group(1))


def cpeum_list(name):
    return re.search(rf"^def {name} : List \w+ := \[([^\]]*)\]$", cpeum_src, re.M).group(1)


def article_number(article_id):
    return int(re.fullmatch(r"article:(\d+)o?", article_id).group(1))


CPEUM_ARTICLES = cpeum_audit["constitution_articles_total"]
CPEUM_RULES = cpeum_audit["typed_rules_total"]
CPEUM_FINDINGS = cpeum_audit["verified_findings_total"]
CPEUM_CANDIDATES = cpeum_audit["pass1_candidates_total"]
CPEUM_CHARS = cpeum_audit["constitution_chars"]
cpeum_sic = cpeum_audit["official_sic_typos"]
CPEUM_SIC, CPEUM_SIC_ARTICLES = cpeum_sic["occurrences_total"], cpeum_sic["articles_count"]
assert CPEUM_ARTICLES == cpeum_audit["constitution_articles_covered"] == 136
assert (CPEUM_RULES, CPEUM_FINDINGS, CPEUM_CANDIDATES, CPEUM_CHARS) == (499, 14, 91, 490953)
assert (CPEUM_SIC, CPEUM_SIC_ARTICLES) == (16, 12) and len(set(cpeum_sic["article_ids"])) == CPEUM_SIC_ARTICLES
assert tuple(cpeum_nat(n) for n in (
    "cpeumArticleCount", "cpeumTypedRulesCount", "cpeumVerifiedFindingsCount", "cpeumSicArticlesCount", "cpeumSicOccurrencesCount",
)) == (CPEUM_ARTICLES, CPEUM_RULES, CPEUM_FINDINGS, CPEUM_SIC_ARTICLES, CPEUM_SIC)
assert "def cpeumArticleNumbers : List Nat := List.range' 1 136" in cpeum_src and f"{CPEUM_CHARS:,} characters" in cpeum_src
assert laws["cpeum"]["title"] == "Constitución Política de los Estados Unidos Mexicanos"

# the rules: one JSON object per line, every article present, every rule with its quote
assert len(cpeum_rule_lines) == len(cpeum_rules) == CPEUM_RULES and all(cpeum_rule_lines)
cpeum_rule_articles = {r["article_id"] for r in cpeum_rules}
assert len(cpeum_rule_articles) == CPEUM_ARTICLES
assert sorted(article_number(a) for a in cpeum_rule_articles) == list(range(1, CPEUM_ARTICLES + 1))
assert all(r["quote"].strip() and r["rule_summary_es"].strip() and r["sub_unit"].strip() for r in cpeum_rules)
assert dict(Counter(r["kind"] for r in cpeum_rules)) == cpeum_audit["typed_rules_by_kind"]
assert sum(cpeum_audit["typed_rules_by_kind"].values()) == CPEUM_RULES
assert {article_number(a) for a in cpeum_sic["article_ids"]} <= set(range(1, CPEUM_ARTICLES + 1))

CPEUM_THEOREMS = [
    "cpeum_complete_coverage_136", "scjn_presidency_art94_vs_art97_contradiction", "tdj_art100_pigeonhole_recusal_impossible",
    "art127_iii_exception_vacuous_above_half_president", "art74_iv_transition_budget_zero_days", "art3_vi_paragraph_off_by_one",
    "art72_and_art123b_duplicate_labels", "constitutional_quorums_and_amendment_bounds",
]
assert re.findall(r"^theorem (\w+)", cpeum_src, re.M) == CPEUM_THEOREMS
assert not re.findall(r"^import ", cpeum_src, re.M)

cpeum_findings = cpeum_audit["findings"]
CPEUM_GROUPS = {
    # group in the audit file: (filter key, tag on the card, filter pill)
    "logical_or_mathematical": ("logic", "Contradicción lógica", "Contradicciones lógicas"),
    "broken_or_misnumbered": ("cites", "Cita o numeración", "Citas y numeración"),
    "residual_abolished": ("extinct", "Institución extinta", "Instituciones extintas"),
}
assert [(f["id"], f["group"], f["proved_in_lean"]) for f in cpeum_findings] == [
    ("cpeum_art94_vs_art97_scjn_presidency", "logical_or_mathematical", "scjn_presidency_art94_vs_art97_contradiction"),
    ("cpeum_art100_tdj_pigeonhole", "logical_or_mathematical", "tdj_art100_pigeonhole_recusal_impossible"),
    ("cpeum_art127_iii_vacuous_exception", "logical_or_mathematical", "art127_iii_exception_vacuous_above_half_president"),
    ("cpeum_art74_iv_budget_zero_days", "logical_or_mathematical", "art74_iv_transition_budget_zero_days"),
    ("cpeum_art3_vi_missing_para_12", "broken_or_misnumbered", "art3_vi_paragraph_off_by_one"),
    ("cpeum_art79_repealed_95_ii", "broken_or_misnumbered", None),
    ("cpeum_art122_repealed_95_ii", "broken_or_misnumbered", None),
    ("cpeum_art27_viii_c_wrong_subdivision", "broken_or_misnumbered", None),
    ("cpeum_art72_duplicate_inciso_i", "broken_or_misnumbered", "art72_and_art123b_duplicate_labels"),
    ("cpeum_art123b_duplicate_fraccion_xi", "broken_or_misnumbered", "art72_and_art123b_duplicate_labels"),
    ("cpeum_distrito_federal_and_aldf", "residual_abolished", None),
    ("cpeum_art38_ii_auto_formal_prision", "residual_abolished", None),
    ("cpeum_art108_consejos_judicatura_locales", "residual_abolished", None),
    ("cpeum_art89_xvi_vs_art102a_fgr", "residual_abolished", None),
]
assert len(cpeum_findings) == CPEUM_FINDINGS
cpeum_group_counts = dict(Counter(f["group"] for f in cpeum_findings))
assert cpeum_group_counts == cpeum_audit["verified_findings_by_group"]
assert cpeum_group_counts == {"logical_or_mathematical": 4, "broken_or_misnumbered": 6, "residual_abolished": 4}
CPEUM_LOGIC = cpeum_group_counts["logical_or_mathematical"]
CPEUM_TEXTUAL = CPEUM_FINDINGS - CPEUM_LOGIC
assert CPEUM_TEXTUAL == 10
for f in cpeum_findings:
    assert f["quotes"] and f["title_es"].strip() and f["summary_es"].strip() and f["severity"] in ("high", "medium"), f["id"]
    assert all(q["article_id"] in f["articles"] and q["quote"].strip() for q in f["quotes"]), f["id"]
    assert all(a in cpeum_rule_articles for a in f["articles"]), f["id"]
cf = {f["id"].removeprefix("cpeum_"): f for f in cpeum_findings}


def cpeum_quotes(key):
    return [q["quote"] for q in cf[key]["quotes"]]


# 1. arts. 94 and 97: the two rules as Lean states them
scjn = {a: re.search(rf"^def art{a}Rule : ScjnPresidencyRule := ⟨(\d+), \.(\w+)⟩$", cpeum_src, re.M).groups() for a in (94, 97)}
assert scjn == {94: ("2", "rotaryByPopularVote"), 97: ("4", "electedByPleno")}, scjn
SCJN_YEARS = {a: int(v[0]) for a, v in scjn.items()}
assert cf["art94_vs_art97_scjn_presidency"]["articles"] == ["article:94", "article:97"]
q94, q97 = cpeum_quotes("art94_vs_art97_scjn_presidency")
assert "se renovará cada dos años de manera rotatoria" in q94 and q97.startswith("Cada cuatro años, el Pleno elegirá")
assert "reformed DOF 2024-09-15" in cpeum_src
CPEUM_REFORM_DATE = spanish_date("2024-09-15")
assert CPEUM_REFORM_DATE == rp_cpeum["date"]

# 2. art. 100: five seats, three of them in the first-instance commission, four votes on appeal
tdj_pleno, tdj_commission, tdj_quorum = (cpeum_nat(n) for n in ("tdjPlenoSize", "tdjFirstInstanceCommission", "tdjAppealQuorum"))
assert "def tdjNonCommissionSeats : Nat := tdjPlenoSize - tdjFirstInstanceCommission" in cpeum_src
tdj_others = tdj_pleno - tdj_commission
tdj_repeat = tdj_quorum - tdj_others
assert (tdj_pleno, tdj_commission, tdj_quorum, tdj_others, tdj_repeat) == (5, 3, 4, 2, 2)
assert "tdjNonCommissionSeats = 2 ∧" in cpeum_src and "2 ≤ fromCommission) := by" in cpeum_src
# every way of gathering the quorum, counted here as Lean proves it for all of them
assert min(c for c in range(tdj_commission + 1) for o in range(tdj_others + 1) if c + o >= tdj_quorum) == tdj_repeat
q100 = cpeum_quotes("art100_tdj_pigeonhole")
assert "cinco personas" in q100[0] and "tres de sus integrantes" in q100[1] and "mayoría de cuatro votos" in q100[2]

# 3. art. 127 fr. III: the exception is empty from half of the President's pay upward
assert "def art127ExceptionValid (presidentPay superiorPay subordinatePay : Nat) : Prop :=\n  superiorPay < subordinatePay ∧ subordinatePay ≤ presidentPay / 2" in cpeum_src
assert "(∀ P sup sub : Nat, P / 2 ≤ sup → ¬ art127ExceptionValid P sup sub) ∧" in cpeum_src
assert "(∀ P sup : Nat, sup + 1 ≤ P / 2 → ∃ sub : Nat, art127ExceptionValid P sup sub) := by" in cpeum_src
assert "la mitad de la remuneración establecida para la persona titular del Ejecutivo Federal" in cpeum_quotes("art127_iii_vacuous_exception")[1]
A127_CAP_PCT = 50
assert all(
    any(sup < sub <= 100 // 2 for sub in range(101)) == (sup < A127_CAP_PCT) for sup in range(101)
)

# 4. arts. 74 fr. IV and 83: days between the Executive's deadline and the Chamber's
budget_days = {n: cpeum_nat(n) for n in ("regularSubmitDay", "transitionSubmitDay", "deputiesApproveDay")}
sep8, nov15 = datetime.date(2025, 9, 8), datetime.date(2025, 11, 15)
assert budget_days == {"regularSubmitDay": sep8.timetuple().tm_yday, "transitionSubmitDay": nov15.timetuple().tm_yday, "deputiesApproveDay": nov15.timetuple().tm_yday}
BUDGET_REGULAR = budget_days["deputiesApproveDay"] - budget_days["regularSubmitDay"]
BUDGET_TRANSITION = budget_days["deputiesApproveDay"] - budget_days["transitionSubmitDay"]
assert (BUDGET_REGULAR, BUDGET_TRANSITION) == ((nov15 - sep8).days, 0) == (68, 0)
assert f"budgetReviewWindowDays regularSubmitDay deputiesApproveDay = {BUDGET_REGULAR} ∧" in cpeum_src
assert f"budgetReviewWindowDays transitionSubmitDay deputiesApproveDay = {BUDGET_TRANSITION} := by" in cpeum_src
assert all("a más tardar el día 15 del mes de noviembre" in q for q in cpeum_quotes("art74_iv_budget_zero_days"))
assert "8 de septiembre" in cf["art74_iv_budget_zero_days"]["summary_es"] and cf["art74_iv_budget_zero_days"]["articles"] == ["article:74", "article:83"]

# 5 to 10: broken citations and duplicated labels
assert cpeum_nat("art3ParagraphsBeforeFrI") == 11
assert (cpeum_list("art3CitedPlanParagraphs"), cpeum_list("art3ActualPlanParagraphs")) == ("11, 12", "10, 11")
assert "los párrafos décimo primero y décimo segundo" in cpeum_quotes("art3_vi_missing_para_12")[0]
assert cpeum_quotes("art79_repealed_95_ii") == ["las fracciones I, II, IV, V y VI del artículo 95 de esta Constitución"]
assert cpeum_quotes("art79_repealed_95_ii")[0] in rp_cpeum["defect"]["citing_quote"]
q122 = cpeum_quotes("art122_repealed_95_ii")
assert "las fracciones I a V del artículo 95" in q122[0] and "Procurador General de Justicia" in q122[1] and "día de la designación" in q122[1]
assert "la fracción anterior" in cpeum_quotes("art27_viii_c_wrong_subdivision")[0] and "1 de diciembre de 1876" in cf["art27_viii_c_wrong_subdivision"]["summary_es"]
art72_labels = re.findall(r'"(\w+)"', cpeum_list("art72Incisos"))
art123b_labels = re.findall(r'"(\w+)"', cpeum_list("art123BFracciones"))
assert art72_labels == list("ABCDEFGHI") + ["I"] and art72_labels.count("I") == 2 and "J" not in art72_labels
assert art123b_labels[7:11] == ["VIII", "XI", "X", "XI"] and art123b_labels.count("XI") == 2 and "IX" not in art123b_labels
assert cpeum_quotes("art72_duplicate_inciso_i")[0].startswith("I (SIC).-") and cpeum_quotes("art123b_duplicate_fraccion_xi")[0].startswith("XI (SIC).-")
assert {"article:72", "article:123"} <= set(cpeum_sic["article_ids"])

# 11 to 14: abolished institutions the text still names
df = cf["distrito_federal_and_aldf"]
assert df["articles"] == ["article:26", "article:73", "article:79", "article:109"] and "7 menciones" in df["summary_es"]
assert all("Distrito Federal" in q for q in cpeum_quotes("distrito_federal_and_aldf"))
assert cpeum_quotes("distrito_federal_and_aldf")[0].startswith("Asamblea Legislativa del Distrito Federal") and df["quotes"][0]["article_id"] == "article:73"
assert "auto de formal prisión" in cpeum_quotes("art38_ii_auto_formal_prision")[0]
assert "Consejos de las Judicaturas Locales" in cpeum_quotes("art108_consejos_judicatura_locales")[0]
assert "con aprobación de la Comisión Permanente" in cpeum_quotes("art89_xvi_vs_art102a_fgr")[0] and "dos terceras partes del Senado" in cf["art89_xvi_vs_art102a_fgr"]["summary_es"]


# quorums and majorities, recomputed here with the three functions of the Lean module
def strict_majority(n):
    return n // 2 + 1


def two_thirds_ceil(k):
    return (2 * k + 2) // 3


def pct33_ceil(n):
    return (33 * n + 99) // 100


for body in ("strictMajority (n : Nat) : Nat := n / 2 + 1", "twoThirdsCeil (k : Nat) : Nat := (2 * k + 2) / 3", "thirtyThreePctCeil (n : Nat) : Nat := (33 * n + 99) / 100"):
    assert f"def {body}" in cpeum_src, body
deputies, senators, ministros, legislatures = (cpeum_nat(n) for n in ("deputiesTotal", "senatorsTotal", "scjnMinistrosTotal", "stateLegislaturesTotal"))
assert (deputies, senators, ministros, legislatures) == (chamber, 128, 9, 32)
quorum = {
    "dip": strict_majority(deputies), "sen": strict_majority(senators),
    "ai_dip": pct33_ceil(deputies), "ai_sen": pct33_ceil(senators),
    "scjn": two_thirds_ceil(ministros), "states": strict_majority(legislatures),
}
quorum["amend_min"], quorum["amend_max"] = two_thirds_ceil(quorum["dip"]), two_thirds_ceil(deputies)
assert quorum == {"dip": 251, "sen": 65, "ai_dip": 165, "ai_sen": 43, "scjn": 6, "states": 17, "amend_min": 168, "amend_max": 334}
assert quorum["amend_max"] == two_thirds
for statement in (
    f"strictMajority deputiesTotal = {quorum['dip']}", f"strictMajority senatorsTotal = {quorum['sen']}",
    f"thirtyThreePctCeil deputiesTotal = {quorum['ai_dip']}", f"thirtyThreePctCeil senatorsTotal = {quorum['ai_sen']}",
    f"twoThirdsCeil scjnMinistrosTotal = {quorum['scjn']}", f"strictMajority stateLegislaturesTotal = {quorum['states']}",
    f"twoThirdsCeil {quorum['dip']} = {quorum['amend_min']}", f"twoThirdsCeil {deputies} = {quorum['amend_max']}",
):
    assert has_statement(cpeum_src, statement), statement
assert 3 * quorum["amend_min"] >= 2 * quorum["dip"] > 3 * (quorum["amend_min"] - 1)


def article_label(article_ids):
    names = [a.removeprefix("article:") for a in article_ids]
    return ("Art. " if len(names) == 1 else "Arts. ") + (names[0] if len(names) == 1 else spanish_list(names))


# on the page the textual findings come first: the four logical ones already open the block as figures
CPEUM_CARD_ORDER = ["broken_or_misnumbered", "residual_abolished", "logical_or_mathematical"]
cpeum_cards = [
    {
        "group": CPEUM_GROUPS[f["group"]][0],
        "tag": CPEUM_GROUPS[f["group"]][1],
        "pill": article_label(f["articles"]),
        "proved": f["proved_in_lean"] is not None,
        "headline": f["title_es"],
        "body": f["summary_es"],
        "quotes": [(article_label([q["article_id"]]), q["quote"]) for q in f["quotes"]],
        "where": "Constitución, " + article_label(f["articles"]).replace("Arts.", "artículos").replace("Art.", "artículo"),
    }
    for group in CPEUM_CARD_ORDER
    for f in cpeum_findings
    if f["group"] == group
]
assert len(cpeum_cards) == CPEUM_FINDINGS and sum(c["proved"] for c in cpeum_cards) == 7
assert all(c["proved"] for c in cpeum_cards if c["group"] == "logic")
CPEUM_DEFAULT = "all"

# ---------------------------------------------------------------------------------------------
# Hallazgo 9: employer quotas for cesantía en edad avanzada y vejez (LSS art. 168, 2023-2030 ramp) and
# the cap on personal deductions (LISR art. 151). MxLaw/PensionesLss2030.lean holds the inputs, the
# tariff and six theorems; the functions below repeat its definitions, and every amount on the page
# must appear in a theorem statement.
# ---------------------------------------------------------------------------------------------

REPO_URL = "https://github.com/CoyStan/lean-mexican-law"
pen_src = (root / "MxLaw/PensionesLss2030.lean").read_text("utf8")


def pen_nat(name):
    return int(re.search(rf"^def {name} : (?:Centavos|Nat) := (\d+)\b", pen_src, re.M).group(1))


PEN_THEOREMS = [
    "lss168_dead_bands_general_2026", "lss168_dead_bands_zlfn_2026", "lss168_smg_employer_cliff_2026_and_2030",
    "lss168_4_uma_cliff_2026_and_2030", "lss168_rates_strictly_increasing_across_bands",
    "lisr151_deduction_cap_crossover_and_erosion",
]
assert re.findall(r"^theorem (\w+)", pen_src, re.M) == PEN_THEOREMS
assert not re.findall(r"^import ", pen_src, re.M)
pen_uma, pen_uma_year, pen_smg, pen_smg_zlfn, pen_factor = (
    pen_nat(n) for n in ("umaDaily2026", "umaAnnual2026", "smgGeneral2026", "smgZlfn2026", "factorYr1"))
# the same official inputs as the IMSS and aguinaldo modules
assert (pen_uma, pen_smg, pen_smg_zlfn, pen_factor) == (uma, smg, smg_zlfn, integration_bps) == (11731, 31504, 44087, 10493)
assert pen_uma_year == 4279464
for body in (
    "def umaMultiple (multPct : Nat) : Centavos := (umaDaily2026 * multPct) / 100",
    "def employerCeav30 (yr : CeavYear) (isExactMinWage : Bool) (sbcDaily : Centavos) : Centavos :=\n"
    "  (30 * sbcDaily * bandRate100k yr (ceavBand isExactMinWage sbcDaily)) / 100000",
    "def integratedSbc (dailyWage : Centavos) : Centavos :=\n  (dailyWage * factorYr1) / 10000",
    "def sbcGen0 : Centavos := integratedSbc smgGeneral2026",
    "def sbcGen1 : Centavos := integratedSbc (smgGeneral2026 + 1)",
    "def sbcZlfn0 : Centavos := integratedSbc smgZlfn2026",
    "def sbcZlfn1 : Centavos := integratedSbc (smgZlfn2026 + 1)",
    "def lisr151UmaCap : Centavos := 5 * umaAnnual2026",
    "def lisr151Smg365Cap : Centavos := 5 * 365 * smgGeneral2026",
    "def lisr151MaxDeduction (annualIncome : Centavos) : Centavos :=\n  min lisr151UmaCap ((15 * annualIncome) / 100)",
    "  if isExactMinWage then 0\n  else if sbcDaily ≤ umaMultiple 150 then 1",
    "  else if sbcDaily ≤ umaMultiple 400 then 6\n  else 7",
):
    assert body in pen_src, body
assert "DOF `2020-12-16`" in pen_src
PEN_REFORM_DATE = spanish_date("2020-12-16")

# rates per 100,000 of the eight rows of art. 168, fr. II, a), for 2026 and 2030
pen_rate_rows = re.findall(r"^  \| \.y2026, (\d|_) => (\d+)\s+\| \.y2030, (\d|_) => (\d+)\s+-- (.+)$", pen_src, re.M)
assert [(a, c) for a, _, c, _, _ in pen_rate_rows] == [(str(i), str(i)) for i in range(7)] + [("_", "_")]
assert [row[4] for row in pen_rate_rows] == [
    "1.00 SM", "1.01 SM a 1.50 UMA", "1.51 a 2.00 UMA", "2.01 a 2.50 UMA", "2.51 a 3.00 UMA", "3.01 a 3.50 UMA",
    "3.51 a 4.00 UMA", "4.01 UMA en adelante"]
PEN_YEARS = [2026, 2030]
PEN_RATES = {2026: [int(row[1]) for row in pen_rate_rows], 2030: [int(row[3]) for row in pen_rate_rows]}
assert PEN_RATES == {
    2026: [3150, 3676, 4851, 5556, 6026, 6361, 6613, 7513],
    2030: [3150, 4202, 6552, 7962, 8902, 9573, 10077, 11875],
}
PEN_BAND_NAMES = [
    "Salario mínimo", "1.01 SM–1.50 UMA", "1.51–2.00 UMA", "2.01–2.50 UMA", "2.51–3.00 UMA", "3.01–3.50 UMA",
    "3.51–4.00 UMA", "4.01+ UMA"]
# theorem 5, recomputed: rates rise with the band, and with the year in every band but the first
for year in PEN_YEARS:
    assert all(a < b for a, b in zip(PEN_RATES[year], PEN_RATES[year][1:])), year
assert PEN_RATES[2026][0] == PEN_RATES[2030][0] and all(a < b for a, b in zip(PEN_RATES[2026][1:], PEN_RATES[2030][1:]))

pen_steps = [(int(m), int(b)) for m, b in re.findall(r"sbcDaily ≤ umaMultiple (\d+) then (\d+)", pen_src)]
assert pen_steps == [(150, 1), (200, 2), (250, 3), (300, 4), (350, 5), (400, 6)]
PEN_MULTIPLES = [m for m, _ in pen_steps]
PEN_BOUNDS = [pen_uma * m // 100 for m in PEN_MULTIPLES]
assert PEN_BOUNDS == [17596, 23462, 29327, 35193, 41058, 46924]


def ceav_band(exact_min_wage, sbc):
    if exact_min_wage:
        return 0
    for band, bound in enumerate(PEN_BOUNDS, start=1):
        if sbc <= bound:
            return band
    return 7


def employer_ceav30(year, exact_min_wage, sbc):
    return 30 * sbc * PEN_RATES[year][ceav_band(exact_min_wage, sbc)] // 100000


def integrated_sbc(daily_wage):
    return daily_wage * pen_factor // 10000


def rate_pct(per_100k):
    return f"{per_100k // 1000}.{per_100k % 1000:03d}%"


def times_ratio(a, b):
    hundredths = (100 * a + b // 2) // b
    return f"{hundredths // 100}.{hundredths % 100:02d}"


def uma_label(multiple):
    return f"{multiple // 100}.{multiple % 100:02d} UMA"


# zone: (name on the switch, name in a sentence, daily minimum wage, suffix of the Lean names)
PEN_ZONES = {
    "general": ("Zona General", "zona general", "general", pen_smg, "smgGeneral2026", "Gen"),
    "zlfn": ("Frontera ZLFN", "frontera norte", "de la frontera norte", pen_smg_zlfn, "smgZlfn2026", "Zlfn"),
}
pen_zone = {}
for key, (switch, place, wage_name, wage, lean_wage, lean_sbc) in PEN_ZONES.items():
    sbc0, sbc1 = integrated_sbc(wage), integrated_sbc(wage + 1)
    land = ceav_band(False, sbc1)
    # theorems 1 and 2: from the minimum wage up, no salary lands below this band
    floor_band = ceav_band(False, wage)
    assert has_statement(pen_src, f"∀ sbc : Nat, {lean_wage} ≤ sbc → {floor_band} ≤ ceavBand false sbc"), key
    assert all(ceav_band(False, s) >= floor_band for s in range(wage, PEN_BOUNDS[-1] + 2)), key
    dead = list(range(1, floor_band))
    top_dead = PEN_MULTIPLES[floor_band - 2]
    assert PEN_BOUNDS[floor_band - 2] < wage <= PEN_BOUNDS[floor_band - 1], key
    assert has_statement(pen_src, f"sbc{lean_sbc}0 = {sbc0} ∧ sbc{lean_sbc}1 = {sbc1} ∧ ceavBand false sbc{lean_sbc}1 = {land}"), key
    assert sbc1 == sbc0 + 1 and land >= floor_band, key
    cost0, cost1, jump = {}, {}, {}
    for year in PEN_YEARS:
        cost0[year] = employer_ceav30(year, True, sbc0)
        cost1[year] = employer_ceav30(year, False, sbc1)
        jump[year] = cost1[year] - cost0[year]
        for statement in (
            f"employerCeav30 .y{year} true sbc{lean_sbc}0 = {cost0[year]}",
            f"employerCeav30 .y{year} false sbc{lean_sbc}1 = {cost1[year]}",
            f"employerCeav30 .y{year} false sbc{lean_sbc}1 - employerCeav30 .y{year} true sbc{lean_sbc}0 = {jump[year]}",
        ):
            assert has_statement(pen_src, statement), statement
    pen_zone[key] = {
        "switch": switch, "place": place, "wage_name": wage_name, "wage": wage, "wage_101": wage * 101 // 100,
        "sbc0": sbc0, "sbc1": sbc1, "land": land, "dead": dead, "top_dead": top_dead,
        "cost0": cost0, "cost1": cost1, "jump": jump,
    }
pz_g, pz_z = pen_zone["general"], pen_zone["zlfn"]
assert (pz_g["sbc0"], pz_g["land"], pz_g["dead"], pz_g["top_dead"]) == (33057, 4, [1, 2, 3], 250)
assert (pz_z["sbc0"], pz_z["land"], pz_z["dead"], pz_z["top_dead"]) == (46260, 6, [1, 2, 3, 4, 5], 350)
assert [money(v) for v in (pz_g["cost0"][2026], pz_g["cost1"][2026], pz_g["jump"][2026], pz_g["cost1"][2030], pz_g["jump"][2030])] == [
    "$312.38", "$597.62", "$285.24", "$882.84", "$570.46"]
assert [money(v) for v in (pz_z["cost0"][2026], pz_z["cost1"][2026], pz_z["jump"][2026], pz_z["cost1"][2030], pz_z["jump"][2030])] == [
    "$437.15", "$917.77", "$480.62", "$1,398.51", "$961.36"]
assert pz_g["cost0"][2026] == pz_g["cost0"][2030] and pz_z["cost0"][2026] == pz_z["cost0"][2030]
assert [times_ratio(z["cost1"][2030], z["cost0"][2030]) for z in (pz_g, pz_z)] == ["2.83", "3.20"]
# row 2 runs from 1.01 minimum wages down to 1.50 UMA: an empty interval in both zones
assert "umaMultiple 150 < (smgGeneral2026 * 101) / 100 ∧" in pen_src
assert "(∀ sbc : Nat, ¬ ((smgGeneral2026 * 101) / 100 ≤ sbc ∧ sbc ≤ umaMultiple 150)) ∧" in pen_src
assert all(PEN_BOUNDS[0] < z["wage_101"] for z in pen_zone.values())
assert [money(v) for v in (pz_g["wage_101"], PEN_BOUNDS[0], PEN_BOUNDS[2], PEN_BOUNDS[4])] == ["$318.19", "$175.96", "$293.27", "$410.58"]

# theorem 4: one centavo above 4.00 UMA, in either zone
pen_4uma = PEN_BOUNDS[-1]
assert has_statement(pen_src, f"umaMultiple 400 = {pen_4uma} ∧ ceavBand false {pen_4uma} = 6 ∧ ceavBand false {pen_4uma + 1} = 7")
pen_uma_cliff = {}
for year in PEN_YEARS:
    below, above = employer_ceav30(year, False, pen_4uma), employer_ceav30(year, False, pen_4uma + 1)
    for statement in (
        f"employerCeav30 .y{year} false {pen_4uma} = {below}",
        f"employerCeav30 .y{year} false {pen_4uma + 1} = {above}",
        f"employerCeav30 .y{year} false {pen_4uma + 1} - employerCeav30 .y{year} false {pen_4uma} = {above - below}",
    ):
        assert has_statement(pen_src, statement), statement
    pen_uma_cliff[year] = {"below": below, "above": above, "jump": above - below}
assert [money(pen_uma_cliff[y]["jump"]) for y in PEN_YEARS] == ["$126.72", "$253.15"]

# theorem 6: the cap of LISR art. 151, last paragraph
lisr_cap, lisr_smg_cap, lisr_cross = 5 * pen_uma_year, 5 * 365 * pen_smg, pen_nat("lisr151CrossoverIncome")
lisr_erosion = lisr_smg_cap - lisr_cap
for statement in (
    f"lisr151UmaCap = {lisr_cap}", f"lisr151Smg365Cap = {lisr_smg_cap}", f"lisr151Smg365Cap - lisr151UmaCap = {lisr_erosion}",
):
    assert has_statement(pen_src, statement), statement
assert "(∀ y : Centavos, y ≤ lisr151CrossoverIncome → lisr151MaxDeduction y = (15 * y) / 100) ∧" in pen_src
assert "(∀ y : Centavos, lisr151CrossoverIncome ≤ y → lisr151MaxDeduction y = lisr151UmaCap) := by" in pen_src
assert 15 * lisr_cross == 100 * lisr_cap and lisr_cross % 12 == 0
assert [money(v) for v in (lisr_cap, lisr_smg_cap, lisr_erosion, lisr_cross, lisr_cross // 12)] == [
    "$213,973.20", "$574,948.00", "$360,974.80", "$1,426,488.00", "$118,874.00"]


def lisr_max_deduction(income):
    return min(lisr_cap, 15 * income // 100)


def lisr_max_with_smg(income):
    # the same rule with the cap of five yearly minimum wages that Lean states as lisr151Smg365Cap
    return min(lisr_smg_cap, 15 * income // 100)


# chart windows, in centavos: daily salary base against the 30-day quota, yearly income against the cap
PEN_X0, PEN_X1, PEN_Y1, PEN_YSTEP = 12000, 52000, 220000, 50000
assert PEN_X0 < PEN_BOUNDS[0] and PEN_BOUNDS[-1] < PEN_X1
assert max(30 * PEN_X1 * PEN_RATES[y][7] // 100000 for y in PEN_YEARS) < PEN_Y1
LISR_X0, LISR_X1, LISR_XSTEP, LISR_Y1, LISR_YSTEP = 20000000, 220000000, 40000000, 60000000, 10000000
assert LISR_X0 < lisr_cross < LISR_X1 and lisr_cap < lisr_smg_cap < LISR_Y1 and 15 * LISR_X1 // 100 < lisr_smg_cap
LISR_PICKS = [(60000000, "$600k"), (100000000, "$1,000k"), (lisr_cross, "$1,426,488"), (200000000, "$2,000k")]
assert all(LISR_X0 <= income <= LISR_X1 and income % 100 == 0 for income, _ in LISR_PICKS)
assert [pill for _, pill in LISR_PICKS] == [
    f"${income // 10**5:,}k" if income != lisr_cross else pesos(income) for income, _ in LISR_PICKS]
lisr_picks = {}
for income, pill in LISR_PICKS:
    current, with_smg = lisr_max_deduction(income), lisr_max_with_smg(income)
    gap = with_smg - current
    lisr_picks[str(income // 100)] = {
        "pill": pill, "g": income, "max": current, "alt": with_smg,
        "income": money(income), "pct": money(15 * income // 100), "cap": money(current),
        "cap_u": "aplica el 15% del ingreso" if income < lisr_cross else (
            "el 15% y las cinco UMA coinciden" if income == lisr_cross else "aplica el tope de cinco UMA anuales"),
        "smg": money(with_smg),
        "smg_u": f"−{money(gap)} con el tope en UMA" if gap else "sin diferencia a este ingreso",
    }
assert [(p["cap"], p["smg"]) for p in lisr_picks.values()] == [
    ("$90,000.00", "$90,000.00"), ("$150,000.00", "$150,000.00"), ("$213,973.20", "$213,973.20"), ("$213,973.20", "$300,000.00")]
LISR_DEFAULT_PICK = str(lisr_cross // 100)

pen_cells = {}
for year in PEN_YEARS:
    for key, z in pen_zone.items():
        land_no, rate0, rate1 = z["land"] + 1, PEN_RATES[year][0], PEN_RATES[year][z["land"]]
        ratio = times_ratio(z["cost1"][year], z["cost0"][year])
        cliff = pen_uma_cliff[year]
        dead_first, dead_last = z["dead"][0] + 1, z["dead"][-1] + 1
        callout = (
            f"<strong>Un centavo de salario, de la banda 1 a la {land_no}.</strong> Con el salario mínimo {z['wage_name']} de {money(z['wage'])} al día, "
            f"el patrón paga {money(z['cost0'][year])} de cesantía y vejez por 30 días. Con un centavo más de salario diario paga {money(z['cost1'][year])}: "
            f"<span class=\"nb\">+{money(z['jump'][year])}</span> al mes, {ratio} veces la cuota anterior."
        )
        if year != PEN_YEARS[0]:
            callout += (
                f" La tasa de la banda 1 es la misma en {PEN_YEARS[0]} y en {year}, {rate_pct(rate0)}; "
                f"la de la banda {land_no} sube de {rate_pct(PEN_RATES[PEN_YEARS[0]][z['land']])} a {rate_pct(rate1)}."
            )
        callout += (
            f" Las bandas {dead_first} a {dead_last} no alcanzan a nadie que gane al menos el salario mínimo: la banda 2 va de 1.01 salarios mínimos "
            f"({money(z['wage_101'])}) a {uma_label(PEN_MULTIPLES[0])} ({money(PEN_BOUNDS[0])}), un intervalo vacío"
            + (
                f", y el salario mínimo supera las {uma_label(z['top_dead'])} ({money(PEN_BOUNDS[PEN_MULTIPLES.index(z['top_dead'])])})."
            )
        )
        bands = []
        for band, name in enumerate(PEN_BAND_NAMES):
            if band == 0:
                state, status = "min", "Solo con el salario mínimo exacto"
            elif band == 1:
                state, status = "dead", "Inalcanzable: intervalo vacío (∅)"
            elif band in z["dead"]:
                state, status = "dead", "Inalcanzable: bajo el salario mínimo"
            elif band == z["land"]:
                state, status = "land", "Un centavo arriba del mínimo"
            else:
                state, status = "live", "Alcanzable"
            bands.append({"n": band + 1, "name": name, "rate": rate_pct(PEN_RATES[year][band]), "state": state, "status": status})
        assert sum(b["state"] == "dead" for b in bands) == len(z["dead"])
        pen_cells[f"{year}|{key}"] = {
            "title": f"Cuota patronal de cesantía y vejez por 30 días, según el salario base diario · {year}, {z['place']}",
            "aria": (
                f"Cuota patronal por 30 días en {year}, {z['place']}. Con el salario mínimo exacto, {money(z['cost0'][year])}; con un centavo más, "
                f"{money(z['cost1'][year])}. Las bandas {dead_first} a {dead_last} quedan debajo del salario mínimo de {money(z['wage'])}. "
                f"Al cruzar {uma_label(PEN_MULTIPLES[-1])} la cuota sube otros {money(cliff['jump'])}."
            ),
            "callout": callout,
            "c0": z["cost0"][year], "c1": z["cost1"][year], "u0": cliff["below"], "u1": cliff["above"],
            "wage_label": f"salario mínimo diario: {money(z['wage'])}", "wage_small": f"mínimo: {money(z['wage'])}",
            "min_label": f"con el salario mínimo: {money(z['cost0'][year])}", "min_small": money(z["cost0"][year]),
            "jump_label": f"+{money(z['jump'][year])} al mes", "jump_small": f"+{money(z['jump'][year])}",
            "uma_label": f"+{money(cliff['jump'])} al cruzar 4 UMA", "uma_small": f"+{money(cliff['jump'])}",
            "min": money(z["cost0"][year]),
            "min_u": f"al mes, en la banda 1: tasa de {rate_pct(rate0)} sobre un salario base de {money(z['sbc0'])} al día",
            "plus": money(z["cost1"][year]),
            "plus_u": f"al mes, en la banda {land_no}: tasa de {rate_pct(rate1)} sobre {money(z['sbc1'])} al día",
            "jump": f"+{money(z['jump'][year])}",
            "jump_u": f"al mes por un centavo más de salario diario: {ratio} veces la cuota del salario mínimo",
            "uma4": f"+{money(cliff['jump'])}",
            "uma4_u": (
                f"al mes, al pasar de {money(pen_4uma)} a {money(pen_4uma + 1)} de salario base diario (de la banda 7 a la 8). "
                "Arriba de 4 UMA, la fracción IV del artículo 168 ya no prevé cuota social"
            ),
            "bands": bands,
        }
assert len(pen_cells) == 4
pen_views = {
    "ceav": {
        "tab": "Pensiones IMSS · LSS art. 168",
        "note": (
            f"Pesos por 30 días de cotización. El eje horizontal es el salario base de cotización diario, en múltiplos de la UMA de 2026 ({money(pen_uma)}); "
            f"ese salario integra el aguinaldo y la prima vacacional del primer año (factor {pen_factor // 10000}.{pen_factor % 10000:04d}). "
            "Las bandas tramadas son las que ningún salario igual o mayor al mínimo puede ocupar; la línea punteada es la tarifa que les correspondería. "
            f"Tasas de la reforma publicada en el DOF el {PEN_REFORM_DATE}."
        ),
    },
    "lisr": {
        "tab": "Deducciones personales · LISR art. 151",
        "title": "Deducción personal máxima según el ingreso anual, con las cifras de 2026",
        "note": (
            "Pesos al año. El último párrafo del artículo 151 de la Ley del ISR limita las deducciones personales a la cantidad menor entre cinco UMA anuales "
            f"y 15% del ingreso total. La línea punteada superior es lo que valdría el tope con cinco salarios mínimos generales elevados al año (5 × 365 × {money(pen_smg)})."
        ),
        "callout": (
            f"<strong>El tope deja de crecer en {money(lisr_cross)} al año.</strong> Hasta ese ingreso ({money(lisr_cross // 12)} al mes) el límite es 15% de lo que se gana; "
            f"de ahí en adelante queda fijo en cinco UMA anuales, {money(lisr_cap)}. Calculado con cinco salarios mínimos anuales, el mismo tope sería de {money(lisr_smg_cap)}: "
            f"la diferencia entre las dos unidades es de <span class=\"nb\">−{money(lisr_erosion)}</span> al año."
        ),
        "aria": (
            f"La deducción máxima sube con pendiente de 15% del ingreso hasta {money(lisr_cross)} al año y queda plana en {money(lisr_cap)}. "
            f"Una línea punteada marca {money(lisr_smg_cap)}, cinco salarios mínimos anuales."
        ),
    },
}
PEN_DEFAULT, PEN_DEFAULT_YEAR, PEN_DEFAULT_ZONE = "ceav", str(PEN_YEARS[0]), "general"
pen_payload = {
    "initial": PEN_DEFAULT, "year": PEN_DEFAULT_YEAR, "zone": PEN_DEFAULT_ZONE, "pick": LISR_DEFAULT_PICK,
    "views": pen_views,
    "ceav": {
        "x0": PEN_X0, "x1": PEN_X1, "y1": PEN_Y1, "ystep": PEN_YSTEP,
        "bounds": PEN_BOUNDS, "ticks": [f"{m / 100:g}" for m in PEN_MULTIPLES],
        "rates": {str(y): PEN_RATES[y] for y in PEN_YEARS},
        "zones": {k: {"wage": z["wage"], "sbc0": z["sbc0"], "sbc1": z["sbc1"], "land": z["land"], "dead": z["dead"]} for k, z in pen_zone.items()},
        "cells": pen_cells,
    },
    "lisr": {
        "x0": LISR_X0, "x1": LISR_X1, "xstep": LISR_XSTEP, "y1": LISR_Y1, "ystep": LISR_YSTEP,
        "cap": lisr_cap, "smg_cap": lisr_smg_cap, "cross": lisr_cross,
        "labels": {
            "smg": f"5 × 365 salarios mínimos: {money(lisr_smg_cap)}", "smg_small": "5 salarios mínimos anuales",
            "cap": f"5 UMA anuales: {money(lisr_cap)}", "cap_small": f"5 UMA: {money(lisr_cap)}",
            "cross": f"{money(lisr_cross)} al año", "cross_sub": "aquí el 15% alcanza las cinco UMA",
            "cross_small": [pesos(lisr_cross), "15% = 5 UMA"],
            "gap": f"−{money(lisr_erosion)} al año", "gap_small": f"−{money(lisr_erosion)}",
            "slope": "15% del ingreso",
        },
        "picks": lisr_picks,
    },
}

# ---------------------------------------------------------------------------------------------
# Apartado especial, bloque F: full reading of the Ley de Amparo. reviews/amparo_audit.json holds the
# findings that survived a second reading, each with its quote, and MxLaw/AmparoAuditoria.lean the
# inventory and the formalized findings. Both files must agree on every count shown.
# ---------------------------------------------------------------------------------------------

amparo_src = (root / "MxLaw/AmparoAuditoria.lean").read_text("utf8")
amparo_audit = json.loads((root / "reviews/amparo_audit.json").read_text("utf8"))


def amparo_nat(name):
    return int(re.search(rf"^def {name} : Nat := (\d+)\b", amparo_src, re.M).group(1))


AMPARO_ARTICLES = amparo_audit["articles_total"]
AMPARO_CHARS = amparo_audit["chars_total"]
AMPARO_DEADLINES = amparo_audit["deadlines_and_thresholds_extracted"]
AMPARO_CANDIDATES = amparo_audit["pass1_candidates_total"]
AMPARO_FINDINGS = amparo_audit["verified_findings_total"]
assert (AMPARO_ARTICLES, AMPARO_CHARS, AMPARO_DEADLINES, AMPARO_CANDIDATES, AMPARO_FINDINGS) == (272, 238554, 113, 32, 8)
assert amparo_audit["law_id"] == "lamp" and laws["lamp"]["short_title"] == "Ley de Amparo" and int(laws["lamp"]["articles"]) == AMPARO_ARTICLES
amparo_group_counts = amparo_audit["verified_findings_by_group"]
assert amparo_group_counts == {"broken_or_misnumbered": 3, "logical_or_procedural": 2, "residual_abolished": 3}
assert tuple(amparo_nat(n) for n in (
    "amparoArticleCount", "amparoDeadlinesExtracted", "amparoVerifiedFindings",
    "amparoLogicalFindings", "amparoBrokenCitationFindings", "amparoResidualAbolishedFindings",
)) == (
    AMPARO_ARTICLES, AMPARO_DEADLINES, AMPARO_FINDINGS,
    amparo_group_counts["logical_or_procedural"], amparo_group_counts["broken_or_misnumbered"], amparo_group_counts["residual_abolished"],
)
assert f"{AMPARO_CHARS:,} chars" in amparo_src
AMPARO_THEOREMS = [
    "amparo_audit_counts", "extradition_art126_vs_art127_antinomy", "art158_wrong_title_reference",
    "art88_and_art129_paragraph_shifts", "art254_unitless_fine_vs_uma_clause",
]
assert re.findall(r"^theorem (\w+)", amparo_src, re.M) == AMPARO_THEOREMS
assert not re.findall(r"^import ", amparo_src, re.M)

AMPARO_GROUPS = {
    # group in the audit file: (filter key, tag on the card, filter pill)
    "logical_or_procedural": ("logic", "Lógico o procesal", "Lógicos y procesales"),
    "broken_or_misnumbered": ("cites", "Cita desfasada", "Citas desfasadas"),
    "residual_abolished": ("extinct", "Órgano derogado", "Órganos derogados"),
}
# finding of the audit file -> theorem of the Lean module that formalizes it
AMPARO_FORMALIZED = {
    "lamp_art126_vs_127_extradicion": "extradition_art126_vs_art127_antinomy",
    "lamp_art158_wrong_title": "art158_wrong_title_reference",
    "lamp_art88_wrong_paragraph": "art88_and_art129_paragraph_shifts",
    "lamp_art129_xii_cpeum22_para_shift": "art88_and_art129_paragraph_shifts",
    "lamp_art254_unitless_fine": "art254_unitless_fine_vs_uma_clause",
}
assert set(AMPARO_FORMALIZED.values()) == set(AMPARO_THEOREMS[1:])
amparo_findings = amparo_audit["findings"]
assert [(f["id"], f["group"]) for f in amparo_findings] == [
    ("lamp_art126_vs_127_extradicion", "logical_or_procedural"),
    ("lamp_art158_wrong_title", "broken_or_misnumbered"),
    ("lamp_art88_wrong_paragraph", "broken_or_misnumbered"),
    ("lamp_art254_unitless_fine", "logical_or_procedural"),
    ("lamp_art129_xii_cpeum22_para_shift", "broken_or_misnumbered"),
    ("lamp_art107_ix_cofece_ift", "residual_abolished"),
    ("lamp_estatuto_df_107_232", "residual_abolished"),
    ("lamp_art263_juntas_and_232_plural", "residual_abolished"),
]
assert len(amparo_findings) == AMPARO_FINDINGS and dict(Counter(f["group"] for f in amparo_findings)) == amparo_group_counts
for f in amparo_findings:
    assert f["quotes"] and f["title_es"].strip() and f["summary_es"].strip() and f["severity"] in ("high", "medium"), f["id"]
    assert all(q["article_id"] in f["articles"] and q["quote"].strip() for q in f["quotes"]), f["id"]
    assert all(1 <= article_number(a) <= AMPARO_ARTICLES for a in f["articles"]), f["id"]
af = {f["id"].removeprefix("lamp_"): f for f in amparo_findings}


def amparo_quotes(key):
    return [q["quote"] for q in af[key]["quotes"]]


# what Lean states about each formalized finding, against the words of the quote
q126, q127 = amparo_quotes("art126_vs_127_extradicion")
assert "de oficio y de plano" in q126 and "extradición" in q126 and q127.startswith("El incidente de suspensión se abrirá de oficio") and "Extradición" in q127
assert "def art126ExtraditionTrack : SuspensionTrack := .deOficioYDePlano" in amparo_src
assert "def art127ExtraditionTrack : SuspensionTrack := .incidenteDeOficio" in amparo_src
assert (amparo_nat("art158CitedTitle"), amparo_nat("complianceActualTitle")) == (5, 3) and "Título Quinto de esta Ley" in amparo_quotes("art158_wrong_title")[0]
assert "| 3 => (192, 214)" in amparo_src and "| 5 => (236, 271)" in amparo_src
assert "arts. 236–271" in af["art158_wrong_title"]["summary_es"] and "arts. 192–214" in af["art158_wrong_title"]["summary_es"]
assert (amparo_nat("art88CitedPara"), amparo_nat("art88ActualTranscriptionPara")) == (1, 2) and "el párrafo primero" in amparo_quotes("art88_wrong_paragraph")[0]
assert (amparo_nat("art129CitedCpeum22Para"), amparo_nat("cpeum22ActualExtincionDominioPara")) == (2, 3)
assert "el párrafo segundo del artículo 22" in amparo_quotes("art129_xii_cpeum22_para_shift")[0]
assert "def art254Clause1 : FineClause := ⟨50, 500, none⟩" in amparo_src and "def art254Clause2 : FineClause := ⟨230, 2295, some .uma⟩" in amparo_src
q254 = amparo_quotes("art254_unitless_fine")[0]
assert "multa de cincuenta a quinientos días;" in q254 and "doscientos treinta a dos mil doscientos noventa y cinco Unidades de Medida y Actualización" in q254
assert (amparo_nat("art232DeclaratoriaVotes"), amparo_nat("scjnPlenoMinistros")) == (6, 9)
# the article 107 the scan of abolished bodies already counted
assert "Comisión Federal de Competencia Económica y del Instituto Federal de Telecomunicaciones" in amparo_quotes("art107_ix_cofece_ift")[0]
assert all("Estatuto de Gobierno del Distrito Federal" in q for q in amparo_quotes("estatuto_df_107_232"))
assert "las juntas" in amparo_quotes("art263_juntas_and_232_plural")[0]

amparo_cards = [
    {
        "group": AMPARO_GROUPS[f["group"]][0],
        "tag": AMPARO_GROUPS[f["group"]][1],
        "pill": article_label(f["articles"]),
        "formal": f["id"] in AMPARO_FORMALIZED,
        "headline": f["title_es"].replace(" -> ", " → "),
        "body": f["summary_es"],
        "quotes": [(article_label([q["article_id"]]), q["quote"]) for q in f["quotes"]],
        "where": "Ley de Amparo, " + article_label(f["articles"]).replace("Arts.", "artículos").replace("Art.", "artículo"),
    }
    for group in AMPARO_GROUPS
    for f in amparo_findings
    if f["group"] == group
]
assert len(amparo_cards) == AMPARO_FINDINGS and sum(c["formal"] for c in amparo_cards) == len(AMPARO_FORMALIZED) == 5
AMPARO_DEFAULT = "all"

# ---------------------------------------------------------------------------------------------
# Apartado especial, bloque G: full reading of the Código Nacional de Procedimientos Penales.
# reviews/cnpp_audit.json holds the findings that survived a second reading, each with its quote, and
# MxLaw/CnppAuditoria.lean the inventory and the formalized findings. Both files must agree on every
# count shown, and each figure of the block is drawn from the Lean definitions it illustrates.
# ---------------------------------------------------------------------------------------------

cnpp_src = (root / "MxLaw/CnppAuditoria.lean").read_text("utf8")
cnpp_audit = json.loads((root / "reviews/cnpp_audit.json").read_text("utf8"))


def cnpp_nat(name):
    return int(re.search(rf"^def {name} : Nat := (\d+)\b", cnpp_src, re.M).group(1))


CNPP_ARTICLES = cnpp_audit["articles_total"]
CNPP_CHARS = cnpp_audit["chars_total"]
CNPP_DEADLINES = cnpp_audit["deadlines_and_thresholds_extracted"]
CNPP_CANDIDATES = cnpp_audit["pass1_candidates_total"]
CNPP_FINDINGS = cnpp_audit["verified_findings_total"]
assert (CNPP_ARTICLES, CNPP_CHARS, CNPP_DEADLINES, CNPP_CANDIDATES, CNPP_FINDINGS) == (490, 404651, 158, 77, 12)
assert cnpp_audit["law_id"] == "cnpp" and laws["cnpp"]["short_title"] == "Código Nacional de Procedimientos Penales"
assert int(laws["cnpp"]["articles"]) == CNPP_ARTICLES
assert cnpp_audit["published_at"] == laws["cnpp"]["edition_published_at"] == "2025-11-28" and "published 2025-11-28" in cnpp_src
CNPP_EDITION = spanish_date(cnpp_audit["published_at"])
cnpp_group_counts = cnpp_audit["verified_findings_by_group"]
assert cnpp_group_counts == {"broken_or_misnumbered": 3, "logical_or_procedural": 6, "residual_abolished": 3}
assert tuple(cnpp_nat(n) for n in (
    "cnppArticleCount", "cnppDeadlinesExtracted", "cnppVerifiedFindings",
    "cnppLogicalFindings", "cnppBrokenCitationFindings", "cnppResidualAbolishedFindings",
)) == (
    CNPP_ARTICLES, CNPP_DEADLINES, CNPP_FINDINGS,
    cnpp_group_counts["logical_or_procedural"], cnpp_group_counts["broken_or_misnumbered"], cnpp_group_counts["residual_abolished"],
) == (490, 158, 12, 6, 3, 3)
assert f"{CNPP_ARTICLES} articles ({CNPP_CHARS:,} chars)" in cnpp_src
CNPP_THEOREMS = [
    "cnpp_audit_counts", "art476_hearing_windows_disjoint", "electronic_notification_art82_vs_art87_clash",
    "art417_imputable_polarity_inversion", "art239_art240_seizure_polarity_inversion",
    "art337_cost_bearer_and_art410_422_contradictions", "art187_192_art471_shifts_and_core_timelines",
]
assert re.findall(r"^theorem (\w+)", cnpp_src, re.M) == CNPP_THEOREMS and len(CNPP_THEOREMS) == 7
assert not re.findall(r"^import ", cnpp_src, re.M)
assert not re.search(r"\bsorry\b", cnpp_src) and not re.search(r"\bnative_decide\b", cnpp_src)

CNPP_GROUPS = {
    # group in the audit file: (filter key, tag on the card, filter pill)
    "logical_or_procedural": ("logic", "Lógico o procesal", "Lógicos y procesales"),
    "broken_or_misnumbered": ("cites", "Cita o desfase", "Citas y desfase"),
    "residual_abolished": ("extinct", "Órganos y multas", "Órganos y multas"),
}
# finding of the audit file -> theorem of the Lean module that formalizes it
CNPP_FORMALIZED = {
    "cnpp_art476_disjoint_hearing_windows": "art476_hearing_windows_disjoint",
    "cnpp_art82_vs_87_notif_electronica": "electronic_notification_art82_vs_art87_clash",
    "cnpp_art417_imputable_inversion": "art417_imputable_polarity_inversion",
    "cnpp_art239_vs_240_inverted_polarity": "art239_art240_seizure_polarity_inversion",
    "cnpp_art337_discovery_cost_contradiction": "art337_cost_bearer_and_art410_422_contradictions",
    "cnpp_art410_vs_422_corporate_culpability": "art337_cost_bearer_and_art410_422_contradictions",
    "cnpp_art187_192_para7_shift": "art187_192_art471_shifts_and_core_timelines",
    "cnpp_art471_para2_vs_para3": "art187_192_art471_shifts_and_core_timelines",
}
assert set(CNPP_FORMALIZED.values()) == set(CNPP_THEOREMS[1:])
cnpp_findings = cnpp_audit["findings"]
assert [(f["id"], f["group"]) for f in cnpp_findings] == [
    ("cnpp_art476_disjoint_hearing_windows", "logical_or_procedural"),
    ("cnpp_art82_vs_87_notif_electronica", "logical_or_procedural"),
    ("cnpp_art417_imputable_inversion", "logical_or_procedural"),
    ("cnpp_art239_vs_240_inverted_polarity", "logical_or_procedural"),
    ("cnpp_art337_discovery_cost_contradiction", "logical_or_procedural"),
    ("cnpp_art410_vs_422_corporate_culpability", "logical_or_procedural"),
    ("cnpp_art187_192_para7_shift", "broken_or_misnumbered"),
    ("cnpp_art471_para2_vs_para3", "broken_or_misnumbered"),
    ("cnpp_art167_vs_cpeum19_ppo_mismatch", "broken_or_misnumbered"),
    ("cnpp_art365_ife_pgr_aldf", "residual_abolished"),
    ("cnpp_pgr_cjf_live_powers", "residual_abolished"),
    ("cnpp_unindexed_smg_fines_and_sic", "residual_abolished"),
]
assert len(cnpp_findings) == CNPP_FINDINGS and dict(Counter(f["group"] for f in cnpp_findings)) == cnpp_group_counts
# every finding of the logical group is formalized, plus the two paragraph shifts
assert {f["id"] for f in cnpp_findings if f["group"] == "logical_or_procedural"} < set(CNPP_FORMALIZED) <= {f["id"] for f in cnpp_findings}
for f in cnpp_findings:
    assert f["quotes"] and f["title_es"].strip() and f["summary_es"].strip() and f["severity"] in ("high", "medium"), f["id"]
    assert all(q["article_id"] in f["articles"] and q["quote"].strip() for q in f["quotes"]), f["id"]
    assert all(1 <= article_number(a) <= CNPP_ARTICLES for a in f["articles"]), f["id"]
cf = {f["id"].removeprefix("cnpp_"): f for f in cnpp_findings}


def cnpp_quotes(key):
    return [q["quote"] for q in cf[key]["quotes"]]


# art. 476: the two windows of satisfiesArt476Para1 / satisfiesArt476Para2, against the words of the quotes
a476_p1 = re.search(r"adhesionEnd \+ (\d+) ≤ hearingDay ∧ hearingDay ≤ adhesionEnd \+ (\d+)$", cnpp_src, re.M)
a476_p2 = re.search(r"admissionDay ≤ hearingDay ∧ hearingDay ≤ admissionDay \+ (\d+)$", cnpp_src, re.M)
A476_LO, A476_HI, A476_ADMISSION = int(a476_p1.group(1)), int(a476_p1.group(2)), int(a476_p2.group(1))
assert (A476_LO, A476_HI, A476_ADMISSION) == (5, 15, 5)
q476 = cnpp_quotes("art476_disjoint_hearing_windows")
assert "dentro de los cinco y quince días después de que fenezca el término para la adhesión" in q476[0]
assert "dentro de los cinco días después de admitido el recurso" in q476[1]
# art476_hearing_windows_disjoint, re-checked day by day with the admission on day 0
assert not any(
    end + A476_LO <= day <= end + A476_HI and day <= A476_ADMISSION for end in range(1, 120) for day in range(0, 240)
)
# the figure takes the three days of adhesion the module cites from art. 473 as its example
assert "Art. 473 grants 3 days for adhesion" in cnpp_src
A476_ADHESION = 3
a476_from, a476_to = A476_ADHESION + A476_LO, A476_ADHESION + A476_HI
assert (a476_from, a476_to) == (8, 18) and A476_ADMISSION < a476_from

# arts. 82 and 87: deadlineFromOffset with the three-day appeal of art. 471
NOTIF_OFFSET = {82: cnpp_nat("art82EffectOffset"), 87: cnpp_nat("art87EffectOffset")}
assert NOTIF_OFFSET == {82: 1, 87: 0}
assert "notifDay + offset + windowDays" in cnpp_src and "(e.g. 3 days under Art. 471)" in cnpp_src
assert "(3 y 10 días)" in cf["art471_para2_vs_para3"]["summary_es"]
NOTIF_WINDOW = 3
q82, q87 = cnpp_quotes("art82_vs_87_notif_electronica")
assert "surtirán efectos al día siguiente" in q82 and "surtirá efecto el mismo día" in q87
notif_due = {art: off + NOTIF_WINDOW for art, off in NOTIF_OFFSET.items()}
assert notif_due == {82: 4, 87: 3} and notif_due[82] - notif_due[87] == 1

# arts. 239 and 240: the four conditions of VehicleCheck, all of them (release) or any of them (seizure)
VEHICLE_CHECKS = [
    ("noTheftReport", "sin robo", "no tenga reporte de robo"),
    ("noOtherCrimeLink", "sin otro delito", "no esté ligado a otro delito"),
    ("expertExamOpportunity", "peritajes", "oportunidad pericial"),
    ("noFoundedOpposition", "sin oposición", "sin oposición fundada"),
]
assert re.findall(r"^  (\w+) : Bool$", cnpp_src, re.M) == [field for field, _, _ in VEHICLE_CHECKS]
assert "v.noTheftReport && v.noOtherCrimeLink && v.expertExamOpportunity && v.noFoundedOpposition" in cnpp_src
assert "v.noTheftReport || v.noOtherCrimeLink || v.expertExamOpportunity || v.noFoundedOpposition" in cnpp_src
assert all(words in cf["art239_vs_240_inverted_polarity"]["summary_es"] for _, _, words in VEHICLE_CHECKS)
q239, q240 = cnpp_quotes("art239_vs_240_inverted_polarity")
assert "Previo a la entrega del vehículo" in q239 and "podrá ordenar el aseguramiento" in q240
A240_TRIGGER = "alguno de los supuestos anteriores"
assert A240_TRIGGER in q240

# arts. 187 and 192 -> art. 167, and art. 471: cited paragraph against the paragraph that holds the rule
A167_CITED, A167_ACTUAL = cnpp_nat("art187And192CitedParaOf167"), cnpp_nat("art167ActualTaxFracsPara")
A167_FRACS = {A167_ACTUAL: cnpp_nat("art167Para6FracCount"), A167_CITED: cnpp_nat("art167Para7FracCount")}
assert (A167_CITED, A167_ACTUAL) == (7, 6) and A167_FRACS == {6: 3, 7: 0}
assert all("FRACCIONES I, II Y III DEL PÁRRAFO SÉPTIMO DEL ARTÍCULO 167" in q for q in cnpp_quotes("art187_192_para7_shift"))
assert cf["art187_192_para7_shift"]["articles"] == ["article:187", "article:192", "article:167"]
assert "regula la sustitución de prisión preventiva" in cf["art187_192_para7_shift"]["summary_es"]
assert "las tres fracciones fiscales están en el párrafo sexto" in cf["art187_192_para7_shift"]["summary_es"]
assert (cnpp_nat("art471Para5CitedPara"), cnpp_nat("art471ActualAddressPara")) == (2, 3)
assert "en los términos del segundo párrafo del presente artículo" in cnpp_quotes("art471_para2_vs_para3")[0]
# the remaining formalized findings, each against the words of its quotes
assert "def art417ChapterSubject : LegalCapacity := .inimputable" in cnpp_src
assert "def art417Para2LiteralWord : LegalCapacity := .imputable" in cnpp_src
q417 = cnpp_quotes("art417_imputable_inversion")
assert "personas inimputables" in q417[0] and "El solo hecho de ser imputable" in q417[1]
assert "def art337Para1DefenseCost : DiscoveryCostBearer := .defenseAtOwnCost" in cnpp_src
assert "def art337Para3DefenseCost : DiscoveryCostBearer := .ministerioPublicoPays" in cnpp_src
q337 = cnpp_quotes("art337_discovery_cost_contradiction")
assert "a su costa" in q337[0] and "con costo a cargo del Ministerio Público" in q337[1]
assert "def art410Para2Rule : CorporateIndividualizationRule := .onlyGravityOfAct" in cnpp_src
assert "def art422Para2Rule : CorporateIndividualizationRule := .gravityAndCulpability" in cnpp_src
q410 = cnpp_quotes("art410_vs_422_corporate_culpability")
assert "tomando solamente en consideración la gravedad" in q410[0] and "y el grado de culpabilidad correspondiente" in q410[1]

cnpp_cards = [
    {
        "group": CNPP_GROUPS[f["group"]][0],
        "tag": CNPP_GROUPS[f["group"]][1],
        "pill": article_label(f["articles"]),
        "formal": f["id"] in CNPP_FORMALIZED,
        "headline": f["title_es"],
        "body": f["summary_es"],
        "quotes": [(article_label([q["article_id"]]), q["quote"]) for q in f["quotes"]],
        "where": "CNPP, " + article_label(f["articles"]).replace("Arts.", "artículos").replace("Art.", "artículo"),
    }
    for group in CNPP_GROUPS
    for f in cnpp_findings
    if f["group"] == group
]
assert len(cnpp_cards) == CNPP_FINDINGS and sum(c["formal"] for c in cnpp_cards) == len(CNPP_FORMALIZED) == 8
CNPP_DEFAULT = "all"

# ---------------------------------------------------------------------------------------------
# Hallazgo 10: the minimum-wage cascade. MxLaw/SalarioMinimoCascada.lean proves what changes one
# centavo above the minimum wage (overtime_cliff_general_9h_and_12h,
# overtime_cliff_zlfn_hits_5uma_cap_in_2030, fonacot_cap_doubles_above_smg,
# rent_and_infonavit_caps_relax_above_smg, prevision_social_floor_prevents_cliff,
# prevision_social_uma_erosion_2026, workplace_death_indemnity_2026_general_vs_zlfn,
# smg_plus_one_cent_quadruple_shock_2026); reviews/salario_minimo_260_leyes.json classifies every
# live article that still names the minimum wage. The model mirrors the definitions and must
# reproduce every value the kernel proved.
# ---------------------------------------------------------------------------------------------

smc_src = (root / "MxLaw/SalarioMinimoCascada.lean").read_text("utf8")
smc_flat = re.sub(r"\s+", " ", smc_src)
SMC_THEOREMS = re.findall(r"^theorem (\w+)", smc_src, re.M)
assert SMC_THEOREMS == [
    "overtime_smg_fully_exempt", "overtime_above_smg_always_taxable", "overtime_cliff_general_9h_and_12h",
    "overtime_cliff_zlfn_hits_5uma_cap_in_2030", "fonacot_cap_doubles_above_smg", "rent_and_infonavit_caps_relax_above_smg",
    "prevision_social_floor_prevents_cliff", "prevision_social_uma_erosion_2026",
    "workplace_death_indemnity_2026_general_vs_zlfn", "art486_scales_monotone_in_smg", "smg_plus_one_cent_quadruple_shock_2026",
], SMC_THEOREMS
smc_uma, smc_uma_annual, smc_smg, smc_zlfn = (lean_nat(smc_src, n) for n in ("uma2026", "umaAnnual2026", "smgGeneral2026", "smgZlfn2026"))
# the same published figures the payroll and pension modules pin
assert (smc_uma, smc_smg, smc_zlfn) == (uma_daily, smg_daily, pz_z["wage"]) and pz_g["wage"] == smc_smg
smc_month = {"general": 30 * smc_smg, "zlfn": 30 * smc_zlfn}
assert smc_month["general"] == smg_monthly and (money(smc_month["general"]), money(smc_month["zlfn"])) == ("$9,451.20", "$13,226.10")
for body in (
    "def weeklyOvertimePay (dailyWage hours : Nat) : Centavos :=\n  (dailyWage * 2 * hours) / 8",
    "  if isExactSmg then pay else min (pay / 2) (5 * uma2026)",
    "def maxFonacotPct (isExactSmg : Bool) : Nat :=\n  if isExactSmg then 10 else 20",
    "  if salary + prev ≤ cap7 then prev\n  else min prev (max cap1 (cap7 - salary))",
    "def art486Base (smg dailyWage : Nat) : Centavos :=\n  min dailyWage (2 * smg)",
    "  5000 * art486Base smg dailyWage",
    "  1095 * art486Base smg dailyWage",
):
    assert body in smc_src, body


def smc_overtime_pay(daily_wage, hours):
    return daily_wage * 2 * hours // 8


def smc_overtime_taxable(exact, pay):
    return 0 if exact else pay - min(pay // 2, 5 * smc_uma)


def smc_fonacot(exact, monthly_wage):
    return monthly_wage * (10 if exact else 20) // 100


def smc_prevision_exempt(cap7, cap1, salary, prev):
    return prev if salary + prev <= cap7 else min(prev, max(cap1, cap7 - salary))


smc_ot = {
    (zone, hours): {
        "pay0": smc_overtime_pay(wage, hours), "pay1": smc_overtime_pay(wage + 1, hours),
        "taxable": smc_overtime_taxable(False, smc_overtime_pay(wage + 1, hours)),
    }
    for zone, wage in (("general", smc_smg), ("zlfn", smc_zlfn)) for hours in (9, 12)
}
smc_ot_cap = 5 * smc_uma
smc_cap7 = {"uma": 7 * smc_uma_annual, "general": 7 * 365 * smc_smg, "zlfn": 7 * 365 * smc_zlfn}
smc_death = {zone: 5000 * 2 * wage for zone, wage in (("general", smc_smg), ("zlfn", smc_zlfn))}
smc_disability = {zone: 1095 * 2 * wage for zone, wage in (("general", smc_smg), ("zlfn", smc_zlfn))}
SMC_PROVEN = [
    ("weeklyOvertimePay smgGeneral2026 9 = 70884", smc_ot["general", 9]["pay0"]),
    ("weeklyOvertimePay (smgGeneral2026 + 1) 9 = 70886", smc_ot["general", 9]["pay1"]),
    ("overtimeTaxable false (weeklyOvertimePay (smgGeneral2026 + 1) 9) = 35443", smc_ot["general", 9]["taxable"]),
    ("weeklyOvertimePay (smgGeneral2026 + 1) 12 = 94515", smc_ot["general", 12]["pay1"]),
    ("overtimeTaxable false (weeklyOvertimePay (smgGeneral2026 + 1) 12) = 47258", smc_ot["general", 12]["taxable"]),
    ("weeklyOvertimePay (smgZlfn2026 + 1) 12 = 132264", smc_ot["zlfn", 12]["pay1"]),
    ("5 * uma2026 = 58655", smc_ot_cap),
    ("overtimeTaxable false (weeklyOvertimePay (smgZlfn2026 + 1) 12) = 73609", smc_ot["zlfn", 12]["taxable"]),
    ("maxFonacotMonthly true 945120 = 94512", smc_fonacot(True, smc_month["general"])),
    ("maxFonacotMonthly false 945121 = 189024", smc_fonacot(False, smc_month["general"] + 1)),
    ("maxFonacotMonthly true 1322610 = 132261", smc_fonacot(True, smc_month["zlfn"])),
    ("maxFonacotMonthly false 1322611 = 264522", smc_fonacot(False, smc_month["zlfn"] + 1)),
    ("lss36WorkerImss30 false 945121 = 23553", worker_imss(smg_step)),
    ("netPayAfterImss30 true 945120 - netPayAfterImss30 false 945121 = 23552", imss_drop1),
    ("lss168EmployerCeav30 false false (smgGeneral2026 + 1) - lss168EmployerCeav30 false true smgGeneral2026 = 28524", pz_g["jump"][2026]),
    ("lss168EmployerCeav30 true false (smgGeneral2026 + 1) - lss168EmployerCeav30 true true smgGeneral2026 = 57046", pz_g["jump"][2030]),
    ("lss168EmployerCeav30 false false (smgZlfn2026 + 1) - lss168EmployerCeav30 false true smgZlfn2026 = 48062", pz_z["jump"][2026]),
    ("lss168EmployerCeav30 true false (smgZlfn2026 + 1) - lss168EmployerCeav30 true true smgZlfn2026 = 96136", pz_z["jump"][2030]),
    ("cap7Uma = 29956248", smc_cap7["uma"]),
    ("cap7Gen = 80492720", smc_cap7["general"]),
    ("cap7Gen - cap7Uma = 50536472", smc_cap7["general"] - smc_cap7["uma"]),
    ("cap7Zlfn - cap7Uma = 82686037", smc_cap7["zlfn"] - smc_cap7["uma"]),
    ("deathIndemnity smgGeneral2026 (2 * smgGeneral2026) = 315040000", smc_death["general"]),
    ("deathIndemnity smgZlfn2026 (2 * smgZlfn2026) = 440870000", smc_death["zlfn"]),
    ("deathIndemnity smgZlfn2026 (2 * smgZlfn2026) - deathIndemnity smgGeneral2026 (2 * smgGeneral2026) = 125830000", smc_death["zlfn"] - smc_death["general"]),
    ("permanentTotalDisabilityIndemnity smgZlfn2026 (2 * smgZlfn2026) - permanentTotalDisabilityIndemnity smgGeneral2026 (2 * smgGeneral2026) = 27556770",
     smc_disability["zlfn"] - smc_disability["general"]),
]
for statement, value in SMC_PROVEN:
    assert has_statement(smc_flat, statement), statement
    assert value == int(statement.rsplit("= ", 1)[1]), (statement, value)
for statement in (
    "overtimeTaxable true (weeklyOvertimePay smgGeneral2026 9) = 0",
    "overtimeTaxable true (weeklyOvertimePay smgZlfn2026 12) = 0",
    "100 * overtimeTaxable false (weeklyOvertimePay (smgZlfn2026 + 1) 12) > 55 * weeklyOvertimePay (smgZlfn2026 + 1) 12",
    "(∀ w : Nat, 2 * maxFonacotMonthly true w ≤ maxFonacotMonthly false w)",
    "maxRentPct true = 10 ∧ maxRentPct false = 15",
    "infonavitLoanPctCap true = some 20 ∧ infonavitLoanPctCap false = none",
    "∀ cap7 cap1 s₁ s₂ prev : Nat, cap1 ≤ cap7 → s₁ ≤ s₂ → s₁ + previsionSocialExempt cap7 cap1 s₁ prev ≤ s₂ + previsionSocialExempt cap7 cap1 s₂ prev",
    "100 * (cap7Gen - cap7Uma) > 62 * cap7Gen",
):
    assert statement in smc_flat, statement
assert 100 * smc_ot["zlfn", 12]["taxable"] > 55 * smc_ot["zlfn", 12]["pay1"] and smc_ot["zlfn", 12]["pay1"] // 2 > smc_ot_cap
assert 2 * smc_ot["general", 12]["taxable"] in (smc_ot["general", 12]["pay1"], smc_ot["general", 12]["pay1"] + 1)
assert 100 * (smc_cap7["general"] - smc_cap7["uma"]) > 62 * smc_cap7["general"]
# the floor clause, re-checked on the 2026 UMA caps around the seven-unit ceiling
assert all(
    s + smc_prevision_exempt(smc_cap7["uma"], smc_uma_annual, s, prev) <= s + 1 + smc_prevision_exempt(smc_cap7["uma"], smc_uma_annual, s + 1, prev)
    for prev in (1, smc_uma_annual - 1, smc_uma_annual, 2 * smc_uma_annual, smc_cap7["uma"])
    for s in range(smc_cap7["uma"] - prev - 300, smc_cap7["uma"] - prev + 300) if s >= 0
)
# the 12 weekly hours are the ceiling Hallazgo 2 parses from Jornada2027.lean for 2030
assert cuarto[2030] == 12 and literal_66 == 12
SMC_AUDITED = len(re.findall(r"^#print axioms MxLaw\.SalarioMinimoCascada\.", (root / "Audit.lean").read_text("utf8"), re.M))
assert SMC_AUDITED == 8 and len(SMC_THEOREMS) == 11

smg_scan = json.loads((root / "reviews/salario_minimo_260_leyes.json").read_text("utf8"))
smg_entries = smg_scan["entries"]
SMG_ARTICLES, SMG_LAWS = smg_scan["total_articles"], smg_scan["total_laws"]
assert (SMG_ARTICLES, SMG_LAWS) == (938, 260)
assert len(smg_entries) == len({(e["law_id"], e["unit_id"]) for e in smg_entries}) == SMG_ARTICLES
assert len({e["law_id"] for e in smg_entries}) == SMG_LAWS
assert all(e["law_id"] in laws and laws[e["law_id"]]["level"] == e["level"] and e["quote"] for e in smg_entries)
# display order: what still follows the wage, what collides with the UMA, what the UMA replaced,
# procedural thresholds, and plain mentions
SMG_CATEGORIES = [
    ("active_smg_wage_or_benefit", "sage", "Sí siguen al salario mínimo",
     "Salarios, prestaciones, cuotas y pensiones que suben cuando la CONASAMI fija el salario"),
    ("smg_vs_uma_tax_or_social_cap", "ochre", "Topes fiscales y sociales en disputa",
     "Exenciones y topes escritos en salarios mínimos que hoy se calculan en UMA"),
    ("obsolete_smg_fine_or_fee_post_2016", "stone", "Multas y tarifas obsoletas",
     "Sanciones, derechos y tarifas que desde 2016 se leen en UMA"),
    ("procedural_threshold_or_jurisdiction", "blue", "Umbrales procesales y daño civil",
     "Cuantías de juicio, competencia, fianzas e indemnizaciones civiles"),
    ("definitional_or_institutional", "plain", "Menciones institucionales",
     "Definiciones y reglas sobre la CONASAMI y la fijación del salario"),
]
assert {c[0] for c in SMG_CATEGORIES} == set(smg_scan["counts_by_category"]) and len(SMG_CATEGORIES) == 5
smg_rows = []
for key, tint, name, what in SMG_CATEGORIES:
    by_level = Counter(e["level"] for e in smg_entries if e["category"] == key)
    n = smg_scan["counts_by_category"][key]
    assert (by_level["federal"], by_level["estatal"]) == (smg_scan["federal_counts_by_category"][key], smg_scan["state_counts_by_category"][key])
    assert n == sum(by_level.values())
    tenths = (1000 * n + SMG_ARTICLES // 2) // SMG_ARTICLES
    smg_rows.append({"key": key, "tint": tint, "name": name, "what": what, "n": n, "federal": by_level["federal"],
                     "state": by_level["estatal"], "pct": f"{tenths // 10}.{tenths % 10}", "tenths": tenths})
assert [(r["n"], r["pct"]) for r in smg_rows] == [(108, "11.5"), (99, "10.6"), (475, "50.6"), (201, "21.4"), (55, "5.9")]
assert sum(r["n"] for r in smg_rows) == SMG_ARTICLES and sum(r["tenths"] for r in smg_rows) == 1000
smg_confidence = Counter(e["confidence"] for e in smg_entries)
assert set(smg_confidence) == {"high", "medium"}
smg_active = smg_rows[0]
# federal laws with articles that still follow the wage, most articles first
SMG_LAW_NAMES = {
    "reforma-laboral": "Ley Federal del Trabajo",
    "lss": "Ley del Seguro Social",
    "racerf": "Reglamento de afiliación y recaudación del IMSS",
    "ley-reglamentaria-de-la-fraccion-xiii-bis-del-apartado-b-del-articulo-123-de-la": "Ley reglamentaria del 123-B, fr. XIII bis (banca)",
    "codigo-civil-federal": "Código Civil Federal",
    "cpeum": "Constitución federal",
    "codigo-nacional-de-procedimientos-civiles-y-familiares": "Código Nacional de Procedimientos Civiles y Familiares",
    "ley-federal-de-los-trabajadores-al-servicio-del-estado-reglamentaria-del-apartad": "Ley Federal de los Trabajadores al Servicio del Estado",
    "ley-del-instituto-de-seguridad-social-para-las-fuerzas-armadas-mexicanas": "Ley del ISSFAM",
    "lissste": "Ley del ISSSTE",
    "lisr": "Ley del ISR",
    "rlisr": "Reglamento de la Ley del ISR",
    "reglamento-ley-migracion": "Reglamento de la Ley de Migración",
}
smg_fed_units = defaultdict(list)
for e in smg_entries:
    if e["category"] == smg_active["key"] and e["level"] == "federal":
        smg_fed_units[e["law_id"]].append(e["unit_id"].removeprefix("article:"))
assert set(smg_fed_units) == set(SMG_LAW_NAMES) and sum(len(u) for u in smg_fed_units.values()) == smg_active["federal"] == 39
smg_fed_laws = [
    {"name": SMG_LAW_NAMES[law_id], "n": len(smg_fed_units[law_id]),
     "meta": f"{len(units)} artículos" if len(units) > 2 else ("arts. " if len(units) == 2 else "art. ") + " y ".join(sorted(units, key=int))}
    for law_id, units in ((law_id, smg_fed_units[law_id]) for law_id in SMG_LAW_NAMES)
]
assert [r["n"] for r in smg_fed_laws] == [16, 6, 4, 3, 2, 1, 1, 1, 1, 1, 1, 1, 1]
assert [r["meta"] for r in smg_fed_laws[4:8]] == ["arts. 311 y 2192", "art. 123", "art. 564", "art. 32"]
smg_state_active_laws = len({e["law_id"] for e in smg_entries if e["category"] == smg_active["key"] and e["level"] == "estatal"})

# ---------------------------------------------------------------------------------------------
# Corpus of Lean modules and edition notes
# ---------------------------------------------------------------------------------------------

STATUTORY_MODULES = [
    "Jornada2027", "IsrTarifas", "ImssNomina2026", "Resico", "AguinaldoPtu2026", "LiquidacionLft", "Art54Pluris", "CffArt81_82",
    "PensionesLss2030", "SalarioMinimoCascada",
]
JURISPRUDENCE_MODULES = ["ErrorDeSaltoScjn", "JurisprudenciaLaboral"]
LINTER_MODULES = ["BillLinter"]
AUDIT_MODULES = ["CpeumAuditoria", "AmparoAuditoria", "CnppAuditoria"]
PATCH_MODULES = ["ParchesVerificados"]
# in the order MxLaw.lean imports them: the newest modules come last (v13 adds SalarioMinimoCascada after Mutation)
FORMAL_MODULES = (
    STATUTORY_MODULES[:8] + JURISPRUDENCE_MODULES + LINTER_MODULES + AUDIT_MODULES[:1] + STATUTORY_MODULES[8:9] + AUDIT_MODULES[1:]
    + PATCH_MODULES + STATUTORY_MODULES[9:]
)
for module in FORMAL_MODULES:
    # prose in backticks may name the tactic or the placeholder; the proofs may not use either
    code = re.sub(r"`[^`\n]*`", "", (root / f"MxLaw/{module}.lean").read_text("utf8"))
    assert not re.search(r"\bsorry\b", code) and not re.search(r"\bnative_decide\b", code), module
n_modules = len(list((root / "MxLaw").rglob("*.lean")))
# one generated module per law, the shared Basic module, the ten statutory analyses, the two of
# jurisprudence, the bill linter, the audits of the Constitution, the Ley de Amparo and the CNPP, and
# the verified patch proposals
assert (len(STATUTORY_MODULES), len(JURISPRUDENCE_MODULES), len(LINTER_MODULES), len(AUDIT_MODULES), len(PATCH_MODULES)) == (10, 2, 1, 3, 1)
assert len(FORMAL_MODULES) == len(set(FORMAL_MODULES)) == 17
assert FORMAL_MODULES[-5:] == ["PensionesLss2030", "AmparoAuditoria", "CnppAuditoria", "ParchesVerificados", "SalarioMinimoCascada"]
# v12: MxLaw/Mutation.lean holds the negative tests of the checker; with Basic and the seventeen analyses
# it makes 19 hand-written modules, listed here in import order
TEST_MODULES = ["Mutation"]
HAND_MODULES = ["Basic"] + FORMAL_MODULES[:-1] + TEST_MODULES + FORMAL_MODULES[-1:]
mutation_src = (root / "MxLaw/Mutation.lean").read_text("utf8")
mutation_code = re.sub(r"`[^`\n]*`", "", mutation_src)
assert not re.search(r"\bsorry\b", mutation_code) and not re.search(r"\bnative_decide\b", mutation_code)
MUTATION_TESTS = re.findall(r"^theorem (mutation_\w+)", mutation_src, re.M)
assert len(MUTATION_TESTS) == len(set(MUTATION_TESTS)) == 8 and "theorem baseline_is_clean" in mutation_src, MUTATION_TESTS
assert n_modules == summary["laws"] + len(HAND_MODULES) == 777 and len(HAND_MODULES) == 19, n_modules
imports = re.findall(r"^import MxLaw\.(\S+)$", (root / "MxLaw.lean").read_text("utf8"), re.M)
assert imports[: len(HAND_MODULES)] == HAND_MODULES, imports[:20]
assert len(imports) == n_modules and all(m.startswith("Gen.L_") for m in imports[len(HAND_MODULES):])
# Audit.lean prints the axioms of the headline theorems of every hand-written module; tools/audit.sh
# fails on anything beyond Lean's three standard axioms. The page describes that check, it does not run it.
audit_src = (root / "Audit.lean").read_text("utf8")
assert re.findall(r"^import MxLaw\.(\S+)$", audit_src, re.M) == HAND_MODULES
AUDIT_THEOREMS = len(re.findall(r"^#print axioms ", audit_src, re.M))
assert AUDIT_THEOREMS == 77, AUDIT_THEOREMS
assert AUDIT_THEOREMS >= len(HAND_MODULES) and all(f"#print axioms MxLaw.Mutation.{t}" in audit_src for t in MUTATION_TESTS)
STANDARD_AXIOMS = ["propext", "Classical.choice", "Quot.sound"]
audit_sh = (root / "tools/audit.sh").read_text("utf8")
assert "lean Audit.lean" in audit_sh and all(a in audit_sh and a in audit_src for a in STANDARD_AXIOMS)
lean_version = re.fullmatch(r"leanprover/lean4:v(\d+\.\d+\.\d+)", (root / "lean-toolchain").read_text("utf8").strip()).group(1)
assert lean_version == "4.36.0", lean_version

# Complementary UMA desindexación scan (live articles referencing «veces/días de salario mínimo»).
uma_audit = json.loads((root / "reviews/uma_desindexacion_audit.json").read_text("utf8"))
UMA_SCAN_ARTICLES = uma_audit["active_articles"]
UMA_SCAN_LAWS = uma_audit["laws_affected"]
UMA_SCAN_FEDERAL, UMA_SCAN_STATE = uma_audit["federal_laws"], uma_audit["state_codes"]
assert (UMA_SCAN_ARTICLES, UMA_SCAN_LAWS, UMA_SCAN_FEDERAL, UMA_SCAN_STATE) == (550, 158, 92, 66), (UMA_SCAN_ARTICLES, UMA_SCAN_LAWS)
assert UMA_SCAN_FEDERAL + UMA_SCAN_STATE == UMA_SCAN_LAWS and f"{summary['laws']}-law snapshot" in uma_audit["note"]

# Complementary scan: live articles that still name abolished federal bodies or the abrogated 1934
# procedural code (reviews/zombie_organs_audit.json). Transitory decrees generally redirect these
# mentions to successor bodies, so this counts un-updated text, not invalid provisions.
organs_audit = json.loads((root / "reviews/zombie_organs_audit.json").read_text("utf8"))
# this scan was triaged on the earlier 587-law snapshot (its base commit predates the 758-law pin) and
# is labelled as such on the page
assert organs_audit["base_commit"] == "a0ff5837f796c6f241fb40e164b31f0f5b206db9" != level0["base_commit"]
ORG_SCAN_LAWS = 587
assert ORG_SCAN_LAWS < summary["laws"]
organ_refs = organs_audit["live_references"]
ORGAN_NAMES = {
    "pgr": ("PGR", "Procuraduría General de la República"),
    "cofece": ("COFECE", "Comisión Federal de Competencia Económica"),
    "cfpp_1934": ("CFPP de 1934", "Código Federal de Procedimientos Penales, abrogado"),
    "coneval": ("CONEVAL", "Consejo Nacional de Evaluación de la Política de Desarrollo Social"),
    "ift": ("IFT", "Instituto Federal de Telecomunicaciones"),
    "inai": ("INAI", "Instituto Nacional de Transparencia, Acceso a la Información y Protección de Datos Personales"),
    "policia_federal": ("Policía Federal", ""),
}
assert set(organs_audit["by_entity"]) == set(ORGAN_NAMES) == {r["entity_key"] for r in organ_refs}
organ_counts = {k: v["live_zombie_reference"] for k, v in organs_audit["by_entity"].items()}
for key, entity in organs_audit["by_entity"].items():
    rows = [r for r in organ_refs if r["entity_key"] == key]
    assert len(rows) == entity["live_zombie_reference"] and len({r["law_id"] for r in rows}) == entity["distinct_live_laws"], key
    assert entity["false_positive"] == 0, key
ORGAN_TOTAL = organs_audit["category_counts"]["live_zombie_reference"]
ORGAN_LAWS = organs_audit["distinct_live_laws_affected"]
assert ORGAN_TOTAL == len(organ_refs) == sum(organ_counts.values()) == 162
assert ORGAN_LAWS == len({r["law_id"] for r in organ_refs}) == 79
assert organ_counts == {"pgr": 41, "cofece": 38, "cfpp_1934": 27, "coneval": 22, "ift": 12, "inai": 12, "policia_federal": 10}
assert organs_audit["total_rows_triaged"] == sum(organs_audit["category_counts"].values()) == 232
ORGAN_EXCLUDED_ABROGATED = organs_audit["category_counts"]["abrogated_parent_law"]
ORGAN_EXCLUDED_HISTORICAL = organs_audit["category_counts"]["historical_or_transitory"]
assert (ORGAN_EXCLUDED_ABROGATED, ORGAN_EXCLUDED_HISTORICAL) == (66, 4)
assert "be read as referring to their successor agencies" in organs_audit["legal_caveat"]
assert "not legal invalidity" in organs_audit["legal_caveat"]
organ_rows = [
    {"key": k, "n": n, "short": ORGAN_NAMES[k][0], "full": ORGAN_NAMES[k][1]}
    for k, n in sorted(organ_counts.items(), key=lambda kv: (-kv[1], ORGAN_NAMES[kv[0]][0]))
]
assert [r["short"] for r in organ_rows] == ["PGR", "COFECE", "CFPP de 1934", "CONEVAL", "IFT", "INAI", "Policía Federal"]

# Complementary scan on the current corpus: live articles that still cite, by name, federal laws that
# were abrogated (reviews/zombie_laws_audit.json). Like the bodies above, this counts un-updated text.
zl_audit = json.loads((root / "reviews/zombie_laws_audit.json").read_text("utf8"))
zl_laws = sorted(zl_audit["laws"], key=lambda r: (-r["live_articles"], -r["live_laws"], r["key"]))
ZL_TRACKED, ZL_ARTICLES, ZL_LAWS = zl_audit["total_abrogated_laws_tracked"], zl_audit["total_live_articles"], zl_audit["total_distinct_live_laws"]
assert ZL_TRACKED == len(zl_laws) == len({r["key"] for r in zl_laws}) == 16
assert ZL_ARTICLES == sum(r["live_articles"] for r in zl_laws) == summary["zombie_law_active_articles"] == 520
assert ZL_LAWS == summary["zombie_law_distinct_laws"] == 186 and max(r["live_laws"] for r in zl_laws) <= ZL_LAWS
assert all(r["live_laws"] == r["live_federal_laws"] + r["live_state_laws"] <= r["live_articles"] for r in zl_laws)
ZL_ORPHAN_ARTICLES, ZL_ORPHAN_REGS = zl_audit["total_orphan_reglamento_articles"], len(zl_audit["orphan_reglamentos"])
assert ZL_ORPHAN_ARTICLES == sum(r["orphan_reglamento_articles"] for r in zl_laws) == 21 and ZL_ORPHAN_REGS == 3
assert set(zl_audit["orphan_reglamentos"]) == {x for r in zl_laws for x in r["orphan_reglamentos"]} <= set(laws)
ZL_TOP = zl_laws[:8]
assert [(r["key"], r["live_articles"], r["live_laws"]) for r in ZL_TOP] == [
    ("lfmn", 112, 44), ("lftaipg", 96, 54), ("lfrasp", 91, 63), ("cfpp", 41, 20),
    ("lftaip_2016", 32, 20), ("lh_2014", 32, 13), ("lrspbc", 23, 4), ("cofipe", 22, 8)]
ZL_TOP_ARTICLES = sum(r["live_articles"] for r in ZL_TOP)
MONTHS_SHORT = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]


def zl_row(r):
    y, m, d = (int(x) for x in re.match(r"(\d{4})-(\d{2})-(\d{2})", r["abrogation_dof"]).groups())
    return {
        # the audit tags two names with the year of abrogation and one with its acronym
        "name": re.sub(r"\s*\([^)]*\)$", "", r["abrogated_law"]),
        "date": f"{d} {MONTHS_SHORT[m - 1]} {y}",
        "replacement": r["replacement"],
        "articles": r["live_articles"],
        "laws": r["live_laws"],
    }


zl_rows = [zl_row(r) for r in ZL_TOP]
assert len({r["name"] for r in zl_rows}) == len(zl_rows)

# Article numbers that appear twice in one law (faults/duplicate_keys.csv), each read against the
# official text (reviews/duplicate_keys_audit.json): real duplicates in the gazette, or capture artifacts.
dup_audit = json.loads((root / "reviews/duplicate_keys_audit.json").read_text("utf8"))
dup_confirmed = [e for e in dup_audit["entries"] if e["verdict"] == "confirmed_gazette_duplicate"]
DUP_TOTAL, DUP_CONFIRMED, DUP_ARTIFACTS = dup_audit["total_duplicate_keys"], len(dup_confirmed), dup_audit["parser_or_capture_artifacts"]
assert DUP_TOTAL == len(dup_audit["entries"]) == summary["duplicate_keys"] == len(read_csv("faults/duplicate_keys.csv")) == 47
assert DUP_CONFIRMED == dup_audit["confirmed_gazette_duplicates"] == summary["confirmed_gazette_duplicates"] == 36
assert DUP_CONFIRMED + DUP_ARTIFACTS == DUP_TOTAL and Counter(e["verdict"] for e in dup_audit["entries"]) == {
    "confirmed_gazette_duplicate": 36, "parser_or_capture_artifact": 11}
DUP_LAWS = len({e["law_id"] for e in dup_confirmed})
assert DUP_LAWS == 18 and all(laws[e["law_id"]]["level"] == "estatal" for e in dup_confirmed)
assert len({e["law_id"] for e in dup_audit["entries"]}) == 27
# the two examples the page names, with the subjects the audit read in the official text
for law_id, key, needles in [
    ("colima-codigo-penal", "275-bis", ("archivos", "lesiones a policías")),
    ("quintana-roo-codigo-penal", "179-quater", ("sustracción de animal de compañía", "uso indebido de suelo")),
]:
    (dup,) = [e for e in dup_confirmed if (e["law_id"], e["article_key"]) == (law_id, key)]
    assert dup["confidence"] == "high" and all(n in dup["note_es"] for n in needles), (law_id, dup["note_es"])

# (law, unit, entity) of each highlight card, the body it names and how the page cites the article
ORGAN_HIGHLIGHTS = [
    ("codigo-penal-federal", "article:254-bis", "cofece", "COFECE e IFT", "Código Penal Federal, artículo 254 bis"),
    ("cff", "article:69", "cofece", "COFECE e IFT", "Código Fiscal de la Federación, artículo 69"),
    ("lamp", "article:107", "cofece", "COFECE e IFT", "Ley de Amparo, artículo 107"),
    ("lfce", "article:138", "ift", "IFT", "Ley Federal de Competencia Económica, artículo 138"),
    ("cnpp", "article:291", "pgr", "PGR", "Código Nacional de Procedimientos Penales, artículo 291"),
    ("lgs", "article:480", "cfpp_1934", "CFPP de 1934", "Ley General de Salud, artículo 480"),
]
organ_cards = []
for law_id, unit_id, entity, tag, where in ORGAN_HIGHLIGHTS:
    (ref,) = [r for r in organ_refs if (r["law_id"], r["unit_id"], r["entity_key"]) == (law_id, unit_id, entity)]
    assert ref["level"] == "federal" and ref["confidence"] == "high" and law_id in laws, ref
    if "e IFT" in tag:
        # these three articles name both bodies: the scan holds a second row for the IFT
        assert any((r["law_id"], r["unit_id"], r["entity_key"]) == (law_id, unit_id, "ift") for r in organ_refs), law_id
    organ_cards.append({"tag": tag, "where": where, "quote": ref["evidence_quote"].strip()})

# ---------------------------------------------------------------------------------------------
# Propuestas de ley: reviews/parches_legislativos.json holds the twenty-five proposals (fifteen one-answer
# corrections, ten design choices with two options each) and MxLaw/ParchesVerificados.lean the eleven
# theorems about them. Both files must agree on the inventory; the before/after figures are recomputed
# here from the Lean definitions and matched against the statements the kernel checked.
# ---------------------------------------------------------------------------------------------

parches_src = (root / "MxLaw/ParchesVerificados.lean").read_text("utf8")
parches = json.loads((root / "reviews/parches_legislativos.json").read_text("utf8"))

PARCHES_THEOREMS = [
    "parches_inventory", "subsidio_phaseout_eliminates_cliff", "resico_marginal_eliminates_all_cliffs",
    "lss168_reanchored_bands_all_reachable", "cff82_after_repeal_zero_orphans", "cnpp_art240_negation_fix",
    "cnpp_art476_single_window_nonempty", "cpeum_art100_tdj_recusal_fix_iff", "lss_art36_phaseout_eliminates_cliff",
    "aguinaldo_and_zlfn_uma_patches_verified", "lisr151_and_issste_cap_restoration_verified",
]
assert len(PARCHES_THEOREMS) == 11
assert re.findall(r"^theorem (\w+) :", parches_src, re.M) == PARCHES_THEOREMS
parches_code = re.sub(r"`[^`\n]*`", "", parches_src)
assert not re.search(r"\bsorry\b", parches_code) and not re.search(r"\bnative_decide\b", parches_code)
PR_SUBGROUPS = {"citas_rotas": "Cita rota", "polaridad_y_erratas": "Polaridad y errata", "sanciones_y_organos": "Órgano o multa"}
pr_inventory = {
    name: lean_nat(parches_src, name)
    for name in ("hygienePatchCount", "citasRotasPatches", "designAlternativeCount", "totalProposalsCount",
                 "polaridadErratasPatches", "sancionesOrganosPatches")
}
assert list(pr_inventory.values()) == [15, 5, 10, 25, 4, 6], pr_inventory
assert (parches["hygiene_count"], parches["alternatives_count"], parches["total_proposals"]) == (15, 10, 25)
assert parches["hygiene_by_subgroup"] == dict(zip(PR_SUBGROUPS, (5, 4, 6)))
assert parches["proposals_by_law_group"] == {"cnpp": 8, "lisr": 5, "lamp": 4, "cpeum": 3, "lss": 3, "cff": 1, "uma": 1}
pr_hygiene, pr_alternatives = parches["hygiene_patches"], parches["design_alternatives"]
assert all(p["tier"] == "higiene_univoca" for p in pr_hygiene) and all(p["tier"] == "alternativa_diseno" for p in pr_alternatives)
PR_HYGIENE, PR_ALTERNATIVES, PR_TOTAL = len(pr_hygiene), len(pr_alternatives), len(pr_hygiene) + len(pr_alternatives)
assert (PR_HYGIENE, PR_ALTERNATIVES, PR_TOTAL) == (15, 10, 25)
assert Counter(p["subgroup"] for p in pr_hygiene) == parches["hygiene_by_subgroup"]
assert len({p["id"] for p in pr_hygiene + pr_alternatives}) == PR_TOTAL
assert all(isinstance(p["lean_verified"], bool) and p["lean_verified"] == (p["lean_ref"] is not None) for p in pr_hygiene)
assert all(all(p.get(k) for k in ("texto_vigente_ref", "texto_vigente", "redaccion_opcion_a", "redaccion_opcion_b")) for p in pr_alternatives)
# a proposal that cites this module must cite one of its eleven theorems
pr_refs = [p["lean_ref"] for p in pr_hygiene + pr_alternatives if p.get("lean_ref")]
assert all(re.fullmatch(r"MxLaw\.\w+\.\w+", ref) for ref in pr_refs), pr_refs
assert all(ref.rsplit(".", 1)[1] in PARCHES_THEOREMS for ref in pr_refs if ref.startswith("MxLaw.ParchesVerificados.")), pr_refs
assert all(p["lean_ref"].startswith("MxLaw.ParchesVerificados.") for p in pr_alternatives)
for ref in pr_refs:
    module, theorem = ref.split(".")[1:]
    assert module in FORMAL_MODULES and f"theorem {theorem}" in (root / f"MxLaw/{module}.lean").read_text("utf8"), ref

# filter order (most proposals first) and short names of the seven law groups; the long label of each
# group comes from the JSON
PR_LAWS = [
    ("cnpp", "CNPP"), ("lisr", "ISR y Subsidio"), ("lamp", "Ley de Amparo"), ("cpeum", "Constitución"),
    ("lss", "Seguridad social · LSS e ISSSTE"), ("cff", "Código Fiscal"), ("uma", f"Desindexación UMA · {UMA_SCAN_LAWS} leyes"),
]
pr_groups = {key: {"short": short, "hygiene": [], "alternatives": []} for key, short in PR_LAWS}
for p in pr_hygiene:
    pr_groups[p["law_group"]]["hygiene"].append(p)
for p in pr_alternatives:
    pr_groups[p["law_group"]]["alternatives"].append(p)
for key, g in pr_groups.items():
    (g["label"],) = {p["law_group_label"] for p in g["hygiene"] + g["alternatives"]}
    assert len(g["hygiene"]) + len(g["alternatives"]) == parches["proposals_by_law_group"][key], key
assert [(len(g["hygiene"]), len(g["alternatives"])) for g in pr_groups.values()] == [(7, 1), (0, 5), (4, 0), (2, 1), (0, 3), (1, 0), (1, 0)]
assert [g["label"] for g in pr_groups.values()] == [
    "CNPP", "ISR y Subsidio", "Ley de Amparo", "Constitución (CPEUM)", "Seguridad social (LSS e ISSSTE)", "Código Fiscal (CFF)",
    f"Desindexación UMA ({UMA_SCAN_LAWS} leyes)"]
pr_sizes = [len(g["hygiene"]) + len(g["alternatives"]) for g in pr_groups.values()]
assert pr_sizes == sorted(pr_sizes, reverse=True) == [8, 5, 4, 3, 3, 1, 1] and set(pr_groups) == set(parches["proposals_by_law_group"])
# the one proposal that spans many laws quotes a single example article and carries the totals of the UMA scan
(pr_uma,) = pr_groups["uma"]["hygiene"]
assert (pr_uma["law_id"], pr_uma["articles"]) == ("lgs", ["article:421"])
assert f"{UMA_SCAN_ARTICLES} artículos" in pr_uma["title_es"] and f"{UMA_SCAN_LAWS} leyes" in pr_uma["law_name"]
assert f"({UMA_SCAN_FEDERAL} leyes federales y {UMA_SCAN_STATE} leyes estatales)" in pr_uma["title_es"]
assert f"{UMA_SCAN_ARTICLES} artículos vigentes en {UMA_SCAN_LAWS} ordenamientos" in pr_uma["rationale_es"]

# Before and after, view 1: the 2026 subsidio as a linear phase-out (ParchesVerificados, section 2)
phaseout_width = lean_nat(parches_src, "phaseoutWidth")
assert "def subsidyPhaseoutEnd : Nat := MxLaw.IsrTarifas.subsidyLimit2026 + phaseoutWidth" in parches_src
phaseout_end = subsidy_limit + phaseout_width
assert (phaseout_width, phaseout_end) == (150000, 1299266) and f"{phaseout_end} ≤ g" in parches_src
for definition in (
    "  if g ≤ MxLaw.IsrTarifas.subsidyLimit2026 then\n    MxLaw.IsrTarifas.flatSubsidy2026\n  else if g < subsidyPhaseoutEnd then\n"
    "    (MxLaw.IsrTarifas.flatSubsidy2026 * (subsidyPhaseoutEnd - g)) / phaseoutWidth\n  else\n    0\n",
    "def netIsrWithPhaseout (g : Nat) : Nat :=\n  MxLaw.IsrTarifas.grossIsrCentavos g - subsidyPhaseout2026 g\n",
    "def netPayWithPhaseout (g : Nat) : Nat :=\n  g - netIsrWithPhaseout g\n",
):
    assert definition in parches_src, definition


def subsidy_phaseout(g):
    if g <= subsidy_limit:
        return flat_subsidy
    return flat_subsidy * (phaseout_end - g) // phaseout_width if g < phaseout_end else 0


def net_pay_phaseout(g):
    return g - max(isr_tariff(g) - subsidy_phaseout(g), 0)


for statement, value in (
    (f"MxLaw.IsrTarifas.netPayWithSubsidy {subsidy_limit} = 1113690", net_pay(subsidy_limit)),
    (f"MxLaw.IsrTarifas.netPayWithSubsidy {step_gross} = 1060126", net_pay(step_gross)),
    (f"netPayWithPhaseout {subsidy_limit} = 1113690", net_pay_phaseout(subsidy_limit)),
    (f"netPayWithPhaseout {step_gross} = 1113690", net_pay_phaseout(step_gross)),
):
    assert has_statement(parches_src, statement), statement
    assert value == int(statement.rsplit("= ", 1)[1]), (statement, value)
assert f"(∀ g : Nat, {subsidy_limit} ≤ g → netPayWithPhaseout {subsidy_limit} ≤ netPayWithPhaseout g)" in parches_src
assert "(∀ g₁ g₂ : Nat, 1000000 ≤ g₁ → g₁ + 2 ≤ g₂ → g₂ ≤ 1400000 →\n      netPayWithPhaseout g₁ ≤ netPayWithPhaseout g₂)" in parches_src
PH_LO, PH_HI = 1000000, 1400000
# the window the chart draws, centavo by centavo: no gross from the limit up nets less than the limit
BA_SUB_X0, BA_SUB_X1 = 1080000, 1340000
assert PH_LO <= BA_SUB_X0 < subsidy_limit < first_break_even < phaseout_end < BA_SUB_X1 <= PH_HI
assert min(net_pay_phaseout(g) for g in range(subsidy_limit, BA_SUB_X1 + 1)) == net_pay(subsidy_limit)
assert all(net_pay_phaseout(g) == net_pay(g) for g in (BA_SUB_X0, subsidy_limit, phaseout_end, BA_SUB_X1))
assert (cliff_drop, dead_zone, net_pay_phaseout(step_gross) - net_pay_phaseout(subsidy_limit)) == (53564, 60103, 0)
assert (money(phaseout_width), money(phaseout_end)) == ("$1,500.00", "$12,992.66")
# the tariff changes bracket inside the window: each curve is straight on both sides of that centavo
(ba_kink,) = [b["upper"] for b in isr_brackets if b["upper"] is not None and BA_SUB_X0 < b["upper"] < BA_SUB_X1]
assert step_gross < ba_kink < phaseout_end


def ba_point(g, f):
    return {"g": g, "net": f(g)}


# Before and after, view 2: the employer's absorption of the worker quota at the minimum wage (LSS art. 36)
# fading over 500 pesos instead of ending on one centavo (ParchesVerificados, section 9)
lss36_width = lean_nat(parches_src, "lss36PhaseoutWidth")
assert "def lss36PhaseoutEnd : Nat := MxLaw.ImssNomina2026.smgMonthly30 + lss36PhaseoutWidth" in parches_src
lss36_end = smg_monthly + lss36_width
assert (lss36_width, lss36_end) == (50000, 995120)
assert "lss36PhaseoutWidth = 50000 := rfl" in parches_src and "lss36PhaseoutEnd = 995120 := rfl" in parches_src
for definition in (
    "def workerImssWithLss36Phaseout (g : Nat) : Nat :=\n  if g ≤ MxLaw.ImssNomina2026.smgMonthly30 then\n    0\n"
    "  else if g < lss36PhaseoutEnd then\n    (MxLaw.ImssNomina2026.workerImssMonthlyFromGross g *\n"
    "      (g - MxLaw.ImssNomina2026.smgMonthly30)) / lss36PhaseoutWidth\n  else\n"
    "    MxLaw.ImssNomina2026.workerImssMonthlyFromGross g\n",
    "def realNetPayWithLss36Phaseout (g : Nat) : Nat :=\n"
    "  g - MxLaw.IsrTarifas.netIsrWithSubsidy g - workerImssWithLss36Phaseout g\n",
):
    assert definition in parches_src, definition


def worker_imss_lss36(g):
    if g <= smg_monthly:
        return 0
    return worker_imss(g) * (g - smg_monthly) // lss36_width if g < lss36_end else worker_imss(g)


def real_net_lss36(g):
    return g - isr_withheld(g) - worker_imss_lss36(g)


for statement, value in (
    (f"MxLaw.ImssNomina2026.realNetPayMonthly {smg_monthly} = 931755", real_net(smg_monthly)),
    (f"MxLaw.ImssNomina2026.realNetPayMonthly {smg_step} = 908203", real_net(smg_step)),
    (f"realNetPayWithLss36Phaseout {smg_monthly} = 931755", real_net_lss36(smg_monthly)),
    (f"realNetPayWithLss36Phaseout {smg_step} = 931756", real_net_lss36(smg_step)),
):
    assert has_statement(parches_src, statement), statement
    assert value == int(statement.rsplit("= ", 1)[1]), (statement, value)
L36_LO, L36_HI = smg_monthly, subsidy_limit
for statement in (
    f"(∀ g : Nat, {L36_LO} ≤ g → g ≤ {L36_HI} → 931755 ≤ realNetPayWithLss36Phaseout g)",
    f"(∀ g₁ g₂ : Nat, {L36_LO} ≤ g₁ → g₁ + 4 ≤ g₂ → g₂ ≤ {L36_HI} →\n      realNetPayWithLss36Phaseout g₁ ≤ realNetPayWithLss36Phaseout g₂)",
    f"(∀ g₁ g₂ : Nat, {L36_LO} ≤ g₁ → g₁ ≤ g₂ → g₂ ≤ {L36_HI} →\n      realNetPayWithLss36Phaseout g₁ ≤ realNetPayWithLss36Phaseout g₂ + 2)",
):
    assert statement in parches_src, statement
# the same three claims re-checked centavo by centavo against the model, over the whole range of the theorem
l36_nets = [real_net_lss36(g) for g in range(L36_LO, L36_HI + 1)]
assert min(l36_nets) == l36_nets[0] == real_net(smg_monthly)
l36_peaks = list(itertools.accumulate(l36_nets, max))
assert all(net + 2 >= peak for net, peak in zip(l36_nets, l36_peaks))
assert all(net >= peak for net, peak in zip(l36_nets[4:], l36_peaks))
BA_L36_X0, BA_L36_X1 = 920000, 1020000
assert BA_L36_X0 < smg_monthly < imss_be1 < lss36_end < BA_L36_X1 <= L36_HI
assert all(real_net_lss36(g) == real_net(g) for g in (BA_L36_X0, smg_monthly, lss36_end, BA_L36_X1))
assert all(real_net_lss36(g) > real_net(g) for g in range(smg_step, lss36_end))
assert (imss_drop1, imss_dead1, real_net_lss36(smg_step) - real_net_lss36(smg_monthly)) == (23552, 27187, 1)
assert (money(lss36_width), money(lss36_end), money(imss_be1)) == ("$500.00", "$9,951.20", "$9,723.08")
# current law is straight on each side of the gross where the contribution base crosses three UMA
(l36_kink,) = [g for g in range(lss36_end, BA_L36_X1) if sbc_monthly(g) <= three_uma_monthly < sbc_monthly(g + 1)]
assert not any(BA_L36_X0 < b["upper"] < BA_L36_X1 for b in isr_brackets if b["upper"] is not None)
# the proposed curve bends (a quota that grows, times a share that grows): sampled every 25 pesos
L36_STEP = 2500
l36_curve = [ba_point(g, real_net_lss36) for g in range(smg_monthly, lss36_end + 1, L36_STEP)]
assert l36_curve[-1]["g"] == lss36_end and all(a["net"] < b["net"] for a, b in zip(l36_curve, l36_curve[1:]))

# Before and after, view 3: the annual RESICO rates applied to the excess of each band (section 3)
RM_BANDS = re.findall(r"if g ≤ (\d+) then\n    (?:(\d+) \+ )?\(\(?g(?: - (\d+)\))? \* (\d+)\) / 10000", parches_src)
RM_TOP = re.search(r"  else\n    (\d+) \+ \(\(g - (\d+)\) \* (\d+)\) / 10000\n\ndef resicoAnnualMarginalNet \(g : Nat\) : Nat :=\n  g - resicoAnnualMarginalTax g\n", parches_src)
rm_bands = [(int(cap), int(fee or 0), int(base or 0), int(bps)) for cap, fee, base, bps in RM_BANDS]
rm_top = tuple(int(v) for v in RM_TOP.groups())
# same thresholds and rates as LISR art. 113-F in MxLaw.Resico; each fixed fee is the tax at the band below
assert [(cap, bps) for cap, _, _, bps in rm_bands] == resico_bands["annual"] and rm_top[1:] == (resico_bands["annual"][-1][0], resico_top_bps)
assert [base for _, _, base, _ in rm_bands] == [0] + [cap for cap, _, _, _ in rm_bands[:-1]]


def resico_marginal_tax(g):
    for cap, fee, base, bps in rm_bands:
        if g <= cap:
            return fee + (g - base) * bps // 10000
    return rm_top[0] + (g - rm_top[1]) * rm_top[2] // 10000


def resico_marginal_net(g):
    return g - resico_marginal_tax(g)


assert all(resico_marginal_tax(cap) == nxt[1] for (cap, _, _, _), nxt in zip(rm_bands, rm_bands[1:] + [(0, rm_top[0])]))
rm_threshold = resico_top["annual"]["threshold"]
for statement, value in (
    (f"MxLaw.Resico.resicoAnnualNet .y2026 {rm_threshold} = 245000000", resico_net("annual", rm_threshold)),
    (f"MxLaw.Resico.resicoAnnualNet .y2026 {rm_threshold + 1} = 243750001", resico_net("annual", rm_threshold + 1)),
    (f"resicoAnnualMarginalNet {rm_threshold} = 245770000", resico_marginal_net(rm_threshold)),
    (f"resicoAnnualMarginalNet {rm_threshold + 1} = 245770001", resico_marginal_net(rm_threshold + 1)),
):
    assert has_statement(parches_src, statement), statement
    assert value == int(statement.rsplit("= ", 1)[1]), (statement, value)
assert "(∀ g₁ g₂ : Nat, g₁ ≤ g₂ → resicoAnnualMarginalNet g₁ ≤ resicoAnnualMarginalNet g₂)" in parches_src
BA_RS_X0, BA_RS_X1 = 248500000, 252000000
rm_be = resico_top["annual"]["be"]
assert resico_bands["annual"][-2][0] < BA_RS_X0 < rm_threshold < rm_be < BA_RS_X1 <= resico_ceiling[2026]
rm_gap = resico_marginal_net(rm_threshold) - resico_net("annual", rm_threshold)
assert (resico_top["annual"]["drop"], resico_top["annual"]["dead"], rm_gap) == (1249999, 1282050, 770000)
assert all(resico_marginal_net(g) > resico_net("annual", g) for g in (BA_RS_X0, rm_threshold, rm_threshold + 1, rm_be, BA_RS_X1))
rm_cliffs_now = len(resico_cliffs["annual"])
assert rm_cliffs_now == 4 and len(rm_bands) + 1 == 5

BA_COPY = {
    "subsidio": {
        "tab": "Subsidio 2026",
        "title": "Sueldo neto mensual según el sueldo bruto: subsidio vigente y desvanecimiento lineal",
        "x0": BA_SUB_X0, "x1": BA_SUB_X1, "xt0": 1100000, "xstep": 40000, "y0": 1020000, "y1": 1260000, "ystep": 40000,
        "mL": [58, 70], "compact": False,
        "top": ba_point(subsidy_limit, net_pay), "bottom": ba_point(step_gross, net_pay), "be": ba_point(first_break_even, net_pay),
        "runs": [
            {"a": ba_point(BA_SUB_X0, net_pay), "b": ba_point(subsidy_limit, net_pay), "tint": "stone"},
            {"a": ba_point(step_gross, net_pay), "b": ba_point(ba_kink, net_pay), "tint": "rose"},
            {"a": ba_point(ba_kink, net_pay), "b": ba_point(phaseout_end, net_pay), "tint": "rose"},
            {"a": ba_point(phaseout_end, net_pay), "b": ba_point(BA_SUB_X1, net_pay), "tint": "stone"},
        ],
        "prop": [ba_point(g, net_pay_phaseout) for g in (subsidy_limit, ba_kink, phaseout_end)],
        "join": ba_point(phaseout_end, net_pay_phaseout),
        "labels": {
            "drop": f"−{money(cliff_drop)}", "dead": f"Zona muerta vigente: {money(dead_zone)}", "dead_short": money(dead_zone),
            "join": f"El subsidio llega a $0 en {money(phaseout_end)}", "join_short": f"$0 en {money(phaseout_end)}",
        },
        "note": (
            f"Texto vigente: subsidio de {money(flat_subsidy)} completo hasta {money(subsidy_limit)} y de $0 desde un centavo más. "
            f"Propuesta (Opción A): el mismo subsidio baja en línea recta a lo largo de {money(phaseout_width)}, hasta {money(phaseout_end)}. "
            f"Fuera de ese tramo las dos curvas son la misma. En centavos enteros, un aumento de un solo centavo puede mover el neto un centavo "
            f"por redondeo; Lean demuestra que ningún aumento de dos centavos o más reduce el neto entre {pesos(PH_LO)} y {pesos(PH_HI)}."
        ),
        "callout": (
            f"<strong>Antes: un centavo de aumento cuesta {money(cliff_drop)}.</strong> Con el texto vigente, pasar de {money(subsidy_limit)} a "
            f"{money(step_gross)} de sueldo bruto retira el subsidio completo, y todo sueldo hasta {money(break_even_minus_1)} deja menos neto. "
            f"<strong>Después: la caída es de $0.00.</strong> Con el desvanecimiento lineal, Lean demuestra que ningún sueldo de {money(subsidy_limit)} "
            f"en adelante deja menos neto que {money(net_pay(subsidy_limit))}."
        ),
        "aria": (
            f"Sueldo neto mensual para sueldos brutos de {BA_SUB_X0 // 100:,} a {BA_SUB_X1 // 100:,} pesos, con dos curvas. Con el texto vigente "
            f"el neto cae de {money(net_pay(subsidy_limit))} a {money(net_pay(step_gross))} al pasar de {money(subsidy_limit)} a {money(step_gross)} "
            f"y no se recupera hasta {money(first_break_even)}. Con el desvanecimiento lineal, dibujado en línea azul punteada, el neto no cae: las dos curvas vuelven a "
            f"coincidir en {money(phaseout_end)}."
        ),
    },
    "lss36": {
        "tab": "IMSS salario mínimo (art. 36)",
        "title": "Neto real de bolsillo según el sueldo bruto mensual: cuota obrera vigente y desvanecimiento de $500",
        "x0": BA_L36_X0, "x1": BA_L36_X1, "xstep": 20000, "y0": 880000, "y1": 1000000, "ystep": 20000,
        "mL": [58, 70], "compact": False,
        "top": ba_point(smg_monthly, real_net), "bottom": ba_point(smg_step, real_net), "be": ba_point(imss_be1, real_net),
        "runs": [
            {"a": ba_point(BA_L36_X0, real_net), "b": ba_point(smg_monthly, real_net), "tint": "stone"},
            {"a": ba_point(smg_step, real_net), "b": ba_point(lss36_end, real_net), "tint": "rose"},
            {"a": ba_point(lss36_end, real_net), "b": ba_point(l36_kink, real_net), "tint": "stone"},
            {"a": ba_point(l36_kink, real_net), "b": ba_point(BA_L36_X1, real_net), "tint": "stone"},
        ],
        "prop": l36_curve,
        "join": ba_point(lss36_end, real_net_lss36),
        "labels": {
            "drop": f"−{money(imss_drop1)}", "dead": f"Zona muerta vigente: {money(imss_dead1)}", "dead_short": money(imss_dead1),
            "join": f"Cuota obrera completa desde {money(lss36_end)}", "join_short": f"Completa en {money(lss36_end)}",
        },
        "note": (
            f"Neto real de bolsillo: sueldo bruto menos ISR y menos cuota obrera del IMSS. Texto vigente (LSS art. 36): con el salario mínimo "
            f"exacto, {money(smg_monthly)} al mes, el patrón paga la cuota obrera; desde un centavo más, la paga completa el trabajador. "
            f"Propuesta (Opción A): la parte a cargo del trabajador crece en línea recta a lo largo de {money(lss36_width)}, hasta "
            f"{money(lss36_end)}. Fuera de ese tramo las dos curvas son la misma. Por el redondeo a centavos, Lean demuestra que ningún aumento "
            f"de cuatro centavos o más reduce el neto entre {money(L36_LO)} y {money(L36_HI)}, y que ninguno lo reduce más de dos centavos. "
            f"En ese tramo el patrón cubriría parte de la cuota; ese costo es parte de la decisión que corresponde al Congreso."
        ),
        "callout": (
            f"<strong>Antes: un centavo de aumento cuesta {money(imss_drop1)}.</strong> Con el texto vigente, pasar de {money(smg_monthly)} a "
            f"{money(smg_step)} de sueldo bruto deja de {money(real_net(smg_monthly))} a {money(real_net(smg_step))} de neto, y todo sueldo "
            f"hasta {money(imss_be1 - 1)} deja menos. <strong>Después: la caída es de $0.00.</strong> Con el desvanecimiento de "
            f"{money(lss36_width)}, ese mismo centavo deja {money(real_net_lss36(smg_step))}, y Lean demuestra que ningún sueldo de "
            f"{money(L36_LO)} a {money(L36_HI)} deja menos neto que {money(real_net(smg_monthly))}."
        ),
        "aria": (
            f"Neto real de bolsillo para sueldos brutos de {BA_L36_X0 // 100:,} a {BA_L36_X1 // 100:,} pesos al mes, con dos curvas. Con el "
            f"texto vigente el neto cae de {money(real_net(smg_monthly))} a {money(real_net(smg_step))} al pasar de {money(smg_monthly)} a "
            f"{money(smg_step)} y no se recupera hasta {money(imss_be1)}. Con el desvanecimiento, dibujado en línea azul punteada, el neto "
            f"no cae: las dos curvas vuelven a coincidir en {money(lss36_end)}."
        ),
    },
    "resico": {
        "tab": "RESICO anual",
        "title": "Ingreso neto anual en RESICO según lo facturado: tasa sobre el total y tasa sobre el excedente",
        "x0": BA_RS_X0, "x1": BA_RS_X1, "xt0": 249000000, "xstep": 1000000, "y0": 243000000, "y1": 248000000, "ystep": 1000000,
        "mL": [62, 86], "compact": True,
        "top": ba_point(rm_threshold, lambda g: resico_net("annual", g)),
        "bottom": ba_point(rm_threshold + 1, lambda g: resico_net("annual", g)),
        "be": ba_point(rm_be, lambda g: resico_net("annual", g)),
        "runs": [
            {"a": ba_point(BA_RS_X0, lambda g: resico_net("annual", g)), "b": ba_point(rm_threshold, lambda g: resico_net("annual", g)), "tint": "rose"},
            {"a": ba_point(rm_threshold + 1, lambda g: resico_net("annual", g)), "b": ba_point(BA_RS_X1, lambda g: resico_net("annual", g)), "tint": "rose"},
        ],
        "prop": [ba_point(g, resico_marginal_net) for g in (BA_RS_X0, rm_threshold, BA_RS_X1)],
        "join": None,
        "labels": {
            "drop": f"−{money(resico_top['annual']['drop'])}", "dead": f"Zona muerta vigente: {money(resico_top['annual']['dead'])}",
            "dead_short": money(resico_top["annual"]["dead"]),
        },
        "note": (
            f"Las dos curvas comparten la misma escala en pesos. Texto vigente: la tasa de cada tramo se aplica a todo el ingreso. Propuesta "
            f"(Opción A): las mismas cinco tasas, de {bps_pct(resico_bands['annual'][0][1])} a {bps_pct(resico_top_bps)}, se aplican solo al "
            f"excedente de cada tramo. La curva propuesta queda más arriba porque también cobra menos impuesto: {money(rm_gap)} menos al año con "
            f"ingresos de {money(rm_threshold)}. Ese efecto recaudatorio es parte de la decisión que corresponde al Congreso."
        ),
        "callout": (
            f"<strong>Antes: facturar un centavo más deja {money(resico_top['annual']['drop'])} menos.</strong> Con el texto vigente, al pasar de "
            f"{money(rm_threshold)} a {money(rm_threshold + 1)} la tasa de {bps_pct(resico_top_bps)} se aplica a todo el ingreso, y el neto no se "
            f"recupera hasta {money(rm_be)}. <strong>Después: la caída es de $0.00.</strong> Con la tasa sobre el excedente, Lean demuestra que "
            f"el ingreso neto nunca baja al facturar más, para cualquier monto."
        ),
        "aria": (
            f"Ingreso neto anual para ingresos de {BA_RS_X0 // 100:,} a {BA_RS_X1 // 100:,} pesos, con dos curvas en la misma escala. Con el texto "
            f"vigente el neto cae de {money(resico_net('annual', rm_threshold))} a {money(resico_net('annual', rm_threshold + 1))} al rebasar "
            f"{money(rm_threshold)} y no se recupera hasta {money(rm_be)}. Con la tasa sobre el excedente, dibujada en línea azul punteada, el neto sube sin caídas, de "
            f"{money(resico_marginal_net(BA_RS_X0))} a {money(resico_marginal_net(BA_RS_X1))}."
        ),
    },
}
ba_views = BA_COPY
for view in ba_views.values():
    points = [view["top"], view["bottom"], view["be"]] + [pt for r in view["runs"] for pt in (r["a"], r["b"])] + view["prop"]
    # the proposal is drawn apart from the crayon runs of current law; where the two meet, it starts and ends on them
    assert all(r["tint"] in ("rose", "stone") for r in view["runs"])
    ends = [r[k] for r in view["runs"] for k in "ab"]
    assert (view["prop"][0] in ends and view["prop"][-1] == view["join"] and view["join"] in ends) if view["join"] else "stone" not in {r["tint"] for r in view["runs"]}
    assert all(a["g"] < b["g"] and a["net"] <= b["net"] for a, b in zip(view["prop"], view["prop"][1:])), view["tab"]
    assert all(view["x0"] <= pt["g"] <= view["x1"] and view["y0"] < pt["net"] < view["y1"] for pt in points), view["tab"]
    assert (view["y1"] - view["y0"]) % view["ystep"] == 0 and (view["x1"] - view.get("xt0", view["x0"])) % view["xstep"] == 0
BA_DEFAULT = "subsidio"
assert list(ba_views) == ["subsidio", "lss36", "resico"]

# ---------------------------------------------------------------------------------------------
# Cards
# ---------------------------------------------------------------------------------------------

# confirmed_defects.csv is the published ledger of the same confirmed references
defect_rows = read_csv("faults/confirmed_defects.csv")
assert sorted((r["ref_key"], r["family"]) for r in defect_rows) == sorted((e["ref_key"], e["family"]) for g in fam_groups.values() for e in g)
# Level-1 closure: every fault row that cites another law has a verdict in the verifications
verified_keys = {e["ref_key"] for e in verifications}
for fault_kind in FAULT_GROUP:
    cross_rows = [r for r in read_csv(f"faults/{fault_kind}.csv") if r["target_law_id"] != r["law_id"]]
    assert len(cross_rows) == summary[f"cross_law_{fault_kind}"] and all(r["ref_key"] in verified_keys for r in cross_rows), fault_kind
STATE_JURISDICTIONS = len({r["jurisdiction"] for r in laws.values() if r["level"] == "estatal"})
assert STATE_JURISDICTIONS == 32

card_groups = defaultdict(list)
# hosts first, so a merged card opens with the entries of the family that names it
for fam, group in sorted(fam_groups.items(), key=lambda kv: kv[0] in CARD_MERGE):
    card_groups[CARD_MERGE.get(fam, fam)].extend(group)
assert set(CARD_MERGE) <= set(fam_groups) and not set(CARD_MERGE) & set(CARD_MERGE.values())
assert all(card_groups[host][0]["family"] == host for host in CARD_MERGE.values())

# --- readable names and numbers for the synthesized cards -----------------------------------
LAW_GENDER = {"Código": "m", "Reglamento": "m", "Estatuto": "m", "Decreto": "m", "Ley": "f", "Constitución": "f"}
SAME_LAW = {"Código": "del mismo código", "Reglamento": "del mismo reglamento", "Estatuto": "del mismo estatuto",
            "Decreto": "del mismo decreto", "Ley": "de la misma ley", "Constitución": "de la misma constitución"}
GAZETTES = {"D.O.F.": "el DOF", "P.O.": "el Periódico Oficial", "B.O.": "el Boletín Oficial", "G.O.": "la Gaceta Oficial"}
MONTH_NUMBER = {m.upper(): n for n, m in enumerate(MONTHS, 1)}
# what each fault_kind of generate.py points at, and the filter it belongs to
FAULT_SHAPE = {
    "repealed_targets": ("article", "repealed"),
    "repealed_fracciones": ("fraction", "repealed"),
    "unresolved": ("article", "missing"),
    "missing_fracciones": ("fraction", "missing"),
}
assert {k: v[1] for k, v in FAULT_SHAPE.items()} == FAULT_GROUP


def law_name(law_id):
    # laws.csv short titles, minus the capture suffixes: «(Campeche)», «, Número 499», a mis-cased «Ii»
    name = re.sub(r"\s*\(([^)]+)\)$", r" de \1", laws[law_id]["short_title"])
    name = re.sub(r", Número \d+$", "", name).replace(" Ii ", " II ")
    assert name.split()[0] in LAW_GENDER, (law_id, name)
    return name


def law_brief(law_id):
    # headline form: without the «en Materia de…» tail of a regulation
    return re.split(r",? en Materia de ", law_name(law_id))[0]


def with_article(name, cap=False):
    art = {"m": "el", "f": "la"}[LAW_GENDER[name.split()[0]]]
    return f"{art.capitalize() if cap else art} {name}"


def contract(text):
    return re.sub(r"\b([Dd])e el ", r"\1el ", re.sub(r"\ba el ", "al ", text))


def key_label(key):
    # "163-ter" → "163 Ter", "45-k" → "45-K", "9o" → "9o.", "114-quater" → "114 Quáter"
    head, *tail = key.split("-")
    assert re.fullmatch(r"\d+o?", head), key
    label = head + "." if head.endswith("o") else head
    for part in tail:
        label += f"-{part.upper()}" if len(part) == 1 or part.isdigit() else " " + {"quater": "Quáter"}.get(part, part.capitalize())
    return label


def key_order(key):
    return (int(re.match(r"\d+", key).group()), key)


def roman(numeral):
    vals = [{"I": 1, "V": 5, "X": 10, "L": 50, "C": 100}[c] for c in numeral]
    return sum(-v if v < nxt else v for v, nxt in zip(vals, vals[1:] + [0]))


def repeal_date(entry):
    # the gazette and date of the repeal, as the verification quotes them from the consolidated text
    text = entry["target_finding"] + " " + entry["summary"]
    m = re.search(r"DEROGAD[OA][^()]*?(D\.O\.F\.|P\.O\.|B\.O\.|G\.O\.) (\d{1,2}) DE ([A-ZÁÉÍÓÚ]+) DE (\d{4})\)", text)
    if m:
        return GAZETTES[m.group(1)], int(m.group(2)), MONTH_NUMBER[m.group(3)], int(m.group(4))
    m = re.search(r"derogad[oa][^()]*\((D\.O\.F\.|P\.O\.|B\.O\.|G\.O\.) (\d{2})/(\d{2})/(\d{4})\)", text)
    if m:
        return GAZETTES[m.group(1)], int(m.group(2)), int(m.group(3)), int(m.group(4))
    return None


def targets_phrase(targets, shape, owner, short=False):
    # targets: {cited_key: [fractions]} in key order; owner: "su" for the citing law itself, or "de la Ley…"
    art, arts = ("art.", "arts.") if short else ("artículo", "artículos")
    own = owner == "su"
    tail = "" if own or not owner else " " + owner
    if shape == "article":
        keys = [key_label(k) for k in targets]
        if len(keys) == 1:
            return (f"su {art} {keys[0]}" if own else f"el {art} {keys[0]}") + tail
        return (f"sus {arts} " if own else f"los {arts} ") + spanish_list(keys) + tail
    parts = []
    for key, fracs in targets.items():
        of = f"de su {art} {key_label(key)}" if own else f"del {art} {key_label(key)}"
        parts.append((f"la fracción {fracs[0]} " if len(fracs) == 1 else f"las fracciones {spanish_list(fracs)} ") + of)
    return (parts[0] if len(parts) == 1 else spanish_list(parts)) + tail


def clean_quote(entry):
    # the verification keeps a window of the citing text: show the line that names the target, cut on whole words
    lines = [" ".join(line.split()) for line in entry["citing_quote"].splitlines() if line.strip()]
    number = re.match(r"\d+", entry["cited_key"]).group()
    line = next((ln for ln in lines if re.search(rf"\b{number}\b", ln)), max(lines, key=len))
    if not re.search(r"[.;:,)»]$", line):
        line = line.rsplit(" ", 1)[0].rstrip(",;:") + "…"
    return line if line[0].isupper() or not line[0].isalpha() else "…" + line


def clean_finding(text):
    # target_finding of a nonexistent target explains what the official text holds instead; the page
    # shows it once the corpus identifiers are replaced by names. Returns None when any is left.
    text = re.sub(r"^Defecto confirmado[^:]*:\s*", "", " ".join(text.split()))
    text = re.sub(r";?\s*verificado también en [^);]*", "", text)
    m = re.match(r"([a-z0-9]+(?:-[a-z0-9]+)*) (?:article:(\S+) )?\([^)]*\) ", text)
    if m and m.group(1) in laws:
        subject = with_article(law_name(m.group(1)))
        subject = f"el art. {key_label(m.group(2))} de {subject}" if m.group(2) else subject
        text = subject + " " + text[m.end():]
    text = re.sub(r"article:(\d+o?(?:-[a-z0-9]+)*)", lambda k: "el art. " + key_label(k.group(1)), text)
    text = contract(re.sub(r"'([^']*)'", r"«\1»", text))
    if re.search(r"article:|\.json|[a-z]{3,}-[a-z]{3,}", text):
        return None
    text = text[0].upper() + text[1:]
    return text if text.endswith(".") else text + "."


def synthesized_card(law_id, target_law_id, fault_kind, items):
    shape, kind = FAULT_SHAPE[fault_kind]
    name, same = law_name(law_id), law_id == target_law_id
    noun = name.split()[0]
    feminine = shape == "fraction"
    targets = defaultdict(list)
    for i in sorted(items, key=lambda i: key_order(i["cited_key"])):
        frac = i.get("cited_fraccion") if shape == "fraction" else None
        assert (frac is not None) == (shape == "fraction"), i["ref_key"]
        if frac not in targets[i["cited_key"]]:
            targets[i["cited_key"]].append(frac)
    for fracs in targets.values():
        fracs.sort(key=lambda f: roman(f) if f else 0)
    n_targets = sum(len(f) for f in targets.values())
    plural = n_targets > 1
    units = sorted({i["unit_id"] for i in items}, key=lambda u: key_order(u.split(":", 1)[1]))
    assert all(u.startswith("article:") for u in units), units
    unit_labels = [key_label(u.split(":", 1)[1]) for u in units]
    owner = "su" if same else contract("de " + with_article(law_name(target_law_id)))
    owner_brief = "su" if same else contract("de " + with_article(law_brief(target_law_id)))
    if name.startswith(contract("Reglamento de " + with_article(law_name(target_law_id)))):
        # a regulation citing its own statute: the headline does not repeat the statute's name
        owner_brief = "de la ley que reglamenta"

    dates = {}
    if kind == "repealed":
        for i in items:
            dates.setdefault(repeal_date(i), []).append(i)
    years = sorted({d[3] for d in dates if d})
    ending = ("as" if feminine else "os") if plural else ("a" if feminine else "o")
    if kind == "repealed":
        when = f" en {years[0]}" if len(years) == 1 and None not in dates else ""
        headline_tail = f", derogad{ending}{when}"
        tag = {("article", False): "Artículo derogado", ("article", True): "Artículos derogados",
               ("fraction", False): "Fracción derogada", ("fraction", True): "Fracciones derogadas"}[shape, plural]
    else:
        headline_tail = ", que no existen" if plural else ", que no existe"
        tag = {("article", False): "Artículo inexistente", ("article", True): "Artículos inexistentes",
               ("fraction", False): "Fracción inexistente", ("fraction", True): "Fracciones inexistentes"}[shape, plural]
    headline = contract(f"{with_article(law_brief(law_id), cap=True)} remite a {targets_phrase(targets, shape, owner_brief)}") + headline_tail

    subject = f"El artículo {unit_labels[0]}" if len(units) == 1 else f"Los artículos {spanish_list(unit_labels)}"
    verb = "remite" if len(units) == 1 else "remiten"
    cited = targets_phrase(targets, shape, "" if same else owner) + (" " + SAME_LAW[noun] if same else "")
    takeaway = contract(f"{subject} {verb} a {cited}.")
    that = {("article", False): "ese artículo", ("article", True): "esos artículos",
            ("fraction", False): "esa fracción", ("fraction", True): "esas fracciones"}[shape, plural]
    if kind == "repealed":
        if len(years) == 1 and None not in dates:
            takeaway += f" La remisión no se actualizó cuando {that} se {'derogaron' if plural else 'derogó'}, en {years[0]}."
        elif years and None not in dates:
            takeaway += f" La remisión no se actualizó cuando {that} se derogaron, entre {years[0]} y {years[-1]}."
        else:
            takeaway += f" En el texto vigente, {that} {'aparecen' if plural else 'aparece'} como derogad{ending}."
        sentences = []
        for date, dated in sorted(dates.items(), key=lambda kv: (kv[0] is None, kv[0][3:0:-1] if kv[0] else ())):
            sub = defaultdict(list)
            for i in sorted(dated, key=lambda i: key_order(i["cited_key"])):
                frac = i.get("cited_fraccion") if shape == "fraction" else None
                if frac not in sub[i["cited_key"]]:
                    sub[i["cited_key"]].append(frac)
            many = sum(len(f) for f in sub.values()) > 1
            what = targets_phrase(sub, shape, "", short=True).split(" ", 1)[1]
            what = what[0].upper() + what[1:]
            done = "derogad" + (("as" if feminine else "os") if many else ("a" if feminine else "o"))
            sentences.append(
                f"{what} {done} en {date[0]} del {date[1]} de {MONTHS[date[2] - 1]} de {date[3]}." if date
                else f"{what} {done} en el texto vigente.")
        reality = " ".join(sentences)
    else:
        takeaway += f" {that.capitalize()} no {'figuran' if plural else 'figura'} en el texto vigente."
        findings = []
        for i in items:
            finding = clean_finding(i["target_finding"])
            if finding and finding not in findings:
                findings.append(finding)
        what = targets_phrase(targets, shape, "", short=True).split(" ", 1)[1]
        reality = " ".join(findings) if findings and all(clean_finding(i["target_finding"]) for i in items) else (
            f"El texto vigente no contiene {'las' if feminine else 'los'} {what}." if plural
            else f"El texto vigente no contiene {'la' if feminine else 'el'} {what}.")
    return {
        "family": "+".join(sorted({i["family"] for i in items})),
        "level": {"federal": "federal", "estatal": "state"}[laws[law_id]["level"]],
        "kind": kind,
        "jurisdiction": laws[law_id]["jurisdiction"],
        "tag": tag,
        "count": len(items),
        "count_noun": "remisiones",
        "headline": headline,
        "takeaway": takeaway,
        "where": f"{name}, {'art.' if len(units) == 1 else 'arts.'} {spanish_list(unit_labels) if len(units) > 1 else unit_labels[0]}",
        "quote": clean_quote(items[0]),
        "reality": reality,
        "synthesized": True,
    }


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
    items = card_groups[fam]
    assert items, fam
    levels = {laws[i["law_id"]]["level"] for i in items}
    kinds = {FAULT_GROUP[i["fault_kind"]] for i in items}
    assert len(levels) == 1 and len(kinds) == 1, (fam, levels, kinds)
    level = {"federal": "federal", "estatal": "state"}[levels.pop()]
    places = sorted({laws[i["law_id"]]["jurisdiction"] for i in items})
    fmt = {"n": len(items), "units": len({(i["law_id"], i["unit_id"]) for i in items})}
    fmt["n_word"] = NUMBER_WORD.get(fmt["n"], str(fmt["n"])).lower()
    official = sorted({d for i in items for text in i["official_dates"] for d in re.findall(r"\d{4}-\d{2}-\d{2}", text)})
    if len(official) == 1:
        y, m, d = (int(part) for part in official[0].split("-"))
        fmt.update({"date": f"{d} de {MONTHS[m - 1]} de {y}", "month_year": f"{MONTHS[m - 1]} de {y}", "year": y})
    if len(places) > 1:
        # one family spread over several state codes: the pill counts them instead of naming one
        assert level == "state", fam
        fmt.update({"states": spanish_list(places), "states_n": NUMBER_WORD[len(places)].lower(), "states_word": NUMBER_WORD[len(places)]})
        repeal_years = sorted(int(re.search(r"(\d{4})-\d{2}-\d{2}", d).group(1)) for i in items for d in i["official_dates"])
        if repeal_years:
            fmt.update({"y0": repeal_years[0], "y1": repeal_years[-1]})
        jurisdiction = f"{len(places)} estados"
    else:
        jurisdiction = places[0]
    raw = dict(EDITORIAL_COPY[fam])
    evidence = raw.pop("evidence", [])
    quote_unit, quote_key = raw.pop("quote_unit", None), raw.pop("quote_key", None)
    copy = {k: v.format(**fmt) for k, v in raw.items()}
    quote_law = copy.pop("quote_law", items[0]["law_id"])
    quoted = next(
        i for i in items
        if i["law_id"] == quote_law and quote_unit in (None, i["unit_id"]) and quote_key in (None, i["cited_key"])
    )
    record = " ".join(i["target_finding"] + " " + i["summary"] for i in items)
    assert all(needle in record for needle in evidence), (fam, [n for n in evidence if n not in record])
    cards.append({
        "family": fam,
        "level": level,
        "kind": kinds.pop(),
        "jurisdiction": jurisdiction,
        "count": len(items),
        "count_noun": "remisiones",
        # the v12 verifications keep a window of the citing text instead of a trimmed sentence
        "quote": clean_quote(quoted) if fam in V12_FAMILIES else quoted["citing_quote"],
        **copy,
    })
assert len(cards) == len(EDITORIAL_ORDER) and set(EDITORIAL_COPY) | {"cff_82_orphan_sanctions"} == set(EDITORIAL_ORDER)
assert set(EDITORIAL_COPY) <= set(card_groups), set(EDITORIAL_COPY) - set(card_groups)
N_CURATED = len(cards)

# Every confirmed family without curated copy: one card per citing law, cited law and kind of fault,
# written from the fields of its verification entries. Federal instruments first, then states by name.
tail_groups = defaultdict(list)
for fam in sorted(set(card_groups) - set(EDITORIAL_COPY)):
    for i in card_groups[fam]:
        tail_groups[i["law_id"], i["target_law_id"], i["fault_kind"]].append(i)
tail_cards = [synthesized_card(*key, items) for key, items in tail_groups.items()]
tail_cards.sort(key=lambda c: (c["level"] != "federal", c["jurisdiction"], c["where"], c["kind"], c["headline"]))
cards += tail_cards
assert len({c["family"] for c in cards}) == len(cards)
# the featured view opens the page: its own order first, every other card after it
cards.sort(key=lambda c: FEATURED_ORDER.index(c["family"]) if c["family"] in FEATURED else len(FEATURED_ORDER))
assert [c["family"] for c in cards[:len(FEATURED_ORDER)]] == FEATURED_ORDER

confirmed_total = summary["confirmed_defects"] + len(orphans)
# holds for any corpus: every confirmed reference sits in exactly one card
assert confirmed_total == sum(c["count"] for c in cards), confirmed_total
N_FAMILIES = len(fam_groups) + 1
N_TAIL_FAMILIES = len(set(card_groups) - set(EDITORIAL_COPY))
assert summary["confirmed_defect_families"] == len(fam_groups) == len(EDITORIAL_COPY) + len(CARD_MERGE) + N_TAIL_FAMILIES
# this edition: 222 structural references in 100 families plus the 2 orphan CFF fines; 49 curated cards
# and one synthesized card for each remaining pair of citing and cited law
assert (summary["confirmed_defects"], len(defect_rows), len(fam_groups), N_FAMILIES) == (222, 222, 100, 101)
assert (summary["laws"], confirmed_total, N_CURATED, len(cards)) == (758, 224, 49, 49 + len(tail_cards)), (confirmed_total, N_CURATED, len(cards))
assert (summary["federal_laws"], summary["state_laws"], summary["articles"]) == (462, 296, 247266)
assert Counter(r["level"] for r in laws.values()) == {"federal": summary["federal_laws"], "estatal": summary["state_laws"]}
assert sum(int(r["articles"]) for r in laws.values()) == summary["articles"]
assert (summary["references"], summary["references_intra_law"], summary["references_cross_law"]) == (64410, 49518, 14892)
assert summary["references_intra_law"] + summary["references_cross_law"] == summary["references"]
assert (summary["units_with_hierarchy"], summary["distinct_sections"]) == (246026, 31221) and summary["units_with_hierarchy"] <= summary["articles"]
assert (summary["transitorios"], summary["definitions"], summary["apartado_qualified_units"]) == (37389, 6399, 41)
assert sum(int(r["transitorios"]) for r in laws.values()) == summary["transitorios"]
l1_cards = {c["family"]: c for c in cards if c["family"] in L1_FAMILIES}
assert [(f, l1_cards[f]["level"], l1_cards[f]["kind"], l1_cards[f]["count"], f in FEATURED) for f in L1_FAMILIES] == [
    ("guanajuato_constitucion_art66_art85_ii", "state", "repealed", 1, True),
    ("campeche_constitucion_art71_57bis", "state", "missing", 1, True),
    ("rlfppi_lfppi_405", "federal", "repealed", 2, True),
    ("colima_movilidad_art305_279_vii", "state", "missing", 1, False),
    ("sinaloa_hacienda_muni_art19_15_ii", "state", "repealed", 2, False),
]
assert {c["family"]: c["count"] for c in cards if c["family"] in CARD_MERGE.values()} == {
    "rlan_stale_lan_27": 6, "rglv_stale_lgv_175_177": 7, "sinaloa_hacienda_muni_art19_15_ii": 2,
    "lge_to_cpeum": 4, "sonora_constitucion_to_cpeum": 2, "tabasco_constitucion_art_61": 2, "cff_to_lisr": 7}
assert len(V4_FAMILIES) == 12 and all(len(fam_groups[f]) == 1 and "{date}" in EDITORIAL_COPY[f]["reality"] for f in V4_FAMILIES)
v4_cards = [c for c in cards if c["family"] in V4_FAMILIES]
assert all(c["level"] == "state" for c in v4_cards) and sorted(c["kind"] for c in v4_cards) == ["missing"] * 5 + ["repealed"] * 7
v12_cards = {c["family"]: c for c in cards if c["family"] in V12_FAMILIES}
assert [(v12_cards[f]["level"], v12_cards[f]["count"], f in FEATURED) for f in V12_FAMILIES] == [
    ("federal", 4, True), ("state", 2, True), ("state", 2, True), ("federal", 7, True), ("federal", 1, True),
    ("federal", 8, False), ("federal", 1, False)]
assert all(c["kind"] == "repealed" and "evidence" in EDITORIAL_COPY[f] for f, c in v12_cards.items())
assert summary["fraction_references_checked"] == 12032
n_featured = sum(c["family"] in FEATURED for c in cards)
n_federal = sum(c["level"] == "federal" for c in cards)
n_state = sum(c["level"] == "state" for c in cards)
n_repealed = sum(c["kind"] == "repealed" for c in cards)
n_missing = sum(c["kind"] == "missing" for c in cards)
assert n_featured == len(FEATURED) == 16 and n_federal + n_state == n_repealed + n_missing == len(cards)
# no synthesized card may show a corpus identifier or an unfinished sentence
for c in tail_cards:
    text = " ".join(c[k] for k in ("headline", "takeaway", "where", "reality"))
    assert not re.search(r"article:|[a-z]{3,}-[a-z]{3,}|\bNone\b|  ", text), (c["family"], text)
    assert c["reality"].endswith(".") and c["takeaway"].endswith(".") and c["quote"], c["family"]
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
        "labels": ISR_LABELS,
        "views": ISR_VIEWS,
        "presets": isr_presets,
        "initial": ISR_DEFAULT,
    },
    "nomina": {
        "x0": NOM_X0, "x1": NOM_X1, "xstep": NOM_XSTEP, "y0": NOM_Y0, "y1": NOM_Y1, "ystep": NOM_YSTEP,
        **nom_points,
        "cliffs": nom_cliffs,
        "presets": nom_presets,
        "initial": NOM_DEFAULT,
    },
    "resico": {"views": resico_views, "initial": RESICO_DEFAULT},
    "aguinaldo": {"views": agui_views, "initial": AGUI_DEFAULT},
    "liq": {"views": liq_views, "initial": LIQ_DEFAULT},
    "pen": pen_payload,
    "frontera": {
        "salto": salto_chart,
        "juris": {"views": juris_views, "initial": JURIS_DEFAULT, "pick": JL_DEFAULT_PICK},
        "linter": {"views": linter_views, "initial": LINTER_DEFAULT},
    },
    "organs": organ_rows,
    "a54": {
        "chamber": chamber, "two_thirds": two_thirds, "parties": coalition,
        "seats": coalition_seats, "cap": coalition_cap, "gap": seat_gap, "pct": coalition_pct,
        "margin": margin_seats,
    },
    "tiles": cff_tiles,
    "orphans": orphans,
    "repeal_date": CFF_REPEAL_DATE,
    "rmf_year": CFF_RMF_YEAR,
    "parches": {"views": ba_views, "initial": BA_DEFAULT},
}
data_json = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).replace("</", "<\\/")

CSS = r"""
:root {
  color-scheme: light;
  --paper: #FAF9F5; --surface: #F5F4ED; --white: #FFFFFF;
  --line: #E8E6DC; --line-2: #D1CFC5;
  --ink: #141413; --body: #30302E; --muted: #6B6A64; --faint: #87867F;
  --rose: #C96A76; --rose-2: #D9778A; --rose-ink: #A24857;
  --sage: #788C5D; --sage-2: #8AA16D; --sage-ink: #55683D; --prop: #2B5B84;
  --blue: #5B8AB8; --blue-2: #6A9BCC; --blue-ink: #3D6A96;
  --ochre: #C89446; --ochre-2: #D4A359; --stone: #C8C5BA;
  --serif: "Newsreader", "Source Serif 4", Georgia, "Times New Roman", serif;
  --sans: "Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  --dossier: #F1ECE1; --dossier-line: #CFC6B1; --dossier-rule: #B9AF98;
  --gutter: 32px; --page: 1200px;
  /* --rail: width of the fixed index on wide screens; --bar: height of the sticky index bar below them;
     --vw: the width left for the reading column */
  --rail: 0px; --bar: 53px; --vw: 100vw; --hero-text: 0px;
}
* { box-sizing: border-box; }
html { scroll-behavior: smooth; -webkit-text-size-adjust: 100%; }
body {
  margin: 0; background: var(--paper); color: var(--body);
  font-family: var(--serif); font-size: 18px; line-height: 1.5;
  font-variant-numeric: lining-nums; font-optical-sizing: auto;
  -webkit-font-smoothing: antialiased; text-rendering: optimizeLegibility;
}
h1, h2, h3, h4, p, dl, dd, blockquote, figure { margin: 0; }
h1, h2, h3, h4 { font-family: var(--serif); font-weight: 400; color: var(--ink); text-wrap: balance; }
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
/* the one link that leaves the numbered findings for the special dossier */
.pill.special { background: var(--dossier); border-color: var(--dossier-line); color: var(--ink); }
.pill.special::before { content: ""; flex: none; width: 7px; height: 7px; border-radius: 2px; background: var(--ochre); transform: rotate(45deg); }
.pill.special:hover { background: #E9E2D2; border-color: var(--dossier-rule); }
[hidden] { display: none !important; }

/* two-way switches */
.seg {
  display: inline-flex; flex-wrap: wrap; gap: 3px; padding: 3px; border-radius: 12px;
  background: var(--surface); border: 1px solid var(--line);
}
.seg button {
  all: unset; box-sizing: border-box; flex: 1 1 auto; cursor: pointer; height: 30px; padding: 0 13px; border-radius: 9px;
  font: 500 13.5px/30px var(--sans); letter-spacing: -.003em; color: var(--muted); white-space: nowrap; text-align: center;
  transition: background-color .16s, color .16s;
}
.seg button:hover { color: var(--ink); }
.seg button[aria-pressed="true"] { background: var(--ink); color: var(--paper); }
.seg button:focus-visible { outline: 2px solid var(--blue); outline-offset: 2px; }
.preset-row { margin-top: 18px; }

/* nav */
.nav { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 10px 16px; min-height: 68px; padding-block: 14px; }
.nav-go { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 20px; }
.nav-go .pill { height: 32px; padding: 0 12px; font-size: 12.5px; }
.nav-link { font: 500 13px/1 var(--sans); color: var(--muted); text-decoration: none; transition: color .16s; }
.nav-link:hover { color: var(--ink); }
.wordmark { font: 600 16.5px/1 var(--sans); letter-spacing: -.012em; color: var(--ink); text-decoration: none; }
.wordmark i { font-style: normal; color: var(--faint); font-weight: 500; }

/* hero */
.hero {
  display: grid; align-items: center;
  grid-template-columns: minmax(0, 1fr) calc(max(min(var(--vw), var(--page)) * 0.39, var(--hero-text)) + max(0px, (var(--vw) - var(--page)) / 2));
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
  padding: 20px max(var(--gutter), calc((var(--vw) - var(--page)) / 2 + var(--gutter))) 20px 44px;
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
.finding { padding-top: 128px; scroll-margin-top: calc(var(--bar) - 64px); }
.head { max-width: 700px; margin: 0 auto 44px; }
.kicker { font-size: 26px; line-height: 1.25; color: var(--faint); }
h2 { font-size: 26px; line-height: 1.25; letter-spacing: -.006em; }
.stand { margin-top: 22px; font-size: 19px; line-height: 1.5; color: var(--body); }
.stand a { color: var(--ink); text-decoration-color: var(--line-2); text-underline-offset: 3px; }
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
.card h3, .card h4 { font-size: 22px; line-height: 1.26; letter-spacing: -.006em; }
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

/* abolished bodies, a compact block under the cards */
.also { margin-top: 104px; scroll-margin-top: calc(var(--bar) + 24px); }
.also .head { margin-bottom: 36px; }
.also .canvas { padding-block: 36px 32px; }
.minis { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 16px; margin-top: 28px; }
.mini { gap: 10px; padding: 20px 22px 20px; }
.mini h3 { font-size: 18px; line-height: 1.3; }
.mini blockquote { font-size: 15px; line-height: 1.48; }

/* abrogated laws still cited: a ledger under the abolished bodies */
.also-sub { margin-top: 88px; scroll-margin-top: calc(var(--bar) + 24px); }
.ledger { background: var(--white); border: 1px solid var(--line); border-radius: 14px; padding: 6px 26px 8px; }
.ledger table { width: 100%; border-collapse: collapse; font: 400 14.5px/1.4 var(--sans); color: var(--body); }
.ledger th, .ledger td { padding: 13px 16px 13px 0; text-align: left; vertical-align: baseline; border-bottom: 1px solid var(--line); }
.ledger tbody tr:last-child > * { border-bottom: 0; }
.ledger thead th { font: 500 12.5px/1.3 var(--sans); color: var(--muted); padding-block: 14px 11px; border-bottom-color: var(--line-2); }
.ledger tbody th { font: 400 17px/1.3 var(--serif); color: var(--ink); }
.ledger .num { text-align: right; padding-right: 0; padding-left: 16px; font-variant-numeric: tabular-nums lining-nums; white-space: nowrap; }
.ledger td.num b { font: 400 21px/1 var(--serif); color: var(--ink); letter-spacing: -.01em; }
.ledger td.opt { color: var(--muted); }
.ledger + .fig-note { margin-inline: auto; max-width: 700px; margin-top: 18px; }

/* what the kernel certifies and what it does not */
.alcance { padding-top: 128px; scroll-margin-top: calc(var(--bar) - 64px); }
.epi { background: var(--surface); border: 1px solid var(--line); border-radius: 14px; padding: 4px 30px 6px; }
.epi-head, .epi-row { display: grid; grid-template-columns: 168px minmax(0, 1fr) minmax(0, 1fr); gap: 0 32px; }
.epi-head { padding: 16px 0 12px; border-bottom: 1px solid var(--line-2); font: 500 12.5px/1.3 var(--sans); color: var(--muted); }
.epi-head .yes { color: var(--sage-ink); }
.epi-head .no { color: var(--rose-ink); }
.epi-row { padding: 20px 0 21px; }
.epi-row + .epi-row { border-top: 1px solid var(--line); }
.epi-row h3 { font-size: 19px; line-height: 1.3; }
.epi-row p { font-size: 16px; line-height: 1.5; padding-left: 15px; border-left: 1px solid var(--sage-2); }
.epi-row p.no { border-left-color: var(--rose-2); }
.epi-row i { color: var(--ink); }
.epi-l { display: none; font: 500 12.5px/1.3 var(--sans); font-style: normal; margin-bottom: 5px; }
.yes .epi-l { color: var(--sage-ink); }
.no .epi-l { color: var(--rose-ink); }
.alcance + footer .colophon { margin-top: 96px; }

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
/* the proposal's swatch: its own class, since .prop is the proposal card */
.dash-prop { width: 26px; height: 0; border-top: 3px dashed var(--prop); display: inline-block; flex: none; }
.legend .prop-k { color: var(--prop); font-weight: 600; }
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
.metrics.joined { margin-top: 0; border-top: 0; }
.metric .v.wrap { font-size: 34px; line-height: 1.14; white-space: normal; }
.metric .v.wrap small { vertical-align: .32em; }
.fig-title.sub { margin-top: 30px; }

/* pensiones: two switches in one row, and the eight bands as a ledger under the chart */
.seg-row { display: flex; flex-wrap: wrap; gap: 10px 14px; }
.seg-row .seg { flex: 0 1 auto; }
.dab.hatch { background: repeating-linear-gradient(135deg, var(--rose-2) 0 1.5px, #F3D8DB 1.5px 4.5px); }
.bands { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 8px; margin: 24px 0 0; padding: 0; list-style: none; }
.bands li { padding: 11px 13px 12px; border-radius: 10px; background: var(--paper); border: 1px solid var(--line); font: 400 12.5px/1.35 var(--sans); color: var(--muted); }
.bands b { display: block; font-weight: 600; color: var(--ink); }
.bands span { display: block; margin-top: 6px; font: 400 22px/1.1 var(--serif); letter-spacing: -.01em; color: var(--ink); }
.bands em { display: block; margin-top: 5px; font-style: normal; }
.bands .dead { background: repeating-linear-gradient(135deg, #F9ECED 0 6px, #F4DDE0 6px 12px); border-color: #E7C8CC; }
.bands .dead span { color: var(--muted); }
.bands .dead em { color: var(--rose-ink); font-weight: 500; }
.bands .land em, .bands .min em { color: var(--sage-ink); font-weight: 500; }
.readout .u { overflow-wrap: break-word; }
.aside a { color: var(--ink); text-decoration-color: var(--line-2); text-underline-offset: 3px; }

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
.takeaways h3, .takeaways h4 { font-size: 22px; line-height: 1.26; }
.takeaways p { margin-top: 12px; font-size: 17px; line-height: 1.52; }

/* apartado especial: a tinted dossier band between double rules, outside the numbered findings */
.frontera {
  --line: #DDD6C6; --line-2: var(--dossier-line); --surface: #F8F5EC;
  margin-top: 136px; padding: 84px 0 112px; background: var(--dossier);
  border-top: 4px double var(--dossier-rule); border-bottom: 4px double var(--dossier-rule);
  scroll-margin-top: var(--bar);
}
.dossier-head { display: grid; grid-template-columns: minmax(0, 1.2fr) minmax(0, 1fr); gap: 36px 64px; align-items: center; }
.badge {
  display: inline-block; padding: 8px 14px; border-radius: 10px; background: var(--ink); color: var(--paper);
  font: 600 12.5px/1.3 var(--sans); letter-spacing: .045em; text-transform: uppercase;
}
.frontera h2 { margin-top: 24px; font-size: clamp(32px, 3.5vw, 46px); line-height: 1.1; letter-spacing: -.016em; }
.dossier-intro { margin-top: 20px; max-width: 33em; font-size: 20px; line-height: 1.5; }
.stratum { padding: 16px 20px 18px; background: var(--paper); border: 1px solid var(--line-2); }
.stratum:first-child { border-radius: 14px 14px 0 0; }
.stratum:last-child { border-radius: 0 0 14px 14px; }
.stratum.mid { background: none; border-block: 0; border-style: dashed; padding-block: 13px 14px; }
.s-k { font: 600 12px/1.3 var(--sans); letter-spacing: .05em; text-transform: uppercase; color: var(--ink); }
.s-t { margin-top: 5px; font-size: 17.5px; line-height: 1.35; color: var(--ink); }
.stratum.mid .s-k, .stratum.mid .s-t { color: var(--muted); }
.stratum.pre { border-top: 0; background: var(--surface); }
.stratum.mid .s-t a { color: inherit; text-decoration-color: var(--line-2); text-underline-offset: 3px; }
.s-b { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 12px; }
.s-b .pill { height: 30px; padding: 0 10px; font-size: 12.5px; }
.bloque { margin-top: 88px; padding-top: 80px; border-top: 1px solid var(--line-2); scroll-margin-top: var(--bar); }
.bloque-tag {
  display: flex; align-items: center; gap: 10px; margin-bottom: 16px;
  font: 600 12.5px/1.3 var(--sans); letter-spacing: .045em; text-transform: uppercase; color: var(--muted);
}
.bloque-tag b {
  display: inline-grid; place-items: center; flex: none; width: 26px; height: 26px; border-radius: 8px;
  background: var(--ink); color: var(--paper); font-weight: 600; letter-spacing: 0;
}
.bloque h3 { font-size: 26px; line-height: 1.25; letter-spacing: -.006em; }
.frontera .canvas { background: var(--paper); border: 1px solid var(--line-2); border-radius: 16px; }
.frontera .canvas > .paper { border-radius: inherit; }
.frontera .cards { margin-top: 32px; }
.strip.trio { grid-template-columns: repeat(3, minmax(0, 1fr)); }
.strip.five { grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 0 24px; }
.strip.five .n { font-size: 34px; }
.strip.trio .l { max-width: 36ch; }
.readout.fine .v { font-size: 28px; }
.readout.tri { grid-template-columns: repeat(3, minmax(0, 1fr)); }
.readout.tri .u { max-width: 34ch; }
.nb { white-space: nowrap; }
.replays { margin-top: 26px; }
.replay { display: grid; gap: 0; margin: 2px 0 0; padding: 0; list-style: none; border-top: 1px solid var(--line); }
.replay li { display: grid; grid-template-columns: 13px minmax(0, 1fr); gap: 2px 12px; padding: 12px 0 13px; border-bottom: 1px solid var(--line); }
.replay .dab { margin-top: 5px; }
.replay b { font: 600 13px/1.4 var(--sans); color: var(--ink); }
.replay span { grid-column: 2; font-size: 16px; line-height: 1.45; color: var(--body); }
.replay .rose b { color: var(--rose-ink); } .replay .sage b { color: var(--sage-ink); }
.stratum.top { border-bottom: 0; background: var(--surface); }
.stratum.top + .stratum { border-radius: 0; }

/* bloque E: the four kernel-checked findings as tinted figures, then the fourteen cards */
.head.sub { margin: 72px auto 28px; }
.head.sub h4 { font-size: 22px; line-height: 1.26; letter-spacing: -.006em; }
.head.sub p { margin-top: 10px; font: 400 14px/1.5 var(--sans); color: var(--muted); }
.head.sub .pills { margin-top: 20px; }
.strip.trio + .head.sub { margin-top: 64px; }
.proofs { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px; }
.proof { display: flex; flex-direction: column; padding: 24px 26px 24px; border-radius: 16px; background: var(--pw); border: 1px solid var(--pl); }
.proof.blue { --pw: #E5EDF4; --pl: #C3D4E4; } .proof.rose { --pw: #F6E6E7; --pl: #E7C8CC; }
.proof.ochre { --pw: #F6ECD9; --pl: #E3D0A8; } .proof.sage { --pw: #E8EEDE; --pl: #CAD5B6; }
.proof-k { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 10px; font: 600 12px/1.3 var(--sans); letter-spacing: .05em; text-transform: uppercase; color: var(--ink); }
.proof-k em {
  margin-left: auto; padding: 5px 9px; border-radius: 7px; background: var(--paper); border: 1px solid var(--pl);
  font: 500 12.5px/1 var(--sans); letter-spacing: 0; text-transform: none; color: var(--body);
}
.proof h4 { margin-top: 14px; font-size: 22px; line-height: 1.26; letter-spacing: -.006em; }
.proof-fig {
  flex: 1; display: flex; flex-direction: column; margin-top: 18px; padding: 18px 18px 16px; border-radius: 12px;
  background: var(--paper); border: 1px solid var(--pl); font: 400 12.5px/1.4 var(--sans); color: var(--muted);
}
.proof-fig b { font-weight: 600; color: var(--ink); }
.proof-d { margin-top: 16px; font-size: 16px; line-height: 1.5; }
.pf-row + .pf-row { margin-top: 12px; }
.pf-l { margin-bottom: 6px; }
.pf-track { position: relative; height: 28px; border-radius: 7px; background: var(--surface); box-shadow: inset 0 0 0 1px var(--line); }
.pf-track i { position: absolute; left: 0; top: 0; bottom: 0; border-radius: 6px 7px 5px 7px; opacity: .82; }
.pf-track i.end { left: auto; right: 0; width: 5px; border-radius: 2px; opacity: 1; }
.pf-track span { position: absolute; left: 10px; top: 0; font: 600 13px/28px var(--sans); color: var(--ink); white-space: nowrap; }
.pf-track span.end { left: auto; right: 14px; }
.proof-fig .blue { background: var(--blue-2); } .proof-fig .rose { background: var(--rose-2); }
.proof-fig .sage { background: var(--sage-2); }
.pf-axis { display: flex; justify-content: space-between; gap: 8px; margin-top: 7px; font-size: 12px; line-height: 1.3; }
.pf-axis.tri { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); }
.pf-axis.tri span:nth-child(2) { text-align: center; } .pf-axis.tri span:nth-child(3) { text-align: right; }
.pf-seats { display: flex; align-items: flex-start; gap: 22px; margin-bottom: 16px; }
.pf-seats > div { width: min-content; }
.dots { display: flex; align-items: center; gap: 8px; }
.dots i { flex: none; width: 30px; height: 30px; border-radius: 50%; }
.dots.votes i.rose { box-shadow: 0 0 0 2px var(--paper), 0 0 0 3.5px var(--ink); margin-left: 3px; }
.dots.votes span { min-width: 0; margin-left: 8px; }
.brace { display: block; height: 7px; margin-top: 6px; border: 1.5px solid var(--faint); border-top: 0; border-radius: 0 0 6px 6px; }
.cap { margin-top: 6px; }
.pf-split { display: flex; height: 46px; border-radius: 7px; overflow: hidden; }
.pf-split span { display: grid; place-items: center; padding: 0 6px; text-align: center; font: 600 12.5px/1.2 var(--sans); color: var(--ink); }
.pf-split .ok { background: #C7D5B2; }
.pf-split .void { background: repeating-linear-gradient(135deg, #EBC2C8 0 6px, #F3D8DB 6px 12px); }
.pf-verdict { margin-top: auto; padding-top: 16px; font: 600 13px/1.4 var(--sans); color: var(--ink); }
.pf-verdict::before { content: ""; display: block; margin-bottom: 12px; border-top: 1px dashed var(--pl); }
/* bloque G: day lines, a fork of two outcomes and a paragraph map, in the same tinted figures */
.proof-fig .ochre { background: var(--ochre-2); }
.pf-track i.void, .pf-fork .void, .pf-block.void { background: repeating-linear-gradient(135deg, #EBC2C8 0 6px, #F3D8DB 6px 12px); }
.pf-track i.void { border-radius: 0; opacity: 1; }
.pf-track i.lag { border-radius: 6px 0 0 6px; background: none; opacity: 1; box-shadow: inset 0 0 0 1.5px var(--rose-2); }
.pf-track span.mid { left: auto; transform: translateX(-50%); }
.pf-ticks { position: relative; height: 16px; margin-top: 7px; font-size: 12px; line-height: 16px; }
.pf-ticks span { position: absolute; top: 0; transform: translateX(-50%); white-space: nowrap; }
.pf-ticks span:first-child { transform: none; } .pf-ticks span:last-child { transform: translateX(-100%); }
.pf-note { margin-top: 8px; font-size: 12px; line-height: 1.4; }
.pf-chips { display: flex; flex-wrap: wrap; gap: 6px; }
.pf-chips span { padding: 6px 10px; border-radius: 7px; background: #DCE6CE; font: 600 12.5px/1.2 var(--sans); color: var(--ink); white-space: nowrap; }
.pf-chips span::before { content: "✓"; margin-right: 6px; color: var(--sage-ink); }
.pf-fork { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 10px; margin-top: 12px; }
.pf-fork > div { padding: 11px 12px 12px; border-radius: 7px; color: var(--body); }
.pf-fork .ok, .pf-block.ok { background: #C7D5B2; }
.pf-fork b, .pf-fork strong { display: block; }
.pf-fork strong { margin-top: 6px; font: 600 15px/1.2 var(--sans); color: var(--ink); }
.pf-map { display: grid; grid-template-columns: auto minmax(0, 1fr); gap: 8px 10px; align-items: center; }
.pf-from { font: 600 12.5px/1.3 var(--sans); color: var(--ink); white-space: nowrap; }
.pf-from i { margin-left: 8px; font-style: normal; font-size: 16px; color: var(--rose-ink); }
.pf-block { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; padding: 10px 12px 11px; border-radius: 7px; color: var(--body); }
.pf-block b { margin-right: 4px; }
.pf-block .fr { display: inline-flex; gap: 6px; }
.pf-block em { display: inline-grid; place-items: center; min-width: 24px; height: 22px; padding: 0 5px; border-radius: 5px; background: var(--paper); font: 600 12px/1 var(--sans); font-style: normal; color: var(--ink); }
.pf-block small { flex-basis: 100%; font-size: 12px; line-height: 1.35; }
.pf-block.void { box-shadow: inset 0 0 0 1.5px var(--rose-2); }
.frontera .cards.cpeum-cards { margin-top: 0; }
.card blockquote cite { display: block; margin-top: 4px; font: 500 12px/1.4 var(--sans); font-style: normal; color: var(--muted); }
.count.proved { display: inline-flex; align-items: center; gap: 7px; color: var(--sage-ink); font-weight: 500; }
.readout.quorum { margin-top: 0; }
.frontera + footer .colophon { margin-top: 0; padding-top: 40px; border-top: 0; }

/* propuestas de ley: sage for the one-answer corrections, dashed amber for the choices left to Congress;
   in the before/after chart the proposal is the one dashed blue line, apart from the green and rose of current law */
.toc .toc-prop { padding: 13px 8px 8px; border-radius: 12px; background: #EEF3E6; border: 1px solid #CAD5B6; }
.toc .toc-prop .toc-label { padding-left: 5px; color: var(--ink); }
.toc .toc-prop .toc-label::before { content: ""; flex: none; width: 7px; height: 7px; border-radius: 50%; background: var(--sage); transform: translateY(-1px); }
.toc .toc-prop ul { border-left-color: #CAD5B6; }
.toc .toc-prop li a { color: var(--body); }
.toc .toc-prop li a[aria-current] { border-left-color: var(--sage); color: var(--ink); }
.toc-strip a.pr:not(.on) { background: #E8EEDE; box-shadow: inset 0 0 0 1px #CAD5B6; color: var(--ink); }
.propuestas { --fix-bg: #F3F8F4; --fix-line: #CFDCC8; --fix-pill: #DCE6CE; --fix-ink: #3F5229; --alt-bg: #FBF5E8; --alt-line: #DCC48F; --alt-pill: #F1DFB9; --alt-ink: #6F4E17; }
.prop-key { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 16px; margin-top: 28px; }
.prop-key > div { position: relative; overflow: hidden; padding: 16px 20px 17px 26px; border-radius: 12px; font: 400 13.5px/1.5 var(--sans); color: var(--body); }
.prop-key b { display: block; margin-bottom: 4px; font-weight: 600; color: var(--ink); }
.prop-key .fix, .prop.fix { background: var(--fix-bg); border: 1px solid var(--fix-line); }
.prop-key .alt, .prop.alt { background: var(--alt-bg); border: 1px dashed var(--alt-line); }
.prop-key > div::before, .prop::before { content: ""; position: absolute; left: 0; top: 0; bottom: 0; width: 4px; background: var(--sage); }
.prop-key .alt::before, .prop.alt::before { background: repeating-linear-gradient(180deg, var(--ochre) 0 9px, transparent 9px 14px); }
.canvas.ba { margin-top: 44px; }
.readout.ba .v { font-size: 24px; }
.prop-dir { margin-top: 80px; }
.prop-dir h3 { font-size: 26px; line-height: 1.25; letter-spacing: -.006em; margin-bottom: 22px; }
.filter-row { display: grid; grid-template-columns: 148px minmax(0, 1fr); gap: 8px 16px; align-items: center; }
.filter-row + .filter-row { margin-top: 12px; }
.filter-k { font: 600 11px/1.4 var(--sans); letter-spacing: .07em; text-transform: uppercase; color: var(--muted); }
.prop-count { margin-top: 20px; font: 400 13px/1.4 var(--sans); color: var(--muted); }
.prop-groups { display: grid; gap: 48px; margin-top: 28px; }
.prop-group-head { display: flex; flex-wrap: wrap; align-items: center; justify-content: space-between; gap: 8px 16px; padding-bottom: 12px; border-bottom: 1px solid var(--line-2); }
.prop-group-head h3 { font-size: 24px; line-height: 1.25; letter-spacing: -.006em; }
.prop-sum { display: flex; flex-wrap: wrap; gap: 8px; font: 500 12.5px/1 var(--sans); }
.prop-sum span, .tier-pill { padding: 6px 10px; border-radius: 7px; white-space: nowrap; }
.prop-sum .fix, .fix .tier-pill { background: var(--fix-pill); color: var(--fix-ink); }
.prop-sum .alt, .alt .tier-pill { background: var(--alt-pill); color: var(--alt-ink); }
.prop-list { display: grid; gap: 16px; margin-top: 18px; }
.prop { position: relative; overflow: hidden; display: flex; flex-direction: column; gap: 14px; padding: 24px 28px 22px 32px; border-radius: 14px; }
.prop-top { display: flex; flex-wrap: wrap; align-items: center; gap: 8px 10px; font: 500 12.5px/1 var(--sans); }
.tier-pill { font-weight: 600; }
.alt .tier-pill { white-space: normal; line-height: 1.3; }
.sub-tag { color: var(--sage-ink); }
.prop .where-pill { background: var(--white); border-color: var(--fix-line); }
.lean-ok { display: inline-flex; align-items: center; gap: 6px; margin-left: auto; color: var(--sage-ink); white-space: nowrap; }
.lean-ok::before { content: "✓"; display: inline-grid; place-items: center; width: 16px; height: 16px; border-radius: 50%; background: var(--sage); color: var(--paper); font-size: 10.5px; font-weight: 600; }
.prop h4 { font-size: 21px; line-height: 1.28; letter-spacing: -.006em; }
.prop-body { font-size: 16.5px; line-height: 1.52; }
.prop-body b { font: 600 13px/1 var(--sans); color: var(--alt-ink); }
.diff, .opts { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 12px; }
.diff > div, .opt { padding: 14px 16px 16px; border-radius: 10px; background: var(--white); border: 1px solid var(--fix-line); }
.diff-k { margin-bottom: 8px; font: 600 11px/1.4 var(--sans); letter-spacing: .07em; text-transform: uppercase; color: var(--muted); }
.diff-t { font-size: 16px; line-height: 1.6; color: var(--body); overflow-wrap: break-word; }
.diff del, .diff ins { padding: 1px 3px; border-radius: 3px; -webkit-box-decoration-break: clone; box-decoration-break: clone; }
.diff del { background: #F6DFE1; color: var(--rose-ink); text-decoration: line-through; text-decoration-color: var(--rose-2); }
.diff ins { background: var(--fix-pill); color: var(--fix-ink); text-decoration: none; }
.opt { border-color: var(--alt-line); }
.opt-k { display: inline-block; padding: 5px 9px; border-radius: 7px; background: var(--ink); color: var(--paper); font: 600 12px/1 var(--sans); letter-spacing: .02em; }
.opt-h { margin-top: 12px; font-size: 18px; line-height: 1.3; color: var(--ink); }
.opt-d { margin-top: 8px; font-size: 15.5px; line-height: 1.5; }
.alt-vigente { padding: 13px 16px 14px; border-radius: 10px; background: var(--white); border: 1px solid var(--alt-line); border-left: 3px solid var(--rose-2); }
.opt-draft { margin-top: 12px; padding: 10px 12px 11px; border-radius: 8px; background: #F5F8FB; border-left: 3px dashed #2B5B84; }
.opt-draft-k { margin-bottom: 5px; font: 600 10.5px/1.3 var(--sans); letter-spacing: .07em; text-transform: uppercase; color: #2B5B84; }
.opt-draft-t { font-size: 14.5px; line-height: 1.55; color: var(--body); overflow-wrap: break-word; }
.prop-ref { padding-top: 12px; border-top: 1px solid var(--fix-line); font: 400 12.5px/1.45 var(--sans); color: var(--muted); overflow-wrap: anywhere; }
.alt .prop-ref { border-top-color: var(--alt-line); }
.prop-empty { margin-top: 28px; padding: 30px 24px; border: 1px dashed var(--line-2); border-radius: 14px; text-align: center; font: 400 14.5px/1.5 var(--sans); color: var(--muted); }

/* colophon */
.colophon {
  margin-top: 136px; padding: 26px 0 56px; border-top: 1px solid var(--line);
  display: grid; grid-template-columns: minmax(0, 1.6fr) minmax(0, 1fr); gap: 16px 56px;
  font: 400 13px/1.6 var(--sans); color: var(--muted);
}
.colophon p + p { margin-top: 4px; }
.colophon .right { text-align: right; }
.colophon code { font: inherit; }

/* page index: one nav. Below 1180px it is a sticky bar (current section, numbered strip, sheet);
   from 1180px it is a fixed rail left of the reading column, and the dossier band runs under it */
.toc {
  position: sticky; top: 0; z-index: 50; background: var(--paper); border-bottom: 1px solid var(--line);
  font-family: var(--sans); transition: background-color .2s, border-color .2s;
}
.toc.in-dossier { background: var(--dossier); border-bottom-color: var(--dossier-line); }
.toc-bar { display: flex; align-items: center; gap: 12px; height: 52px; max-width: var(--page); margin: 0 auto; padding: 0 var(--gutter); }
.toc-toggle {
  all: unset; box-sizing: border-box; display: inline-flex; align-items: center; gap: 9px; flex: 0 0 auto; min-width: 0; max-width: 66%;
  height: 36px; padding: 0 11px 0 13px; border-radius: 10px; background: var(--white); border: 1px solid var(--line-2);
  font: 500 13.5px/1 var(--sans); color: var(--ink); cursor: pointer; transition: border-color .16s;
}
.toc-toggle:hover, .toc-toggle[aria-expanded="true"] { border-color: var(--ink); }
.toc-toggle:focus-visible { outline: 2px solid var(--blue); outline-offset: 2px; }
.toc-word { flex: none; font: 600 11px/1 var(--sans); letter-spacing: .07em; text-transform: uppercase; color: var(--faint); }
.toc-now { min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; font-weight: 600; line-height: 1.3; }
.toc-toggle svg { flex: none; color: var(--muted); transition: transform .18s; }
.toc-toggle[aria-expanded="true"] svg { transform: rotate(180deg); }
.toc-strip {
  position: relative; display: flex; align-items: center; gap: 3px; flex: 1 1 0; min-width: 0;
  padding: 3px 0; overflow-x: auto; overscroll-behavior-x: contain; scrollbar-width: none;
}
.toc-strip::-webkit-scrollbar { display: none; }
.toc-strip a {
  flex: none; display: grid; place-items: center; width: 32px; height: 32px; border-radius: 9px;
  font: 600 12.5px/1 var(--sans); color: var(--muted); text-decoration: none; transition: background-color .16s, color .16s;
}
.toc-strip a:first-child { margin-left: auto; }
.toc-strip a:hover { color: var(--ink); }
.toc-strip a.sp { background: var(--dossier); box-shadow: inset 0 0 0 1px var(--dossier-line); color: var(--ink); }
.toc.in-dossier .toc-strip a.sp { background: var(--paper); }
.toc-strip a.on, .toc.in-dossier .toc-strip a.on { background: var(--ink); box-shadow: none; color: var(--paper); }
.toc-strip i { flex: none; width: 1px; height: 16px; margin: 0 6px; background: var(--line-2); }
.toc-panel {
  display: none; position: absolute; left: 0; right: 0; top: 100%; max-height: 78vh; overflow-y: auto; overscroll-behavior: contain;
  padding: 20px var(--gutter) 24px; background: var(--paper); border-top: 1px solid var(--line); border-bottom: 1px solid var(--line-2);
  box-shadow: 0 26px 40px -30px rgba(20, 20, 19, .4);
}
.toc.open .toc-panel { display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 20px 32px; align-items: start; }
.toc-shade { position: fixed; inset: 0; z-index: 45; background: rgba(20, 20, 19, .2); }
.toc-label {
  display: flex; align-items: baseline; gap: 8px; margin-bottom: 8px; padding-left: 12px;
  font: 600 11px/1.4 var(--sans); letter-spacing: .07em; text-transform: uppercase; color: var(--faint); text-decoration: none;
}
.toc ul { list-style: none; margin: 0; padding: 0; border-left: 1px solid var(--line); }
.toc li a {
  display: flex; align-items: baseline; margin-left: -1px; padding: 10px 8px 10px 11px; border-left: 2px solid transparent;
  font: 500 14.5px/1.3 var(--sans); color: var(--muted); text-decoration: none; transition: color .16s, border-color .16s;
}
.toc li a b { flex: none; font-weight: 600; color: var(--faint); transition: color .16s; }
.toc li a i { flex: none; font-style: normal; white-space: pre; color: var(--stone); }
.toc li a:hover { color: var(--ink); }
.toc li a[aria-current] { border-left-color: var(--ink); color: var(--ink); font-weight: 600; }
.toc li a[aria-current] b { color: var(--ink); }
.toc-special { padding: 13px 8px 8px; border-radius: 12px; background: var(--dossier); border: 1px solid var(--dossier-line); transition: background-color .2s, border-color .2s; }
.toc-special .toc-label { padding-left: 5px; color: var(--ink); }
.toc-special .toc-label::before { content: ""; flex: none; width: 7px; height: 7px; border-radius: 2px; background: var(--ochre); transform: translateY(-1px) rotate(45deg); }
.toc-special .toc-label[aria-current] { text-decoration: underline; text-decoration-color: var(--ochre); text-decoration-thickness: 2px; text-underline-offset: 4px; }
.toc-special ul { border-left-color: var(--dossier-line); }
.toc-special li a { color: var(--body); }
.toc-special li a b { color: var(--muted); }
.toc-special li a[aria-current] { border-left-color: var(--ochre); color: var(--ink); }
.toc.in-dossier .toc-special { background: var(--paper); border-color: var(--dossier-rule); }
/* salario mínimo: four shocks as before-and-after bars, then every mention as one split bar */
.shock .rose { --pc: var(--rose-2); } .shock .ochre { --pc: var(--ochre-2); }
.shock .blue { --pc: var(--blue-2); } .shock .sage { --pc: var(--sage-2); }
.shock .proof-fig { flex: none; }
.shock + .fig-note { margin: 18px auto 0; max-width: 700px; }
.sm-key { display: flex; flex-wrap: wrap; gap: 4px 16px; margin-bottom: 14px; }
.sm-key span { display: inline-flex; align-items: center; gap: 7px; }
.sm-key i { width: 16px; height: 8px; border-radius: 4px; background: var(--pc); }
.sm-key i.to { opacity: .4; }
.sm-row { display: grid; grid-template-columns: minmax(0, 1fr) auto; gap: 2px 14px; align-items: baseline; }
.sm-row + .sm-row { margin-top: 13px; }
.sm-row > b { font-size: 13.5px; white-space: nowrap; font-variant-numeric: tabular-nums lining-nums; }
.sm-bar { grid-column: 1 / -1; position: relative; height: 12px; margin-top: 5px; border-radius: 6px; overflow: hidden; background: var(--surface); box-shadow: inset 0 0 0 1px var(--line); }
.sm-bar i { position: absolute; left: 0; top: 0; bottom: 0; background: var(--pc); }
.sm-bar i.to { opacity: .4; }
.sm-bar i.open { opacity: 1; background: repeating-linear-gradient(135deg, var(--pc) 0 2px, transparent 2px 6px); }
.share { display: flex; gap: 2px; height: 46px; margin-top: 18px; border-radius: 8px; overflow: hidden; }
.share span { display: grid; place-items: center; min-width: 0; font: 600 12.5px/1 var(--sans); color: var(--ink); font-variant-numeric: tabular-nums lining-nums; }
.share .sage { background: var(--sage-2); } .share .ochre { background: var(--ochre-2); } .share .stone { background: var(--stone); }
.share .blue { background: var(--blue-2); } .share .plain, .dab.plain { background: var(--line); box-shadow: inset 0 0 0 1px var(--line-2); }
.share + .legend { margin-top: 14px; }
.canvas + .ledger { margin-top: 8px; }
.ledger tbody th .dab { margin-right: 10px; }
.lawlist { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 0 32px; margin: 12px 0 0; padding: 0; list-style: none; font: 400 14px/1.35 var(--sans); color: var(--ink); }
.lawlist li { display: flex; justify-content: space-between; align-items: baseline; gap: 14px; padding: 11px 0; border-bottom: 1px solid var(--line); }
.lawlist em { flex: none; font-style: normal; color: var(--muted); white-space: nowrap; }
.lawlist + .fig-note { margin-top: 16px; }
@media (min-width: 1180px) {
  :root { --rail: 220px; --bar: 0px; --vw: calc(100vw - 220px); --hero-text: 468px; }
  body { padding-left: var(--rail); }
  .toc, .toc.in-dossier {
    position: fixed; left: 0; top: 0; bottom: 0; z-index: 40; width: var(--rail); padding: 26px 8px 24px 16px;
    background: none; border: 0; overflow-y: auto; overscroll-behavior: contain; scrollbar-width: none;
  }
  .toc::-webkit-scrollbar { display: none; }
  .toc-bar, .toc-shade { display: none; }
  .toc-panel, .toc.open .toc-panel {
    display: block; position: static; max-height: none; overflow: visible; padding: 0; background: none; border: 0; box-shadow: none;
  }
  .toc-group + .toc-group { margin-top: 22px; }
  .toc li a { padding: 6px 0 6px 10px; font-size: 13px; letter-spacing: -.005em; }
  .toc-special, .toc-prop { padding-inline: 6px; }
  /* the dossier band stays full-bleed: it slides back under the rail */
  .frontera { margin-left: calc(var(--rail) * -1); padding-left: var(--rail); }
}

@media (max-width: 900px) {
  :root { --gutter: 20px; }
  .nav { padding-block: 16px; }
  .hero { grid-template-columns: minmax(0, 1fr); min-height: 0; }
  .hero-plot { position: relative; inset: auto; height: 62vw; min-height: 240px; max-height: 420px; }
  .hero-art figcaption { position: static; max-width: none; padding: 6px var(--gutter) 0; }
  .hero-text { padding: 20px var(--gutter) 36px; max-width: 640px; }
  .strip { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .strip > div:nth-child(-n+2) { border-bottom: 1px solid var(--line); }
  .strip.five { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .strip.five > div:nth-child(-n+4) { border-bottom: 1px solid var(--line); }
  .also-sub { margin-top: 64px; }
  .alcance { padding-top: 88px; }
  .epi { padding: 0 22px 2px; }
  .epi-head { display: none; }
  .epi-row { grid-template-columns: minmax(0, 1fr); gap: 12px; }
  .epi-l { display: block; }
  .ledger { padding: 4px 18px 6px; }
  .finding { padding-top: 88px; }
  .cards { grid-template-columns: 1fr; }
  .minis { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .also { margin-top: 80px; }
  .canvas, .also .canvas { padding: 28px 0 28px; }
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
  .frontera { margin-top: 96px; padding: 56px 0 76px; }
  .dossier-head { grid-template-columns: minmax(0, 1fr); }
  .bloque { margin-top: 64px; padding-top: 56px; }
  .frontera .canvas { padding: 26px 16px 24px; }
  .strip.trio { grid-template-columns: 1fr; }
  .strip.trio > div:nth-child(-n+2) { border-bottom: 0; }
  .strip.trio > div + div { border-top: 1px solid var(--line); }
  .readout.tri { grid-template-columns: 1fr; }
  .readout.tri > div:nth-child(even) { padding-left: 0; border-left: 0; }
  .readout.tri > div + div { border-top: 1px solid var(--line); }
  .readout.tri .u { max-width: none; }
  .proofs { grid-template-columns: minmax(0, 1fr); }
  .bands { grid-template-columns: repeat(2, minmax(0, 1fr)); }
  .lawlist { grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 0 24px; }
  .head.sub { margin-top: 56px; }
  .prop-key { grid-template-columns: minmax(0, 1fr); }
  .prop-dir { margin-top: 64px; }
  .filter-row { grid-template-columns: minmax(0, 1fr); }
}
@media (max-width: 760px) {
  .diff, .opts { grid-template-columns: minmax(0, 1fr); }
}
@media (max-width: 560px) {
  body { font-size: 17px; }
  .kicker, h2 { font-size: 23px; }
  .card { padding: 22px 20px 20px; }
  .card h3 { font-size: 20px; }
  .minis { grid-template-columns: 1fr; }
  .mini { padding: 18px 20px; }
  .mini h3 { font-size: 17.5px; }
  .seg { display: flex; }
  .seg-row .seg { flex: 1 1 auto; }
  .card dl div { grid-template-columns: 1fr; gap: 1px; }
  .count { margin-left: 0; }
  .strip.five .n { font-size: 29px; }
  .ledger .opt { display: none; }
  .ledger tbody th { font-size: 16px; }
  .metric .v { font-size: 38px; }
  .metric .v.wrap { font-size: 30px; }
  .readout .v { font-size: 25px; }
  .strip { gap: 0 20px; }
  .strip .n { font-size: 29px; }
  .inspect .v { font-size: 30px; }
  .inspect .v small { display: block; margin: 8px 0 0; }
  .pill { height: 38px; }
  .nav-go { display: none; }
  .frontera h2 { font-size: 31px; }
  .bloque h3 { font-size: 23px; }
  .dossier-intro { font-size: 18px; }
  .s-b .pill { height: 34px; }
  .toc.open .toc-panel { grid-template-columns: minmax(0, 1fr); }
  .toc-bar { gap: 10px; }
  .seg.wrap button { height: auto; min-height: 30px; padding-block: 6px; line-height: 1.3; white-space: normal; }
  .readout.fine .v { font-size: 21px; }
  .proof { padding: 20px 18px 20px; }
  .proof h4, .head.sub h4 { font-size: 20px; }
  .proof-fig { padding: 16px 14px 14px; }
  .count.proved { margin-left: 0; }
  .prop { padding: 20px 18px 18px 22px; }
  .prop h4 { font-size: 19.5px; }
  .prop-group-head h3, .prop-dir h3 { font-size: 22px; }
  .lean-ok { margin-left: 0; }
  .readout.ba .v { font-size: 22px; }
  .lawlist { grid-template-columns: minmax(0, 1fr); }
  .share { height: 40px; }
  .share span { font-size: 11.5px; }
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
const PROP = '#2B5B84';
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

// ---- Apartado especial E: Constitución, filters ----------------------------------------------
const cpeumCards = [...document.querySelectorAll('#cpeum-cards .card')];
document.querySelectorAll('#cpeum-filters .pill').forEach(btn => btn.addEventListener('click', () => {
  document.querySelectorAll('#cpeum-filters .pill').forEach(b => b.setAttribute('aria-pressed', b === btn));
  const f = btn.dataset.filter;
  cpeumCards.forEach(c => { c.hidden = !(f === 'all' || c.dataset.group === f); });
}));

// ---- Apartado especial F: Ley de Amparo, filters ---------------------------------------------
const amparoCards = [...document.querySelectorAll('#amparo-cards .card')];
document.querySelectorAll('#amparo-filters .pill').forEach(btn => btn.addEventListener('click', () => {
  document.querySelectorAll('#amparo-filters .pill').forEach(b => b.setAttribute('aria-pressed', b === btn));
  const f = btn.dataset.filter;
  amparoCards.forEach(c => { c.hidden = !(f === 'all' || c.dataset.group === f); });
}));

// ---- Apartado especial G: CNPP, filters ------------------------------------------------------
const cnppCards = [...document.querySelectorAll('#cnpp-cards .card')];
document.querySelectorAll('#cnpp-filters .pill').forEach(btn => btn.addEventListener('click', () => {
  document.querySelectorAll('#cnpp-filters .pill').forEach(b => b.setAttribute('aria-pressed', b === btn));
  const f = btn.dataset.filter;
  cnppCards.forEach(c => { c.hidden = !(f === 'all' || c.dataset.group === f); });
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

// ---- Hallazgo 3: ISR 2026, the subsidio al empleo and worker IMSS quotas ----------------------
let isrMode = 'isr';
const isrPick = { isr: D.isr.initial, nomina: D.nomina.initial };
let isr = null;
const peso = c => '$' + Math.round(c / 100).toLocaleString('en-US');
const compact = c => c >= 1e8 ? '$' + (c / 1e8).toFixed(3) + 'M' : '$' + (c / 1e5).toFixed(1) + 'k';

// Dabs along one straight or flat run, cut cleanly at both ends.
function run(svg, id, seed, x0, x1, f, tint, o) {
  const clip = el('clipPath', { id }, svg);
  el('rect', { x: n1(x0), y: -40, width: n1(Math.max(0, x1 - x0)), height: 4000 }, clip);
  const dabs = new Dabs();
  stream(dabs, prng(seed), Object.assign({ x0, x1, f, tint }, o));
  el('g', { 'clip-path': `url(#${id})` }, svg).appendChild(dabs.render(svg));
}

// Axes of a net-income chart: gross on x, net on y, both in centavos.
function frame(box, C, o) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 340 : 440;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = o.mL[small ? 0 : 1], mR = small ? 6 : 22, mT = 26, mB = small ? 40 : 46;
  const x = c => mL + (c - C.x0) / (C.x1 - C.x0) * (W - mL - mR);
  const y = c => mT + (C.y1 - c) / (C.y1 - C.y0) * (H - mT - mB);
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5, yAxis = H - mB;
  const fmt = small && o.compact ? compact : peso;
  for (let v = C.y0; v <= C.y1; v += C.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v > C.y0) label(svg, mL - 10, y(v) + 4, fmt(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  // C.xt0: first tick, when the window does not start on a multiple of the step
  const t0 = C.xt0 === undefined ? C.x0 : C.xt0, last = Math.round((C.x1 - t0) / C.xstep);
  for (let i = 0; i <= last; i++) {
    const v = t0 + i * C.xstep;
    el('path', { d: `M${n1(x(v))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && (last - i) % 2) continue;
    label(svg, x(v), yAxis + 27, fmt(v), { 'font-size': fs, 'text-anchor': i === last ? 'end' : (i === 0 && t0 === C.x0 ? 'start' : 'middle') });
  }
  return { svg, W, H, small, mL, mR, mT, x, y, fs, fb, yAxis };
}
const between = (f, a, b) => { const xa = f.x(a.g), xb = f.x(b.g), ya = f.y(a.net), yb = f.y(b.net); return px => ya + (yb - ya) * (px - xa) / (xb - xa); };
const strands = small => ({ n: small ? 4 : 5, thick: small ? 7 : 10, w: small ? 2.5 : 3.1, len: small ? 8 : 11, gap: small ? 3 : 3.8, jit: small ? 1.4 : 2 });
// Ochre wash over a dead zone, the dashed level of the last good income and the drop arrow.
function deadZone(f, wash, top, bottom, be) {
  const xT = f.x(top.g), xB = f.x(be.g), yTop = f.y(top.net), yBot = f.y(bottom.net);
  el('rect', { x: n1(xT), y: f.mT, width: n1(xB - xT), height: n1(f.yAxis - f.mT), fill: TINT.ochre[2], 'fill-opacity': 0.24 }, wash);
  el('path', { d: `M${n1(xT)} ${n1(yTop)}H${n1(xB)}L${n1(xT)} ${n1(yBot)}Z`, fill: TINT.ochre[1], 'fill-opacity': 0.4 }, wash);
  return { xT, xB, yTop, yBot };
}
function dropMarks(f, z) {
  el('path', { d: `M${n1(z.xT)} ${n1(z.yTop)}H${n1(z.xB)}`, stroke: INK, 'stroke-opacity': 0.5, 'stroke-dasharray': '4 4' }, f.svg);
  el('path', {
    d: `M${n1(z.xT)} ${n1(z.yTop + 7)}V${n1(z.yBot - 9)}M${n1(z.xT - 4.5)} ${n1(z.yBot - 15)}L${n1(z.xT)} ${n1(z.yBot - 8)}L${n1(z.xT + 4.5)} ${n1(z.yBot - 15)}`,
    fill: 'none', stroke: INK, 'stroke-width': 1.3, 'stroke-linejoin': 'round',
  }, f.svg);
  [[z.xT, z.yTop], [z.xT, z.yBot], [z.xB, z.yTop]].forEach(([cx, cy]) => el('circle', { cx: n1(cx), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, f.svg));
}

// One cliff: net income rises, drops on one centavo and only recovers at the break-even point.
function cliffChart(box, C, o) {
  const f = frame(box, C, o), { svg, small, mL, mR, mT, W, fs, fb } = f, L = C.labels;
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  const z = deadZone(f, wash, C.top, C.bottom, C.be), { xT, xB, yTop, yBot } = z;
  const s = strands(small);
  run(svg, o.id + '-a', o.seed, f.x(C.start.g), xT, between(f, C.start, C.top), TINT.sage, s);
  run(svg, o.id + '-b', o.seed + 10, xT, xB, between(f, C.bottom, C.be), TINT.rose, s);
  run(svg, o.id + '-c', o.seed + 20, xB, f.x(C.end.g), between(f, C.be, C.end), TINT.sage, s);
  dropMarks(f, z);
  // seven-figure amounts leave no room for the two-line label on a phone
  const tight = small && o.compact;
  if (!tight) label(svg, xT - 10, yTop - 28, L.cap, { 'text-anchor': 'end', 'font-size': fs });
  label(svg, xT - 10, yTop - 11, tight ? L.top_short : L.top, { 'text-anchor': 'end', fill: TEXT.sage, 'font-weight': 600, 'font-size': fb });
  if (small) label(svg, xT + 12, yBot + 19, L.bottom, { 'text-anchor': 'start', fill: TEXT.rose, 'font-weight': 600, 'font-size': fb });
  else label(svg, xT - 10, yBot + 5, L.bottom, { 'text-anchor': 'end', fill: TEXT.rose, 'font-weight': 600, 'font-size': fb });
  const yDrop = yTop + (yBot - yTop) * (small ? 0.22 : 0.3);
  label(svg, xT + 11, yDrop, L.drop, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': small ? 13 : 15.5 });
  if (!small) label(svg, xT + 11, yDrop + 17, L.sub, { 'text-anchor': 'start', fill: INK, 'font-size': fs });
  const mid = (xT + xB) / 2;
  if (small) {
    label(svg, mid, mT + 15, 'Zona muerta', { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
    label(svg, mid, mT + 30, L.dead_short, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, mid, mT + 17, L.dead, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fb });
  }
  if (!small) {
    label(svg, xB + 12, yTop + 21, L.be, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': fb });
    label(svg, xB + 12, yTop + 38, 'punto de equilibrio', { 'text-anchor': 'start', 'font-size': fs });
  } else {
    const be = small ? L.be : L.be + ', punto de equilibrio';
    const half = be.length * (small ? 3.3 : 3.6);
    label(svg, clamp(xB + (small ? 0 : half + 12), mL + half, W - mR - half), yTop - (small ? 13 : 12), be, { fill: INK, 'font-weight': 600, 'font-size': fb });
  }
  return Object.assign(f, { mark: el('g', {}, svg) });
}

// Two cliffs on one scale: the IMSS quota above the minimum wage and the end of the subsidio.
function nominaChart(box) {
  const N = D.nomina, f = frame(box, N, { mL: [52, 70] }), { svg, small, mL, mR, mT, W, fs, fb } = f;
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  const zones = N.cliffs.map(c => deadZone(f, wash, N[c.top], N[c.bottom], N[c.be]));
  const s = strands(small), xK = f.x(N.kink.g);
  const toKink = between(f, N.be1, N.kink), fromKink = between(f, N.kink, N.top2);
  run(svg, 'nom-a', 126, f.x(N.start.g), zones[0].xT, between(f, N.start, N.top1), TINT.sage, s);
  run(svg, 'nom-b', 136, zones[0].xT, zones[0].xB, between(f, N.bottom1, N.be1), TINT.rose, s);
  run(svg, 'nom-c', 146, zones[0].xB, zones[1].xT, px => (px < xK ? toKink(px) : fromKink(px)), TINT.sage, s);
  run(svg, 'nom-d', 156, zones[1].xT, zones[1].xB, between(f, N.bottom2, N.be2), TINT.rose, s);
  run(svg, 'nom-e', 166, zones[1].xB, f.x(N.end.g), between(f, N.be2, N.end), TINT.sage, s);
  zones.forEach((z, i) => {
    const c = N.cliffs[i];
    dropMarks(f, z);
    if (small) {
      const end = z.xT + 124 > W - mR, at = { 'text-anchor': end ? 'end' : 'start' }, tx = end ? W - mR : z.xT + 2;
      label(svg, tx, z.yBot + 19, c.drop, Object.assign({ fill: INK, 'font-weight': 600, 'font-size': 13 }, at));
      label(svg, tx, z.yBot + 34, 'zona muerta: ' + c.dead, Object.assign({ fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs }, at));
      return;
    }
    const cx = clamp((z.xT + z.xB) / 2, mL + 78, W - mR - 78);
    label(svg, cx, mT + 17, 'Zona muerta: ' + c.dead, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fb });
    label(svg, cx, mT + 34, c.range, { fill: TEXT.ochre, 'font-size': fs });
    label(svg, z.xT + 12, z.yBot + 27, c.drop, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': 15.5 });
    label(svg, z.xT + 12, z.yBot + 44, 'por ganar $0.01 más', { 'text-anchor': 'start', fill: INK, 'font-size': fs });
  });
  return Object.assign(f, { mark: el('g', {}, svg) });
}

function drawIsr() {
  const box = $('#isr-chart');
  isr = isrMode === 'isr' ? cliffChart(box, D.isr, { id: 'isr', seed: 96, mL: [52, 70] }) : nominaChart(box);
  paintIsr();
}

function paintIsr() {
  const nomina = isrMode === 'nomina', S = nomina ? D.nomina : D.isr, V = D.isr.views[isrMode], P = S.presets[isrPick[isrMode]];
  document.querySelectorAll('#isr-mode button').forEach(b => b.setAttribute('aria-pressed', b.dataset.mode === isrMode));
  document.querySelectorAll('[data-isr]').forEach(n => { n.hidden = n.dataset.isr !== isrMode; });
  document.querySelectorAll('.preset-row[data-isr] .pill').forEach(b => b.setAttribute('aria-pressed', b.dataset.preset === isrPick[b.parentNode.dataset.isr]));
  $('#isr-title').textContent = V.title;
  $('#isr-note').textContent = V.note;
  $('#isr-chart svg').setAttribute('aria-label', V.aria);
  $('#isr-callout').innerHTML = `<strong>${P.lead}</strong> ${P.callout}`;
  if (nomina) {
    $('#nom-g').textContent = P.g;
    $('#nom-i').textContent = P.isr;
    $('#nom-m').textContent = P.imss;
    $('#nom-n').textContent = P.net;
  } else {
    $('#isr-g').textContent = P.g;
    $('#isr-t').textContent = P.tariff;
    $('#isr-s').textContent = P.subsidy;
    $('#isr-n').textContent = P.net;
    $('#isr-w').textContent = `ISR retenido: ${P.withheld}`;
  }
  if (!isr) return;
  const c = isr;
  c.mark.replaceChildren();
  const g = el('g', { class: 'note' }, c.mark);
  if (P.gc < S.x0) {
    label(g, c.mL + 8, c.yAxis - 9, '← ' + P.g + (c.small ? '' : ', a la izquierda de esta escala'), { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': c.fs });
    return;
  }
  if (P.gc > S.x1) {
    label(g, c.W - c.mR - 8, c.yAxis - 9, P.g + (c.small ? '' : ', a la derecha de esta escala') + ' →', { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': c.fs });
    return;
  }
  const px = c.x(P.gc), py = c.y(P.netc);
  el('path', { d: `M${n1(px)} ${n1(py + 9)}V${c.yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.55, 'stroke-dasharray': '2 4', 'stroke-linecap': 'round' }, g);
  el('circle', { cx: n1(px), cy: n1(py), r: 9, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, g);
  el('circle', { cx: n1(px), cy: n1(py), r: 4.5, fill: INK }, g);
}
document.querySelectorAll('.preset-row[data-isr] .pill').forEach(b => b.addEventListener('click', () => { isrPick[b.parentNode.dataset.isr] = b.dataset.preset; paintIsr(); }));
document.querySelectorAll('#isr-mode button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.mode === isrMode) return;
  isrMode = b.dataset.mode;
  drawIsr();
  drawCanvasPaper();
}));

// ---- Hallazgo 4: RESICO, the rate applies to the whole revenue ------------------------------
let resicoTab = D.resico.initial;

function drawResico() {
  const V = D.resico.views[resicoTab];
  document.querySelectorAll('#resico-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === resicoTab));
  document.querySelectorAll('[data-resico]').forEach(n => { n.hidden = n.dataset.resico !== resicoTab; });
  $('#resico-title').textContent = V.title;
  $('#resico-callout').innerHTML = V.callout;
  $('#resico-chart svg').setAttribute('aria-label', V.aria);
  cliffChart($('#resico-chart'), V, { id: 'rs', seed: 213, mL: [58, 86], compact: true });
}
document.querySelectorAll('#resico-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === resicoTab) return;
  resicoTab = b.dataset.tab;
  drawResico();
  drawCanvasPaper();
}));

// ---- Hallazgos 5 and 6: bars on one peso scale and the 15-year step --------------------------
// Pastel segments over a stone track, a dashed reference amount and a bracket for the gap.
function barsChart(box, C, id) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, barH = small ? 24 : 32;
  const mL = 1, mR = small ? 6 : 22, mT = C.mark ? 36 : 8;
  const fs = small ? 11.5 : 12.5, fb = small ? 12.5 : 14;
  const wide = (str, size) => str.length * size * 0.56;
  const x = v => mL + v / C.max * (W - mL - mR);
  const line = (xx, yy, parts, size) => {
    const t = label(svg, xx, yy, '', { 'text-anchor': 'start', 'font-size': size });
    parts.forEach(([str, tint, bold], i) => {
      const span = el('tspan', { fill: tint ? TEXT[tint] : (bold ? INK : MUTED), 'font-weight': bold ? 600 : 400 }, t);
      if (i) span.setAttribute('dx', 7);
      span.textContent = str;
    });
  };
  let cursor = mT;
  const tops = C.rows.map(r => {
    const top = cursor + 26 + (r.gap || 0);
    cursor = top + barH + 8 + (small && r.mark ? 34 : 17) + (small ? 14 : 18);
    return top;
  });
  const yAxis = cursor - 4, H = yAxis + 34;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  // a reference shared by every row; with `under` it is drawn first, so bars and labels sit over it
  const drawMark = () => {
    const xm = x(C.mark.v), str = small ? C.mark.small : C.mark.text, half = wide(str, fs) / 2;
    el('path', { d: `M${n1(xm)} ${mT - 6}V${yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.6, 'stroke-dasharray': '4 4' }, svg);
    label(svg, clamp(xm, mL + half, W - mR - half), mT - 14, str, { fill: INK, 'font-weight': 600, 'font-size': fs });
  };
  if (C.mark && C.mark.under) drawMark();
  const tracks = el('g', { filter: 'url(#crayon)' }, svg);
  const o = { n: small ? 5 : 7, thick: barH - 7, w: small ? 2.6 : 3.2, len: small ? 9 : 12, gap: small ? 3 : 3.6, jit: small ? 1.5 : 2.1 };
  C.rows.forEach((r, i) => {
    const top = tops[i], mid = top + barH / 2, under = top + barH + 18;
    if (r.track) el('rect', { x: n1(x(0)), y: top, width: n1(x(r.track) - x(0)), height: barH, rx: 4, fill: TINT.stone[2], 'fill-opacity': 0.5 }, tracks);
    r.segs.forEach(([a, b, tint], k) => {
      const xa = x(a), xb = x(b);
      // an amount too small for dabs is drawn as a thin solid mark
      if (xb - xa < 6) { el('rect', { x: n1(xa), y: top + 2, width: n1(Math.max(2, xb - xa)), height: barH - 4, fill: TINT[tint][0] }, svg); return; }
      run(svg, `${id}-${i}-${k}`, C.seed + i * 20 + k * 7, xa, xb, () => mid, TINT[tint], o);
      if (k) el('path', { d: `M${n1(xa)} ${top - 3}V${top + barH + 3}`, stroke: PAPER, 'stroke-width': 3 }, svg);
    });
    line(x(0) + 1, top - 10, small ? r.title.slice(0, 2) : r.title, fb);
    if (r.below) line(x(0) + 1, under, small && r.below_small ? r.below_small : r.below, fs);
    if (r.mark) {
      const xm = x(r.mark.v);
      el('path', { d: `M${n1(xm)} ${top - 5}V${top + barH + 5}`, stroke: INK, 'stroke-opacity': 0.6, 'stroke-dasharray': '4 4' }, svg);
      if (small) label(svg, x(0) + 1, under + 17, r.mark.small, { 'text-anchor': 'start', 'font-size': fs });
      else {
        const right = xm + 8 + wide(r.mark.text, fs) < W - mR;
        label(svg, right ? xm + 8 : xm - 8, under, r.mark.text, { 'text-anchor': right ? 'start' : 'end', 'font-size': fs });
      }
    }
    if (r.after) label(svg, x(r.after.v) + 10, mid + 4.5, small ? r.after.small : r.after.text, { 'text-anchor': 'start', fill: TEXT[r.after.tint], 'font-weight': 600, 'font-size': fb });
    if (r.bracket) {
      const a = x(r.bracket.a) + 3, b = x(r.bracket.b) - 3;
      el('path', { d: `M${n1(a)} ${mid - 6}v12M${n1(a)} ${mid}H${n1(b)}M${n1(b)} ${mid - 6}v12`, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, svg);
      const str = small ? r.bracket.small : r.bracket.text, half = wide(str, fb) / 2;
      label(svg, clamp((a + b) / 2, mL + half, W - mR - half), under, str, { fill: INK, 'font-weight': 600, 'font-size': fb });
    }
  });
  if (C.mark && !C.mark.under) drawMark();
  const last = Math.floor(C.max / C.step);
  for (let i = 0; i <= last; i++) {
    const v = i * C.step;
    el('path', { d: `M${n1(x(v))} ${yAxis}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && (last - i) % 2) continue;
    label(svg, x(v), yAxis + 24, peso(v), { 'font-size': fs, 'text-anchor': v === C.max ? 'end' : (i ? 'middle' : 'start') });
  }
}

// Seniority premium on resignation: nothing for 14 years, then every year at once.
function stepChart(box, S) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 340 : 440;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 52 : 70, mR = small ? 6 : 22, mT = 26, mB = small ? 40 : 46, yAxis = H - mB;
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5, xEnd = S.years + 0.6;
  const x = t => mL + t / xEnd * (W - mL - mR);
  const y = c => mT + (S.y1 - c) / S.y1 * (yAxis - mT);
  const fmt = small ? c => '$' + Math.round(c / 1e5) + 'k' : peso;
  for (let v = 0; v <= S.y1; v += S.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v) label(svg, mL - 10, y(v) + 4, fmt(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  for (let t = 0; t <= S.years; t++) {
    el('path', { d: `M${n1(x(t))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && t % 5) continue;
    label(svg, x(t), yAxis + 27, t === S.years && !small ? t + ' años' : t, { 'font-size': fs });
  }
  const xC = x(S.cliff), y0 = y(0), s = strands(small);
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  el('rect', { x: n1(x(0)), y: mT, width: n1(xC - x(0)), height: n1(yAxis - mT), fill: TINT.ochre[2], 'fill-opacity': 0.24 }, wash);
  run(svg, 'liq-zero', 415, x(0), xC, () => y0 - 4, TINT.ochre, s);
  S.zones.forEach((z, zi) => {
    let risers = '';
    for (let yr = S.cliff; yr <= S.years; yr++) {
      const a = x(yr), b = x(Math.min(yr + 1, xEnd)), level = y(z.vals[yr]);
      run(svg, `liq-${zi}-${yr}`, 420 + zi * 100 + yr, a, b, () => level, TINT[z.tint], s);
      if (yr > S.cliff) risers += `M${n1(a)} ${n1(y(z.vals[yr - 1]))}V${n1(level)}`;
    }
    el('path', { d: risers, fill: 'none', stroke: TINT[z.tint][0], 'stroke-opacity': 0.55, 'stroke-width': 1.2 }, svg);
  });
  const tops = S.zones.map(z => y(z.vals[S.cliff])), yTop = Math.min(...tops);
  el('path', {
    d: `M${n1(xC)} ${n1(y0 - 7)}V${n1(yTop + 9)}M${n1(xC - 4.5)} ${n1(yTop + 15)}L${n1(xC)} ${n1(yTop + 8)}L${n1(xC + 4.5)} ${n1(yTop + 15)}`,
    fill: 'none', stroke: INK, 'stroke-width': 1.3, 'stroke-linejoin': 'round',
  }, svg);
  [y0, ...tops].forEach(cy => el('circle', { cx: n1(xC), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, svg));
  S.zones.forEach((z, zi) => label(svg, xC - 12, tops[zi] + 5, small ? z.jump : z.name + ': ' + z.jump, { 'text-anchor': 'end', fill: TEXT[z.tint], 'font-weight': 600, 'font-size': small ? 13 : 15.5 }));
  label(svg, xC - 12, Math.max(...tops) + 23, S.sub, { 'text-anchor': 'end', fill: INK, 'font-size': fs });
  const mid = (x(0) + xC) / 2;
  if (small) {
    label(svg, mid, y0 - 36, S.zero_small[0], { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
    label(svg, mid, y0 - 21, S.zero_small[1], { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, mid, y0 - 22, S.zero, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fb });
  }
}

let aguiTab = D.aguinaldo.initial;
function drawAgui() {
  const V = D.aguinaldo.views[aguiTab];
  document.querySelectorAll('#agui-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === aguiTab));
  document.querySelectorAll('[data-agui]').forEach(n => { n.hidden = n.dataset.agui !== aguiTab; });
  $('#agui-title').textContent = V.title;
  $('#agui-note').textContent = V.note;
  $('#agui-callout').innerHTML = V.callout;
  $('#agui-chart svg').setAttribute('aria-label', V.aria);
  barsChart($('#agui-chart'), Object.assign({ seed: V.seed }, V.chart), 'ag');
}
document.querySelectorAll('#agui-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === aguiTab) return;
  aguiTab = b.dataset.tab;
  drawAgui();
  drawCanvasPaper();
}));

let liqTab = D.liq.initial;
function drawLiq() {
  const V = D.liq.views[liqTab];
  document.querySelectorAll('#liq-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === liqTab));
  document.querySelectorAll('[data-liq]').forEach(n => { n.hidden = n.dataset.liq !== liqTab; });
  $('#liq-title').textContent = V.title;
  $('#liq-note').textContent = V.note;
  $('#liq-callout').innerHTML = V.callout;
  if (V.chart) {
    $('#liq-chart svg').setAttribute('aria-label', V.aria);
    stepChart($('#liq-chart'), V.chart);
  } else {
    V.charts.forEach((c, i) => {
      const box = $('#liq-bars-' + i);
      $('svg', box).setAttribute('aria-label', c.aria);
      barsChart(box, c, 'lq' + i);
    });
  }
}
document.querySelectorAll('#liq-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === liqTab) return;
  liqTab = b.dataset.tab;
  drawLiq();
  drawCanvasPaper();
}));

// ---- Abolished bodies still named in live articles ------------------------------------------
function drawOrgans() {
  const box = $('#org-chart'), svg = $('svg', box), rows = D.organs;
  const W = box.clientWidth, small = W < 640, rowH = small ? 46 : 34, barH = small ? 12 : 14;
  const H = rows.length * rowH + 4, fs = small ? 12.5 : 13, max = rows[0].n;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const wide = str => str.length * fs * 0.54;
  const xL = small ? 0 : 128, room = W - xL - 14;
  const trail = r => r.n + (r.full ? ' · ' + r.full : '');
  // widest scale at which every bar still leaves room for its count and full name
  let named = !small, scale = (room - 30) / max;
  if (named) {
    const fit = Math.min(...rows.map(r => (room - wide(trail(r))) / r.n));
    if (fit >= scale * 0.5) scale = Math.min(scale, fit); else named = false;
  }
  const o = { n: small ? 4 : 5, thick: barH - 4, w: small ? 2.5 : 3, len: small ? 8 : 11, gap: small ? 3 : 3.6, jit: small ? 1.4 : 1.9 };
  rows.forEach((r, i) => {
    const y0 = i * rowH, yBar = y0 + (small ? 31 : rowH / 2 + 2), xEnd = xL + r.n * scale;
    run(svg, 'org-' + i, 301 + i * 10, xL, xEnd, () => yBar, TINT.rose, o);
    const head = label(svg, 0, small ? y0 + 15 : yBar + 4.5, '', { 'text-anchor': 'start', 'font-size': fs });
    const add = (t, str, attrs) => { const span = el('tspan', attrs, t); span.textContent = str; };
    if (small) {
      const both = r.short + '  ' + r.full;
      if (r.full && wide(both) <= W) { add(head, r.short, { fill: INK, 'font-weight': 600 }); add(head, r.full, { fill: MUTED, dx: 7 }); }
      else add(head, r.full && wide(r.full) <= W ? r.full : r.short, { fill: INK, 'font-weight': 600 });
    } else {
      add(head, r.short, { fill: INK, 'font-weight': 600 });
    }
    const tail = label(svg, xEnd + 10, yBar + 4.5, '', { 'text-anchor': 'start', 'font-size': fs });
    add(tail, r.n, { fill: INK, 'font-weight': 600 });
    if (named && r.full) add(tail, r.full, { fill: MUTED, dx: 8 });
  });
}

// ---- Hallazgo 7: CPEUM art. 54, fraction V --------------------------------------------------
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

// ---- Hallazgo 8: CFF art. 81 waffle ---------------------------------------------------------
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

// ---- Apartado especial: the «error de salto» and jurisprudence against the literal text -------
// Drops of very different sizes on one logarithmic peso scale that starts at one centavo.
function drawSalto() {
  const box = $('#salto-chart'), svg = $('svg', box), S = D.frontera.salto;
  const W = box.clientWidth, small = W < 640, barH = small ? 16 : 20;
  const fs = small ? 11.5 : 12.5, fb = small ? 12.5 : 14, fv = small ? 13.5 : 15.5;
  const wide = (str, size) => str.length * size * 0.56;
  const mL = 1, mR = Math.ceil(wide(S.rows[S.rows.length - 1].value, fv)) + (small ? 14 : 24);
  const x = c => mL + Math.log10(c) * 10 / S.log_tenths * (W - mL - mR);
  let cursor = 2;
  const heads = [], tops = S.rows.map(r => {
    if (r.group) { cursor += cursor > 2 ? 18 : 0; heads.push(cursor + 13); cursor += 28; } else heads.push(0);
    const top = cursor + 24;
    cursor = top + barH + 8 + 17 + (small ? 12 : 16);
    return top;
  });
  const yAxis = cursor - 4, H = yAxis + 34;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  S.ticks.forEach(t => {
    const xt = x(Math.pow(10, t.k));
    el('path', { d: `M${n1(xt)} ${tops[0] - 4}V${yAxis}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    el('path', { d: `M${n1(xt)} ${yAxis}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && t.k % 2) return;
    label(svg, xt, yAxis + 24, t.text, { 'font-size': fs, 'text-anchor': t.k ? 'middle' : 'start' });
  });
  const o = { n: small ? 4 : 5, thick: barH - 6, w: small ? 2.5 : 3, len: small ? 8 : 11, gap: small ? 3 : 3.6, jit: small ? 1.4 : 1.9 };
  const line = (xx, yy, parts, size) => {
    const t = label(svg, xx, yy, '', { 'text-anchor': 'start', 'font-size': size });
    parts.forEach(([str, bold], i) => {
      const span = el('tspan', { fill: bold ? INK : MUTED, 'font-weight': bold ? 600 : 400 }, t);
      if (i) span.setAttribute('dx', 8);
      span.textContent = str;
    });
  };
  S.rows.forEach((r, i) => {
    const top = tops[i], mid = top + barH / 2, under = top + barH + 18;
    if (r.group) {
      const tint = r.group.tint;
      label(svg, mL, heads[i], small ? r.group.small : r.group.text, { 'text-anchor': 'start', fill: TEXT[tint], 'font-weight': 600, 'font-size': fs });
      el('path', { d: `M${mL} ${heads[i] + 8}H${W}`, stroke: TINT[tint][0], 'stroke-opacity': 0.55 }, svg);
    }
    line(mL, top - 9, small ? [[r.name, true]] : [[r.name, true], [r.witness, false]], fb);
    const xa = x(1), xb = x(r.drop);
    // one centavo has no length on this scale: a thin solid mark instead of dabs
    if (xb - xa < 6) el('rect', { x: n1(xa), y: top + 1, width: 3, height: barH - 2, rx: 1, fill: TINT.rose[0] }, svg);
    else run(svg, 'salto-' + i, 510 + i * 20, xa, xb, () => mid, TINT.rose, o);
    label(svg, Math.max(xb, xa + 3) + 9, mid + 5, r.value, { 'text-anchor': 'start', fill: TEXT.rose, 'font-weight': 600, 'font-size': fv });
    if (!r.steps) { line(mL, under, [[small ? r.witness_small : r.design, false]], fs); return; }
    // the changes of bracket of the tariff, one tile each
    const ts = small ? 11 : 12, pitch = ts + 3, ty = under - ts + 2;
    for (let k = 0; k < r.steps.n; k++) {
      const tx = mL + k * pitch, bad = k === r.steps.bad;
      el('rect', { x: n1(tx), y: ty, width: ts, height: ts, rx: 2.5, fill: bad ? TINT.rose[1] : TINT.sage[1] }, svg);
      el('path', {
        d: bad ? `M${n1(tx + 3)} ${ty + ts / 2}h${ts - 6}` : `M${n1(tx + 2.8)} ${n1(ty + ts / 2 + 0.4)}l2.3 2.4l4 -5`,
        fill: 'none', stroke: PAPER, 'stroke-width': 1.5, 'stroke-linecap': 'round', 'stroke-linejoin': 'round',
      }, svg);
    }
    line(mL + r.steps.n * pitch + 5, under, [[small ? r.steps.small : r.steps.text, false]], fs);
  });
}

// Accumulated back pay by months of trial under three rules: a dashed straight line without the cap,
// a rose stream for monthly compounding and a sage stream for simple interest.
function interesChart(box, C) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 340 : 440;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 44 : 84, mR = small ? 8 : 24, mT = 26, mB = small ? 40 : 46, yAxis = H - mB;
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5;
  const x = m => mL + (m - C.m0) / (C.m1 - C.m0) * (W - mL - mR);
  const y = c => mT + (C.y1 - c) / C.y1 * (yAxis - mT);
  const at = (series, m) => series[m - C.m0];
  const fmt = small ? c => '$' + c / 1e8 + 'M' : peso;
  for (let v = 0; v <= C.y1; v += C.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v) label(svg, mL - 10, y(v) + 4, fmt(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  for (let m = C.m0, i = 0; m <= C.m1; m += C.mstep, i++) {
    el('path', { d: `M${n1(x(m))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && i % 2) continue;
    const first = m === C.m0, last = m === C.m1;
    label(svg, x(m), yAxis + 27, first && !small ? 'mes ' + m : (last && !small ? m + ' meses' : m), { 'font-size': fs, 'text-anchor': first ? 'start' : (last ? 'end' : 'middle') });
  }
  // month-by-month values, joined by straight segments
  const curve = series => px => {
    const t = clamp((px - mL) / (W - mL - mR), 0, 1) * (C.m1 - C.m0), i = Math.min(Math.floor(t), series.length - 2);
    return y(series[i] + (series[i + 1] - series[i]) * (t - i));
  };
  el('path', {
    d: `M${n1(x(C.m0))} ${n1(y(C.uncapped[0]))}L${n1(x(C.m1))} ${n1(y(at(C.uncapped, C.m1)))}`,
    fill: 'none', stroke: MUTED, 'stroke-width': 1.5, 'stroke-dasharray': '6 5',
  }, svg);
  const s = strands(small);
  run(svg, 'jl-simple', 571, x(C.m0), x(C.m1), curve(C.simple), TINT.sage, s);
  run(svg, 'jl-compound', 581, x(C.m0), x(C.m1), curve(C.compound), TINT.rose, s);
  const x5 = x(C.five.m), yS = y(at(C.simple, C.five.m)), yC = y(at(C.compound, C.five.m));
  el('path', { d: `M${n1(x5 - 5)} ${n1(yC)}h10M${n1(x5)} ${n1(yC)}V${n1(yS)}M${n1(x5 - 5)} ${n1(yS)}h10`, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, svg);
  label(svg, x5, yS + (small ? 25 : 28), small ? C.five.small : C.five.text, { fill: INK, 'font-weight': 600, 'font-size': fb });
  const xk = x(C.cross.m), yk = y(at(C.compound, C.cross.m));
  el('circle', { cx: n1(xk), cy: n1(yk), r: 8, fill: 'none', stroke: INK, 'stroke-width': 1.3 }, svg);
  if (small) {
    label(svg, xk - 4, yk - 29, C.cross.small[0], { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fs });
    label(svg, xk - 4, yk - 15, C.cross.small[1], { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, xk - 13, yk - 27, C.cross.text, { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fb });
    label(svg, xk - 13, yk - 10, C.cross.sub, { 'text-anchor': 'end', 'font-size': fs });
    const mu = 76, yEnd = y(at(C.simple, C.m1));
    label(svg, x(mu) - 8, y(at(C.uncapped, mu)) - 12, C.names.uncapped, { 'text-anchor': 'end', 'font-size': fs });
    label(svg, x(C.m1), yEnd - 24, C.names.compound, { 'text-anchor': 'end', fill: TEXT.rose, 'font-weight': 600, 'font-size': fs });
    label(svg, x(C.m1), yEnd + 50, C.names.simple, { 'text-anchor': 'end', fill: TEXT.sage, 'font-weight': 600, 'font-size': fs });
  }
  return { x, y, at, yAxis, mark: el('g', {}, svg) };
}

let jurisTab = D.frontera.juris.initial, jurisPick = D.frontera.juris.pick, juris = null;
function drawJuris() {
  const V = D.frontera.juris.views[jurisTab];
  document.querySelectorAll('#juris-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === jurisTab));
  document.querySelectorAll('[data-juris]').forEach(n => { n.hidden = n.dataset.juris !== jurisTab; });
  $('#juris-title').textContent = V.title;
  $('#juris-note').textContent = V.note;
  $('#juris-callout').innerHTML = V.callout;
  if (jurisTab === 'interes') {
    $('#juris-chart svg').setAttribute('aria-label', V.aria);
    juris = interesChart($('#juris-chart'), V.chart);
  } else {
    juris = null;
    $('#juris-bars svg').setAttribute('aria-label', V.aria);
    barsChart($('#juris-bars'), V.chart, 'ji');
  }
  paintJuris();
}
function paintJuris() {
  const V = D.frontera.juris.views.interes, P = V.picks[jurisPick], C = V.chart;
  document.querySelectorAll('#juris-pills .pill').forEach(b => b.setAttribute('aria-pressed', b.dataset.pick === jurisPick));
  $('#jl-u').textContent = P.uncapped;
  $('#jl-c').textContent = P.compound;
  $('#jl-s').textContent = P.simple;
  $('#jl-g').textContent = P.gap;
  $('#jl-gu').textContent = P.gap_u;
  if (!juris) return;
  const c = juris, px = c.x(P.m), ys = [C.uncapped, C.compound, C.simple].map(series => c.y(c.at(series, P.m)));
  c.mark.replaceChildren();
  const g = el('g', { class: 'note' }, c.mark);
  el('path', { d: `M${n1(px)} ${n1(Math.min(...ys))}V${c.yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.55, 'stroke-dasharray': '2 4', 'stroke-linecap': 'round' }, g);
  ys.forEach(cy => el('circle', { cx: n1(px), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, g));
}
document.querySelectorAll('#juris-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === jurisTab) return;
  jurisTab = b.dataset.tab;
  drawJuris();
  drawCanvasPaper();
}));
document.querySelectorAll('#juris-pills .pill').forEach(b => b.addEventListener('click', () => { jurisPick = b.dataset.pick; paintJuris(); }));

// ---- Apartado especial, bloque D: the pending bill as paired bars, and two replays as cards ----
let linterTab = D.frontera.linter.initial;
function drawLinter() {
  const V = D.frontera.linter.views[linterTab];
  document.querySelectorAll('#linter-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === linterTab));
  document.querySelectorAll('[data-linter]').forEach(n => { n.hidden = n.dataset.linter !== linterTab; });
  $('#linter-title').textContent = V.title;
  $('#linter-note').textContent = V.note;
  $('#linter-callout').innerHTML = V.callout;
  if (!V.chart) return;
  $('#linter-chart svg').setAttribute('aria-label', V.aria);
  barsChart($('#linter-chart'), Object.assign({ seed: V.seed }, V.chart), 'bl');
}
document.querySelectorAll('#linter-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === linterTab) return;
  linterTab = b.dataset.tab;
  drawLinter();
  drawCanvasPaper();
}));

// ---- Hallazgo 9: employer pension quotas by band, and the cap on personal deductions ----------
// The eight bands of LSS art. 168 on one scale of daily salary base: hatched where no salary from the
// minimum wage up can land, a dashed tariff nobody pays and a sage stream from the first reachable band.
function ceavChart(box, C, S, zone, year) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 360 : 460;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 52 : 70, mR = small ? 6 : 22, mT = 26, mB = small ? 40 : 46, yAxis = H - mB;
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5;
  const x = c => mL + (c - C.x0) / (C.x1 - C.x0) * (W - mL - mR);
  const y = c => mT + (C.y1 - c) / C.y1 * (yAxis - mT);
  const Z = C.zones[zone], rates = C.rates[year];
  const cost = (b, c) => 30 * c * rates[b] / 100000;
  // band b (rows 2 to 8 of the table) spans edges[b - 1] to edges[b]
  const edges = [C.x0, ...C.bounds, C.x1];
  const pat = el('pattern', { id: 'pen-hatch', width: 9, height: 9, patternUnits: 'userSpaceOnUse', patternTransform: 'rotate(38)' }, el('defs', {}, svg));
  el('rect', { width: 9, height: 9, fill: TINT.rose[2], 'fill-opacity': 0.14 }, pat);
  el('path', { d: 'M1 0V9', stroke: TINT.rose[1], 'stroke-opacity': 0.5, 'stroke-width': 1.5 }, pat);
  for (let v = 0; v <= C.y1; v += C.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v) label(svg, mL - 10, y(v) + 4, peso(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  for (let b = 1; b <= 7; b++) {
    const a = x(edges[b - 1]), e = x(edges[b]), dead = Z.dead.includes(b);
    if (dead) el('rect', { x: n1(a), y: mT, width: n1(e - a), height: n1(yAxis - mT), fill: 'url(#pen-hatch)' }, wash);
    if (b > 1) el('path', { d: `M${n1(a)} ${mT}V${yAxis}`, stroke: INK, 'stroke-opacity': 0.24, 'stroke-dasharray': '1 5', 'stroke-linecap': 'round' }, svg);
    label(svg, (a + e) / 2, mT + 15, small ? b + 1 : 'Banda ' + (b + 1), { fill: dead ? TEXT.rose : INK, 'font-weight': 600, 'font-size': fs });
    if (dead && !small) label(svg, (a + e) / 2, mT + 31, 'inalcanzable', { fill: TEXT.rose, 'font-size': fs });
  }
  C.bounds.forEach((v, i) => {
    el('path', { d: `M${n1(x(v))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    label(svg, x(v), yAxis + 27, small && i < C.bounds.length - 1 ? C.ticks[i] : C.ticks[i] + ' UMA', { 'font-size': fs });
  });
  let ghost = '';
  for (let b = 1; b <= 7; b++) {
    const a = edges[b - 1], e = Math.min(edges[b], Z.sbc0);
    if (e > a) ghost += `M${n1(x(a))} ${n1(y(cost(b, a)))}L${n1(x(e))} ${n1(y(cost(b, e)))}`;
  }
  el('path', { d: ghost, fill: 'none', stroke: MUTED, 'stroke-width': 1.5, 'stroke-dasharray': '6 5' }, svg);
  const xW = x(Z.wage);
  el('path', { d: `M${n1(xW)} ${mT + (small ? 24 : 40)}V${yAxis}`, stroke: INK, 'stroke-opacity': 0.5, 'stroke-dasharray': '4 4' }, svg);
  const s = strands(small);
  for (let b = Z.land; b <= 7; b++) {
    const a = Math.max(edges[b - 1], Z.sbc1), e = edges[b];
    if (e <= a) continue;
    const xa = x(a), xe = x(e), ya = y(cost(b, a)), ye = y(cost(b, e));
    run(svg, 'pen-run-' + b, 900 + b * 7, xa, xe, px => ya + (ye - ya) * (px - xa) / (xe - xa), TINT.sage, s);
  }
  // the two cliffs: one centavo above the minimum wage, and one centavo above 4 UMA
  const xJ = x(Z.sbc0), y0 = y(S.c0), y1 = y(S.c1), xU = x(C.bounds[C.bounds.length - 1]), yA = y(S.u0), yB = y(S.u1);
  el('path', {
    d: `M${n1(xJ)} ${n1(y0 - 7)}V${n1(y1 + 9)}M${n1(xJ - 4.5)} ${n1(y1 + 15)}L${n1(xJ)} ${n1(y1 + 8)}L${n1(xJ + 4.5)} ${n1(y1 + 15)}`,
    fill: 'none', stroke: INK, 'stroke-width': 1.3, 'stroke-linejoin': 'round',
  }, svg);
  el('path', { d: `M${n1(xU)} ${n1(yA - 6)}V${n1(yB + 6)}`, fill: 'none', stroke: INK, 'stroke-width': 1.3 }, svg);
  [[xJ, y0], [xJ, y1], [xU, yA], [xU, yB]].forEach(([cx, cy]) => el('circle', { cx: n1(cx), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, svg));
  label(svg, xJ - 12, (y0 + y1) / 2 + 5, small ? S.jump_small : S.jump_label, { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': small ? 13 : 15.5 });
  label(svg, xJ - 12, y0 + 21, small ? S.min_small : S.min_label, { 'text-anchor': 'end', fill: TEXT.sage, 'font-weight': 600, 'font-size': fs });
  label(svg, xU - 10, yB - 11, small ? S.uma_small : S.uma_label, { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fb });
  label(svg, xW - 8, yAxis - 9, small ? S.wage_small : S.wage_label, { 'text-anchor': 'end', fill: INK, 'font-size': fs });
}

// LISR art. 151: the cap follows 15% of income until it meets five yearly UMA and stays flat; a dashed
// ceiling shows the same five units in minimum wages.
function lisrChart(box, C) {
  const svg = $('svg', box);
  const W = box.clientWidth, small = W < 640, H = small ? 340 : 440;
  svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
  svg.style.height = H + 'px';
  svg.replaceChildren();
  const mL = small ? 46 : 84, mR = small ? 8 : 24, mT = 26, mB = small ? 40 : 46, yAxis = H - mB;
  const fs = small ? 11.5 : 12.5, fb = small ? 12 : 13.5, L = C.labels;
  const x = c => mL + (c - C.x0) / (C.x1 - C.x0) * (W - mL - mR);
  const y = c => mT + (C.y1 - c) / C.y1 * (yAxis - mT);
  const fmtY = small ? c => '$' + c / 1e5 + 'k' : peso, fmtX = small ? c => '$' + c / 1e8 + 'M' : peso;
  for (let v = 0; v <= C.y1; v += C.ystep) {
    el('path', { d: `M${mL} ${n1(y(v))}H${W - mR}`, stroke: INK, 'stroke-opacity': 0.16, 'stroke-dasharray': '1 7', 'stroke-linecap': 'round' }, svg);
    if (v) label(svg, mL - 10, y(v) + 4, fmtY(v), { 'text-anchor': 'end', 'font-size': fs });
  }
  const last = Math.round((C.x1 - C.x0) / C.xstep);
  for (let i = 0; i <= last; i++) {
    const v = C.x0 + i * C.xstep;
    el('path', { d: `M${n1(x(v))} ${yAxis + 4}v6`, stroke: INK, 'stroke-opacity': 0.35 }, svg);
    if (small && i % 2) continue;
    label(svg, x(v), yAxis + 27, fmtX(v), { 'font-size': fs, 'text-anchor': i === last ? 'end' : (i === 0 ? 'start' : 'middle') });
  }
  const slope = c => y(15 * c / 100);
  const xA = x(C.x0), xK = x(C.cross), xE = x(C.x1), yCap = y(C.cap), ySmg = y(C.smg_cap), yA = slope(C.x0), yE = slope(C.x1);
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  el('path', { d: `M${n1(xK)} ${n1(yCap)}L${n1(xE)} ${n1(yE)}V${n1(yCap)}Z`, fill: TINT.ochre[1], 'fill-opacity': 0.34 }, wash);
  el('path', { d: `M${n1(xK)} ${n1(yCap)}L${n1(xE)} ${n1(yE)}`, fill: 'none', stroke: MUTED, 'stroke-width': 1.5, 'stroke-dasharray': '6 5' }, svg);
  el('path', { d: `M${mL} ${n1(ySmg)}H${W - mR}`, fill: 'none', stroke: MUTED, 'stroke-width': 1.5, 'stroke-dasharray': '6 5' }, svg);
  const s = strands(small);
  run(svg, 'pen-slope', 961, xA, xK, px => yA + (yCap - yA) * (px - xA) / (xK - xA), TINT.sage, s);
  run(svg, 'pen-flat', 971, xK, xE, () => yCap, TINT.sage, s);
  el('circle', { cx: n1(xK), cy: n1(yCap), r: 8, fill: 'none', stroke: INK, 'stroke-width': 1.3 }, svg);
  // the distance between the two ceilings, bracketed at the right edge
  const xG = xE - (small ? 3 : 6);
  el('path', { d: `M${n1(xG - 5)} ${n1(ySmg + 5)}h10M${n1(xG)} ${n1(ySmg + 5)}V${n1(yCap - 9)}M${n1(xG - 5)} ${n1(yCap - 9)}h10`, fill: 'none', stroke: INK, 'stroke-width': 1.2 }, svg);
  label(svg, xG - 11, (ySmg + yE) / 2 + 2, small ? L.gap_small : L.gap, { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': small ? 13 : 15.5 });
  label(svg, mL + 8, ySmg - 10, small ? L.smg_small : L.smg, { 'text-anchor': 'start', fill: INK, 'font-size': fs });
  label(svg, xE, yCap + (small ? 24 : 27), small ? L.cap_small : L.cap, { 'text-anchor': 'end', fill: TEXT.sage, 'font-weight': 600, 'font-size': fb });
  if (small) {
    label(svg, xK - 6, yCap - 30, L.cross_small[0], { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fs });
    label(svg, xK - 6, yCap - 16, L.cross_small[1], { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, xK - 13, yCap - 29, L.cross, { 'text-anchor': 'end', fill: INK, 'font-weight': 600, 'font-size': fb });
    label(svg, xK - 13, yCap - 12, L.cross_sub, { 'text-anchor': 'end', 'font-size': fs });
    const xs = x(C.x0 + C.xstep * 1.2);
    label(svg, xs + 14, yA + (yCap - yA) * (xs - xA) / (xK - xA) + 24, L.slope, { 'text-anchor': 'start', fill: TEXT.sage, 'font-weight': 600, 'font-size': fs });
  }
  return { x, y, yAxis, mark: el('g', {}, svg) };
}

let penTab = D.pen.initial, penYear = D.pen.year, penZone = D.pen.zone, penPick = D.pen.pick, pen = null;
const press = (sel, key, value) => document.querySelectorAll(sel).forEach(b => b.setAttribute('aria-pressed', b.dataset[key] === value));
function drawPen() {
  const P = D.pen, V = P.views[penTab];
  press('#pen-tabs button', 'tab', penTab);
  document.querySelectorAll('[data-pen]').forEach(n => { n.hidden = n.dataset.pen !== penTab; });
  $('#pen-note').textContent = V.note;
  if (penTab === 'ceav') {
    const S = P.ceav.cells[penYear + '|' + penZone];
    press('#pen-year button', 'ceav', penYear);
    press('#pen-zone button', 'zone', penZone);
    $('#pen-title').textContent = S.title;
    $('#pen-callout').innerHTML = S.callout;
    $('#pen-chart svg').setAttribute('aria-label', S.aria);
    pen = null;
    ceavChart($('#pen-chart'), P.ceav, S, penZone, penYear);
    $('#pen-bands').replaceChildren(...S.bands.map(b => {
      const li = document.createElement('li');
      li.className = b.state;
      [['b', b.n + ' · ' + b.name], ['span', b.rate], ['em', b.status]].forEach(([tag, text]) => { li.appendChild(document.createElement(tag)).textContent = text; });
      return li;
    }));
    ['min', 'plus', 'jump', 'uma4'].forEach(k => {
      $('#pen-' + k).textContent = S[k];
      $('#pen-' + k + '-u').textContent = S[k + '_u'];
    });
  } else {
    $('#pen-title').textContent = V.title;
    $('#pen-callout').innerHTML = V.callout;
    $('#pen-curve svg').setAttribute('aria-label', V.aria);
    pen = lisrChart($('#pen-curve'), P.lisr);
    paintPen();
  }
}
function paintPen() {
  const P = D.pen.lisr.picks[penPick];
  press('#pen-pills .pill', 'pick', penPick);
  $('#pen-income').textContent = P.income;
  $('#pen-pct').textContent = P.pct;
  $('#pen-cap').textContent = P.cap;
  $('#pen-cap-u').textContent = P.cap_u;
  $('#pen-smg').textContent = P.smg;
  $('#pen-smg-u').textContent = P.smg_u;
  if (!pen) return;
  const px = pen.x(P.g), ys = [...new Set([P.alt, P.max])].map(pen.y);
  pen.mark.replaceChildren();
  const g = el('g', { class: 'note' }, pen.mark);
  el('path', { d: `M${n1(px)} ${n1(Math.min(...ys))}V${pen.yAxis + 4}`, stroke: INK, 'stroke-opacity': 0.55, 'stroke-dasharray': '2 4', 'stroke-linecap': 'round' }, g);
  ys.forEach(cy => el('circle', { cx: n1(px), cy: n1(cy), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, g));
}
document.querySelectorAll('#pen-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === penTab) return;
  penTab = b.dataset.tab;
  drawPen();
  drawCanvasPaper();
}));
document.querySelectorAll('#pen-year button').forEach(b => b.addEventListener('click', () => { penYear = b.dataset.ceav; drawPen(); drawCanvasPaper(); }));
document.querySelectorAll('#pen-zone button').forEach(b => b.addEventListener('click', () => { penZone = b.dataset.zone; drawPen(); drawCanvasPaper(); }));
document.querySelectorAll('#pen-pills .pill').forEach(b => b.addEventListener('click', () => { penPick = b.dataset.pick; paintPen(); }));

// ---- Propuestas de ley: current law and the Lean-checked option on one peso scale ------------
let baTab = D.parches.initial;

function drawBa() {
  const V = D.parches.views[baTab], box = $('#ba-chart'), L = V.labels;
  document.querySelectorAll('#ba-tabs button').forEach(b => b.setAttribute('aria-pressed', b.dataset.tab === baTab));
  document.querySelectorAll('[data-ba]').forEach(n => { n.hidden = n.dataset.ba !== baTab; });
  $('#ba-title').textContent = V.title;
  $('#ba-note').textContent = V.note;
  $('#ba-callout').innerHTML = V.callout;
  $('svg', box).setAttribute('aria-label', V.aria);
  const f = frame(box, V, { mL: V.mL, compact: V.compact }), { svg, small, mT, fs, fb } = f;
  const wash = el('g', { filter: 'url(#crayon)' }, svg);
  const z = deadZone(f, wash, V.top, V.bottom, V.be), s = strands(small);
  V.runs.forEach((r, i) => run(svg, 'ba-' + i, 431 + i * 10, f.x(r.a.g), f.x(r.b.g), between(f, r.a, r.b), TINT[r.tint], s));
  // the proposal is the only ruled line on the page: dashed blue over a paper halo, never a crayon stream
  const d = V.prop.map((p, i) => (i ? 'L' : 'M') + n1(f.x(p.g)) + ' ' + n1(f.y(p.net))).join('');
  el('path', { d, fill: 'none', stroke: PAPER, 'stroke-width': small ? 6 : 7, 'stroke-opacity': 0.82, 'stroke-linejoin': 'round' }, svg);
  el('path', { class: 'ba-prop', d, fill: 'none', stroke: PROP, 'stroke-width': small ? 2.6 : 3, 'stroke-dasharray': '7 5', 'stroke-linejoin': 'round' }, svg);
  dropMarks(f, z);
  // every label sits below and right, or above and left, of a rising line: clear of both curves
  label(svg, z.xT + 11, z.yBot + 21, L.drop, { 'text-anchor': 'start', fill: INK, 'font-weight': 600, 'font-size': small ? 13 : 15.5 });
  const mid = (z.xT + z.xB) / 2;
  if (small) {
    label(svg, mid, mT + 15, 'Zona muerta', { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
    label(svg, mid, mT + 30, L.dead_short, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fs });
  } else {
    label(svg, mid, mT + 17, L.dead, { fill: TEXT.ochre, 'font-weight': 600, 'font-size': fb });
  }
  if (V.join) {
    const xj = f.x(V.join.g), yj = f.y(V.join.net);
    el('circle', { cx: n1(xj), cy: n1(yj), r: 4.5, fill: PAPER, stroke: INK, 'stroke-width': 1.4 }, svg);
    label(svg, xj - 11, yj - 13, small ? L.join_short : L.join, { 'text-anchor': 'end', fill: PROP, 'font-weight': 600, 'font-size': fb });
  }
}
document.querySelectorAll('#ba-tabs button').forEach(b => b.addEventListener('click', () => {
  if (b.dataset.tab === baTab) return;
  baTab = b.dataset.tab;
  drawBa();
  drawCanvasPaper();
}));

// The directory: a law filter and a type filter that compose; a law group with no card left is hidden.
(function () {
  const pick = { law: 'all', tier: 'all' };
  const cards = [...document.querySelectorAll('#prop-groups .prop')], groups = [...document.querySelectorAll('#prop-groups .prop-group')];
  const buttons = [...document.querySelectorAll('#prop-law-filters .pill, #prop-tier-filters .pill')];
  function paint() {
    let n = 0;
    cards.forEach(c => {
      const on = (pick.law === 'all' || c.dataset.law === pick.law) && (pick.tier === 'all' || c.dataset.tier === pick.tier);
      c.hidden = !on;
      if (on) n++;
    });
    groups.forEach(g => { g.hidden = !g.querySelector('.prop:not([hidden])'); });
    buttons.forEach(b => b.setAttribute('aria-pressed', pick[b.dataset.axis] === b.dataset.value));
    $('#prop-empty').hidden = n > 0;
    $('#prop-count').textContent = n === cards.length ? `Se muestran las ${n} propuestas.`
      : (n === 1 ? 'Se muestra 1' : `Se muestran ${n}`) + ` de ${cards.length} propuestas.`;
  }
  buttons.forEach(b => b.addEventListener('click', () => { pick[b.dataset.axis] = b.dataset.value; paint(); }));
  paint();
})();

// ---- paper backgrounds and layout -----------------------------------------------------------
function drawCanvasPaper() {
  document.querySelectorAll('.canvas').forEach(c => {
    const svg = $('.paper', c), W = c.clientWidth, H = c.clientHeight;
    svg.setAttribute('viewBox', `0 0 ${W} ${H}`);
    svg.replaceChildren();
    drawPaper(svg, W, H, +c.dataset.seed, 24);
  });
}
function drawAll() {
  drawHero();
  drawOrgans();
  drawChart();
  drawIsr();
  drawResico();
  drawAgui();
  drawLiq();
  drawSeats();
  drawWaffle();
  drawPen();
  drawSalto();
  drawJuris();
  drawLinter();
  drawBa();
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

// Page index. The active entry is the last section whose top has crossed a line 30% down the window;
// an IntersectionObserver on that line and a scroll listener both feed the same check.
(function () {
  const toc = $('#toc'), bar = $('.toc-bar', toc), toggle = $('#toc-toggle'), now = $('#toc-now');
  const strip = $('#toc-strip'), panel = $('#toc-panel'), shade = $('#toc-shade');
  const links = [...panel.querySelectorAll('a[data-spy]')], chips = [...strip.querySelectorAll('a')];
  const ids = links.map(a => a.dataset.spy), targets = ids.map(id => document.getElementById(id));
  const wide = window.matchMedia('(min-width: 1180px)');
  let active = null, locked = false, idle = 0, frame = 0;

  function setOpen(open, refocus) {
    toc.classList.toggle('open', open);
    toggle.setAttribute('aria-expanded', String(open));
    shade.hidden = !open;
    if (refocus) toggle.focus({ preventScroll: true });
  }
  function paint(id) {
    if (id === active) return;
    active = id;
    const link = links[ids.indexOf(id)];
    links.forEach(a => { if (a === link) a.setAttribute('aria-current', 'location'); else a.removeAttribute('aria-current'); });
    now.textContent = link.dataset.now;
    toc.classList.toggle('in-dossier', id.startsWith('frontera'));
    let chip = null;
    chips.forEach(c => { const on = c.dataset.spy === id; c.classList.toggle('on', on); if (on) chip = c; });
    if (chip) strip.scrollLeft = chip.offsetLeft - (strip.clientWidth - chip.offsetWidth) / 2;
    if (wide.matches) {
      const r = link.getBoundingClientRect(), box = toc.getBoundingClientRect();
      if (r.top < box.top + 8 || r.bottom > box.bottom - 8) toc.scrollTop += r.top - box.top - box.height / 2;
    }
  }
  function spy() {
    const line = (wide.matches ? 0 : bar.offsetHeight) + Math.max(120, window.innerHeight * 0.3);
    let id = ids[0];
    for (let i = 1; i < ids.length; i++) if (targets[i].getBoundingClientRect().top <= line) id = ids[i];
    paint(id);
  }
  function request() {
    if (frame) return;
    frame = requestAnimationFrame(() => { frame = 0; if (!locked) spy(); });
  }
  // a jump holds its target as the active entry until the smooth scroll settles
  function release() { locked = false; spy(); }
  function hold(ms) { clearTimeout(idle); idle = setTimeout(release, ms); }

  toggle.addEventListener('click', () => setOpen(!toc.classList.contains('open'), false));
  shade.addEventListener('click', () => setOpen(false, false));
  document.addEventListener('keydown', e => {
    if (e.key === 'Escape' && toc.classList.contains('open')) { e.preventDefault(); setOpen(false, true); }
  });
  document.addEventListener('click', e => {
    const a = e.target.closest('a[href^="#"]');
    if (!a) return;
    const id = a.getAttribute('href').slice(1);
    if (!ids.includes(id)) return;
    if (toc.contains(a)) setOpen(false, false);
    locked = true;
    paint(id);
    hold(400);
  });
  window.addEventListener('scroll', () => { if (locked) hold(160); else request(); }, { passive: true });
  window.addEventListener('resize', request);
  wide.addEventListener('change', () => { setOpen(false, false); request(); });
  if ('IntersectionObserver' in window) {
    const io = new IntersectionObserver(request, { rootMargin: '-30% 0px -70% 0px' });
    targets.forEach(t => io.observe(t));
  }
  spy();
})();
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
def preset_pills(presets, default):
    return "".join(
        f'<button class="pill" type="button" data-preset="{key}" aria-pressed="{str(key == default).lower()}">'
        f'{esc(v["pill"])}</button>'
        for key, v in presets.items()
    )


isr_pills = preset_pills(isr_presets, ISR_DEFAULT)
nom_pills = preset_pills(nom_presets, NOM_DEFAULT)
resico_tabs = "".join(
    f'<button type="button" data-tab="{period}" aria-pressed="{str(period == RESICO_DEFAULT).lower()}">{esc(RESICO_COPY[period]["tab"])}</button>'
    for period in resico_views
)
resico_steps = "".join(
    f'<div class="readout" data-resico="{period}"{"" if period == RESICO_DEFAULT else " hidden"}>'
    + "".join(
        f'<div><p class="k">{"<i class=\"dab rose\"></i>" if c is cliffs[-1] else ""}Al rebasar {money(c["g"])}</p>'
        f'<p class="v">−{money(c["drop"])}</p><p class="u">la tasa pasa de {c["from"]} a {c["to"]}</p></div>'
        for c in cliffs
    )
    + "</div>"
    for period, cliffs in resico_cliffs.items()
)
def tab_buttons(views, default):
    return "".join(
        f'<button type="button" data-tab="{key}" aria-pressed="{str(key == default).lower()}">{esc(v["tab"])}</button>'
        for key, v in views.items()
    )


agui_tabs = tab_buttons(agui_views, AGUI_DEFAULT)
liq_tabs = tab_buttons(liq_views, LIQ_DEFAULT)
zl_table_html = (
    '<div class="ledger"><table><thead><tr><th scope="col">Ley abrogada</th><th scope="col" class="opt">Abrogación (DOF)</th>'
    '<th scope="col" class="opt">Hoy rige</th><th scope="col" class="num">Artículos</th><th scope="col" class="num">Leyes</th></tr></thead><tbody>'
    + "".join(
        f'<tr><th scope="row">{esc(r["name"])}</th><td class="opt">{esc(r["date"])}</td><td class="opt">{esc(r["replacement"])}</td>'
        f'<td class="num"><b>{r["articles"]}</b></td><td class="num">{r["laws"]}</td></tr>'
        for r in zl_rows
    )
    + "</tbody></table></div>"
)
EPI_ROWS = [
    (
        "Remisiones",
        f"Las {summary['references']:,} remisiones se resuelven contra el texto capturado: cada una apunta a un artículo que existe y no está "
        f"derogado, o queda en la lista de fallas. {summary['fraction_references_checked']:,} se comprueban hasta la fracción citada.",
        f"Si una falla es un defecto real. Las {confirmed_total} confirmadas se cotejaron una por una contra el texto oficial; las demás "
        "resultaron citas desde artículos sin vigencia, errores de extracción o leyes que faltan en el corpus.",
    ),
    (
        "Cálculos y lecturas",
        f"Que las consecuencias de los {len(FORMAL_MODULES)} análisis formales —saltos de tarifa, topes, lecturas que se contradicen— se siguen "
        "de las reglas tal como quedaron transcritas.",
        "Que la transcripción sea fiel al texto oficial, y cuál de dos lecturas debe prevalecer. Lo segundo lo resuelve un tribunal.",
    ),
    (
        "Axiomas",
        f"<i>Audit.lean</i> imprime con <i>#print axioms</i> los axiomas de {AUDIT_THEOREMS} teoremas de los {len(HAND_MODULES)} módulos formales, "
        f"y <i>tools/audit.sh</i> falla si aparece alguno fuera de los tres estándar de Lean ({spanish_list(STANDARD_AXIOMS)}), "
        "un «sorry» o un atajo de cómputo.",
        "Que el enunciado de cada teorema capture la pregunta jurídica que importa. Eso se revisa leyendo el enunciado, no la prueba.",
    ),
    (
        "Pruebas negativas",
        f"<i>MxLaw.Mutation</i> altera a propósito un fragmento limpio de {len(MUTATION_TESTS)} maneras —borra o deroga un artículo citado, "
        "deroga o quita una fracción, cruza apartados, duplica una clave, corrompe el índice y omite el ajuste de una iniciativa— y demuestra "
        "que el verificador detecta cada una.",
        "Vigencia, validez constitucional e interpretación (Nivel 4). Ninguna prueba formal sustituye a un juez, y nada de esto es asesoría legal.",
    ),
]
assert len(EPI_ROWS) == 4
epi_html = "".join(
    f'<div class="epi-row" role="row"><h3 role="rowheader">{esc(topic)}</h3>'
    f'<p class="yes" role="cell"><span class="epi-l">Lo certifica el núcleo de Lean</span>{yes}</p>'
    f'<p class="no" role="cell"><span class="epi-l">Queda fuera: criterio humano o judicial</span>{no}</p></div>'
    for topic, yes, no in EPI_ROWS
)
organ_cards_html = "".join(
    f'<article class="card mini"><p class="card-top"><span class="tag">{esc(c["tag"])}</span></p>'
    f'<h3>{esc(c["where"])}</h3><blockquote lang="es">«…{esc(c["quote"])}…»</blockquote></article>'
    for c in organ_cards
)
juris_tabs = tab_buttons(juris_views, JURIS_DEFAULT)
juris_pills = "".join(
    f'<button class="pill" type="button" data-pick="{key}" aria-pressed="{str(key == JL_DEFAULT_PICK).lower()}">{esc(v["pill"])}</button>'
    for key, v in jl_picks.items()
)
level0_cards_html = "".join(
    f'<article class="card"><p class="card-top"><span class="tag">{esc(c["tag"])}</span>'
    f'<span class="where-pill">{esc(c["place"])}</span></p>'
    f'<h4>{esc(c["headline"])}</h4><p class="card-body">{esc(c["body"])}</p>'
    f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div>'
    f'<div><dt>Lección</dt><dd>{esc(c["lesson"])}</dd></div></dl></article>'
    for c in level0_cards
)
assert len(level0_cards) == len(l0_cases) == 4
linter_tabs = tab_buttons(linter_views, LINTER_DEFAULT)
linter_cards_html = "".join(
    f'<article class="card"><p class="card-top"><span class="tag">{esc(c["tag"])}</span>'
    f'<span class="where-pill">{esc(c["pill"])}</span><span class="count">{esc(c["scope"])}</span></p>'
    f'<h4>{esc(c["headline"])}</h4><p class="card-body">{esc(c["body"])}</p>'
    '<ol class="replay">'
    + "".join(f'<li class="{tint}"><i class="dab {tint}"></i><b>{esc(k)}</b><span>{esc(text)}</span></li>' for tint, k, text in c["steps"])
    + f'</ol><blockquote lang="es">«{esc(c["quote"])}»</blockquote>'
    f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div></dl></article>'
    for c in linter_cards
)
assert len(linter_cards) == len(BL_REPLAYS) == 2


def dots(n, tint=""):
    return "<i></i>" * n if not tint else f'<i class="{tint}"></i>' * n


scjn_pct = 100 * SCJN_YEARS[94] // SCJN_YEARS[97]
assert scjn_pct == 50 and SCJN_YEARS[97] == 4
cpeum_proofs = [
    {
        "tint": "blue", "where": "Arts. 94 y 97", "kind": "Contradicción directa",
        "headline": f"La presidencia de la Corte dura {SCJN_YEARS[94]} años en un artículo y {SCJN_YEARS[97]} en otro",
        "aria": f"El artículo 94 fija una presidencia rotatoria de {SCJN_YEARS[94]} años; el artículo 97, una de {SCJN_YEARS[97]} años elegida por el Pleno.",
        "fig": (
            f'<div class="pf-row"><p class="pf-l"><b>Art. 94</b> · rotatoria, según los votos de cada candidatura</p>'
            f'<div class="pf-track"><i class="blue" style="width:{scjn_pct}%"></i><span>{SCJN_YEARS[94]} años</span></div></div>'
            f'<div class="pf-row"><p class="pf-l"><b>Art. 97</b> · elegida por el Pleno de entre sus miembros</p>'
            f'<div class="pf-track"><i class="rose" style="width:100%"></i><span>{SCJN_YEARS[97]} años</span></div></div>'
            '<p class="pf-axis">' + "".join(f"<span>{y}</span>" for y in range(SCJN_YEARS[97])) + f"<span>{SCJN_YEARS[97]} años</span></p>"
        ),
        "verdict": f"{SCJN_YEARS[94]} ≠ {SCJN_YEARS[97]}. Ninguna regla cumple los dos artículos a la vez.",
        "body": f"La reforma judicial del {CPEUM_REFORM_DATE} cambió el artículo 94 y dejó intacto el 97. Los dos textos difieren en la duración del cargo y en quién lo asigna.",
    },
    {
        "tint": "rose", "where": "Art. 100", "kind": "Principio del palomar",
        "headline": f"Con {tdj_pleno} magistrados, {tdj_quorum} votos obligan a que {tdj_repeat} revisen su propio fallo",
        "aria": (
            f"De {tdj_pleno} integrantes, {tdj_commission} forman la comisión de primera instancia y {tdj_others} son ajenos. "
            f"La apelación exige {tdj_quorum} votos."
        ),
        "fig": (
            '<div class="pf-seats">'
            f'<div><p class="dots">{dots(tdj_commission, "rose")}</p><span class="brace"></span><p class="cap"><b>{tdj_commission}</b> en la comisión de primera instancia</p></div>'
            f'<div><p class="dots">{dots(tdj_others, "sage")}</p><span class="brace"></span><p class="cap"><b>{tdj_others}</b> ajenos a ella</p></div>'
            "</div>"
            f'<p class="pf-l">Apelación ante el Pleno, por mayoría de <b>{tdj_quorum} votos</b></p>'
            f'<p class="dots votes">{dots(tdj_others, "sage")}{dots(tdj_repeat, "rose")}<span>{tdj_others} ajenos + {tdj_repeat} de la comisión</span></p>'
        ),
        "verdict": f"Para llegar a {tdj_quorum} votos, al menos {tdj_repeat} jueces apelados deben volver a votar.",
        "body": f"El Tribunal de Disciplina Judicial resuelve en comisiones de {tdj_commission} y sus fallos se impugnan ante el Pleno de {tdj_pleno}. Solo {tdj_others} magistrados no participaron en la primera instancia.",
    },
    {
        "tint": "ochre", "where": "Art. 127, fr. III", "kind": "Excepción vacía",
        "headline": f"La excepción salarial queda vacía si el superior gana {A127_CAP_PCT}% o más que el Presidente",
        "aria": f"Si el superior gana menos de {A127_CAP_PCT}% del sueldo presidencial, la excepción cabe. De {A127_CAP_PCT}% a 100%, es imposible.",
        "fig": (
            '<p class="pf-l">Sueldo del superior jerárquico, como parte del sueldo presidencial</p>'
            f'<div class="pf-split"><span class="ok" style="width:{A127_CAP_PCT}%">la excepción cabe</span>'
            f'<span class="void" style="width:{100 - A127_CAP_PCT}%">∅ excepción imposible</span></div>'
            f'<p class="pf-axis tri"><span>0%</span><span><b>{A127_CAP_PCT}%</b><br>tope de la excepción</span><span><b>100%</b><br>Presidente</span></p>'
        ),
        "verdict": f"Con un superior en la mitad derecha de la escala, nadie puede ganar más que él sin rebasar el tope de {A127_CAP_PCT}%.",
        "body": "La fracción III permite ganar más que el superior por trabajo técnico especializado o por tener varios empleos públicos, pero limita la suma a la mitad del sueldo presidencial.",
    },
    {
        "tint": "sage", "where": "Arts. 74, fr. IV, y 83", "kind": f"Plazo de {BUDGET_TRANSITION} días",
        "headline": f"En año de relevo presidencial, Diputados tiene {BUDGET_TRANSITION} días para aprobar el Presupuesto",
        "aria": f"En un año ordinario hay {BUDGET_REGULAR} días entre el 8 de septiembre y el 15 de noviembre. En año de relevo, la entrega y la aprobación vencen el 15 de noviembre.",
        "fig": (
            '<div class="pf-row"><p class="pf-l"><b>Año ordinario</b> · el Ejecutivo entrega a más tardar el 8 de septiembre</p>'
            f'<div class="pf-track"><i class="sage" style="width:100%"></i><span>{BUDGET_REGULAR} días</span></div></div>'
            '<div class="pf-row"><p class="pf-l"><b>Año de relevo</b> · puede entregar hasta el 15 de noviembre</p>'
            f'<div class="pf-track"><i class="rose end"></i><span class="end">{BUDGET_TRANSITION} días</span></div></div>'
            '<p class="pf-axis"><span>8 sep</span><span>15 nov, límite para aprobar</span></p>'
        ),
        "verdict": "En año de relevo, el plazo para entregar y el plazo para aprobar vencen el mismo día.",
        "body": "La Cámara de Diputados debe aprobar el Presupuesto a más tardar el 15 de noviembre. Cuando inicia un sexenio, el Ejecutivo puede entregar el proyecto ese mismo día.",
    },
]
assert len(cpeum_proofs) == CPEUM_LOGIC
cpeum_proofs_html = "".join(
    f'<article class="proof {c["tint"]}"><p class="proof-k"><span>{esc(c["where"])}</span><em>{esc(c["kind"])}</em></p>'
    f'<h4>{esc(c["headline"])}</h4>'
    f'<div class="proof-fig" role="img" aria-label="{esc(c["aria"])}">{c["fig"]}<p class="pf-verdict">{esc(c["verdict"])}</p></div>'
    f'<p class="proof-d">{esc(c["body"])}</p></article>'
    for c in cpeum_proofs
)
cpeum_filters = [("all", "Todos", CPEUM_FINDINGS)] + [
    (CPEUM_GROUPS[g][0], CPEUM_GROUPS[g][2], cpeum_group_counts[g]) for g in CPEUM_GROUPS
]
assert [(label, n) for _, label, n in cpeum_filters] == [
    ("Todos", 14), ("Contradicciones lógicas", 4), ("Citas y numeración", 6), ("Instituciones extintas", 4)]
assert all(n == sum(key == "all" or c["group"] == key for c in cpeum_cards) for key, _, n in cpeum_filters)
cpeum_pills = "".join(
    f'<button class="pill" type="button" data-filter="{key}" aria-pressed="{str(key == CPEUM_DEFAULT).lower()}">{label} ({n})</button>'
    for key, label, n in cpeum_filters
)
cpeum_cards_html = "".join(
    f'<article class="card" data-group="{c["group"]}"{"" if CPEUM_DEFAULT in ("all", c["group"]) else " hidden"}>'
    f'<p class="card-top"><span class="tag">{esc(c["tag"])}</span><span class="where-pill">{esc(c["pill"])}</span>'
    + ('<span class="count proved"><i class="dab sage"></i>Demostrado en Lean</span>' if c["proved"] else "")
    + f'</p><h4>{esc(c["headline"])}</h4><p class="card-body">{esc(c["body"])}</p>'
    + "".join(f'<blockquote lang="es">«{esc(q)}»<cite>{esc(where)}</cite></blockquote>' for where, q in c["quotes"])
    + f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div>'
    f'<div><dt>Verificación</dt><dd>Segunda lectura contra el texto vigente{", con prueba en Lean" if c["proved"] else ""}</dd></div></dl></article>'
    for c in cpeum_cards
)
cpeum_html = (
    '<div class="head">'
    f'<p class="bloque-tag"><b>E</b>Constitución completa · {CPEUM_ARTICLES} artículos</p>'
    f"<h3>Leímos los {CPEUM_ARTICLES} artículos de la Constitución: {CPEUM_LOGIC} contradicciones matemáticas y {CPEUM_TEXTUAL} fallos de texto</h3>"
    f'<p class="stand">Recorrimos el texto vigente completo, {CPEUM_CHARS:,} caracteres, y lo convertimos en {CPEUM_RULES} reglas tipadas, '
    f"cada una con su cita textual. De {CPEUM_CANDIDATES} inconsistencias candidatas, {CPEUM_FINDINGS} resistieron una segunda lectura contra el texto. "
    f"Hay {cpeum_group_counts['logical_or_mathematical']} contradicciones lógicas o aritméticas que Lean demuestra, "
    f"{cpeum_group_counts['broken_or_misnumbered']} citas rotas o numeraciones duplicadas y "
    f"{cpeum_group_counts['residual_abolished']} instituciones extintas que el texto todavía nombra.</p>"
    "</div>"
    '<div class="strip trio">'
    f'<div><p class="n">{cpeum_audit["constitution_articles_covered"]} / {CPEUM_ARTICLES}</p><p class="l">artículos leídos completos, con {CPEUM_RULES} reglas tipadas y cotejadas con su cita textual</p></div>'
    f'<div><p class="n">{CPEUM_FINDINGS}</p><p class="l">hallazgos objetivos, verificados en segunda lectura contra el texto vigente</p></div>'
    f'<div><p class="n">{CPEUM_SIC}</p><p class="l">erratas oficiales marcadas «(sic)», en {CPEUM_SIC_ARTICLES} artículos constitucionales</p></div>'
    "</div>"
    f'<div class="head sub"><h4>Las {CPEUM_LOGIC} contradicciones que Lean demuestra</h4>'
    "<p>Cada figura resume una prueba que el núcleo de Lean verificó. Las citas textuales están en las tarjetas de abajo.</p></div>"
    f'<div class="proofs">{cpeum_proofs_html}</div>'
    f'<div class="head sub"><h4>Los {CPEUM_FINDINGS} hallazgos, con su cita textual</h4>'
    f'<div class="pills" id="cpeum-filters" role="group" aria-label="Filtrar hallazgos de la Constitución">{cpeum_pills}</div></div>'
    f'<div class="cards cpeum-cards" id="cpeum-cards">{cpeum_cards_html}</div>'
    '<div class="head sub"><h4>Quórums y mayorías, con la aritmética comprobada</h4>'
    "<p>Lean calcula los umbrales que la Constitución expresa como fracciones o porcentajes.</p></div>"
    '<div class="readout fine quorum">'
    f'<div><p class="k">Quórum para sesionar, art. 63</p><p class="v">{quorum["dip"]} / {deputies}</p><p class="u">diputados. En el Senado, {quorum["sen"]} de {senators}</p></div>'
    f'<div><p class="k">Acción de inconstitucionalidad, art. 105</p><p class="v">33%</p><p class="u">de una cámara: {quorum["ai_dip"]} diputados o {quorum["ai_sen"]} senadores</p></div>'
    f'<div><p class="k">Invalidez de una norma, art. 105</p><p class="v">{quorum["scjn"]} / {ministros}</p><p class="u">votos en el Pleno de la Suprema Corte</p></div>'
    f'<div><p class="k">Reforma constitucional, art. 135</p><p class="v">{quorum["amend_min"]} a {quorum["amend_max"]}</p>'
    f'<p class="u">votos de diputados, dos tercios de los presentes: desde el quórum mínimo hasta el pleno completo. Además, {quorum["states"]} de {legislatures} congresos locales</p></div>'
    "</div>"
    f'<p class="aside">Auditoría estrictamente textual y matemática de los {CPEUM_ARTICLES} artículos vigentes: no adopta postura política ni sustituye la interpretación constitucional de la Suprema Corte.</p>'
)
# Hallazgo 9: the whole section is built here, with its switches and static figures
pen_tabs = tab_buttons(pen_views, PEN_DEFAULT)
pen_year_buttons = "".join(
    f'<button type="button" data-ceav="{y}" aria-pressed="{str(str(y) == PEN_DEFAULT_YEAR).lower()}">{y}</button>' for y in PEN_YEARS
)
pen_zone_buttons = "".join(
    f'<button type="button" data-zone="{key}" aria-pressed="{str(key == PEN_DEFAULT_ZONE).lower()}">{esc(z["switch"])}</button>'
    for key, z in pen_zone.items()
)
pen_pills = "".join(
    f'<button class="pill" type="button" data-pick="{key}" aria-pressed="{str(key == LISR_DEFAULT_PICK).lower()}">{esc(p["pill"])}</button>'
    for key, p in lisr_picks.items()
)
assert len(PEN_THEOREMS) == 6 and len(PEN_BAND_NAMES) == 8
pen_last, pen_first = PEN_YEARS[-1], PEN_YEARS[0]
pen_section_html = (
    '<div class="head">'
    '<p class="kicker">Hallazgo 9: Seguridad social y deducciones</p>'
    "<h2>Bandas de cuotas que nadie puede ocupar y un escalón de un centavo en las pensiones del IMSS</h2>"
    '<p class="stand">El artículo 168 de la Ley del Seguro Social reparte la cuota patronal de cesantía en edad avanzada y vejez en ocho bandas, '
    f"con tasas que suben cada año de 2023 a {pen_last}. La primera banda se define con el salario mínimo; las otras siete, en UMA. "
    f"Con las cifras de {pen_first}, {len(pz_g['dead'])} bandas quedan por debajo del salario mínimo general y {len(pz_z['dead'])} por debajo del de la frontera norte. "
    "Una segunda vista revisa el tope de las deducciones personales del artículo 151 de la Ley del ISR, que también se mide en UMA.</p>"
    "</div>"
    '<div class="canvas" data-seed="59">'
    '<svg class="paper" aria-hidden="true"></svg>'
    '<div class="year-row"><div>'
    '<p class="fig-title" id="pen-title"></p>'
    '<p class="legend" data-pen="ceav">'
    '<span><i class="dab sage"></i>Cuota patronal por 30 días</span>'
    '<span><i class="dab hatch"></i>Banda inalcanzable</span>'
    '<span><i class="dash"></i>Tarifa sin salarios posibles</span></p>'
    '<p class="legend" data-pen="lisr" hidden>'
    '<span><i class="dab sage"></i>Deducción máxima vigente</span>'
    '<span><i class="dab ochre"></i>Lo que el tope en UMA deja fuera</span>'
    '<span><i class="dash"></i>15% sin tope y cinco salarios mínimos anuales</span></p>'
    "</div>"
    f'<div class="seg wrap" id="pen-tabs" role="group" aria-label="Elegir vista">{pen_tabs}</div>'
    "</div>"
    '<div class="seg-row preset-row" data-pen="ceav">'
    f'<div class="seg" id="pen-year" role="group" aria-label="Elegir año">{pen_year_buttons}</div>'
    f'<div class="seg" id="pen-zone" role="group" aria-label="Elegir zona salarial">{pen_zone_buttons}</div>'
    "</div>"
    f'<div class="pills preset-row" id="pen-pills" data-pen="lisr" role="group" aria-label="Elegir ingreso anual" hidden>{pen_pills}</div>'
    '<figure id="pen-chart" class="plot" data-pen="ceav"><svg role="img"></svg></figure>'
    '<figure id="pen-curve" class="plot" data-pen="lisr" hidden><svg role="img"></svg></figure>'
    '<ol class="bands" id="pen-bands" data-pen="ceav" aria-label="Las ocho bandas del artículo 168 y su tasa patronal"></ol>'
    '<p class="fig-note" id="pen-note"></p>'
    "</div>"
    '<p class="callout" id="pen-callout" aria-live="polite"></p>'
    '<div class="readout fine" data-pen="ceav">'
    '<div><p class="k"><i class="dab sage"></i>Con el salario mínimo exacto</p><p class="v" id="pen-min"></p><p class="u" id="pen-min-u"></p></div>'
    '<div><p class="k"><i class="dab sage"></i>Con un centavo más al día</p><p class="v" id="pen-plus"></p><p class="u" id="pen-plus-u"></p></div>'
    '<div><p class="k"><i class="dab rose"></i>Escalón del salario mínimo</p><p class="v" id="pen-jump"></p><p class="u" id="pen-jump-u"></p></div>'
    '<div><p class="k"><i class="dab ochre"></i>Escalón de 4 UMA</p><p class="v" id="pen-uma4"></p><p class="u" id="pen-uma4-u"></p></div>'
    "</div>"
    '<div class="readout fine" data-pen="lisr" hidden>'
    '<div><p class="k">Ingreso anual</p><p class="v" id="pen-income"></p><p class="u">ingreso total del ejercicio</p></div>'
    '<div><p class="k"><i class="dash"></i>15% del ingreso</p><p class="v" id="pen-pct"></p><p class="u">primer límite del artículo 151</p></div>'
    '<div><p class="k"><i class="dab sage"></i>Deducción máxima vigente</p><p class="v" id="pen-cap"></p><p class="u" id="pen-cap-u"></p></div>'
    '<div><p class="k"><i class="dab ochre"></i>Con cinco salarios mínimos anuales</p><p class="v" id="pen-smg"></p><p class="u" id="pen-smg-u"></p></div>'
    "</div>"
    '<div class="metrics joined">'
    '<div class="metric">'
    '<p class="k"><i class="dab rose"></i>Bandas inalcanzables</p>'
    f'<p class="v wrap">{len(pz_g["dead"])}<small>y</small>{len(pz_z["dead"])}</p>'
    f'<p class="u">de las {len(PEN_BAND_NAMES)} bandas del artículo 168, en la zona general y en la frontera norte</p>'
    f'<p class="d">En la zona general quedan fuera las bandas {pz_g["dead"][0] + 1} a {pz_g["dead"][-1] + 1}; en la frontera norte, las bandas {pz_z["dead"][0] + 1} a {pz_z["dead"][-1] + 1}. '
    f"La banda 2 es un intervalo vacío en ambas zonas: empieza en 1.01 salarios mínimos y termina, más abajo, en {uma_label(PEN_MULTIPLES[0])}.</p>"
    "</div>"
    '<div class="metric">'
    f'<p class="k"><i class="dab ochre"></i>Un centavo más de salario, en {pen_last}</p>'
    f'<p class="v wrap"><span class="nb">+{money(pz_g["jump"][pen_last])}</span><small>y</small><span class="nb">+{money(pz_z["jump"][pen_last])}</span></p>'
    '<p class="u">al mes de cuota patronal, en la zona general y en la frontera norte</p>'
    f'<p class="d">En {pen_first} el mismo centavo cuesta +{money(pz_g["jump"][pen_first])} y +{money(pz_z["jump"][pen_first])}. La tasa de la banda 1 queda fija en {rate_pct(PEN_RATES[pen_first][0])} '
    f"y las demás suben hasta {pen_last}: la cuota llega a ser {times_ratio(pz_g['cost1'][pen_last], pz_g['cost0'][pen_last])} y "
    f"{times_ratio(pz_z['cost1'][pen_last], pz_z['cost0'][pen_last])} veces la del salario mínimo.</p>"
    "</div>"
    '<div class="metric">'
    '<p class="k"><i class="dab blue"></i>Tope de deducciones, LISR art. 151</p>'
    f'<p class="v wrap"><span class="nb">−{money(lisr_erosion)}</span></p>'
    '<p class="u">al año entre cinco UMA y cinco salarios mínimos anuales</p>'
    f'<p class="d">Cinco UMA anuales son {money(lisr_cap)}; cinco salarios mínimos generales elevados al año, {money(lisr_smg_cap)}. '
    f"Desde {money(lisr_cross)} de ingreso anual, la deducción máxima es la misma para cualquier ingreso.</p>"
    "</div>"
    "</div>"
    '<p class="aside"><strong>Hasta dónde llega la prueba.</strong> Los seis teoremas de '
    f'<a href="{REPO_URL}/blob/main/MxLaw/PensionesLss2030.lean">MxLaw/PensionesLss2030.lean</a> son aritmética sobre las tasas, la UMA y los salarios mínimos '
    f"publicados para {pen_first}. No determinan la cuota de ninguna empresa ni la deducción de ninguna persona.</p>"
)

# Hallazgo 10
def smc_pct(share):
    return f"{share:.2f}".rstrip("0").rstrip(".")


def smc_row(label, value, was=None, now=None, open_cap=False):
    bar = ""
    if now is not None:
        bar = (
            '<span class="sm-bar" aria-hidden="true">'
            f'<i class="to{" open" if open_cap else ""}" style="width:{smc_pct(now)}%"></i><i style="width:{smc_pct(was)}%"></i></span>'
        )
    return f'<div class="sm-row"><span>{label}</span><b>{value}</b>{bar}</div>'


def smc_card(tint, number, kind, where, headline, key, rows, note, body):
    return (
        f'<article class="proof {tint}"><p class="proof-k">{number} · {kind}<em>{where}</em></p><h4>{headline}</h4>'
        f'<div class="proof-fig"><p class="sm-key"><span><i></i>{key[0]}</span><span><i class="to"></i>{key[1]}</span></p>'
        + "".join(rows)
        + (f'<p class="pf-note">{note}</p>' if note else "")
        + f'</div><p class="proof-d">{body}</p></article>'
    )


smc_g, smc_z = smc_month["general"], smc_month["zlfn"]
smc_ceav_scale = pz_z["cost1"][2030]
smc_cap_scale = 25
smc_ot_share = {k: v["taxable"] / v["pay1"] for k, v in smc_ot.items()}
smc_cards = [
    smc_card(
        "rose", 1, "Cuota obrera del IMSS", "LSS, art. 36",
        f"El trabajador recibe {money(imss_drop1)} menos al mes",
        ("Salario mínimo exacto", "Un centavo más"),
        [
            smc_row("Cuota obrera al mes", f"{money(worker_imss(smg_monthly))} → {money(worker_imss(smg_step))}", 0, 100),
            smc_row("Sueldo neto al mes", f"{money(real_net(smg_monthly))} → {money(real_net(smg_step))}"),
            smc_row("Sueldo bruto que recupera ese neto", money(imss_be1)),
        ],
        "",
        "Con el salario mínimo exacto, el patrón paga íntegra la cuota del trabajador. Con un centavo más, la cuota pasa al trabajador, "
        f"y el neto no se recupera hasta ganar {money(imss_be1)} brutos: una zona muerta de {money(imss_dead1)}.",
    ),
    smc_card(
        "ochre", 2, "Cuota patronal de retiro", "LSS, art. 168",
        f"El patrón paga hasta {money(pz_z['jump'][2030])} más al mes en 2030",
        ("Salario mínimo exacto", "Un centavo más al día"),
        [
            smc_row(f"{name}, 2030", f"{money(z['cost0'][2030])} → {money(z['cost1'][2030])}",
                    100 * z["cost0"][2030] / smc_ceav_scale, 100 * z["cost1"][2030] / smc_ceav_scale)
            for name, z in (("Zona general", pz_g), ("Frontera norte", pz_z))
        ],
        "",
        f"El centavo saca al trabajador de la primera banda, la única que se mide en salarios mínimos, y lo deja en la banda {pz_g['land'] + 1} en la zona general "
        f"y en la {pz_z['land'] + 1} en la frontera norte, porque las {len(pz_g['dead'])} y {len(pz_z['dead'])} bandas intermedias son inalcanzables. "
        f"La cuota sube {money(pz_g['jump'][2030])} y {money(pz_z['jump'][2030])} al mes en 2030; en 2026, {money(pz_g['jump'][2026])} y {money(pz_z['jump'][2026])}.",
    ),
    smc_card(
        "blue", 3, "ISR de las horas extra", "LISR, art. 93, fr. I",
        "Las horas extra pasan de exentas a gravadas por mitad",
        ("Parte gravada con el mínimo exacto: nada", "Parte gravada con un centavo más al día"),
        [
            smc_row(label, f"$0 → {money(smc_ot[k]['taxable'])}", 0, 100 * smc_ot_share[k])
            for label, k in (
                ("Zona general, 9 horas a la semana", ("general", 9)),
                ("Zona general, 12 horas", ("general", 12)),
                ("Frontera norte, 12 horas", ("zlfn", 12)),
            )
        ],
        "Pesos gravados por semana; la barra completa es el pago semanal de horas extra.",
        "Quien gana el salario mínimo no paga ISR por sus horas extra dentro del límite legal. Para los demás, la exención es de 50% y no puede pasar de "
        f"cinco UMA a la semana ({money(smc_ot_cap)}). Con las 12 horas que la reforma laboral permitirá en 2030, ese tope alcanza al salario de la frontera norte: "
        f"de {money(smc_ot['zlfn', 12]['pay1'])} quedan gravados {money(smc_ot['zlfn', 12]['taxable'])}, más de 55%.",
    ),
    smc_card(
        "sage", 4, "Descuentos en nómina", "LFT, arts. 97 y 110",
        "Los topes a los descuentos del salario se abren",
        ("Tope con el salario mínimo", "Tope con cualquier otro salario"),
        [
            smc_row("Créditos FONACOT", "10% → 20%", 100 * 10 / smc_cap_scale, 100 * 20 / smc_cap_scale),
            smc_row("Renta de la habitación", "10% → 15%", 100 * 10 / smc_cap_scale, 100 * 15 / smc_cap_scale),
            smc_row("Crédito del INFONAVIT", "20% → sin tope", 100 * 20 / smc_cap_scale, 100, True),
        ],
        f"La barra completa equivale a {smc_cap_scale}% del salario.",
        "El artículo 97 protege el salario mínimo y el 110 rige para todos los demás. El descuento máximo por créditos FONACOT pasa de "
        f"{money(smc_fonacot(True, smc_g))} a {money(smc_fonacot(False, smc_g + 1))} al mes en la zona general, y el de un crédito del INFONAVIT "
        "deja de tener un porcentaje máximo en la ley: basta la aceptación libre del trabajador.",
    ),
]
assert [money(v) for v in (imss_drop1, imss_dead1, real_net(smg_monthly), real_net(smg_step), pz_g["jump"][2030], pz_z["jump"][2030])] == [
    "$235.52", "$271.87", "$9,317.55", "$9,082.03", "$570.46", "$961.36"]
assert [money(smc_ot[k]["taxable"]) for k in (("general", 9), ("general", 12), ("zlfn", 12))] == ["$354.43", "$472.58", "$736.09"]
assert (money(smc_ot_cap), money(smc_fonacot(True, smc_g)), money(smc_fonacot(False, smc_g + 1))) == ("$586.55", "$945.12", "$1,890.24")
assert (len(pz_g["dead"]), len(pz_z["dead"])) == (3, 5)
smg_share_html = (
    f'<div class="share" role="img" aria-label="{esc("; ".join(f"{r["name"]}: {r["n"]} artículos, {r["pct"]}%" for r in smg_rows))}.">'
    + "".join(f'<span class="{r["tint"]}" style="flex:{r["n"]} 1 0">{r["n"]}</span>' for r in smg_rows)
    + "</div>"
    '<p class="legend">'
    + "".join(f'<span><i class="dab {r["tint"]}"></i>{esc(r["name"])} · {r["pct"]}%</span>' for r in smg_rows)
    + "</p>"
)
smg_table_html = (
    '<div class="ledger"><table><thead><tr><th scope="col">Qué hace hoy la mención</th><th scope="col" class="opt">Qué contiene</th>'
    '<th scope="col" class="num opt">Federales</th><th scope="col" class="num opt">Estatales</th>'
    '<th scope="col" class="num">Artículos</th><th scope="col" class="num">Parte</th></tr></thead><tbody>'
    + "".join(
        f'<tr><th scope="row"><i class="dab {r["tint"]}"></i>{esc(r["name"])}</th><td class="opt">{esc(r["what"])}</td>'
        f'<td class="num opt">{r["federal"]}</td><td class="num opt">{r["state"]}</td>'
        f'<td class="num"><b>{r["n"]}</b></td><td class="num">{r["pct"]}%</td></tr>'
        for r in smg_rows
    )
    + "</tbody></table></div>"
)
smg_lawlist_html = '<ul class="lawlist">' + "".join(f'<li><span>{esc(r["name"])}</span><em>{esc(r["meta"])}</em></li>' for r in smg_fed_laws) + "</ul>"
smc_section_html = (
    '<div class="head">'
    '<p class="kicker">Hallazgo 10: Cascada del salario mínimo</p>'
    "<h2>Un centavo arriba del salario mínimo activa cuatro reglas a la vez</h2>"
    '<p class="stand">La Ley del Seguro Social, la del ISR y la Federal del Trabajo tratan distinto a quien gana exactamente el salario mínimo y a quien gana un centavo más. '
    f"Con las cifras de 2026, el salario mínimo es de {money(smc_g)} al mes en la zona general y de {money(smc_z)} en la frontera norte. "
    f"Lean calcula al centavo qué cambia al pasar a {money(smc_g + 1)} y a {money(smc_z + 1)}: la cuota obrera del IMSS, la cuota patronal de retiro, "
    "el ISR de las horas extra y los topes a los descuentos en nómina.</p>"
    "</div>"
    f'<div class="proofs shock">{"".join(smc_cards)}</div>'
    '<p class="fig-note">Cuotas y sueldos por 30 días con las cifras de 2026; las horas extra, por semana y pagadas al doble. '
    "Las tasas patronales de 2030 son las del calendario del artículo 168, aplicadas a los salarios y la UMA de 2026.</p>"
    '<div class="takeaways">'
    "<div>"
    "<h3>En la previsión social, el Congreso sí puso un piso</h3>"
    "<p>Para los vales de despensa y otras prestaciones de previsión social, el penúltimo párrafo del artículo 93 de la Ley del ISR incluye una cláusula que impide el salto: "
    "Lean demuestra, para cualquier salario, que ganar más nunca reduce la suma de salario y prestación exenta. El límite, en cambio, se encogió: "
    f"siete UMA anuales son {money(smc_cap7['uma'])}, {money(smc_cap7['general'] - smc_cap7['uma'])} menos (más de 62%) que siete salarios mínimos generales al año, "
    f"y {money(smc_cap7['zlfn'] - smc_cap7['uma'])} menos que siete de la frontera norte.</p>"
    "</div>"
    "<div>"
    "<h3>La indemnización por muerte en el trabajo depende de la zona</h3>"
    "<p>Los artículos 486, 495 y 502 de la Ley Federal del Trabajo topan el salario base en el doble del salario mínimo de la zona. "
    f"La indemnización máxima por muerte, de 5,000 días, es de {money(smc_death['general'])} en la zona general y de {money(smc_death['zlfn'])} en la frontera norte: "
    f"{money(smc_death['zlfn'] - smc_death['general'])} de diferencia. La de incapacidad permanente total, de 1,095 días, difiere en "
    f"{money(smc_disability['zlfn'] - smc_disability['general'])}.</p>"
    "</div>"
    "</div>"
    '<div class="head sub">'
    f"<h4>{SMG_ARTICLES} artículos vigentes de {SMG_LAWS} leyes todavía nombran al salario mínimo</h4>"
    f"<p>Solo {smg_active['n']} ({smg_active['pct']}%) siguen de verdad al salario que fija la CONASAMI: {smg_active['federal']} federales, en {len(smg_fed_laws)} leyes, "
    f"y {smg_active['state']} estatales, en {smg_state_active_laws}. El resto son topes que hoy se disputan con la UMA, multas que la UMA ya sustituyó, umbrales procesales y menciones institucionales.</p>"
    "</div>"
    '<div class="canvas" data-seed="61">'
    '<svg class="paper" aria-hidden="true"></svg>'
    f'<p class="fig-title">Los {SMG_ARTICLES} artículos, según lo que hoy hace su mención al salario mínimo</p>'
    + smg_share_html
    + "</div>"
    + smg_table_html
    + f'<p class="fig-title sub">Las {len(smg_fed_laws)} leyes federales con artículos que sí siguen al salario mínimo ({smg_active["federal"]} artículos)</p>'
    + smg_lawlist_html
    + f'<p class="aside"><strong>Hasta dónde llega la prueba.</strong> Los {len(SMC_THEOREMS)} teoremas de '
    f'<a href="{REPO_URL}/blob/main/MxLaw/SalarioMinimoCascada.lean">MxLaw/SalarioMinimoCascada.lean</a>, {SMC_AUDITED} de ellos listados en <i>Audit.lean</i>, '
    "son aritmética sobre las reglas transcritas y las cifras publicadas para 2026: no determinan el sueldo, la cuota ni el impuesto de ninguna persona. "
    f"La clasificación de los {SMG_ARTICLES} artículos (<a href=\"{REPO_URL}/blob/main/reviews/salario_minimo_260_leyes.json\">reviews/salario_minimo_260_leyes.json</a>) "
    f"es una lectura automatizada de menciones textuales, {smg_confidence['high']} con confianza alta y {smg_confidence['medium']} con confianza media; "
    "no decide qué unidad debe aplicarse en ningún caso.</p>"
)

# Apartado especial, bloque F
amparo_filters = [("all", "Todos", AMPARO_FINDINGS)] + [
    (AMPARO_GROUPS[g][0], AMPARO_GROUPS[g][2], amparo_group_counts[g]) for g in AMPARO_GROUPS
]
assert [(label, n) for _, label, n in amparo_filters] == [
    ("Todos", 8), ("Lógicos y procesales", 2), ("Citas desfasadas", 3), ("Órganos derogados", 3)]
assert all(n == sum(key == "all" or c["group"] == key for c in amparo_cards) for key, _, n in amparo_filters)
amparo_pills = "".join(
    f'<button class="pill" type="button" data-filter="{key}" aria-pressed="{str(key == AMPARO_DEFAULT).lower()}">{label} ({n})</button>'
    for key, label, n in amparo_filters
)
amparo_cards_html = "".join(
    f'<article class="card" data-group="{c["group"]}"{"" if AMPARO_DEFAULT in ("all", c["group"]) else " hidden"}>'
    f'<p class="card-top"><span class="tag">{esc(c["tag"])}</span><span class="where-pill">{esc(c["pill"])}</span>'
    + ('<span class="count proved"><i class="dab sage"></i>Formalizado en Lean</span>' if c["formal"] else "")
    + f'</p><h4>{esc(c["headline"])}</h4><p class="card-body">{esc(c["body"])}</p>'
    + "".join(f'<blockquote lang="es">«{esc(q)}»<cite>{esc(where)}</cite></blockquote>' for where, q in c["quotes"])
    + f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div>'
    f'<div><dt>Verificación</dt><dd>Segunda lectura contra el texto vigente{", con enunciado en Lean" if c["formal"] else ""}</dd></div></dl></article>'
    for c in amparo_cards
)
assert len(AMPARO_THEOREMS) == 5
amparo_html = (
    '<div class="head">'
    f'<p class="bloque-tag"><b>F</b>Auditoría integral · Ley de Amparo ({AMPARO_ARTICLES} artículos)</p>'
    f"<h3>Auditoría integral de la Ley de Amparo: {AMPARO_ARTICLES} artículos leídos, {AMPARO_FINDINGS} hallazgos con cita textual</h3>"
    f'<p class="stand">Leímos completos los {AMPARO_ARTICLES} artículos de la Ley de Amparo, {AMPARO_CHARS:,} caracteres, y extrajimos {AMPARO_DEADLINES} plazos y umbrales. '
    f"De {AMPARO_CANDIDATES} inconsistencias candidatas, {AMPARO_FINDINGS} resistieron una segunda lectura contra el texto, cada una con su cita textual: "
    f"{amparo_group_counts['logical_or_procedural']} lógicas o procesales, {amparo_group_counts['broken_or_misnumbered']} citas desfasadas y "
    f"{amparo_group_counts['residual_abolished']} menciones a órganos o normas que ya no existen. Cinco teoremas en Lean, sin axiomas adicionales, "
    f"fijan el inventario y formalizan {len(AMPARO_FORMALIZED)} de los hallazgos.</p>"
    "</div>"
    '<div class="strip">'
    f'<div><p class="n">{AMPARO_ARTICLES}</p><p class="l">artículos revisados, la ley completa</p></div>'
    f'<div><p class="n">{AMPARO_DEADLINES}</p><p class="l">plazos y umbrales extraídos del texto</p></div>'
    f'<div><p class="n">{AMPARO_FINDINGS}</p><p class="l">hallazgos verificados en segunda lectura, con cita textual</p></div>'
    f'<div><p class="n">{len(AMPARO_THEOREMS)}</p><p class="l">teoremas en Lean, sin axiomas adicionales</p></div>'
    "</div>"
    f'<div class="head sub"><h4>Los {AMPARO_FINDINGS} hallazgos, con su cita textual</h4>'
    f'<div class="pills" id="amparo-filters" role="group" aria-label="Filtrar hallazgos de la Ley de Amparo">{amparo_pills}</div></div>'
    f'<div class="cards cpeum-cards" id="amparo-cards">{amparo_cards_html}</div>'
    f'<p class="aside">Auditoría estrictamente textual y procesal de los {AMPARO_ARTICLES} artículos vigentes: no anticipa cómo resuelven los tribunales de amparo '
    "una antinomia en un caso concreto. Los teoremas están en "
    f'<a href="{REPO_URL}/blob/main/MxLaw/AmparoAuditoria.lean">MxLaw/AmparoAuditoria.lean</a> y los hallazgos, con sus citas, en '
    f'<a href="{REPO_URL}/blob/main/reviews/amparo_audit.json">reviews/amparo_audit.json</a>.</p>'
)
# Apartado especial, bloque G: four of the formalized findings as figures, then the twelve cards
def pct(part, whole):
    return f"{100 * part / whole:.2f}%"


a476_span = a476_to
notif_span = notif_due[82]
cnpp_proofs = [
    {
        "tint": "blue", "where": "Art. 476", "kind": "Plazos disjuntos",
        "headline": "Ningún día cumple a la vez los dos párrafos del artículo 476",
        "aria": (
            f"El párrafo segundo fija la audiencia dentro de los {A476_ADMISSION} días posteriores a la admisión del recurso. El párrafo primero, "
            f"entre {A476_LO} y {A476_HI} días después de que venza la adhesión. Si la adhesión vence el día {A476_ADHESION}, "
            f"los intervalos son del día 0 al {A476_ADMISSION} y del {a476_from} al {a476_to}: no comparten ningún día."
        ),
        "fig": (
            f'<div class="pf-row"><p class="pf-l"><b>Párr. 2</b> · dentro de los {A476_ADMISSION} días posteriores a la admisión</p>'
            f'<div class="pf-track"><i class="blue" style="width:{pct(A476_ADMISSION, a476_span)}"></i>'
            f'<i class="void" style="left:{pct(A476_ADMISSION, a476_span)};width:{pct(a476_from - A476_ADMISSION, a476_span)}"></i>'
            f"<span>días 0 a {A476_ADMISSION}</span></div></div>"
            f'<div class="pf-row"><p class="pf-l"><b>Párr. 1</b> · de {A476_LO} a {A476_HI} días después de que venza la adhesión</p>'
            f'<div class="pf-track"><i class="void" style="left:{pct(A476_ADMISSION, a476_span)};width:{pct(a476_from - A476_ADMISSION, a476_span)}"></i>'
            f'<i class="rose" style="left:{pct(a476_from, a476_span)};width:{pct(a476_to - a476_from, a476_span)}"></i>'
            f'<span class="mid" style="left:{pct((A476_ADMISSION + a476_from) / 2, a476_span)}">∅</span>'
            f'<span style="left:calc({pct(a476_from, a476_span)} + 10px)">días {a476_from} a {a476_to}</span></div></div>'
            '<p class="pf-ticks">'
            + "".join(f'<span style="left:{pct(d, a476_span)}">{d}</span>' for d in (0, A476_ADHESION, A476_ADMISSION, a476_from, a476_to))
            + "</p>"
            f'<p class="pf-note">Días desde la admisión del recurso. Ejemplo: la adhesión vence el día {A476_ADHESION}.</p>'
        ),
        "verdict": "Si la adhesión vence después de la admisión, los dos intervalos no comparten ningún día.",
        "body": "Los dos primeros párrafos del artículo fijan la fecha de la misma audiencia de alegatos con puntos de partida distintos.",
    },
    {
        "tint": "ochre", "where": "Arts. 82 y 87", "kind": "Choque de cómputo",
        "headline": "La misma notificación electrónica surte efectos en dos días distintos",
        "aria": (
            f"Con una notificación en el día 0 y un plazo de {NOTIF_WINDOW} días, el artículo 82 lleva el vencimiento al día {notif_due[82]} "
            f"y el artículo 87 al día {notif_due[87]}."
        ),
        "fig": (
            f'<div class="pf-row"><p class="pf-l"><b>Art. 82</b> · surte efectos al día siguiente (+{NOTIF_OFFSET[82]})</p>'
            f'<div class="pf-track"><i class="lag" style="width:{pct(NOTIF_OFFSET[82], notif_span)}"></i>'
            f'<i class="rose" style="left:{pct(NOTIF_OFFSET[82], notif_span)};width:{pct(NOTIF_WINDOW, notif_span)}"></i>'
            f'<span class="mid" style="left:{pct(NOTIF_OFFSET[82] / 2, notif_span)}">+{NOTIF_OFFSET[82]}</span>'
            f'<span style="left:calc({pct(NOTIF_OFFSET[82], notif_span)} + 10px)">vence el día {notif_due[82]}</span></div></div>'
            f'<div class="pf-row"><p class="pf-l"><b>Art. 87</b> · surte efectos el mismo día (+{NOTIF_OFFSET[87]})</p>'
            f'<div class="pf-track"><i class="sage" style="width:{pct(NOTIF_WINDOW, notif_span)}"></i>'
            f"<span>vence el día {notif_due[87]}</span></div></div>"
            '<p class="pf-ticks">' + "".join(f'<span style="left:{pct(d, notif_span)}">{d}</span>' for d in range(notif_span + 1)) + "</p>"
            f'<p class="pf-note">Días desde la notificación, con el plazo de apelación de {NOTIF_WINDOW} días del artículo 471.</p>'
        ),
        "verdict": f"Cada plazo de {NOTIF_WINDOW} días vence un día después según el artículo 82; la diferencia se repite con cualquier plazo.",
        "body": "El artículo 82 incluye los medios tecnológicos entre las notificaciones que surten efectos al día siguiente; el 87 fija el mismo día para la electrónica.",
    },
    {
        "tint": "rose", "where": "Arts. 239 y 240", "kind": "Polaridad invertida",
        "headline": "Cumplir los requisitos para recuperar un vehículo es, a la letra, causa para asegurarlo",
        "aria": (
            "El artículo 239 exige cuatro condiciones para entregar el vehículo: " + spanish_list([short for _, short, _ in VEHICLE_CHECKS])
            + f". El artículo 240 ordena asegurarlo si se presenta «{A240_TRIGGER}»."
        ),
        "fig": (
            f'<p class="pf-l"><b>Art. 239</b> · {len(VEHICLE_CHECKS)} condiciones para entregar el vehículo</p>'
            '<p class="pf-chips">' + "".join(f"<span>{esc(short)}</span>" for _, short, _ in VEHICLE_CHECKS) + "</p>"
            '<span class="brace"></span>'
            '<div class="pf-fork">'
            f'<div class="ok"><b>Art. 239</b>si se cumplen las {len(VEHICLE_CHECKS)}<strong>→ entregar</strong></div>'
            f'<div class="void"><b>Art. 240</b>si se presenta «{A240_TRIGGER}»<strong>→ asegurar</strong></div>'
            "</div>"
        ),
        "verdict": f"Todo vehículo que cumple las {len(VEHICLE_CHECKS)} condiciones de entrega activa también la causa literal de aseguramiento.",
        "body": "El artículo 240 remite a «los supuestos anteriores», que son las condiciones del 239 para devolver el vehículo, no los impedimentos.",
    },
    {
        "tint": "sage", "where": "Arts. 187 y 192 → Art. 167", "kind": "Párrafo desfasado",
        "headline": "Dos artículos remiten a fracciones de un párrafo que no las tiene",
        "aria": (
            f"Los artículos 187 y 192 citan las fracciones I, II y III del párrafo {A167_CITED} del artículo 167. "
            f"El párrafo {A167_CITED} tiene {A167_FRACS[A167_CITED]} fracciones; las {A167_FRACS[A167_ACTUAL]} fracciones fiscales están en el párrafo {A167_ACTUAL}."
        ),
        "fig": (
            '<p class="pf-l"><b>Art. 167</b> · dónde cae la cita a «las fracciones I, II y III del párrafo séptimo»</p>'
            '<div class="pf-map">'
            f'<span></span><div class="pf-block ok"><b>Párrafo {A167_ACTUAL}</b>'
            + '<span class="fr">' + "".join(f"<em>{r}</em>" for r in ("I", "II", "III")[: A167_FRACS[A167_ACTUAL]]) + "</span>"
            + f"<small>{A167_FRACS[A167_ACTUAL]} fracciones fiscales</small></div>"
            f'<span class="pf-from">Arts. 187 y 192<i>→</i></span><div class="pf-block void"><b>Párrafo {A167_CITED}</b>'
            f"<small>{A167_FRACS[A167_CITED]} fracciones · sustitución de la prisión preventiva oficiosa</small></div>"
            "</div>"
        ),
        "verdict": f"{A167_CITED} ≠ {A167_ACTUAL}. El párrafo citado no tiene fracciones; las tres están en el anterior.",
        "body": "Los artículos sobre acuerdos reparatorios y suspensión condicional excluyen supuestos fiscales con una remisión que cae un párrafo más abajo.",
    },
]
assert len(cnpp_proofs) == 4 and [c["tint"] for c in cnpp_proofs] == ["blue", "ochre", "rose", "sage"]
cnpp_proofs_html = "".join(
    f'<article class="proof {c["tint"]}"><p class="proof-k"><span>{esc(c["where"])}</span><em>{esc(c["kind"])}</em></p>'
    f'<h4>{esc(c["headline"])}</h4>'
    f'<div class="proof-fig" role="img" aria-label="{esc(c["aria"])}">{c["fig"]}<p class="pf-verdict">{esc(c["verdict"])}</p></div>'
    f'<p class="proof-d">{esc(c["body"])}</p></article>'
    for c in cnpp_proofs
)
cnpp_filters = [("all", "Todos", CNPP_FINDINGS)] + [
    (CNPP_GROUPS[g][0], CNPP_GROUPS[g][2], cnpp_group_counts[g]) for g in CNPP_GROUPS
]
assert [(label, n) for _, label, n in cnpp_filters] == [
    ("Todos", 12), ("Lógicos y procesales", 6), ("Citas y desfase", 3), ("Órganos y multas", 3)]
assert all(n == sum(key == "all" or c["group"] == key for c in cnpp_cards) for key, _, n in cnpp_filters)
cnpp_pills = "".join(
    f'<button class="pill" type="button" data-filter="{key}" aria-pressed="{str(key == CNPP_DEFAULT).lower()}">{label} ({n})</button>'
    for key, label, n in cnpp_filters
)
cnpp_cards_html = "".join(
    f'<article class="card" data-group="{c["group"]}"{"" if CNPP_DEFAULT in ("all", c["group"]) else " hidden"}>'
    f'<p class="card-top"><span class="tag">{esc(c["tag"])}</span><span class="where-pill">{esc(c["pill"])}</span>'
    + ('<span class="count proved"><i class="dab sage"></i>Formalizado en Lean</span>' if c["formal"] else "")
    + f'</p><h4>{esc(c["headline"])}</h4><p class="card-body">{esc(c["body"])}</p>'
    + "".join(f'<blockquote lang="es">«{esc(q).replace(chr(10), "<br>")}»<cite>{esc(where)}</cite></blockquote>' for where, q in c["quotes"])
    + f'<dl><div><dt>Dónde</dt><dd>{esc(c["where"])}</dd></div>'
    f'<div><dt>Verificación</dt><dd>Segunda lectura contra el texto vigente{", con enunciado en Lean" if c["formal"] else ""}</dd></div></dl></article>'
    for c in cnpp_cards
)
cnpp_html = (
    '<div class="head">'
    f'<p class="bloque-tag"><b>G</b>Auditoría integral · Código Nacional de Procedimientos Penales ({CNPP_ARTICLES} artículos)</p>'
    f"<h3>Auditoría integral del Código Nacional de Procedimientos Penales: {CNPP_ARTICLES} artículos leídos, {CNPP_FINDINGS} hallazgos con cita textual</h3>"
    f'<p class="stand">Leímos completos los {CNPP_ARTICLES} artículos del Código, {CNPP_CHARS:,} caracteres, en la edición consolidada de la Suprema Corte del {CNPP_EDITION}, '
    f"y extrajimos {CNPP_DEADLINES} plazos y umbrales. De {CNPP_CANDIDATES} inconsistencias candidatas, {CNPP_FINDINGS} resistieron una segunda lectura contra el texto, "
    f"cada una con su cita textual: {cnpp_group_counts['logical_or_procedural']} lógicas o procesales, {cnpp_group_counts['broken_or_misnumbered']} citas o párrafos desfasados y "
    f"{cnpp_group_counts['residual_abolished']} sobre órganos extintos y multas en salarios mínimos. Siete teoremas en Lean fijan el inventario y formalizan "
    f"{len(CNPP_FORMALIZED)} de los hallazgos.</p>"
    "</div>"
    '<div class="strip">'
    f'<div><p class="n">{CNPP_ARTICLES}</p><p class="l">artículos revisados, el Código completo</p></div>'
    f'<div><p class="n">{CNPP_DEADLINES}</p><p class="l">plazos y umbrales extraídos del texto</p></div>'
    f'<div><p class="n">{CNPP_FINDINGS}</p><p class="l">hallazgos verificados en segunda lectura, con cita textual</p></div>'
    f'<div><p class="n">{len(CNPP_THEOREMS)}</p><p class="l">teoremas en Lean, sin pasos pendientes de demostrar</p></div>'
    "</div>"
    '<div class="head sub"><h4>Cuatro hallazgos, en figuras</h4>'
    "<p>Cada figura resume un enunciado formalizado en Lean. Las citas textuales están en las tarjetas de abajo.</p></div>"
    f'<div class="proofs">{cnpp_proofs_html}</div>'
    f'<div class="head sub"><h4>Los {CNPP_FINDINGS} hallazgos, con su cita textual</h4>'
    f'<div class="pills" id="cnpp-filters" role="group" aria-label="Filtrar hallazgos del Código Nacional de Procedimientos Penales">{cnpp_pills}</div></div>'
    f'<div class="cards cpeum-cards" id="cnpp-cards">{cnpp_cards_html}</div>'
    f'<p class="aside">Auditoría estrictamente textual y procesal de los {CNPP_ARTICLES} artículos vigentes: no anticipa cómo resuelven los tribunales penales '
    "una antinomia en un caso concreto. Los teoremas están en "
    f'<a href="{REPO_URL}/blob/main/MxLaw/CnppAuditoria.lean">MxLaw/CnppAuditoria.lean</a> y los hallazgos, con sus citas, en '
    f'<a href="{REPO_URL}/blob/main/reviews/cnpp_audit.json">reviews/cnpp_audit.json</a>.</p>'
)
organ_aria = "Menciones vigentes: " + spanish_list([f'{r["short"]}, {r["n"]}' for r in organ_rows]) + "."
rt_a, rt_m = resico_top["annual"], resico_top["monthly"]
xiii, xv = orphans["XIII"], orphans["XV"]
window_label = f"{ambiguous_years[0]}–{ambiguous_years[-1]}"

# Propuestas de ley: the before/after canvas, then the twenty-five proposals grouped by law
REPO_BLOB = "https://github.com/CoyStan/lean-mexican-law/blob/main/"
PR_TIERS = [("higiene_univoca", "Correcciones unívocas", PR_HYGIENE), ("alternativa_diseno", "Múltiples soluciones", PR_ALTERNATIVES)]
PR_LEAN = sum(p["lean_verified"] for p in pr_hygiene) + len(pr_alternatives)
assert PR_LEAN == 20 and sum(p["lean_verified"] for p in pr_hygiene) == 10


def word_diff(old, new):
    # word-level comparison of the two wordings: what leaves the current text and what enters the proposed one
    a, b = old.split(), new.split()
    out_a, out_b = [], []
    for op, i1, i2, j1, j2 in difflib.SequenceMatcher(None, a, b, autojunk=False).get_opcodes():
        if op == "equal":
            out_a.append(esc(" ".join(a[i1:i2])))
            out_b.append(esc(" ".join(b[j1:j2])))
            continue
        if i2 > i1:
            out_a.append(f"<del>{esc(' '.join(a[i1:i2]))}</del>")
        if j2 > j1:
            out_b.append(f"<ins>{esc(' '.join(b[j1:j2]))}</ins>")
    assert any("<del>" in part for part in out_a), old
    return " ".join(out_a), " ".join(out_b)


def pr_articles(article_ids):
    numbers = [re.fullmatch(r"article:(\d+)", a).group(1) for a in article_ids]
    return f"Art. {numbers[0]}" if len(numbers) == 1 else "Arts. " + spanish_list(numbers)


def pr_lean_ref(p):
    if not p.get("lean_ref"):
        return ""
    return f'<p class="prop-ref">Teorema en Lean: {esc(p["lean_ref"])}</p>'


LEAN_BADGE = '<span class="lean-ok">Verificado en Lean</span>'


def pr_fix_card(p):
    old, new = word_diff(p["texto_vigente"], p["texto_propuesto"])
    assert p["check_article"] in p["articles"] and p["check_law"] == p["law_id"], p["id"]
    # a group is one law, except the UMA group: its card names the law its example article comes from
    assert (p["law_group"] == p["law_id"]) != (p is pr_uma), p["id"]
    law = "Ley General de Salud · " if p is pr_uma else ""
    example = "ejemplo: Ley General de Salud, " if p is pr_uma else ""
    return (
        f'<article class="prop fix" id="{p["id"]}" data-law="{p["law_group"]}" data-tier="{p["tier"]}">'
        f'<p class="prop-top"><span class="tier-pill">Corrección unívoca</span>'
        f'<span class="sub-tag">{PR_SUBGROUPS[p["subgroup"]]}</span>'
        f'<span class="where-pill">{law}{pr_articles(p["articles"])}</span>{LEAN_BADGE if p["lean_verified"] else ""}</p>'
        f'<h4>{esc(p["title_es"])}</h4>'
        f'<p class="prop-body">{esc(p["rationale_es"])}</p>'
        f'<div class="diff"><div><p class="diff-k">Texto vigente · {example}{pr_articles([p["check_article"]]).lower()}</p>'
        f'<p class="diff-t" lang="es">{old}</p></div>'
        f'<div><p class="diff-k">Texto propuesto</p><p class="diff-t" lang="es">{new}</p></div></div>'
        f"{pr_lean_ref(p)}</article>"
    )


def pr_option(p, letter):
    tag, title = p[f"option_{letter}_title"].split(" · ", 1)
    assert tag == f"Opción {letter.upper()}", p["id"]
    draft = esc(p[f"redaccion_opcion_{letter}"])
    return (
        f'<div class="opt"><p class="opt-k">{tag}</p><p class="opt-h">{esc(title)}</p>'
        f'<p class="opt-d">{esc(p[f"option_{letter}_es"])}</p>'
        f'<div class="opt-draft"><p class="opt-draft-k">Redacción ilustrativa</p>'
        f'<p class="opt-draft-t" lang="es">{draft}</p></div></div>'
    )


def pr_alt_card(p):
    return (
        f'<article class="prop alt" id="{p["id"]}" data-law="{p["law_group"]}" data-tier="{p["tier"]}">'
        f'<p class="prop-top"><span class="tier-pill">Múltiples soluciones · decisión del Congreso</span>{LEAN_BADGE}</p>'
        f'<h4>{esc(p["law_name"])}</h4>'
        f'<p class="prop-body"><b>Defecto.</b> {esc(p["defect_summary_es"])}</p>'
        f'<div class="alt-vigente"><p class="diff-k">Texto vigente · {esc(p["texto_vigente_ref"])}</p>'
        f'<p class="diff-t" lang="es">{esc(p["texto_vigente"])}</p></div>'
        f'<div class="opts">{pr_option(p, "a")}{pr_option(p, "b")}</div>'
        f"{pr_lean_ref(p)}</article>"
    )


def pr_group(key, g):
    n_fix, n_alt = len(g["hygiene"]), len(g["alternatives"])
    pills = (f'<span class="fix">{n_fix} {"unívoca" if n_fix == 1 else "unívocas"}</span>' if n_fix else "") + (
        f'<span class="alt">{n_alt} con alternativas</span>' if n_alt else "")
    return (
        f'<section class="prop-group" data-law="{key}" aria-labelledby="prop-h-{key}">'
        f'<header class="prop-group-head"><h3 id="prop-h-{key}">{esc(g["label"])}</h3><p class="prop-sum">{pills}</p></header>'
        f'<div class="prop-list">{"".join(pr_fix_card(p) for p in g["hygiene"])}{"".join(pr_alt_card(p) for p in g["alternatives"])}</div>'
        "</section>"
    )


def pr_filter(axis, value, text, pressed=False):
    return f'<button class="pill" type="button" data-axis="{axis}" data-value="{value}" aria-pressed="{str(pressed).lower()}">{esc(text)}</button>'


pr_law_filters = pr_filter("law", "all", f"Todas las leyes ({PR_TOTAL})", True) + "".join(
    pr_filter("law", key, f'{g["short"]} ({len(g["hygiene"]) + len(g["alternatives"])})') for key, g in pr_groups.items())
pr_tier_filters = pr_filter("tier", "all", f"Todos los tipos ({PR_TOTAL})", True) + "".join(
    pr_filter("tier", key, f"{text} ({n})") for key, text, n in PR_TIERS)
rs_a = resico_top["annual"]
ba_readouts = {
    "subsidio": [
        ("rose", f"Caída al rebasar {money(subsidy_limit)}", f"−{money(cliff_drop)} → $0.00", "de sueldo neto mensual por un centavo más de sueldo bruto"),
        ("ochre", "Zona muerta", f"{money(dead_zone)} → $0.00", f"tramo de sueldos brutos que dejan menos neto que ganar {money(subsidy_limit)}"),
        ("prop", "Tramo de desvanecimiento", money(phaseout_width), f"de {money(subsidy_limit)} a {money(phaseout_end)} de sueldo bruto mensual"),
    ],
    "lss36": [
        ("rose", f"Caída al rebasar {money(smg_monthly)}", f"−{money(imss_drop1)} → $0.00", "de neto real de bolsillo por un centavo más de sueldo bruto"),
        ("ochre", "Zona muerta", f"{money(imss_dead1)} → $0.00", f"tramo de sueldos brutos que dejan menos neto que ganar {money(smg_monthly)}"),
        ("prop", "Tramo de desvanecimiento", money(lss36_width), f"de {money(smg_monthly)} a {money(lss36_end)} de sueldo bruto mensual"),
    ],
    "resico": [
        ("rose", f"Caída al rebasar {money(rm_threshold)}", f"−{money(rs_a['drop'])} → $0.00", "de ingreso neto anual por facturar un centavo más"),
        ("ochre", "Zona muerta", f"{money(rs_a['dead'])} → $0.00", f"tramo de ingresos que dejan menos neto que facturar {money(rm_threshold)}"),
        ("prop", "Escalones en la tarifa anual", f"{rm_cliffs_now} → 0", f"con las mismas cinco tasas, de {bps_pct(resico_bands['annual'][0][1])} a {bps_pct(resico_top_bps)}"),
    ],
}
ba_legends = {
    "subsidio": [("rose", "Texto vigente"), ("prop", "Propuesta verificada en Lean"), ("stone", "Ambas coinciden"), ("ochre", "Zona muerta vigente")],
    "lss36": [("rose", "Texto vigente"), ("prop", "Propuesta verificada en Lean"), ("stone", "Ambas coinciden"), ("ochre", "Zona muerta vigente")],
    "resico": [("rose", "Texto vigente"), ("prop", "Propuesta verificada en Lean"), ("ochre", "Zona muerta vigente")],
}
assert list(ba_readouts) == list(ba_legends) == list(ba_views)
# a legend lists a tint only if the chart draws it; every view has exactly one dashed blue proposal
for key, items in ba_legends.items():
    assert {t for t, _ in items} == {r["tint"] for r in ba_views[key]["runs"]} | {"prop", "ochre"}, key


def ba_swatch(tint):
    return '<i class="dash-prop"></i>' if tint == "prop" else f'<i class="dab {tint}"></i>'


def ba_hidden(key):
    return "" if key == BA_DEFAULT else " hidden"


propuestas_html = (
    '<div class="head">'
    '<p class="kicker">Propuestas de ley · Técnica legislativa verificada</p>'
    "<h2>Propuestas de reforma por ley: correcciones unívocas y opciones de diseño</h2>"
    '<p class="stand">Algunos defectos tienen una sola corrección posible: una errata, una cita que apunta al párrafo equivocado o un órgano que '
    "ya no existe. Otros son contradicciones, escalones fiscales o topes que la UMA dejó atrás, con más de una salida, y elegir entre ellas "
    "corresponde al Congreso. "
    f"Las {PR_TOTAL} propuestas están agrupadas por ley, para trabajar una reforma ordenamiento por ordenamiento.</p>"
    "</div>"
    '<div class="strip">'
    f'<div><p class="n">{PR_TOTAL}</p><p class="l">propuestas verificadas contra el texto vigente; {PR_LEAN} con teorema en Lean</p></div>'
    f'<div><p class="n">{PR_HYGIENE}</p><p class="l">correcciones unívocas: citas rotas, erratas, órganos extintos y multas sin desindexar</p></div>'
    f'<div><p class="n">{PR_ALTERNATIVES}</p><p class="l">decisiones con alternativas: Opción A y Opción B</p></div>'
    f'<div><p class="n">{len(pr_groups)}</p><p class="l">ordenamientos agrupados, de la Constitución al Código Fiscal</p></div>'
    "</div>"
    '<div class="prop-key" role="group" aria-label="Cómo leer los colores">'
    '<div class="fix"><b>Verde salvia, barra sólida: corrección unívoca</b>Errata literal, cita rota, órgano extinto o multa aún en salarios mínimos. Hay una sola solución '
    "técnica evidente y no cambia ninguna política pública.</div>"
    '<div class="alt"><b>Ámbar, barra punteada: múltiples soluciones</b>Contradicción, escalón fiscal o tope rezagado donde el Congreso debe elegir entre la '
    "Opción A y la Opción B. Lean demuestra las propiedades de cada diseño formalizado; no recomienda ninguno.</div>"
    "</div>"
    '<div class="canvas ba" data-seed="412">'
    '<svg class="paper" aria-hidden="true"></svg>'
    '<div class="year-row"><div>'
    '<p class="fig-title" id="ba-title"></p>'
    + "".join(
        f'<p class="legend" data-ba="{key}"{ba_hidden(key)}>'
        + "".join(f'<span{" class=" + chr(34) + "prop-k" + chr(34) if tint == "prop" else ""}>{ba_swatch(tint)}{text}</span>' for tint, text in items)
        + "</p>"
        for key, items in ba_legends.items()
    )
    + "</div>"
    '<div class="seg wrap" id="ba-tabs" role="group" aria-label="Elegir comparación">'
    + "".join(
        f'<button type="button" data-tab="{key}" aria-pressed="{str(key == BA_DEFAULT).lower()}">{esc(v["tab"])}</button>'
        for key, v in ba_views.items()
    )
    + "</div></div>"
    '<figure id="ba-chart" class="plot"><svg role="img"></svg></figure>'
    '<p class="fig-note" id="ba-note"></p>'
    "</div>"
    '<p class="callout" id="ba-callout" aria-live="polite"></p>'
    + "".join(
        f'<div class="readout fine tri ba" data-ba="{key}"{ba_hidden(key)}>'
        + "".join(
            f'<div><p class="k">{ba_swatch(tint)}{esc(k)}</p><p class="v">{esc(v)}</p><p class="u">{esc(u)}</p></div>'
            for tint, k, v, u in rows
        )
        + "</div>"
        for key, rows in ba_readouts.items()
    )
    + '<div class="prop-dir">'
    "<h3>Directorio de propuestas</h3>"
    '<div class="filter-row"><p class="filter-k" id="prop-law-k">Por ley</p>'
    f'<div class="pills" id="prop-law-filters" role="group" aria-labelledby="prop-law-k">{pr_law_filters}</div></div>'
    '<div class="filter-row"><p class="filter-k" id="prop-tier-k">Por tipo de reforma</p>'
    f'<div class="pills" id="prop-tier-filters" role="group" aria-labelledby="prop-tier-k">{pr_tier_filters}</div></div>'
    f'<p class="prop-count" id="prop-count" aria-live="polite">Se muestran las {PR_TOTAL} propuestas.</p>'
    "</div>"
    f'<div class="prop-groups" id="prop-groups">{"".join(pr_group(key, g) for key, g in pr_groups.items())}</div>'
    '<p class="prop-empty" id="prop-empty" hidden>Ninguna propuesta combina esos dos filtros. Elige otra ley u otro tipo de reforma.</p>'
    '<p class="aside">El catálogo completo está en '
    f'<a href="{REPO_BLOB}reviews/parches_legislativos.json">reviews/parches_legislativos.json</a> y sus teoremas en '
    f'<a href="{REPO_BLOB}MxLaw/ParchesVerificados.lean">MxLaw/ParchesVerificados.lean</a>. Son material de análisis técnico: describen '
    "redacciones posibles y sus propiedades, sin respaldar ninguna opción de política pública.</p>"
)
assert propuestas_html.count('class="prop fix"') == PR_HYGIENE and propuestas_html.count('class="prop alt"') == PR_ALTERNATIVES
assert propuestas_html.count(LEAN_BADGE) == PR_LEAN
assert len(pr_groups) == 7 and propuestas_html.count('class="prop-group"') == 7 and propuestas_html.count('<i class="dash-prop"></i>') == 2 * len(ba_views)

# Page index: the same entries feed the rail, the sheet and the numbered strip, in page order.
TOC_LAW = [
    ("top", "", "Inicio"),
    ("hallazgos", "1", f"Citas rotas ({confirmed_total})"),
    ("jornada", "2", "Jornada 2027"),
    ("isr", "3", "ISR e IMSS"),
    ("resico", "4", "RESICO"),
    ("aguinaldo", "5", "Aguinaldo y PTU"),
    ("liquidacion", "6", "Liquidación"),
    ("art54", "7", "Artículo 54"),
    ("cff", "8", "Código Fiscal"),
    ("pensiones", "9", "Pensiones y deducciones"),
    ("salario-minimo", "10", "Salario mínimo"),
]
TOC_SPECIAL = [
    ("frontera-salto", "A", "Error de salto"),
    ("frontera-juris", "B", "Jurisprudencia laboral"),
    ("frontera-origen", "C", "Origen oficial (DOF)"),
    ("frontera-linter", "D", "Linter legislativo"),
    ("frontera-cpeum", "E", f"Constitución ({CPEUM_ARTICLES})"),
    ("frontera-amparo", "F", f"Ley de Amparo ({AMPARO_ARTICLES})"),
    ("frontera-cnpp", "G", f"CNPP ({CNPP_ARTICLES})"),
]
TOC_PROPOSALS = [("propuestas", "P", f"Propuestas de ley ({PR_TOTAL})")]
assert len(TOC_LAW) - 1 == len(STATUTORY_MODULES) == 10 and len(TOC_SPECIAL) == 7
# every entry the scroll-spy follows: the start of the page, the ten findings, the dossier label, its
# seven blocks and the proposals section that closes the page (19 without the start)
assert len(TOC_LAW) + 1 + len(TOC_SPECIAL) + len(TOC_PROPOSALS) == 20


def toc_items(entries):
    return "".join(
        f'<li><a href="#{key}" data-spy="{key}" data-now="{esc(mark + " · " + text if mark and mark != "P" else text)}">'
        + (f"<b>{mark}</b><i> · </i>" if mark and mark != "P" else "")
        + f"<span>{esc(text)}</span></a></li>"
        for key, mark, text in entries
    )


def toc_chips(entries, cls=""):
    return "".join(
        f'<a{cls} href="#{key}" data-spy="{key}" tabindex="-1">{mark or "↑"}</a>' for key, mark, text in entries
    )


toc_html = (
    '<nav class="toc" id="toc" aria-label="Índice de la página">'
    '<div class="toc-bar">'
    '<button class="toc-toggle" id="toc-toggle" type="button" aria-expanded="false" aria-controls="toc-panel">'
    '<span class="toc-word">Índice</span><span class="toc-now" id="toc-now">Inicio</span>'
    '<svg width="12" height="12" viewBox="0 0 12 12" aria-hidden="true" focusable="false">'
    '<path d="M2.5 4.5 6 8l3.5-3.5" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>'
    "</button>"
    f'<div class="toc-strip" id="toc-strip" aria-hidden="true">{toc_chips(TOC_LAW)}<i></i>{toc_chips(TOC_SPECIAL, " class=\"sp\"")}<i></i>{toc_chips(TOC_PROPOSALS, " class=\"pr\"")}</div>'
    "</div>"
    '<div class="toc-panel" id="toc-panel">'
    '<div class="toc-group"><p class="toc-label" id="toc-law">Texto de la ley</p>'
    f'<ul aria-labelledby="toc-law">{toc_items(TOC_LAW)}</ul></div>'
    '<div class="toc-group toc-special">'
    '<a class="toc-label" id="toc-special" href="#frontera" data-spy="frontera" data-now="Apartado especial">'
    "<span>Apartado especial · Corte y DOF</span></a>"
    f'<ul aria-labelledby="toc-special">{toc_items(TOC_SPECIAL)}</ul></div>'
    '<div class="toc-group toc-prop"><p class="toc-label" id="toc-prop">Propuestas de ley</p>'
    f'<ul aria-labelledby="toc-prop">{toc_items(TOC_PROPOSALS[:1])}</ul></div>'
    "</div></nav>"
    '<div class="toc-shade" id="toc-shade" hidden></div>'
)

PAGE = """<!DOCTYPE html>
<html lang="es-MX">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Derecho mexicano en Lean: hallazgos y pruebas formales</title>
<meta name="description" content="__LAWS__ leyes, constituciones y códigos mexicanos verificados (__LAWS_FEDERAL__ federales y __LAWS_STATE__ estatales), con __REFS_INTRA__ remisiones internas y __REFS_CROSS__ entre leyes comprobadas en Lean 4; __DEFECTS__ errores confirmados en el texto vigente y __N_FORMAL__ análisis formales en Lean 4: jornada laboral 2027, ISR e IMSS 2026, RESICO, aguinaldo y PTU, liquidación laboral, artículo 54 constitucional, Código Fiscal, cuotas de pensiones del IMSS y cascada del salario mínimo, más un apartado especial sobre jurisprudencia de la Suprema Corte, el origen oficial de los textos, un linter que simula iniciativas antes de que se voten y auditorías completas de los __CP_ARTICLES__ artículos de la Constitución, los __AM_ARTICLES__ de la Ley de Amparo y los __CN_ARTICLES__ del Código Nacional de Procedimientos Penales. Cierra con __PR_TOTAL__ propuestas de reforma agrupadas por ley.">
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
  <p class="nav-go">
    <a class="nav-link" href="#hallazgos">Saltar a los hallazgos</a>
    <a class="pill special" href="#frontera">Ir al apartado especial</a>
  </p>
</header>
__TOC__

<main id="top">
  <section class="hero">
    <figure class="hero-art">
      <div class="hero-plot" id="hero-plot"><svg role="img" aria-label="Dos lecturas del pago de horas extra parten juntas en 2026, se separan de 2027 a 2029 y vuelven a coincidir en 2030."></svg></div>
      <figcaption>Horas extra por semana que se pagan al doble, según dos lecturas literales de la Ley Federal del Trabajo.</figcaption>
    </figure>
    <div class="hero-text">
      <h1>Verificamos __LAWS__ leyes mexicanas. Esto fue lo que encontramos.</h1>
      <p>Cotejamos el texto vigente de __LAWS__ leyes, reglamentos, constituciones y códigos —__LAWS_FEDERAL__ federales y __LAWS_STATE__ de los __N_STATES__ estados— con las normas a las que remiten. Verificamos __REFS_TOTAL__ remisiones (__REFS_INTRA__ dentro de la misma ley y __REFS_CROSS__ entre leyes distintas) sobre __HIER__ artículos ubicados en su libro, título, capítulo y sección. Confirmamos __DEFECTS__ defectos activos: remisiones a artículos y fracciones derogados o que nunca existieron, una en la Constitución federal y otra, idéntica, en la de Guanajuato.</p>
      <p>Además, formalizamos en Lean 4 —un verificador de demostraciones matemáticas— la reforma laboral que arranca en 2027, el ISR y las cuotas del IMSS de 2026, el régimen RESICO, el aguinaldo y el reparto de utilidades, la liquidación laboral, el tope de sobrerrepresentación del artículo 54 constitucional, las multas del Código Fiscal, las cuotas patronales de pensiones del IMSS y las reglas que cambian un centavo arriba del salario mínimo. Las pruebas señalan dónde el texto admite dos lecturas incompatibles, dónde un centavo más de sueldo o un día más de antigüedad cambia todo el resultado y dónde se sanciona una falta que dejó de existir. Un apartado especial va más allá del texto: lo cruza con jurisprudencia obligatoria de la Suprema Corte, audita su origen en el Diario Oficial, simula una iniciativa antes de que se vote y lee completos los __CP_ARTICLES__ artículos de la Constitución, los __AM_ARTICLES__ de la Ley de Amparo y los __CN_ARTICLES__ del Código Nacional de Procedimientos Penales.</p>
      <div class="pills">
        <a class="pill" href="#hallazgos">Ver los hallazgos ↓</a>
        <a class="pill" href="#jornada">Explorar Jornada 2027</a>
        <a class="pill special" href="#frontera">Apartado especial: Corte y DOF</a>
      </div>
    </div>
  </section>

  <div class="shell">
    <div class="strip five">
      <div><p class="n">__LAWS__</p><p class="l">leyes, constituciones y códigos: __LAWS_FEDERAL__ federales y __LAWS_STATE__ estatales</p></div>
      <div><p class="n">__DEFECTS__</p><p class="l">defectos confirmados en el texto vigente</p></div>
      <div><p class="n">__REFS_TOTAL__</p><p class="l">remisiones verificadas: __REFS_INTRA__ internas y __REFS_CROSS__ entre leyes</p></div>
      <div><p class="n">__HIER__</p><p class="l">artículos con jerarquía de libro, título, capítulo y sección</p></div>
      <div><p class="n">__N_MODULES__</p><p class="l">módulos en Lean 4: __N_HAND__ formales y __LAWS__ de leyes</p></div>
    </div>
  </div>

  <section class="finding shell" id="hallazgos">
    <div class="head">
      <p class="kicker">Hallazgo 1: Remisiones rotas</p>
      <h2>Leyes vigentes remiten a artículos derogados o que nunca existieron</h2>
      <p class="stand">Son __DEFECTS__ defectos confirmados en __N_INSTRUMENTS__ leyes, reglamentos y códigos, agrupados en __N_ALL__ casos, entre __REFS_TOTAL__ remisiones verificadas (__REFS_INTRA__ internas y __REFS_CROSS__ entre leyes). Cada uno fue cotejado contra el texto oficial y el decreto que derogó o reformó la norma citada, y ya no queda ninguna falla entre leyes sin revisar. Aparte, contamos <a href="#organos">__ORG_TOTAL__ menciones a órganos extintos</a>, <a href="#leyes-abrogadas">__ZL_ARTICLES__ artículos que citan leyes abrogadas</a> y __DUP_CONFIRMED__ artículos con el número repetido.</p>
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

    <div class="also" id="organos">
      <div class="head">
        <p class="kicker">Además: __ORG_TOTAL__ menciones a órganos extintos</p>
        <h2>__ORG_LAWS__ leyes vigentes todavía nombran a órganos que ya no existen</h2>
        <p class="stand">Un barrido complementario encontró __ORG_TOTAL__ menciones, en artículos vigentes de __ORG_LAWS__ leyes, códigos y reglamentos, a seis órganos federales extintos y al código federal de procedimientos penales abrogado.</p>
      </div>
      <div class="canvas" data-seed="59">
        <svg class="paper" aria-hidden="true"></svg>
        <p class="fig-title">Menciones en artículos vigentes, por órgano extinto o código abrogado</p>
        <figure id="org-chart" class="plot"><svg role="img" aria-label="__ORG_ARIA__"></svg></figure>
        <p class="fig-note">De __ORG_TRIAGED__ menciones revisadas se excluyeron __ORG_ABROGATED__ que están en leyes ya abrogadas y __ORG_HISTORICAL__ en artículos transitorios o de contexto histórico. El barrido se hizo sobre la captura anterior de __ORG_SCAN_LAWS__ leyes.</p>
      </div>
      <div class="minis">__ORG_CARDS__</div>
      <p class="aside">Los artículos transitorios de los decretos de extinción ordenan, por lo general, que estas menciones se entiendan hechas a los órganos sucesores: el conteo mide texto sin actualizar en artículos vigentes, no la invalidez de esas normas ni la falta de atribuciones de ninguna autoridad.</p>

      <div class="also-sub" id="leyes-abrogadas">
        <div class="head">
          <p class="kicker">También: __ZL_TRACKED__ leyes federales abrogadas</p>
          <h2>__ZL_ARTICLES__ artículos vigentes de __ZL_LAWS__ leyes todavía citan leyes que ya no rigen</h2>
          <p class="stand">Buscamos por su nombre __ZL_TRACKED__ leyes federales abrogadas en el corpus actual de __LAWS__ leyes. Las ocho más citadas concentran __ZL_TOP_ARTICLES__ de los __ZL_ARTICLES__ artículos.</p>
        </div>
        __ZL_TABLE__
        <p class="fig-note">Artículos: artículos vigentes que nombran la ley abrogada. Leyes: ordenamientos vigentes donde aparecen. Las otras __ZL_REST__ leyes abrogadas suman __ZL_REST_ARTICLES__ artículos más. Aparte, __ZL_ORPHAN_ARTICLES__ artículos de __ZL_ORPHAN_REGS__ reglamentos siguen citando a la ley abrogada que reglamentaban. Como con los órganos extintos, el conteo mide texto sin actualizar, no la invalidez de esas normas.</p>
        <p class="aside"><strong>__DUP_CONFIRMED__ artículos duplicados en periódicos oficiales.</strong> En __DUP_LAWS__ leyes estatales hay dos artículos vigentes distintos con el mismo número, tal como se publicaron. El Código Penal de Colima tiene dos artículos 275 Bis, uno sobre archivos y otro sobre lesiones a policías; el de Quintana Roo, dos 179 Quáter, uno sobre la sustracción de animales de compañía y otro sobre el uso indebido de suelo. Revisamos las __DUP_TOTAL__ claves repetidas del corpus contra el texto oficial: las otras __DUP_ARTIFACTS__ eran errores de captura.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="jornada">
    <div class="head">
      <p class="kicker">Hallazgo 2: Jornada laboral 2027–2030</p>
      <h2>Dos lecturas literales del artículo 68 de la Ley Federal del Trabajo se separan en 2027 y vuelven a coincidir en 2030</h2>
      <p class="stand">Entre 2027 y 2030, la semana ordinaria baja gradualmente de __ORD_FIRST__ a __ORD_LAST__ horas. El artículo 68 ordena pagar al triple el tiempo extra que exceda «lo establecido en el artículo 66»: ese artículo fija __LITERAL__ horas, pero el transitorio Cuarto fija __CUARTO_SEQ__.</p>
    </div>
    <div class="canvas" data-seed="31">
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
      <p class="kicker">Hallazgo 3: ISR e IMSS 2026</p>
      <h2>Un centavo más de sueldo bruto reduce el sueldo neto en __ISR_DROP__</h2>
      <p class="stand">En 2026, el subsidio para el empleo descuenta __ISR_SUBSIDY__ del ISR mensual a quien gana hasta __ISR_LIMIT__. Con un centavo más, el descuento desaparece completo. Lean demuestra que todo sueldo entre __ISR_STEP__ y __ISR_DEAD_END__ deja menos dinero neto que el tope. Al restar también la cuota del IMSS aparece un segundo escalón: ganar un centavo más que el salario mínimo deja __NOM_DROP1__ menos de bolsillo.</p>
    </div>
    <div class="canvas" data-seed="38">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title" id="isr-title"></p>
          <p class="legend">
            <span><i class="dab sage"></i>Ganar más deja más</span>
            <span><i class="dab rose"></i>Ganar más deja menos</span>
            <span><i class="dab ochre"></i>Zona muerta</span>
          </p>
        </div>
        <div class="seg" id="isr-mode" role="group" aria-label="Elegir qué se descuenta del sueldo">
          <button type="button" data-mode="isr" aria-pressed="true">Solo ISR</button>
          <button type="button" data-mode="nomina" aria-pressed="false">Nómina real (ISR + IMSS)</button>
        </div>
      </div>
      <div class="pills preset-row" id="isr-pills" data-isr="isr" role="group" aria-label="Elegir sueldo bruto">__ISR_PILLS__</div>
      <div class="pills preset-row" id="nom-pills" data-isr="nomina" role="group" aria-label="Elegir sueldo bruto" hidden>__NOM_PILLS__</div>
      <figure id="isr-chart" class="plot"><svg role="img"></svg></figure>
      <p class="fig-note" id="isr-note"></p>
    </div>
    <p class="callout" id="isr-callout" aria-live="polite"></p>
    <div class="readout" data-isr="isr">
      <div><p class="k">Sueldo bruto mensual</p><p class="v" id="isr-g"></p></div>
      <div><p class="k">ISR según la tarifa</p><p class="v" id="isr-t"></p></div>
      <div><p class="k"><i class="dab ochre"></i>Subsidio al empleo</p><p class="v" id="isr-s"></p></div>
      <div><p class="k"><i class="dab sage"></i>Sueldo neto</p><p class="v" id="isr-n"></p><p class="u" id="isr-w"></p></div>
    </div>
    <div class="readout" data-isr="nomina" hidden>
      <div><p class="k">Sueldo bruto</p><p class="v" id="nom-g"></p><p class="u">mensual, por 30 días</p></div>
      <div><p class="k">ISR neto</p><p class="v" id="nom-i"></p><p class="u">ya con el subsidio al empleo</p></div>
      <div><p class="k"><i class="dab ochre"></i>Cuota IMSS</p><p class="v" id="nom-m"></p><p class="u">cuota obrera del mes</p></div>
      <div><p class="k"><i class="dab sage"></i>Neto real de bolsillo</p><p class="v" id="nom-n"></p><p class="u">bruto menos ISR y cuota</p></div>
    </div>
    <p class="aside">Lean encontró además un escalón de un centavo en la tarifa mensual del Anexo 8 de la Resolución Miscelánea Fiscal 2026: al pasar de __MICRO_LO__ a __MICRO_HI__ de sueldo bruto, el sueldo neto baja un centavo. La cuota fija del décimo renglón se publicó redondeada a __MICRO_FEE__, cuando la continuación exacta del renglón anterior da __MICRO_EXACT__; es la única inversión de ese tipo en toda la tarifa.</p>
  </section>

  <section class="finding shell" id="resico">
    <div class="head">
      <p class="kicker">Hallazgo 4: RESICO</p>
      <h2>En RESICO, facturar un centavo más puede dejar __RS_DROP_A__ menos</h2>
      <p class="stand">El Régimen Simplificado de Confianza cobra a las personas físicas una tasa de __RS_RATE_LO__ a __RS_RATE_HI__ sobre el total de sus ingresos, no sobre el excedente. Cada cambio de tasa es un escalón: hay cuatro en la tabla anual y cuatro en la mensual. Desde 2027, el tope de ingresos del régimen sube de __RS_CAP_2026__ a __RS_CAP_2027__ al año.</p>
    </div>
    <div class="canvas" data-seed="66">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title" id="resico-title"></p>
          <p class="legend">
            <span><i class="dab sage"></i>Facturar más deja más</span>
            <span><i class="dab rose"></i>Facturar más deja menos</span>
            <span><i class="dab ochre"></i>Zona muerta</span>
          </p>
        </div>
        <div class="seg" id="resico-tabs" role="group" aria-label="Elegir tabla de RESICO">__RS_TABS__</div>
      </div>
      <figure id="resico-chart" class="plot"><svg role="img"></svg></figure>
      <p class="fig-note">Pesos, con las tasas de los artículos 113-E (pagos mensuales) y 113-F (cálculo anual) de la Ley del ISR. El ingreso neto solo descuenta el ISR del régimen; no considera gastos ni otros impuestos.</p>
    </div>
    <p class="callout" id="resico-callout" aria-live="polite"></p>
    __RS_STEPS__
    <div class="metrics joined">
      <div class="metric">
        <p class="k"><i class="dab rose"></i>El escalón más alto</p>
        <p class="v">−__RS_DROP_A__</p>
        <p class="u">por facturar $0.01 más en el año</p>
        <p class="d">Quien rebasa __RS_TOP_A__ por un centavo necesita facturar __RS_DEAD_A__ más solo para volver a quedar igual, en __RS_BE_A__. En la tabla mensual, rebasar __RS_TOP_M__ quita __RS_DROP_M__ y la zona muerta mide __RS_DEAD_M__.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Retención en un mes pico</p>
        <p class="v">__RS_LUMPY_RATIO__</p>
        <p class="u">de pagos provisionales con los mismos ingresos anuales</p>
        <p class="d">Facturar __RS_LUMPY_REVENUE__ repartidos en doce meses genera __RS_STEADY__ de pagos provisionales. Facturarlos en un solo mes genera __RS_LUMPY__, aunque el ISR anual es el mismo: __RS_LUMPY_ANNUAL__. La diferencia de __RS_LUMPY_GAP__ se recupera hasta la declaración anual.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab sage"></i>Nuevo tope de $5 millones en 2027</p>
        <p class="v">+$__RS_SAVES_M__<small>millones</small></p>
        <p class="u">de ahorro al año con ingresos de __RS_CAP_2027__ y gastos de 20%</p>
        <p class="d">El decreto publicado en el Diario Oficial el __RS_DOF__ sube el tope de __RS_CAP_2026__ a __RS_CAP_2027__. Con gastos de 20%, RESICO paga __RS_SAVES_2026__ menos de ISR que la tarifa general del artículo 152 en el tope anterior y __RS_SAVES_2027__ menos en el nuevo. Con gastos de 90% ocurre lo contrario: RESICO sale __RS_COSTS_2026__ y __RS_COSTS_2027__ más caro.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="aguinaldo">
    <div class="head">
      <p class="kicker">Hallazgo 5: Aguinaldo, vacaciones y PTU 2026</p>
      <h2>El aguinaldo de ley de quien gana el salario mínimo ya rebasa la exención del ISR por __AG_TAX_G__</h2>
      <p class="stand">La Ley del ISR exenta el aguinaldo hasta por «30 salarios mínimos», pero desde 2016 esa medida se calcula en UMA: __AG_EXEMPT__ en 2026, frente a __AG_LITERAL_G__ si se midiera en salarios mínimos. El aguinaldo de ley, de 15 días, es de __AG_AMOUNT_G__ para quien gana el salario mínimo: __AG_TAX_G__ quedan fuera de la exención, y __AG_TAX_Z__ en la frontera norte.</p>
    </div>
    <div class="canvas" data-seed="73">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title" id="agui-title"></p>
          <p class="legend" data-agui="uma">
            <span><i class="dab sage"></i>Exento: 30 UMA</span>
            <span><i class="dab rose"></i>Base gravable</span>
            <span><i class="dash"></i>Exención con el texto literal</span>
          </p>
          <p class="legend" data-agui="ptu" hidden>
            <span><i class="dab blue"></i>Recién ingresado</span>
            <span><i class="dab sage"></i>Con historial de utilidades</span>
            <span><i class="dash"></i>Participación sin tope</span>
          </p>
        </div>
        <div class="seg" id="agui-tabs" role="group" aria-label="Elegir prestación">__AG_TABS__</div>
      </div>
      <figure id="agui-chart" class="plot"><svg role="img"></svg></figure>
      <p class="fig-note" id="agui-note"></p>
    </div>
    <p class="callout" id="agui-callout" aria-live="polite"></p>
    <div class="metrics">
      <div class="metric">
        <p class="k"><i class="dab rose"></i>Aguinaldo gravado con salario mínimo</p>
        <p class="v wrap">__AG_TAX_G__<small>y</small>__AG_TAX_Z__</p>
        <p class="u">de base gravable en la zona general y en la frontera norte</p>
        <p class="d">El aguinaldo de 15 días es de __AG_AMOUNT_G__ con el salario mínimo general y de __AG_AMOUNT_Z__ en la frontera. Con el texto literal de 30 salarios mínimos, ninguno de los dos generaría base gravable.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Prima vacacional al quinto año</p>
        <p class="v">__PV_FLOOR_5__<small>al día</small></p>
        <p class="u">salario desde el que la prima vacacional mínima rebasa las 15 UMA</p>
        <p class="d">Con 20 días de vacaciones al quinto año, la prima de 25% rebasa la exención de __PV_EXEMPT__ desde un salario de __PV_RATIO__ veces el mínimo. En el primer año, con 12 días, el umbral es de __PV_FLOOR_1__ diarios.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab blue"></i>Brecha de PTU por antigüedad</p>
        <p class="v">+__PTU_GAP__</p>
        <p class="u">con el mismo sueldo de __PTU_SAL__ al mes</p>
        <p class="d">El tope de tres meses de salario deja __PTU_NEW__ al recién ingresado. El promedio de los últimos tres años permite __PTU_SENIOR__ a quien ya recibía utilidades.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="liquidacion">
    <div class="head">
      <p class="kicker">Hallazgo 6: Finiquito, liquidación y prima de antigüedad</p>
      <h2>Renunciar con 14 años de antigüedad paga $0 de prima; con 15, hasta __LQ_JUMP_G__</h2>
      <p class="stand">La Ley Federal del Trabajo paga la prima de antigüedad, de 12 días de salario por año con tope de dos salarios mínimos, a quien renuncia solo si cumplió 15 años de servicio. Al llegar a esa fecha se pagan los 15 años completos. En la frontera norte, el salto llega a __LQ_JUMP_Z__.</p>
    </div>
    <div class="canvas" data-seed="87">
      <svg class="paper" aria-hidden="true"></svg>
      <div class="year-row">
        <div>
          <p class="fig-title" id="liq-title"></p>
          <p class="legend" data-liq="step">
            <span><i class="dab blue"></i>Zona general</span>
            <span><i class="dab rose"></i>Frontera norte</span>
            <span><i class="dab ochre"></i>Renuncia sin prima</span>
          </p>
          <p class="legend" data-liq="cruce" hidden>
            <span><i class="dab sage"></i>Exento</span>
            <span><i class="dab rose"></i>Gravable</span>
            <span><i class="dash"></i>Exención de 90 UMA por año</span>
          </p>
        </div>
        <div class="seg" id="liq-tabs" role="group" aria-label="Elegir análisis">__LQ_TABS__</div>
      </div>
      <figure id="liq-chart" class="plot" data-liq="step"><svg role="img"></svg></figure>
      <div data-liq="cruce" hidden>
        <figure id="liq-bars-0" class="plot"><svg role="img"></svg></figure>
        <p class="fig-title sub">__LQ_SUBTITLE__</p>
        <figure id="liq-bars-1" class="plot"><svg role="img"></svg></figure>
      </div>
      <p class="fig-note" id="liq-note"></p>
    </div>
    <p class="callout" id="liq-callout" aria-live="polite"></p>
    <div class="metrics">
      <div class="metric">
        <p class="k"><i class="dab blue"></i>Salto del año 14 al 15</p>
        <p class="v wrap">$0<small>a</small>__LQ_JUMP_G__</p>
        <p class="u">de prima de antigüedad al renunciar, en la zona general</p>
        <p class="d">En la frontera norte el salto es de __LQ_JUMP_Z__. El artículo 162, fracción III, solo paga la prima por renuncia a quien cumplió 15 años de servicio.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab rose"></i>Cruce fiscal en la frontera</p>
        <p class="v">+__LQ_EXCESS__<small>al año</small></p>
        <p class="u">de prima gravable por cada año de servicio</p>
        <p class="d">Solo ocurre en la Zona Libre de la Frontera Norte, donde la prima topada de __LQ_YEAR_Z__ por año rebasa las 90 UMA (__LQ_EXEMPT__). Con el texto literal de 90 salarios mínimos, la exención sería __LQ_EROSION_G__ mayor por año en la zona general y __LQ_EROSION_Z__ en la frontera.</p>
      </div>
      <div class="metric">
        <p class="k"><i class="dab ochre"></i>Salarios caídos, juicio de 24 meses</p>
        <p class="v">−__BP_CUT__</p>
        <p class="u">__BP_PCT__% menos con un sueldo de __BP_SAL__ al mes</p>
        <p class="d">Hasta el mes 12 se paga el salario completo. Después, cada mes suma __BP_EXTRA__% de un salario mensual: __BP_CAPPED__ en total, frente a __BP_FULL__ sin tope.</p>
      </div>
    </div>
  </section>

  <section class="finding shell" id="art54">
    <div class="head">
      <p class="kicker">Hallazgo 7: Artículo 54 constitucional</p>
      <h2>El tope de 8% de sobrerrepresentación da __A54_SEATS__ o __A54_CAP__ curules, según a quién se aplique</h2>
      <p class="stand">La fracción V del artículo 54 impide que un partido tenga un porcentaje de la Cámara de Diputados que exceda en más de ocho puntos su porcentaje de votación nacional. Aplicado a cada partido de una coalición o a la coalición entera, el mismo tope da cifras distintas para la misma votación.</p>
    </div>
    <div class="canvas" data-seed="45">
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
      <p class="kicker">Hallazgo 8: Código Fiscal de la Federación</p>
      <h2>__CFF_YEARS_WORD__ años de multas para infracciones que ya no existen</h2>
      <p class="stand">El artículo 81 del Código Fiscal enumera __N_TILES__ infracciones y el artículo 82 fija sus multas. Dos infracciones se derogaron en __CFF_REPEAL_YEAR__. Sus multas siguen en el texto y sus montos se actualizan por inflación.</p>
    </div>
    <div class="canvas" data-seed="52">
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

  <section class="finding shell" id="pensiones">
    __PENSIONES__
  </section>

  <section class="finding shell" id="salario-minimo">
    __SALARIO_MINIMO__
  </section>

  <section class="frontera" id="frontera" aria-labelledby="frontera-title">
    <div class="shell">
      <div class="dossier-head">
        <div>
          <p class="badge">Apartado especial · Más allá del texto de la ley</p>
          <h2 id="frontera-title">Frontera judicial y origen oficial</h2>
          <p class="dossier-intro">Los diez hallazgos anteriores revisan lo que dice el texto de las leyes. Este apartado va un paso distinto: cruza esas fórmulas con criterios obligatorios de la Suprema Corte —donde termina la aritmética y empieza el criterio judicial— y audita el origen oficial de los textos frente al Diario Oficial de la Federación. Sigue con un linter que simula una iniciativa antes de que se vote y cierra con tres lecturas completas: los __CP_ARTICLES__ artículos de la Constitución, los __AM_ARTICLES__ de la Ley de Amparo y los __CN_ARTICLES__ del Código Nacional de Procedimientos Penales.</p>
        </div>
        <nav class="strata" aria-label="Contenido del apartado especial">
          <div class="stratum top">
            <p class="s-k">Norma suprema y leyes procesales</p>
            <p class="s-t">La Constitución, la Ley de Amparo y el Código Nacional de Procedimientos Penales, leídos completos</p>
            <p class="s-b"><a class="pill" href="#frontera-cpeum">E · Constitución (__CP_ARTICLES__)</a><a class="pill" href="#frontera-amparo">F · Ley de Amparo (__AM_ARTICLES__)</a><a class="pill" href="#frontera-cnpp">G · CNPP (__CN_ARTICLES__)</a></p>
          </div>
          <div class="stratum">
            <p class="s-k">Criterio judicial</p>
            <p class="s-t">Jurisprudencia obligatoria de la Suprema Corte frente a la letra de la ley</p>
            <p class="s-b"><a class="pill" href="#frontera-salto">A · Error de salto</a><a class="pill" href="#frontera-juris">B · Intereses y pensiones</a></p>
          </div>
          <div class="stratum mid">
            <p class="s-k">Texto de la ley</p>
            <p class="s-t">Lo que revisan los <a href="#hallazgos">hallazgos 1 a 10</a></p>
          </div>
          <div class="stratum">
            <p class="s-k">Origen oficial</p>
            <p class="s-t">El Diario Oficial y los periódicos estatales frente al texto consolidado</p>
            <p class="s-b"><a class="pill" href="#frontera-origen">C · Origen oficial</a></p>
          </div>
          <div class="stratum pre">
            <p class="s-k">Antes de votar</p>
            <p class="s-t">Las iniciativas, simuladas sobre el corpus antes de publicarse</p>
            <p class="s-b"><a class="pill" href="#frontera-linter">D · Linter de iniciativas</a></p>
          </div>
        </nav>
      </div>

      <article class="bloque" id="frontera-salto">
        <div class="head">
          <p class="bloque-tag"><b>A</b>Criterio judicial · Proporcionalidad tributaria</p>
          <h3>El «error de salto» de la Suprema Corte frente a las leyes vigentes</h3>
          <p class="stand">La jurisprudencia __ST_TESIS__ del Pleno (registro digital __ST_REG__) declaró contrarias al artículo 31, fracción IV, de la Constitución las tarifas en las que cambiar de rango eleva el impuesto en mayor proporción que dentro del rango anterior. Formalizamos ese criterio como una regla comprobable —ganar más nunca debe dejar menos— y la probamos contra cuatro regímenes vigentes.</p>
        </div>
        <div class="canvas" data-seed="94">
          <svg class="paper" aria-hidden="true"></svg>
          <p class="fig-title">Cuánto baja el ingreso neto por ganar o facturar un centavo más, en cada régimen</p>
          <p class="legend">
            <span><i class="dab sage"></i>Cambio de renglón sin salto</span>
            <span><i class="dab rose"></i>Caída demostrada</span>
          </p>
          <figure id="salto-chart" class="plot"><svg role="img" aria-label="__ST_ARIA__"></svg></figure>
          <p class="fig-note">Pesos, en escala logarítmica: cada marca del eje vale diez veces la anterior, para que un centavo y doce mil pesos quepan en la misma figura. Las caídas del ISR, el subsidio y el IMSS son de 2026; las de RESICO valen para 2026 y 2027.</p>
        </div>
        <div class="takeaways">
          <div>
            <h4>Tarifa marginal continua = inmune por teorema</h4>
            <p>Si la tasa nueva solo grava el excedente y la cuota fija continúa con exactitud el renglón anterior, ganar más nunca deja menos: Lean lo demuestra para cualquier umbral y cualquier par de tasas menores a 100%. La tarifa del artículo 96 de la Ley del ISR lo cumple en __ST_CLEAN__ de sus __ST_BOUNDS__ cambios de renglón. El único salto es de un centavo, al pasar de __MICRO_LO__ a __MICRO_HI__, y viene de una cuota fija redondeada.</p>
          </div>
          <div>
            <h4>Tasa sobre el total = error de salto garantizado</h4>
            <p>Si al rebasar un umbral la tasa mayor se aplica a todo el ingreso, el salto es inevitable en cuanto la diferencia de tasas, aplicada al umbral, supera un centavo. Lean lo demuestra en general y los __ST_RESICO_STEPS__ escalones de RESICO cumplen esa condición: el más alto quita __RS_DROP_M__ en el pago mensual y __RS_DROP_A__ en el cálculo anual.</p>
          </div>
        </div>
        <p class="aside"><strong>Hasta dónde llega la prueba.</strong> Probar el salto matemático no sustituye una sentencia: decidir si un régimen opcional (RESICO) o un subsidio viola la Constitución corresponde a los tribunales.</p>
      </article>

      <article class="bloque" id="frontera-juris">
        <div class="head">
          <p class="bloque-tag"><b>B</b>Criterio judicial · Trabajo y seguridad social</p>
          <h3>Cuando una jurisprudencia cambia por completo la fórmula de la ley</h3>
          <p class="stand">En dos temas, la Segunda Sala de la Suprema Corte fijó una fórmula distinta de la que resulta de leer la ley al pie de la letra. Lean calcula ambas lecturas al centavo: en los salarios vencidos de un juicio laboral de cinco años difieren por __JL_FIVE_GAP__ con un sueldo de __BP_SAL__ al mes; en el tope de las pensiones del ISSSTE, por __IS_GAP__ al mes.</p>
        </div>
        <div class="canvas" data-seed="101">
          <svg class="paper" aria-hidden="true"></svg>
          <div class="year-row">
            <div>
              <p class="fig-title" id="juris-title"></p>
              <p class="legend" data-juris="interes">
                <span><i class="dash"></i>Sin tope (antes de 2012)</span>
                <span><i class="dab rose"></i>Compuesto mensual (lectura literal rechazada)</span>
                <span><i class="dab sage"></i>Interés simple (jurisprudencia)</span>
              </p>
              <p class="legend" data-juris="issste" hidden>
                <span><i class="dab stone"></i>Texto literal: 10 salarios mínimos</span>
                <span><i class="dab sage"></i>Jurisprudencia: 10 UMA</span>
              </p>
            </div>
            <div class="seg wrap" id="juris-tabs" role="group" aria-label="Elegir jurisprudencia">__JL_TABS__</div>
          </div>
          <div class="pills preset-row" id="juris-pills" data-juris="interes" role="group" aria-label="Elegir meses de juicio">__JL_PILLS__</div>
          <figure id="juris-chart" class="plot" data-juris="interes"><svg role="img"></svg></figure>
          <figure id="juris-bars" class="plot" data-juris="issste" hidden><svg role="img"></svg></figure>
          <p class="fig-note" id="juris-note"></p>
        </div>
        <p class="callout" id="juris-callout" aria-live="polite"></p>
        <div class="readout fine" data-juris="interes">
          <div><p class="k"><i class="dash"></i>Sin tope</p><p class="v" id="jl-u"></p><p class="u">regla anterior a 2012</p></div>
          <div><p class="k"><i class="dab rose"></i>Compuesto mensual</p><p class="v" id="jl-c"></p><p class="u">lectura literal rechazada</p></div>
          <div><p class="k"><i class="dab sage"></i>Interés simple</p><p class="v" id="jl-s"></p><p class="u">jurisprudencia obligatoria</p></div>
          <div><p class="k">Diferencia entre lecturas</p><p class="v" id="jl-g"></p><p class="u" id="jl-gu"></p></div>
        </div>
        <div class="readout fine" data-juris="issste" hidden>
          <div><p class="k"><i class="dab stone"></i>Texto literal</p><p class="v">__IS_SMG__</p><p class="u">al mes, con 10 salarios mínimos</p></div>
          <div><p class="k"><i class="dab sage"></i>Jurisprudencia</p><p class="v">__IS_UMA__</p><p class="u">al mes, con 10 UMA</p></div>
          <div><p class="k">Diferencia mensual</p><p class="v">−__IS_GAP__</p><p class="u">−__IS_PCT__% del tope literal</p></div>
          <div><p class="k">En 20 años</p><p class="v">−$__IS_MILLIONS__ millones</p><p class="u">con años de 360 días</p></div>
        </div>
        <p class="aside">Lean compara aquí dos fórmulas, no dos casos: el cálculo no determina lo que corresponde a ninguna persona en un juicio o en una pensión concreta.</p>
      </article>

      <article class="bloque" id="frontera-origen">
        <div class="head">
          <p class="bloque-tag"><b>C</b>Origen oficial · Antes del análisis</p>
          <h3>Origen oficial (Nivel 0): el DOF frente al texto consolidado</h3>
          <p class="stand">Todo análisis supone que el texto revisado es el que se publicó. Para comprobarlo, cotejamos dos decretos del Diario Oficial de la Federación (DOF), del __L0_DATES__, contra el texto consolidado de la Suprema Corte, y contamos las marcas editoriales en las __L0_LAWS__ leyes del corpus.</p>
        </div>
        <div class="strip trio">
          <div><p class="n">__L0_MATCH__</p><p class="l">cláusulas de los decretos del DOF coinciden palabra por palabra con el texto consolidado de la Suprema Corte, igual que __L0_TRANS__ transitorios</p></div>
          <div><p class="n">__L0_SIC__</p><p class="l">artículos conservan erratas oficiales marcadas «(SIC)», en __L0_SIC_LAWS__ leyes: __L0_SIC_PCT__% de las __L0_LAWS__</p></div>
          <div><p class="n">__L0_NDE__</p><p class="l">artículos llevan notas editoriales «N. DE E.» de la Suprema Corte, en __L0_NDE_LAWS__ leyes</p></div>
        </div>
        <div class="cards">__L0_CARDS__</div>
        <p class="aside">De las __L0_LAWS__ ediciones del corpus, __L0_RECENT__ son de 2025–2026 y __L0_OLD__ son anteriores a 2020; la más antigua, del __L0_OLDEST_DATE__, es la __L0_OLDEST_TITLE__. Los decretos cotejados son las notas __L0_CODES__ del DOF. Una marca «(SIC)» o una nota «N. DE E.» no invalida ninguna norma: indica que el texto consolidado reproduce la publicación oficial tal como salió.</p>
      </article>

      <article class="bloque" id="frontera-linter">
        <div class="head">
          <p class="bloque-tag"><b>D</b>Antes de votar · Linter legislativo</p>
          <h3>Simular una iniciativa en Lean antes de aprobarla evita errores en cascada</h3>
          <p class="stand">El linter aplica el parche de una reforma sobre el grafo de las __LAWS__ leyes y sobre las reglas fiscales y de nómina ya formalizadas, antes de que el Congreso vote. Señala las citas que quedarían rotas entre leyes y los efectos fiscales que la iniciativa no menciona.</p>
        </div>
        <div class="canvas" data-seed="108">
          <svg class="paper" aria-hidden="true"></svg>
          <div class="year-row">
            <div>
              <p class="fig-title" id="linter-title"></p>
              <p class="legend" data-linter="aguinaldo">
                <span><i class="dab sage"></i>Exento: __AG_EXEMPT__ (30 UMA)</span>
                <span><i class="dab rose"></i>Base gravable</span>
                <span><i class="dash"></i>Exención vigente</span>
              </p>
              <p class="legend" data-linter="replays" hidden>
                <span><i class="dab stone"></i>Parche del decreto</span>
                <span><i class="dab rose"></i>Cita rota que detecta el linter</span>
                <span><i class="dab sage"></i>Parche conjunto sin citas rotas</span>
              </p>
            </div>
            <div class="seg wrap" id="linter-tabs" role="group" aria-label="Elegir simulación">__BL_TABS__</div>
          </div>
          <figure id="linter-chart" class="plot" data-linter="aguinaldo"><svg role="img"></svg></figure>
          <div class="cards replays" data-linter="replays" hidden>__BL_CARDS__</div>
          <p class="fig-note" id="linter-note"></p>
        </div>
        <p class="callout" id="linter-callout" aria-live="polite"></p>
        <div class="readout fine tri" data-linter="aguinaldo">
          <div><p class="k"><i class="dab rose"></i>Base gravable con salario mínimo</p><p class="v">__BL_TIMES_G__</p><p class="u">más base gravable en la zona general: de __AG_TAX_G__ a __BL_TAX_G__. En la frontera norte, __BL_TIMES_Z__</p></div>
          <div><p class="k"><i class="dab ochre"></i>Factor de integración del IMSS</p><p class="v">__BL_FACTOR_NOW__ → __BL_FACTOR_BILL__</p><p class="u">en el primer año de servicio; el escalón del artículo 36 de la Ley del Seguro Social en __BL_STEP__ se ahonda de <span class="nb">−__BL_CLIFF_NOW__</span> a <span class="nb">−__BL_CLIFF_BILL__</span> al mes</p></div>
          <div><p class="k"><i class="dab blue"></i>Tope de 25 UMA</p><p class="v">−__BL_CAP_SHIFT__</p><p class="u">al mes: el sueldo que alcanza el tope de cotización baja de __BL_CAP_NOW__ a __BL_CAP_BILL__</p></div>
        </div>
        <p class="aside" data-linter="aguinaldo">El art. 96, párrafo 1, de la LISR impide retener ISR a quien en el mes solo percibe un salario mínimo general; la prueba mide la base gravable del art. 93, fr. XIV, y aplica plenamente desde un centavo arriba del mínimo.</p>
        <p class="aside" data-linter="replays" hidden>Cualquiera puede repetir estas simulaciones, o revisar otra propuesta de reforma, con el linter de <a href="https://github.com/CoyStan/lean-mexican-law" style="color:var(--ink);text-decoration-color:var(--line-2);text-underline-offset:3px;">el repositorio</a> (tools/lint_bill.py).</p>
      </article>

      <article class="bloque" id="frontera-cpeum">
        __CPEUM__
      </article>

      <article class="bloque" id="frontera-amparo">
        __AMPARO__
      </article>

      <article class="bloque" id="frontera-cnpp">
        __CNPP__
      </article>
    </div>
  </section>

  <section class="finding shell propuestas" id="propuestas">
    __PROPUESTAS__
  </section>

  <section class="shell alcance" id="alcance">
    <div class="head">
      <p class="kicker">Alcance</p>
      <h2>Qué demuestra Lean y qué no</h2>
      <p class="stand">Una prueba formal garantiza que la conclusión se sigue de las premisas. No garantiza que las premisas sean el derecho vigente ni dice cómo debe interpretarse.</p>
    </div>
    <div class="epi" role="table" aria-label="Qué certifica el núcleo de Lean y qué queda fuera">
      <div class="epi-head" role="row"><span role="columnheader">Tema</span><span role="columnheader" class="yes">Lo certifica el núcleo de Lean</span><span role="columnheader" class="no">Queda fuera: criterio humano o judicial</span></div>
      __EPI_ROWS__
    </div>
  </section>

  <footer class="shell">
    <div class="colophon">
      <div>
        <p>Fuentes: textos consolidados de la Suprema Corte de Justicia de la Nación, decretos publicados en el Diario Oficial de la Federación y en los periódicos oficiales de los estados, anexos de la Resolución Miscelánea Fiscal 2026, la UMA 2026 del INEGI, los salarios mínimos 2026 de la CONASAMI y jurisprudencia del Semanario Judicial de la Federación.</p>
        <p>Lean comprueba __REFS_INTRA__ remisiones dentro de la misma ley y __REFS_CROSS__ entre leyes distintas en las __LAWS__ leyes del corpus. Los __N_MODULES__ módulos compilan en Lean __LEAN_VERSION__ sin ningún «sorry» (paso pendiente de demostrar) ni axiomas adicionales (<a href="#alcance" style="color:var(--ink);text-decoration-color:var(--line-2);text-underline-offset:3px;">qué demuestra Lean y qué no</a>); los __N_FORMAL__ análisis formales tampoco usan atajos de cómputo fuera del núcleo verificador. Un barrido complementario contó además __UMA_ARTICLES__ artículos vigentes en __UMA_LAWS__ leyes (__UMA_FEDERAL__ federales y __UMA_STATE__ estatales) que aún remiten al salario mínimo en lugar de la UMA.</p>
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

assert cff_years == 13 and window_label == "2027–2029" and bp_months == 24
for key, _, _ in TOC_LAW + TOC_SPECIAL + TOC_PROPOSALS + [("frontera", "", "")]:
    assert PAGE.count(f'id="{key}"') == 1, key
tokens = {
    "__CSS__": CSS,
    "__TOC__": toc_html,
    "__JS__": JS.replace("__DATA__", data_json),
    "__CARDS__": "".join(card_html(c) for c in cards),
    "__YEAR_PILLS__": year_pills,
    "__SPREAD_STEPS__": spread_steps,
    "__LAWS__": str(summary["laws"]),
    "__LAWS_FEDERAL__": str(summary["federal_laws"]),
    "__LAWS_STATE__": str(summary["state_laws"]),
    "__REFS_INTRA__": f"{summary['references_intra_law']:,}",
    "__REFS_CROSS__": f"{summary['references_cross_law']:,}",
    "__REFS_TOTAL__": f"{summary['references']:,}",
    "__HIER__": f"{summary['units_with_hierarchy']:,}",
    "__N_STATES__": str(STATE_JURISDICTIONS),
    "__N_HAND__": str(len(HAND_MODULES)),
    "__ZL_TRACKED__": str(ZL_TRACKED),
    "__ZL_ARTICLES__": str(ZL_ARTICLES),
    "__ZL_LAWS__": str(ZL_LAWS),
    "__ZL_TOP_ARTICLES__": str(ZL_TOP_ARTICLES),
    "__ZL_REST__": NUMBER_WORD[len(zl_laws) - len(ZL_TOP)].lower(),
    "__ZL_REST_ARTICLES__": str(ZL_ARTICLES - ZL_TOP_ARTICLES),
    "__ZL_ORPHAN_ARTICLES__": str(ZL_ORPHAN_ARTICLES),
    "__ZL_ORPHAN_REGS__": str(ZL_ORPHAN_REGS),
    "__ZL_TABLE__": zl_table_html,
    "__DUP_CONFIRMED__": str(DUP_CONFIRMED),
    "__DUP_LAWS__": str(DUP_LAWS),
    "__DUP_TOTAL__": str(DUP_TOTAL),
    "__DUP_ARTIFACTS__": str(DUP_ARTIFACTS),
    "__EPI_ROWS__": epi_html,
    "__L0_LAWS__": str(L0_LAWS),
    "__ORG_SCAN_LAWS__": str(ORG_SCAN_LAWS),
    "__SALARIO_MINIMO__": smc_section_html,
    "__UMA_FEDERAL__": str(UMA_SCAN_FEDERAL),
    "__UMA_STATE__": str(UMA_SCAN_STATE),
    "__DEFECTS__": str(confirmed_total),
    "__N_FORMAL__": str(len(FORMAL_MODULES)),
    "__N_MODULES__": str(n_modules),
    "__PR_TOTAL__": str(PR_TOTAL),
    "__PROPUESTAS__": propuestas_html,
    "__LEAN_VERSION__": lean_version,
    "__UMA_ARTICLES__": str(UMA_SCAN_ARTICLES),
    "__UMA_LAWS__": str(UMA_SCAN_LAWS),
    "__N_INSTRUMENTS__": str(n_instruments),
    "__N_REPEALED_FAM__": str(n_repealed),
    "__N_MISSING_FAM__": str(n_missing),
    "__ISR_PILLS__": isr_pills,
    "__NOM_PILLS__": nom_pills,
    "__NOM_DROP1__": money(imss_drop1),
    "__RS_TABS__": resico_tabs,
    "__AG_TABS__": agui_tabs,
    "__AG_EXEMPT__": money(agui_exempt),
    "__AG_AMOUNT_G__": money(ag_g["amount"]),
    "__AG_AMOUNT_Z__": money(ag_z["amount"]),
    "__AG_TAX_G__": money(ag_g["taxable"]),
    "__AG_TAX_Z__": money(ag_z["taxable"]),
    "__AG_LITERAL_G__": money(ag_g["literal"]),
    "__PV_FLOOR_1__": money(prima_floor[1]),
    "__PV_FLOOR_5__": money(prima_floor[5]),
    "__PV_EXEMPT__": money(prima_exempt),
    "__PV_RATIO__": PRIMA_RATIO,
    "__PTU_GAP__": pesos(ptu_gap),
    "__PTU_SAL__": pesos(ptu_sal),
    "__PTU_NEW__": pesos(ptu_new),
    "__PTU_SENIOR__": pesos(ptu_senior),
    "__LQ_TABS__": liq_tabs,
    "__ST_TESIS__": SALTO_TESIS,
    "__ST_REG__": SALTO_REGISTRO,
    "__ST_ARIA__": esc(SALTO_ARIA),
    "__ST_CLEAN__": str(art96_clean),
    "__ST_BOUNDS__": str(len(art96_boundaries)),
    "__ST_RESICO_STEPS__": NUMBER_WORD[resico_steps_checked].lower(),
    "__JL_TABS__": juris_tabs,
    "__JL_PILLS__": juris_pills,
    "__JL_FIVE_GAP__": money(jl_five_gap),
    "__IS_SMG__": pesos(issste_m_smg),
    "__IS_UMA__": pesos(issste_m_uma),
    "__IS_GAP__": pesos(issste_m_gap),
    "__IS_PCT__": ISSSTE_PCT,
    "__IS_MILLIONS__": ISSSTE_GAP_MILLIONS,
    "__L0_DATES__": l0_dates[0].replace(" de 2026", "") + " y del " + l0_dates[1],
    "__L0_MATCH__": f"{l0_dof['substantive_clauses_exact_match']}/{l0_dof['substantive_clauses_checked']}",
    "__L0_TRANS__": f"{l0_dof['transitional_articles_exact_match']} de {l0_dof['transitional_articles_checked']}",
    "__L0_SIC__": f"{L0_SIC:,}",
    "__L0_SIC_LAWS__": str(L0_SIC_LAWS),
    "__L0_SIC_PCT__": L0_SIC_PCT,
    "__L0_NDE__": f"{L0_NDE:,}",
    "__L0_NDE_LAWS__": str(L0_NDE_LAWS),
    "__L0_RECENT__": str(L0_RECENT),
    "__L0_OLD__": str(L0_OLD),
    "__L0_OLDEST_DATE__": spanish_date(L0_OLDEST_ISO),
    "__L0_OLDEST_TITLE__": esc(L0_OLDEST_TITLE),
    "__L0_CODES__": L0_CODES,
    "__L0_CARDS__": level0_cards_html,
    "__CPEUM__": cpeum_html,
    "__CP_ARTICLES__": str(CPEUM_ARTICLES),
    "__AMPARO__": amparo_html,
    "__AM_ARTICLES__": str(AMPARO_ARTICLES),
    "__CNPP__": cnpp_html,
    "__CN_ARTICLES__": str(CNPP_ARTICLES),
    "__PENSIONES__": pen_section_html,
    "__BL_TABS__": linter_tabs,
    "__BL_CARDS__": linter_cards_html,
    "__BL_TIMES_G__": bill_g["times"],
    "__BL_TIMES_Z__": bill_z["times"],
    "__BL_TAX_G__": money(bill_g["taxable"]),
    "__BL_FACTOR_NOW__": BL_FACTOR_NOW,
    "__BL_FACTOR_BILL__": BL_FACTOR_BILL,
    "__BL_STEP__": money(smg_step),
    "__BL_CLIFF_NOW__": money(bl_cliff[AGUI_DAYS]),
    "__BL_CLIFF_BILL__": money(bl_cliff[BILL_DAYS]),
    "__BL_CAP_SHIFT__": money(bl_cap_shift),
    "__BL_CAP_NOW__": money(bl_cap[AGUI_DAYS]),
    "__BL_CAP_BILL__": money(bl_cap[BILL_DAYS]),
    "__LQ_SUBTITLE__": esc(LIQ_SUBTITLE),
    "__LQ_JUMP_G__": money(lq_g["jump"]),
    "__LQ_JUMP_Z__": money(lq_z["jump"]),
    "__LQ_EXCESS__": money(zlfn_excess),
    "__LQ_YEAR_Z__": money(lq_z["per_year"]),
    "__LQ_EXEMPT__": money(severance_exempt),
    "__LQ_EROSION_G__": money(lq_g["erosion"]),
    "__LQ_EROSION_Z__": money(lq_z["erosion"]),
    "__BP_CUT__": pesos(bp_cut),
    "__BP_PCT__": str(BP_CUT_PCT),
    "__BP_SAL__": pesos(bp_salary),
    "__BP_EXTRA__": str(BP_EXTRA_PCT),
    "__BP_CAPPED__": pesos(bp_capped),
    "__BP_FULL__": pesos(bp_full),
    "__RS_STEPS__": resico_steps,
    "__RS_DROP_A__": money(rt_a["drop"]),
    "__RS_TOP_A__": money(rt_a["threshold"]),
    "__RS_DEAD_A__": money(rt_a["dead"]),
    "__RS_BE_A__": money(rt_a["be"]),
    "__RS_TOP_M__": money(rt_m["threshold"]),
    "__RS_DROP_M__": money(rt_m["drop"]),
    "__RS_DEAD_M__": money(rt_m["dead"]),
    "__RS_RATE_LO__": bps_pct(resico_bands["annual"][0][1]),
    "__RS_RATE_HI__": bps_pct(resico_top_bps),
    "__RS_CAP_2026__": money(resico_ceiling[2026]),
    "__RS_CAP_2027__": money(resico_ceiling[2027]),
    "__RS_LUMPY_RATIO__": LUMPY_RATIO,
    "__RS_LUMPY_REVENUE__": money(lumpy_revenue),
    "__RS_STEADY__": money(steady_provisional),
    "__RS_LUMPY__": money(lumpy_provisional),
    "__RS_LUMPY_ANNUAL__": money(lumpy_annual_tax),
    "__RS_LUMPY_GAP__": money(lumpy_provisional - steady_provisional),
    "__RS_SAVES_M__": RESICO_SAVES_MILLIONS,
    "__RS_DOF__": RESICO_DOF_DATE,
    "__RS_SAVES_2026__": money(resico_vs[2026]["saves"]),
    "__RS_SAVES_2027__": money(resico_vs[2027]["saves"]),
    "__RS_COSTS_2026__": money(resico_vs[2026]["costs"]),
    "__RS_COSTS_2027__": money(resico_vs[2027]["costs"]),
    "__ORG_TOTAL__": str(ORGAN_TOTAL),
    "__ORG_LAWS__": str(ORGAN_LAWS),
    "__ORG_ARIA__": esc(organ_aria),
    "__ORG_TRIAGED__": str(organs_audit["total_rows_triaged"]),
    "__ORG_ABROGATED__": str(ORGAN_EXCLUDED_ABROGATED),
    "__ORG_HISTORICAL__": str(ORGAN_EXCLUDED_HISTORICAL),
    "__ORG_CARDS__": organ_cards_html,
    "__ISR_DROP__": money(cliff_drop),
    "__ISR_SUBSIDY__": money(flat_subsidy),
    "__ISR_LIMIT__": money(subsidy_limit),
    "__ISR_STEP__": money(step_gross),
    "__ISR_DEAD_END__": money(break_even_minus_1),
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
# reader-facing page: no viewport-height layout, no local paths, no fixed-width type (the needles are
# split so this script passes the same scan)
for banned in ("100" + "vh", "/ho" + "me/", "mono" + "space", "<co" + "de"):
    assert banned not in page, banned

out = docs_dir / "index.html"
out.write_text(page, "utf8")
print(f"Wrote {out} ({out.stat().st_size:,} bytes)")

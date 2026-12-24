import MxLaw.Calc.Core
import MxLaw.Kernel.BitemporalMx
import MxLaw.Kernel.DefeasibleMx

/-!
# MxLaw.Calc.Apologia: `apologia_33`

One act of expression against one penal code, or all 33, with `MxLaw.ApologiaDelito33.decideAct`. The
facts say whether the expression praises or incites. The calculator does not read the expression.
-/

namespace MxLaw.Calc.Apologia

open Lean (Json Name)
open MxLaw.ApologiaDelito33

def codes : List (String × Jurisdiction) :=
  [ ("federal", .federal), ("aguascalientes", .aguascalientes)
  , ("baja_california", .bajaCalifornia), ("baja_california_sur", .bajaCaliforniaSur)
  , ("campeche", .campeche), ("chiapas", .chiapas), ("chihuahua", .chihuahua)
  , ("ciudad_de_mexico", .ciudadDeMexico), ("coahuila", .coahuila), ("colima", .colima)
  , ("durango", .durango), ("estado_de_mexico", .estadoDeMexico), ("guanajuato", .guanajuato)
  , ("guerrero", .guerrero), ("hidalgo", .hidalgo), ("jalisco", .jalisco)
  , ("michoacan", .michoacan), ("morelos", .morelos), ("nayarit", .nayarit)
  , ("nuevo_leon", .nuevoLeon), ("oaxaca", .oaxaca), ("puebla", .puebla)
  , ("queretaro", .queretaro), ("quintana_roo", .quintanaRoo)
  , ("san_luis_potosi", .sanLuisPotosi), ("sinaloa", .sinaloa), ("sonora", .sonora)
  , ("tabasco", .tabasco), ("tamaulipas", .tamaulipas), ("tlaxcala", .tlaxcala)
  , ("veracruz", .veracruz), ("yucatan", .yucatan), ("zacatecas", .zacatecas) ]

/-- The codes accepted are the 33 of the module, in the same order. -/
theorem codes_cover_all : codes.map (·.2) = allJurisdictions ∧ (codes.map (·.1)).Nodup := by
  decide

/-- Whether the penalty needs the prison range of the crime praised or incited. -/
def needsCrimeRange (a : SpeechAct) (j : Jurisdiction) : Bool :=
  j == .morelos && !(a.isMusic && a.atPublicShow)

/-- **The range of the other crime only matters where the calculator asks for it.** Wherever
    `needsCrimeRange` is false, changing the range changes no outcome under any reading. -/
theorem crime_range_irrelevant_elsewhere (a : SpeechAct) (j : Jurisdiction)
    (f : ConstitutionalFilter) (lo hi : Nat) (h : needsCrimeRange a j = false) :
    decideAct { a with crimeMin := lo, crimeMax := hi } j f = decideAct a j f := by
  cases j <;> cases f <;>
    first
    | rfl
    | (simp only [needsCrimeRange, beq_self_eq_true, Bool.true_and, Bool.not_eq_false',
        Bool.and_eq_true] at h
       simp [decideAct, byText, sanction, incites, morelosMusicRule, h.1, h.2])

inductive Defect where
  | undefinedVicio
  | annulledWordsStillPrinted
  | publicityOnlyOnProvoking
  | reachesPrivateSpeech
  | conditionDefeatsItself
  | misplacedFullStop
  | allusionPunished
  | titleDoesNotMatchText
  | bookWorseThanSong
  deriving Repr, DecidableEq

def Defect.code : Defect → String
  | .undefinedVicio => "undefined_vicio"
  | .annulledWordsStillPrinted => "annulled_words_still_printed"
  | .publicityOnlyOnProvoking => "publicity_only_on_provoking"
  | .reachesPrivateSpeech => "reaches_private_speech"
  | .conditionDefeatsItself => "condition_defeats_itself"
  | .misplacedFullStop => "misplaced_full_stop"
  | .allusionPunished => "allusion_punished"
  | .titleDoesNotMatchText => "title_does_not_match_text"
  | .bookWorseThanSong => "book_worse_than_song"

def Defect.theorem_ : Defect → Name
  | .undefinedVicio => ``vicio_reaches_lawful_conduct
  | .annulledWordsStillPrinted => ``MxLaw.Kernel.BitemporalMx.jalisco142_printed_text_diverges
  | .publicityOnlyOnProvoking => ``publicidad_not_written_on_apologia_in_15_codes
  | .reachesPrivateSpeech => ``chiapas_reaches_private_speech
  | .conditionDefeatsItself => ``chiapas_condition_defeats_itself
  | .misplacedFullStop => ``nayarit_misplaced_full_stop
  | .allusionPunished => ``michoacan_punishes_allusion
  | .titleDoesNotMatchText => ``baja_california_sur_title_and_text
  | .bookWorseThanSong => ``morelos_book_worse_than_song

/-- Drafting defects of the article, from the flags of the module and its findings on one state. -/
def defects (j : Jurisdiction) : List Defect :=
  (if (rule j).punishesUndefinedVicio && !(rule j).vicioStruckByScjn then [.undefinedVicio]
    else []) ++
  (if (rule j).vicioStruckByScjn then [.annulledWordsStillPrinted] else []) ++
  (if (rule j).publicidadOnlyOnProvocar then [.publicityOnlyOnProvoking] else []) ++
  (if (rule j).coversPrivateSpeech then [.reachesPrivateSpeech] else []) ++
  (match j with
    | .chiapas => [.conditionDefeatsItself]
    | .nayarit => [.misplacedFullStop]
    | .michoacan => [.allusionPunished]
    | .bajaCaliforniaSur => [.titleDoesNotMatchText]
    | .morelos => [.bookWorseThanSong]
    | _ => [])

/-- The lists of defects have the sizes that the module proves for the 33 codes. -/
theorem defect_counts :
    (codesWhere fun j => (defects j).contains .undefinedVicio).length = 17 ∧
    codesWhere (fun j => (defects j).contains .annulledWordsStillPrinted) = [.jalisco] ∧
    (codesWhere fun j => (defects j).contains .publicityOnlyOnProvoking).length = 15 ∧
    codesWhere (fun j => (defects j).contains .reachesPrivateSpeech) = [.chiapas] := by
  decide

def filterName : ConstitutionalFilter → String
  | .printedText => "printed_text"
  | .afterScjn48 => "after_scjn_ai_48_2026"
  | .incitementStandard => "incitement_standard"

def filters : List ConstitutionalFilter := [.printedText, .afterScjn48, .incitementStandard]

def penaltyJson : Penalty → Json
  | .noneStated => .null
  | .prison lo hi => .mkObj [("kind", "prison"), ("min_days", lo), ("max_days", hi)]
  | .semiLiberty lo hi => .mkObj [("kind", "semi_liberty"), ("min_days", lo), ("max_days", hi)]
  | .communityWork lo hi =>
      .mkObj [("kind", "community_work"), ("min_jornadas", lo), ("max_jornadas", hi)]
  | .thirdOfPraisedCrime => .mkObj [("kind", "third_of_praised_crime")]

def outcomeName : Outcome → String
  | .noCrime => "no_crime"
  | .exempt => "exempt"
  | .punished _ => "punished"
  | .punishedAsParticipant => "punished_as_participant"
  | .noPenaltyStated => "no_penalty_stated"

/-- `rangeMissing`: the penalty is a fraction of a range that was not given. -/
def outcomeJson (rangeMissing : Bool) (o : Outcome) : Json := .mkObj
  [ ("outcome", outcomeName o)
  , ("liable", o.liable)
  , ("penalty", match o with
      | .punished p => penaltyJson (if rangeMissing then .thirdOfPraisedCrime else p)
      | _ => .null) ]

/-- Key of the article that governs the act. -/
def articleKey (a : SpeechAct) (j : Jurisdiction) : Option String :=
  if j == .morelos && a.isMusic && a.atPublicShow then morelosMusicRule.article
  else (rule j).article

def kindName : RuleKind → String
  | .standaloneApologia => "standalone_apologia"
  | .publicIncitementOnly => "public_incitement_only"
  | .neither => "neither"

def diverges (a : SpeechAct) (j : Jurisdiction) : Bool :=
  (decideAct a j .printedText).liable != (decideAct a j .incitementStandard).liable

def rowJson (a : SpeechAct) (rangeGiven : Bool) (name : String) (j : Jurisdiction) : Json :=
  let missing := !rangeGiven && needsCrimeRange a j
  .mkObj
    [ ("jurisdiction", name)
    , ("law_id", (rule j).lawId)
    , ("edition", (rule j).edition)
    , ("article", match articleKey a j with | some k => s!"article:{k}" | none => .null)
    , ("rule_kind", kindName (rule j).kind)
    , ("readings", .mkObj (filters.map fun f =>
        (filterName f, outcomeJson missing (decideAct a j f))))
    , ("readings_diverge_on_liability", diverges a j)
    , ("drafting_defects", strings ((defects j).map Defect.code)) ]

def liableCount (a : SpeechAct) (f : ConstitutionalFilter) (js : List Jurisdiction) : Nat :=
  (js.filter fun j => (decideAct a j f).liable).length

def incitements : List (String × Incitement) :=
  [("none", .noIncitement), ("indirect", .indirect), ("direct", .direct)]

def vicios : List (String × Vicio) :=
  [("not_mentioned", .notMentioned), ("praised", .praised), ("recommended", .recommended)]

def run : Read Report := do
  onlyFields
    [ "jurisdiction", "is_public", "praises_crime", "incitement", "at_public_show", "is_music"
    , "cultural_purpose", "critical_purpose", "is_journalism", "is_information", "vicio"
    , "alludes_to_criminal_group", "incites_serious_crime", "crime_committed", "crime_min_days"
    , "crime_max_days" ]
  let chosen ← reqOneOf "jurisdiction" (("ALL", codes) :: codes.map fun c => (c.1, [c])) []
  let isPublic ← reqBool "is_public"
  let praises ← reqBool "praises_crime"
  let incitement ← reqOneOf "incitement" incitements .noIncitement
  let atShow ← boolOr "at_public_show" false
  let isMusic ← boolOr "is_music" false
  let cultural ← boolOr "cultural_purpose" false
  let critical ← boolOr "critical_purpose" false
  let journalism ← boolOr "is_journalism" false
  let information ← boolOr "is_information" false
  let vicio ← oneOfOr "vicio" vicios .notMentioned
  let alludes ← boolOr "alludes_to_criminal_group" false
  let serious ← boolOr "incites_serious_crime" false
  let committed ← boolOr "crime_committed" false
  let lo ← optNat? "crime_min_days" 0 100000
  let hi ← optNat? "crime_max_days" 0 100000
  if lo.isSome != hi.isSome then
    report "crime_min_days" .invalid "crime_min_days and crime_max_days go together"
  if hi.getD 0 < lo.getD 0 && hi.isSome then
    report "crime_max_days" .invalid "lower than crime_min_days"
  if serious && incitement == .noIncitement then
    report "incites_serious_crime" .invalid "contradicts incitement = none"
  let a : SpeechAct :=
    { isPublic := isPublic, atPublicShow := atShow, isMusic := isMusic
      hasCulturalPurpose := cultural, hasCriticalPurpose := critical, isJournalism := journalism
      isInformation := information, praisesCrime := praises, vicio := vicio
      alludesToCriminalGroup := alludes, incitement := incitement, incitesSeriousCrime := serious
      crimeCommitted := committed, crimeMin := lo.getD 0, crimeMax := hi.getD 0 }
  let js := chosen.map (·.2)
  let rangeGiven := lo.isSome
  let missing := js.any fun j =>
    !rangeGiven && needsCrimeRange a j && (decideAct a j .printedText).liable
  let warnings : List Warning :=
    (if js.any (diverges a) then [⟨"readings_diverge", "The printed text and the incitement standard (CPEUM Arts. 6 and 14, CADH Art. 13.5) give different answers on liability. No reading is chosen."⟩] else []) ++
    (if js.contains .jalisco then [⟨"jalisco_142_partially_annulled", "SCJN AI 48/2026 (2026-09-28) struck 'o de algun tipo de vicio' from Art. 142 with effects from 2026-03-08. The words are still printed."⟩] else []) ++
    (if js.contains .morelos && isMusic && atShow then [⟨"morelos_246_bis_as_special_rule", "Art. 246 BIS is read as the special rule for performed music. Read as an additional offence, it leaves a conflict with Art. 246 that the rules do not settle."⟩] else []) ++
    (if missing then [⟨"crime_range_missing", "Morelos Art. 246 gives a third of the penalty of the crime praised. Give crime_min_days and crime_max_days to get the range."⟩] else []) ++
    [⟨"scope", "Whether a work praises, incites or recommends is an input. Fines, aggravated penalties, participation rules and special offences are left out. Months count 30 days and years 12 months."⟩]
  let inputNat (n : Option Nat) : Json := match n with | some n => (n : Json) | none => .null
  return {
    result := .mkObj
      [ ("codes", .arr (chosen.map fun (name, j) => rowJson a rangeGiven name j).toArray)
      , ("codes_evaluated", js.length)
      , ("liable_counts", .mkObj (filters.map fun f => (filterName f, (liableCount a f js : Json))))
      , ("diverging_codes", strings ((chosen.filter fun c => diverges a c.2).map (·.1))) ]
    inputsEcho := .mkObj
      [ ("jurisdiction", match chosen with | [(name, _)] => (name : Json) | _ => "ALL")
      , ("is_public", isPublic), ("praises_crime", praises)
      , ("incitement", nameOf incitements incitement), ("at_public_show", atShow)
      , ("is_music", isMusic), ("cultural_purpose", cultural), ("critical_purpose", critical)
      , ("is_journalism", journalism), ("is_information", information)
      , ("vicio", nameOf vicios vicio), ("alludes_to_criminal_group", alludes)
      , ("incites_serious_crime", serious), ("crime_committed", committed)
      , ("crime_min_days", inputNat lo), ("crime_max_days", inputNat hi) ]
    basis := .mkObj
      [ ("law_editions", .mkObj (js.map fun j => ((rule j).lawId, ((rule j).edition : Json))))
      , ("articles", strings (chosen.filterMap fun (_, j) =>
          (articleKey a j).map fun k => s!"{(rule j).lawId} article:{k}"))
      , ("instruments", strings
          [ "CPEUM Arts. 6, 7 and 14", "CADH Art. 13.5 (DOF 1981-05-07)"
          , "SCJN AI 48/2026 (2026-09-28)" ]) ]
    warnings := warnings
    theorems :=
      [ ``codes_cover_all, ``rules_anchored_in_corpus, ``no_crime_without_direct_incitement
      , ``depiction_alone_is_never_reached, ``crime_range_irrelevant_elsewhere
      , ``MxLaw.Kernel.DefeasibleMx.incitement_filter_is_lex_superior ] ++
      (if chosen.length == 1 then [] else
        [``divergence_set, ``literal_liability_iff_no_guards, ``aggregate_counts]) ++
      (if js.contains .jalisco then
        [``MxLaw.Kernel.BitemporalMx.jalisco142_agrees_with_apologia] else []) ++
      (if js.contains .morelos then
        [``MxLaw.Kernel.DefeasibleMx.morelos_kernel_agrees] else []) ++
      ((js.flatMap defects).eraseDups.map Defect.theorem_) }

end MxLaw.Calc.Apologia

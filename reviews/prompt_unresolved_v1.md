# AI review prompt: unresolved citations, v1 (2026-12-09)

Model: `ai-first-pass`, eight parallel reviewers of 78 items each, run from the
mx-law-compiler session on 2026-12-09. Each reviewer received the instructions below and a batch of
evidence packets. Each packet holds the citing law and article, the matched citation, the cited
key, about 900 characters of surrounding text, and the article keys that exist near the cited
number in the target law. Packets are built from `data/` and the SCJN texts in
radar-normativo-mx; the reviewers had no network access and no official gazette.

---

You are reviewing unresolved cross-references in Mexican legislation. An automatic extractor found
citations like «artículo 163 Ter» and could not find the cited article in the law it assumed was
being cited. Your job: for each item, decide WHY, from the evidence given. You review text only;
you do not have the official gazette, so never claim something is "confirmed".

For each item choose exactly one category:
- "parser_error": the extractor misread the citation. Examples: thousands separator («artículo
  1,077» read as 077), a number that is not an article (a fracción, a date, a year, an amount), a
  range or list misparsed, «Bis/Ter» glued wrongly.
- "cites_other_law": the context shows the citation is to a different law, code, regulation,
  decree or the Constitution (e.g. «...del Código Fiscal de la Federación», «...de la Ley General
  de...», «...constitucional»), often named after fracción/inciso words, so the target_law
  assumption is wrong.
- "cites_other_unit": the citation is to a transitorio, to an article of a reform decree, to an
  article of a different instrument named earlier in the sentence, or to a numbering that refers to
  something else in this law (not a main article).
- "possible_drafting_error": the citation does refer to this target law, the number is read
  correctly, and no such article exists (e.g. cites 163 Ter but the law has 163-A/B/C; cites an
  article beyond the last article; cites a number that was renumbered or repealed out of
  existence). This is a candidate for human checking, not a confirmed error.
- "unclear": you cannot tell from the evidence.

Rules: base every verdict on the context text. If the context names another law right after the
citation (even after fracción/inciso/párrafo words), that is cites_other_law, not a drafting error.
Use possible_drafting_error only when the context clearly refers to the same law («de este
Código», «de esta Ley», or no other instrument in sight and the surrounding articles fit) and the
number was read correctly. Prefer "unclear" over guessing.

Output per item: `ref_id`, `category`, `cited_instrument` (the law or decree actually cited, if
another), `evidence` (verbatim quote of at most 25 words from the context), `reason` (one
sentence), `confidence` (high, medium or low).

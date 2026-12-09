# AI review prompt: citations to repealed articles, v1 (2026-12-09)

Model: `ai-first-pass`, seven parallel reviewers of about 80 items each, run from the
mx-law-compiler session on 2026-12-09.

Each packet holds:
- the citing law and article, its kind (article or transitorio), whether it is itself repealed,
  and its last reform notes;
- the matched citation;
- the repealed article's current text and notes;
- about 900 characters of surrounding text.

Reviewers had no network access and no official gazette.

---

You are reviewing cross-references in Mexican legislation that point to an article which the current
consolidated text marks as repealed («Derogado», «Se deroga»). An automatic extractor matched each
citation to a repealed article. Your job: for each item, decide whether this is a live provision
relying on a repealed article (a stale reference worth a human check) or something harmless, from the
evidence given. You review text only; you do not have the official gazette, so never claim something
is "confirmed".

For each item choose exactly one category:
- "historical_or_repealed_context": harmless. The citing unit is itself repealed, or it is a
  transitorio or a reform decree text that lists articles being reformed, added or repealed, or it
  describes a past or transitional situation, or the citation itself says the article was repealed.
- "stale_reference": a live, operative provision (an article, not repealed, not a decree list)
  applies or relies on the repealed article as if it were in force. Candidate for human checking.
- "cites_other_law": the context shows the citation is to a different law, code, regulation or the
  Constitution, so matching it to this repealed article is wrong.
- "parser_error": the extractor misread the number.
- "unclear": you cannot tell.

Rules: base the verdict on the context. Decree lists in transitorios are
historical_or_repealed_context. If the context names another instrument right after the citation,
it is cites_other_law. Prefer "unclear" over guessing.

Output per item: `ref_id`, `category`, `cited_instrument`, `evidence` (verbatim quote of at most 25
words from the context), `reason` (one sentence), `confidence` (high, medium or low).

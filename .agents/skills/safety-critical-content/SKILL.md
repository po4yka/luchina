---
name: safety-critical-content
description: Use when writing, translating or reviewing emergency cards, regional phone references, medical wording or connectivity warnings in Luchina.
license: GPL-3.0-or-later
---

# Review an instruction before release

Find the exact Russian text, its presentation and its spoken form. Check
`Luchina/Resources/Guides/`, `Luchina/Features/KnowledgeView.swift` and other screens that repeat the claim.

1. Separate interface text from factual advice. For each consequential claim,
   record the responsible authority, link, jurisdiction, date checked and applicable conditions.
   Use current primary sources for Georgia. Check numbers against the authority directly.
   Never validate a number by calling it.
2. Compare the proposed wording with the source. Preserve limits, order, negation,
   units and conditions. Avoid unsupported certainty about connectivity or rescue.
   If sources conflict or are unavailable, flag the specific gap and withhold the change.
3. Complete the medical content review in `docs/SPECIFICATION.md` before adding medical instructions.
   Resolve each finding before the merge, because the release shows each merged card. Never describe the result as a professional review.
   Never derive medication doses from stock or household size.
   For the guide format, value table, review record and withdrawal, follow `docs/GUIDES.md`.
4. Check offline reading, search, expanded text and speech. Listen for ambiguous
   numbers and abbreviations. Make the key instruction usable without opening a link.

Return a short claim-to-source table and identify any pending review.
A copy edit, test run, translation or model answer does not complete the medical content review.

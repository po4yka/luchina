---
name: delete-comment
description: Use when auditing or removing code comments in Luchina, moving decisions into ADRs, or resolving a comment lint failure.
license: GPL-3.0-or-later
---

# Delete comments

Use the requested files, revision range or whole repository. With no scope, use
the diff from the merge base with `origin/main`, including local and new files.
Check the branch, status and existing diff before editing. Preserve unrelated work.

1. From the repository root, run `python3 -B scripts/verify-comments.py --list`.
   Match findings to the scope. Inspect the surrounding code, tests and history.
   Look inside embedded scripts separately. Treat adjacent lines about the same
   decision as one block. A line with two distinct purposes can need two actions.
2. Check each proposed deletion independently against the actual caller or test.
   Keep interpreter lines, Swift tools versions, script metadata, required notices
   and operational directives intact. Do not change generated files or upstream
   copies. Check local patches separately. Strings, URLs and test inputs are data.
   Check content hashes before editing. For example, the fridge review covers
   all bytes of Core/src/fridge.rs. Defer deletion until the next source review
   if the edit would invalidate that record. Never replace an approval hash alone.
3. Assign one category to each block and record its path and original line range.

   | Category | Evidence and action |
   | --- | --- |
   | Tautology | The name, expression or assertion already explains it. Delete it. |
   | Stale | The current implementation contradicts it. Verify the replacement behavior, then delete it. |
   | Excuse | It justifies a shortcut, suppression or missing case. Verify the limitation and search existing issues. File or reuse one issue per root cause with the source revision, impact and a regression check. Delete the comment. |
   | Decision Record | A non-obvious constraint or tradeoff still matters. Move the context, decision, reason and consequences to the relevant record in `docs/adr/`, or add the next numbered record. Link the affected code or specification. |

4. For a warning such as “do not remove”, trace the failure it prevents before
   choosing a category. If an invariant needs a test, identify the smallest one.
   Keep behavior changes separate unless the caller requests them. Obtain authority
   for external writes if needed. Report any pending issue without claiming it exists.
5. Inspect the diff for lost code, punctuation, changed string contents and blank
   sections. Run `python3 -B scripts/verify-comments.py --base origin/main`,
   `python3 -B -m unittest discover -s scripts/tests -p test_comments.py` and the
   checks in AGENTS.md for the changed languages. Never reset a baseline to pass.
6. Report counts by category, comment-only lines removed, inline edits, ADRs,
   issue links, retained directives, unresolved cases and validation results.

This workflow adapts [Cursor no-comments](https://github.com/cursor/plugins/blob/main/pstack/skills/no-comments/SKILL.md).

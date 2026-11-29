# Final newline on README.md, and the one tracked file that lacks it

Status: **proposed**
Implements: [#185 — Add a trailing newline to README.md](https://github.com/slawekniewiadomski/sew-craft/issues/185)

## 📝 TLDR

Who needs this: the maintainer, who wants files to end with exactly one newline
so diffs stay clean and lint tooling stops complaining. Issue #185 asks for that
on `README.md`. Verification shows `README.md` **already ends with a single
newline** (`…are a frontend concern.\n`) and `.editorconfig` already sets
`insert_final_newline = true`, so the issue's literal target needs no edit.
Across the 1,082 tracked files exactly one text file still violates the rule:
`.ai/specs/2026-10-23-cut-dimension-tool.md`. Proposed: verify README (no change
expected), add the missing newline to that spec file, and add **no** new tooling
— a newline guard was considered and explicitly declined for this change.

## 📝 Problem Statement

- **Who needs it:** the maintainer reading diffs and CI output. A file without a
  final newline makes the next appended line show a spurious "modification" on
  a line nobody edited, and trips tools that expect POSIX text files.
- **What happens today:** `README.md` complies already — its last bytes are
  `concern.\n`, so a Patch or `\ No newline at end of file` marker never
  appears for it. The rule is also declared repo-wide: `.editorconfig` sets
  `insert_final_newline = true` under `[*]`, `gitattributes` normalizes text to
  LF (`* text=auto eol=lf`), and `prettier --check .` (part of
  `npm run format:check`) enforces it for every file Prettier covers.
- **Evidence it matters:** a scan of all tracked text files
  (`git ls-files`, MIME `text/*`, `application/json`, `image/svg+xml`, non-empty)
  finds exactly one offender:
  `.ai/specs/2026-10-23-cut-dimension-tool.md`, whose last bytes are
  ``…`npm run format:check` pass`` with no terminating newline. That file is not
  caught by the Prettier gate because `.prettierignore` lists `.ai/`.
- **Constraints:** documentation-only change. No application code, command, API,
  geometry, schema or database contract changes, so the 100 % coverage gate has
  nothing new to cover and no test is added.

Reproduce the finding:

```bash
git ls-files | while IFS= read -r f; do
  [ -s "$f" ] || continue
  case "$(file -b --mime-type "$f")" in
    text/*|application/json|image/svg+xml) ;;
    *) continue ;;
  esac
  [ "$(tail -c 1 "$f" | xxd -p)" = 0a ] || echo "NO-EOL: $f"
done
```

## 📝 Proposed Solution

Verify `README.md`, fix the single non-compliant spec file, add no tooling.

| # | Option | Trade-offs | Verdict |
| - | ------ | ---------- | ------- |
| A | **Verify README + fix the one non-compliant file, no new tooling** | Minimal, reversible one-byte diff; covers every known offender. Leaves the `.ai/` gap ungated, so a future spec file can regress silently. | **Chosen for this change** |
| B | Add a guard (npm script or CI step) for a final newline across `.ai/` too | Stops recurrence, but adds a new repo contract and a CI surface for a one-character problem. | Declined here — recorded as a follow-up candidate |
| C | Un-ignore `.ai/` in `.prettierignore` so `format:check` covers specs | Reuses the existing gate, but `npm run format` would then rewrite every spec file, producing churn in an agent-owned directory. | Declined |
| D | Do nothing and close #185 as already satisfied | Honest about README, but leaves the one real offender in place and the issue unresolved. | Declined |

### Decisions

- **README needs no edit.** The issue's premise does not match the repository;
  the spec records the verification instead of touching the file, so the diff
  stays truthful. If a future change removes the final newline, this spec's
  check command is the reference.
- **No newline guard in this change.** The maintainer chose the smallest
  reversible scope. The residual risk (new `.ai/` files are not gated by
  Prettier) is stated below and belongs to a separate hardening issue if wanted.

### Out of scope

- Any lint script, CI job, Prettier configuration change or `.editorconfig`
  change.
- Reformatting `.ai/specs/**` with Prettier (option C).
- Trailing-whitespace, line-ending or encoding hygiene beyond the final newline.

## 📝 Edge Cases & Failure Scenarios

- **Empty tracked files** (`.gitkeep` and friends) have no line to terminate and
  are skipped by the scan (`[ -s "$f" ]`). They are not offenders.
- **Binary files** (images, fonts) are excluded by MIME type; a byte-level scan
  must never treat them as text.
- **CRLF endings** would still end in `0a`, and `gitattributes` normalizes text
  to LF anyway, so the check is stable across checkout settings.
- **Untracked and generated files** (`vendor/`, `node_modules/`, `dist/`) are
  ignored: only tracked content is part of the repository's contract.
- **Failure mode:** if the newline is added by a tool that also rewrites line
  endings or whitespace, the spec file's diff grows beyond one byte. The step
  below appends the single byte and verifies the diff is exactly that.

## 📝 Risks & Impact

- **Blast radius:** one file, one byte. No runtime, API, command, schema or UI
  impact; nothing to migrate.
- **Reversibility:** reverting the commit restores the previous bytes exactly.
- **Residual risk (accepted):** with no guard, a new file under `.ai/` can be
  committed without a final newline and nothing will fail until someone runs the
  scan again. That is a follow-up candidate (option B), not a defect of this
  change.
- **Documentation impact:** none beyond the spec file itself; `AGENTS.md` and
  `docs/` already state the conventions this change complies with.

## 📋 Phasing

**Phase 1 — comply and verify (single shippable change).** One documentation-only
PR. Each step leaves the repository working and the gates green.

## 📋 Implementation Plan

**Phase 1 — comply and verify**

1. **Confirm `README.md` compliance.** Run the scan above and
   `tail -c 1 README.md | xxd -p` (expect `0a`). Make no edit; if the file is not
   compliant, append one newline. Verify: `git diff --exit-code README.md`
   reports no change when it was already compliant.
2. **Add the missing final newline to
   `.ai/specs/2026-10-23-cut-dimension-tool.md`.** Append one `\n` and nothing
   else. Verify: the scan prints no `NO-EOL:` lines, `git diff --stat` shows one
   file with a one-line change, and `npm run format:check` still passes.

# Change primary color to forest green

Status: **implemented** — green-900 (Tailwind green-900, `#14532d`) shipped.

Implements: [#195 — change primary color to forest green](https://github.com/slawekniewiadomski/sew-craft/issues/195)
Supersedes: the brand-color decision of
[`2026-11-29-primary-color-deep-orange.md`](2026-11-29-primary-color-deep-orange.md)
(PR #193, orange-700). That spec's structure and token-test approach are reused;
its token values no longer apply after this change.

## Problem

The original issue #195 body was empty; the request is the title verbatim:

> change primary color to forest green

## TLDR

The app's single brand accent is currently Tailwind **orange-700**
(`#c2410c`), shipped in PR #193 for issue #191. Issue #195 asks for a
**forest green** instead. Proposed: set `--primary` and `--ring` in
`frontend/src/assets/main.css` to Tailwind **green-900**
(`oklch(0.393 0.095 152.535)` / `#14532d`), keep `--primary-foreground`
near-white, and update the existing token regression test. Components already
consume only the semantic tokens, so this is a two-line stylesheet change plus
test edits — no component, API, command, geometry, database or export change.

## Problem Statement

- **Who needs it:** the maker drafting a pattern in the editor. The primary
  color is the app's only accent: the default action, the active tool, the
  current selection and keyboard focus.
- **What happens today:** `frontend/src/assets/main.css` sets `--primary` and
  `--ring` to `oklch(0.553 0.195 38.402)` (orange-700). The token regression test
  `frontend/tests/assets/main.test.ts` asserts that value, asserts
  `--dimension-reference` keeps blue-700, and asserts green-600 is absent.
- **Evidence it matters:** [issue #195](https://github.com/slawekniewiadomski/sew-craft/issues/195)
  asks plainly for a forest-green primary. This is the fifth accent decision
  (#26 green → #188 blue → #191 orange → here), so the spec records exact
  previous and new values for a mechanical revert.
- **Constraint:** the brand color is consumed only through theme tokens. A grep
  of `frontend/` for `0.553 0.195 38.402` and `#c2410c` finds only `main.css`
  and the token test; no component, `index.html`, meta tag or export hard-codes
  the brand literal.

## Proposed Solution

| Token                  | Today (orange-700)            | Proposed (green-900)           | Tailwind name |
| ---------------------- | ----------------------------- | ------------------------------ | ------------- |
| `--primary`            | `oklch(0.553 0.195 38.402)`   | `oklch(0.393 0.095 152.535)`   | green-900     |
| `--ring`               | `oklch(0.553 0.195 38.402)`   | `oklch(0.393 0.095 152.535)`   | green-900     |
| `--primary-foreground` | `oklch(0.985 0 0)`            | unchanged                      | near-white    |

Decisions:

1. **D1 — Shade: Tailwind green-900 (`#14532d`).** Chosen by the maintainer from
   a rendered side-by-side comparison of three candidates on the app's real
   surfaces (active ribbon tool, default button, selected piece with corner
   handles, focused input). It is the palette's deepest forest green and the
   only candidate that reads unequivocally as "forest" at 9.1:1 with a white
   label.
2. **D2 — Focus ring: `--ring` moves with `--primary`.** One accent, no
   leftover orange focus outline. Matches every earlier accent change.
3. **D3 — Scope: brand tokens only.** `--dimension-reference`,
   `--dimension-derived`, `--dimension-formula`, `--annotation`, `--mark`,
   `PIECE_COLORS` and the export-layer colors keep their values.

Why this shade:

- White on `#14532d` is **~9.1:1**, comfortably WCAG AA and AAA for normal
  text. It removes the AA caveat the orange-700 (5.18:1) and the earlier
  green-600 (3.3:1) specs had to carry.
- Tailwind green-900 is the "forest" weight — dark, low-chroma, no yellow
  shift — and sits inside the same palette tier vocabulary as the blue-700 and
  orange-700 revisions before it.
- Its hue (152) is far from the amber cut-dimension hue (49) and the blue
  reference-dimension hue (264), so a green selection does not read as a
  dimension signal.

No component, test-id or behavior changes. `@theme inline` in `main.css` already
maps `--color-primary` and `--color-ring` to these tokens, so every utility
updates at once.

### Alternatives considered

| Alternative | Why it lost |
| --- | --- |
| Tailwind green-800 (`oklch(0.448 0.119 151.328)` / `#166534`) | 7.1:1 and a credible forest tone, but the maintainer preferred the deeper, more saturated weight of 900 (D1). One-line revert if 800 is wanted later. |
| CSS `forestgreen` (`#228b22`) | Literal name, but 4.4:1 with white labels — just below AA normal text — and outside the Tailwind palette the theme is built on. |
| Keep orange-700 and close the issue | Contradicts the explicit request in #195. |
| Change only `--primary`, leave `--ring` orange | Two competing accents and an orange focus ring around green controls. |
| Also re-tint `--dimension-reference` / selection-adjacent tokens | Rejected as scope (D3); those are semantic dimension and layer colors, not brand tokens, and changing them alters canvas meaning. |
| Override colors per component | Bypasses the semantic token layer; `main.css` is the single source of truth. |

## Architecture

```mermaid
flowchart LR
  T["frontend/src/assets/main.css<br/>:root tokens<br/>--primary / --ring"] --> M["@theme inline<br/>--color-primary / --color-ring"]
  M --> U["Semantic utilities<br/>bg-primary, text-primary,<br/>fill-primary, stroke-primary,<br/>ring-ring"]
  U --> B["Button default variant"]
  U --> R["EditorRibbon active tool"]
  U --> S["EditorSidebar resize handle"]
  U --> C["PatternCanvas selection + preview"]
  U --> F["Login / Register / Projects<br/>global focus rings"]
```

- **Single source of truth:** `frontend/src/assets/main.css`. The `:root` block
  holds raw OKLCH values; `@theme inline` exposes them to Tailwind v4; components
  never name a raw brand color.
- **No logic layer changes.** `@sewcraft/geometry`, the command bus, the API and
  the database are untouched.
- **No dark theme exists**, so there is no second token block to mirror.

## API Contracts

None. No command, endpoint, event, payload or exported document shape changes.

## UI/UX

Primary-colored surfaces affected (all inherit the token automatically):

- Default `Button` background and its white label
  (`frontend/src/components/ui/button/variants.ts`).
- Active ribbon tool/constraint background and selected canvas entities
  (`EditorRibbon.vue`, `PatternCanvas.vue` and the canvas overlay layers).
- Picked and selected points (`fill-primary`), selected entity stroke
  (`text-primary`), preview and marquee strokes.
- Sidebar resize handle while dragging (`bg-primary`).
- Focus rings on inputs and buttons (`ring-ring`), including the project search
  field, auth forms and the settings dialog.

- **Foreground:** `--primary-foreground` stays near-white; on green-900 the
  contrast is approximately **9.1:1**, meeting WCAG AA and AAA for normal text.
- **Weight shift:** the new accent is considerably darker than the orange-700 it
  replaces (relative luminance 0.393 vs 0.553 in OKLCH lightness). Active-tool
  chrome and selection handles read as a deep, near-black green; the browser
  verification pass must confirm they are still distinguishable from the
  `--foreground` text color and the canvas border.
- **Focus visibility:** the ring changes with the primary, so it stays a strong
  accent against the light background.
- **No layout change:** only hue/chroma change; sizes, spacing and typography are
  untouched.

## Edge Cases & Failure Scenarios

- **Stale worktree base (the real trap):** the merged orange-700 lives on
  `origin/develop`. If the implementation worktree was cut from a local
  `develop` that is behind, `--primary` may still be blue-700 or green-600.
  Confirm the file shows `oklch(0.553 0.195 38.402)` before editing; otherwise
  reset the branch to `origin/develop` first.
- **Stale built CSS:** Vite/Tailwind may serve a cached bundle. Restart the dev
  server or hard-refresh, and confirm the production build contains the new
  value.
- **Ring left behind:** changing `--primary` but not `--ring` would leave orange
  focus outlines. Both change in the same commit and the test asserts both.
- **Token test drift:** `frontend/tests/assets/main.test.ts` asserts orange-700
  for `--primary`/`--ring`. Update it in the same commit.
- **Do not assert the whole stylesheet lacks green.** After this change the
  brand is green; only assert that the *orange-700 literal* is gone and that
  `--dimension-reference` still holds blue-700.
- **Missed old value:** grep for `0.553 0.195 38.402` and `#c2410c` after the
  change — no occurrence may remain in `frontend/src`.
- **Selection vs reference dimension:** `--dimension-reference` is blue-700,
  which has a similar lightness to green-900. Verify a selected entity next to a
  reference dimension on the canvas; they differ strongly in hue and must stay
  distinguishable. If they do not, that is a separate follow-up (D3).
- **Export colors stay as they are:** `SEAM_ALLOWANCE_COLOR` and `FOLD_COLOR` in
  `packages/geometry/src/export.ts` are export-layer semantics, not brand tokens.
- **Stored piece colors stay as chosen:** `PIECE_COLORS` in
  `frontend/src/lib/tabs.ts` is per-piece stored data, not a theme token.
- **Color-blind users:** primary is never the only signal — active tools carry
  `aria-pressed`, selected entities are outlined, and buttons have labels.

## Risks & Impact Review

- **Blast radius:** one CSS file, two values, one test file. No runtime logic,
  data or contract.
- **Reversibility:** `git revert` restores orange-700; exact previous and new
  values are recorded here, so either direction is mechanical.
- **Visual risk:** the accent appears in many places at once, so a wrong value is
  immediately visible. The darker shade is the main risk: at 0.393 OKLCH
  lightness it is close to body text, so verification includes a contrast check
  against surrounding chrome.
- **Test impact:** only the token test asserts a concrete color; component tests
  assert semantic classes (`bg-primary`, `fill-primary`), which remain valid.
- **Protected surfaces:** none — no pattern schema, command spec or API change
  (`BACKWARD_COMPATIBILITY.md` untouched).

## Acceptance criteria

- [x] `--primary` in `frontend/src/assets/main.css` is
      `oklch(0.393 0.095 152.535)` (green-900), replacing orange-700, with the
      adjacent comment updated to describe the new shade.
- [x] `--ring` uses the same green value.
- [x] `--primary-foreground` remains `oklch(0.985 0 0)`.
- [x] `frontend/tests/assets/main.test.ts` asserts green-900 for `--primary` and
      `--ring`, keeps the foreground and `--dimension-reference` assertions, and
      asserts the orange-700 literal is absent from the stylesheet.
- [x] `--dimension-reference`, `--dimension-derived`, `--dimension-formula`,
      `--annotation`, `--mark`, `PIECE_COLORS`, `SEAM_ALLOWANCE_COLOR` and
      `FOLD_COLOR` are unchanged.
- [x] Default buttons, the active ribbon tool, selected canvas points/entities,
      the sidebar resize handle and focus rings render forest green in a browser.
- [x] `npm run test:coverage` stays at **100 %** for statements, branches,
      functions and lines; `format`, `typecheck`, `lint`, `format:check` and
      `build` are green, and the backend gate still passes.

## Test cases

Automated — update `frontend/tests/assets/main.test.ts` (reads
`src/assets/main.css`):

1. **Primary is forest green** — parse the `:root` block and assert `--primary`
   is `oklch(0.393 0.095 152.535)`.
2. **Ring matches primary** — assert `--ring` is the same green-900 value.
3. **Foreground unchanged** — assert `--primary-foreground` is
   `oklch(0.985 0 0)`.
4. **Reference-dimension blue is untouched** — assert `--dimension-reference` is
   still `oklch(0.488 0.243 264.376)`.
5. **Old orange brand value absent** — assert the stylesheet does not contain
   `oklch(0.553 0.195 38.402)`.

Existing suites (must stay green, no edits expected):

6. `Button` / `buttonVariants` — semantic `bg-primary` classes still resolve.
7. `EditorRibbon.test.ts` — active tool/constraint still uses `bg-primary`.
8. `PatternCanvas.test.ts` — selected/picked points still use `fill-primary`;
   selected entities and previews use `text-primary` / `stroke-primary`.
9. `EditorSidebar.test.ts` — resize handle still uses `bg-primary`.
10. Projects/auth focus-ring behavior — `ring-ring` utility still present.

Manual / build verification:

11. `npm run build`, confirm the built CSS carries the green-900 value for
    `--primary`/`--ring`, and contains no orange brand value.
12. Browser pass: default button, ribbon with an active tool, a selected canvas
    point/entity, a focused input — all forest green; compare a cut dimension's
    amber and a reference dimension's blue next to the selection, and check the
    accent against surrounding text.
13. Backend gate still runs: Pest with `--coverage --min=100` and Pint.

## Out of scope

- Recoloring `--dimension-reference`, `--dimension-derived`,
  `--dimension-formula`, `--annotation` or `--mark`.
- Recoloring `PIECE_COLORS` or the export-layer colors (`SEAM_ALLOWANCE_COLOR`,
  `FOLD_COLOR`).
- Adding a dark theme, a palette overhaul, user-configurable themes or brand-color
  settings.
- Component redesigns, spacing/typography changes, or accessibility work beyond
  the token swap.
- Pinpointing an exact non-Tailwind "forest green" hex; D1 fixes green-900.

## Phasing

- **Phase 1 — Token change.** Update `--primary` and `--ring` in `main.css`;
  update the token regression test; run the frontend gate.
- **Phase 2 — Verification.** Build the production bundle, grep for the green
  value and the absence of orange, confirm the affected surfaces in a browser.
  Mark this spec `Status: implemented` when the implementation PR lands.

## Implementation Plan

0. Confirm the base: `--primary` is orange-700 (`oklch(0.553 0.195 38.402)`). If
   it is blue-700 or green-600, the worktree is stale — reset the branch to
   `origin/develop` before editing.
1. Edit `frontend/src/assets/main.css`: set both `--primary` and `--ring` to
   `oklch(0.393 0.095 152.535)` and update the `--primary` comment to name
   green-900 / `#14532d` and its ~9.1:1 contrast. Do not touch any other token.
2. Update `frontend/tests/assets/main.test.ts`: replace the orange constant with
   green-900, rename the primary/ring cases, keep the foreground and
   `--dimension-reference` assertions, and replace the green-600-absence case
   with an orange-700-absence case. Read values from the `:root` block.
3. Run `npm run format`, then `npm run typecheck`, `npm run lint`,
   `npm run format:check`, `npm run test:coverage`, `npm run build`.
4. Run the unchanged backend gate (Pest 100 % coverage + Pint).
5. Verify in a browser and attach before/after screenshots if a test environment
   is available; check selection vs reference dimension and accent vs text.
6. Tick the acceptance criteria, set `Status: implemented`, and note the
   green-900 value in the implementation PR so it can be reverted mechanically.

## Checks

```bash
npm run format
npm run typecheck
npm run lint
npm run format:check
npm run test:coverage
npm run build
```

Backend code is untouched, but the repository gate still applies:

```bash
docker compose run --rm --no-deps -e DB_CONNECTION=sqlite -e DB_DATABASE=:memory: \
  app sh -c "composer install --no-interaction && php artisan test --coverage --min=100"
docker compose run --rm --no-deps app sh -c "composer install --no-interaction && vendor/bin/pint"
```

## Files

- `frontend/src/assets/main.css` — change `--primary` and `--ring`
- `frontend/tests/assets/main.test.ts` — update the token regression test
- `.ai/specs/2026-11-29-primary-color-forest-green.md` — this spec, committed as
  the first commit by the implementation run



# Change primary color to deep orange

Status: **proposed** — awaiting approval on the Spec-Ready column. The shade,
focus-ring behavior and scope are settled below; see Open Questions for the one
decision a reviewer may want to revisit.

Implements: [#191 — Change primary color to deep orange](https://github.com/slawekniewiadomski/sew-craft/issues/191)
Supersedes: the brand-color decision of
[`2026-11-29-primary-color-deep-blue.md`](2026-11-29-primary-color-deep-blue.md)
(PR #190, blue-700). That spec's structure and test approach are reused; its
tokens no longer apply after this change.

## Problem

Original issue #191 body was empty; the request is the title verbatim:

> Change primary color to deep orange

## TLDR

The app's single brand accent is currently Tailwind **blue-700** (`#1d4ed8`),
shipped in PR #190 for issue #188. Issue #191 asks for it to be **deep orange**.

Proposed: set `--primary` and `--ring` in `frontend/src/assets/main.css` to
Tailwind **orange-700** (`oklch(0.553 0.195 38.402)` / `#c2410c`), keep
`--primary-foreground` near-white, and update the existing token regression test.
Components already consume only the semantic tokens, so this is a two-line
stylesheet change plus test edits — no component, API, command, geometry or
database changes.

## Problem Statement

- **Who needs it:** the maker drafting a pattern in the editor. The primary color
  is the app's single accent: the default action, the active tool, the current
  selection and keyboard focus.
- **What happens today:** on `origin/develop` (`d52e998`, the merge of PR #190)
  `frontend/src/assets/main.css` sets `--primary` and `--ring` to
  `oklch(0.488 0.243 264.376)` (blue-700). The token regression test
  `frontend/tests/assets/main.test.ts` asserts that value and asserts green-600 is
  absent.
- **Evidence it matters:** [issue #191](https://github.com/slawekniewiadomski/sew-craft/issues/191)
  asks plainly for a deep-orange primary. It follows #188 (deep blue), which
  replaced green; the accent has now changed three times, so this spec records the
  previous and new values for a mechanical revert.
- **Constraint:** the brand color is consumed only through theme tokens. A grep of
  `frontend/src` finds no hard-coded brand literal outside `main.css`; other warm
  colors are semantic layer tokens (see Out of scope).

## Proposed Solution

| Token                  | Today (blue-700)              | Proposed (orange-700)         | Tailwind name |
| ---------------------- | ----------------------------- | ----------------------------- | ------------- |
| `--primary`            | `oklch(0.488 0.243 264.376)`  | `oklch(0.553 0.195 38.402)`   | orange-700    |
| `--ring`               | `oklch(0.488 0.243 264.376)`  | `oklch(0.553 0.195 38.402)`   | orange-700    |
| `--primary-foreground` | `oklch(0.985 0 0)`            | unchanged                     | near-white    |

Decisions:

1. **Shade — Tailwind orange-700 (`#c2410c`).** It is the "deep orange" tier of
   the Tailwind palette the project already uses, and the same 700 tier chosen
   for the existing blue. White on `#c2410c` is **5.18:1**, above the WCAG AA
   4.5:1 normal-text target. Orange-600 (`#ea580c`, 3.56:1) and Material Deep
   Orange 500 (`#ff5722`, 3.16:1) both fail AA for the small button labels.
2. **Focus ring — `--ring` moves with `--primary`.** One accent, no leftover blue
   focus outline. This matches the green and blue changes before it.
3. **Scope — brand tokens only.** `--dimension-reference` (currently exactly
   blue-700), `--dimension-derived`, the stored piece palette and export colors
   keep their values.

Why this shade:

- It keeps the mid-dark weight of the blue-700 it replaces, so buttons and active
  tools read with the same emphasis.
- It passes AA for normal text with white labels, unlike the lighter oranges.
- Keeping `--ring` in sync preserves the existing focus-ring treatment; leaving it
  blue would strand a blue accent on every focused control.

No component, test-id or behavior changes. `@theme inline` in `main.css` already
maps `--color-primary` and `--color-ring` to these tokens, so every utility
updates at once.

### Alternatives considered

| Alternative | Why it lost |
| --- | --- |
| Tailwind orange-600 (`oklch(0.646 0.222 41.116)` / `#ea580c`) | Brighter, but only 3.56:1 with white labels — fails AA normal text. |
| Material Design Deep Orange 500 (`#ff5722`) | Literal "deep orange" name, but 3.16:1 with white; also outside the Tailwind palette the theme is built on. |
| Tailwind orange-800 (`oklch(0.47 0.157 37.304)` / `#9a3412`) | Higher contrast (~7:1) but reads brown and heavier than the requested hint of orange. |
| Change only `--primary`, leave `--ring` blue | Two competing accents and a blue focus ring around orange controls. |
| Re-tint `--dimension-reference` (blue-700) or `--dimension-derived` (amber-700) at the same time | Out of the approved scope; both are semantic dimension colors, not brand tokens, and changing them alters meaning on the canvas. |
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

- **Foreground:** `--primary-foreground` stays near-white; on orange-700 the
  contrast is approximately **5.18:1**, meeting WCAG AA for normal text.
- **Focus visibility:** the ring changes with the primary, so it stays a strong
  accent against the light background.
- **No layout change:** only hue/chroma change; sizes, spacing and typography are
  untouched.
- **Warm-hue adjacency:** `--dimension-derived` (amber-700, hue 49) and the new
  primary (orange-700, hue 38) are neighbouring warm hues. They differ in
  lightness/saturation and in form — dimension labels are thin text and witness
  lines, while the primary fills buttons, active-tool chrome and selection
  handles. Verification includes a canvas with a cut dimension next to a
  selection; if the two still read as one signal, adjusting
  `--dimension-derived` is a separate follow-up, not part of this change.

## Edge Cases & Failure Scenarios

- **Stale worktree base (the real trap):** the merged blue-700 lives on
  `origin/develop` (PR #190). If the implementation worktree was cut from a local
  `develop` that is behind, `--primary` is still green-600. Confirm the file shows
  `oklch(0.488 0.243 264.376)` before editing; otherwise reset the branch to
  `origin/develop` first.
- **Stale built CSS:** Vite/Tailwind may serve a cached bundle. Restart the dev
  server or hard-refresh, and confirm the production build contains the new value.
- **Ring left behind:** changing `--primary` but not `--ring` would leave blue focus
  outlines. Both change in the same commit and the test asserts both.
- **Token test drift:** `frontend/tests/assets/main.test.ts` asserts blue-700 for
  `--primary`/`--ring` and green-600 absent. Update it in the same commit.
- **Do not assert the whole stylesheet lacks blue-700.** `--dimension-reference` is
  exactly blue-700 and must keep it; a stylesheet-wide absence assertion would
  fail. Assert the `:root` values of `--primary` and `--ring` instead.
- **Missed old value:** grep for `0.488 0.243 264.376` after the change — the only
  remaining occurrence must be `--dimension-reference`.
- **Export colors stay as they are:** `SEAM_ALLOWANCE_COLOR` and `FOLD_COLOR` in
  `packages/geometry/src/export.ts` are export-layer semantics, not brand tokens.
- **Stored piece colors stay as chosen:** `PIECE_COLORS` in
  `frontend/src/lib/tabs.ts` is per-piece stored data, not a theme token.
- **Color-blind users:** primary is never the only signal — active tools carry
  `aria-pressed`, selected entities are outlined, and buttons have labels.

## Risks & Impact Review

- **Blast radius:** one CSS file, two values, one test file. No runtime logic, data
  or contract.
- **Reversibility:** `git revert` restores blue-700; exact previous and new values
  are recorded here, so either direction is mechanical.
- **Visual risk:** the accent appears in many places at once, so a wrong value is
  immediately visible. Verification includes a browser pass across the affected
  surfaces and the warm-hue adjacency check above.
- **Test impact:** only the token test asserts a concrete color; component tests
  assert semantic classes (`bg-primary`, `fill-primary`), which remain valid.
- **Protected surfaces:** none — no pattern schema, command spec or API change
  (`BACKWARD_COMPATIBILITY.md` untouched).

## Acceptance criteria

- [ ] `--primary` in `frontend/src/assets/main.css` is
      `oklch(0.553 0.195 38.402)` (orange-700), replacing blue-700.
- [ ] `--ring` uses the same orange value.
- [ ] `--primary-foreground` remains `oklch(0.985 0 0)`.
- [ ] `frontend/tests/assets/main.test.ts` asserts orange-700 for `--primary` and
      `--ring`, keeps the foreground assertion, and no longer asserts blue-700 as
      the brand value — without asserting blue-700 is absent from the stylesheet
      (it stays on `--dimension-reference`).
- [ ] `--dimension-reference`, `--dimension-derived`, `PIECE_COLORS`,
      `SEAM_ALLOWANCE_COLOR` and `FOLD_COLOR` are unchanged.
- [ ] Default buttons, the active ribbon tool, selected canvas points/entities, the
      sidebar resize handle and focus rings render deep orange in a browser.
- [ ] `npm run test:coverage` stays at **100 %** for statements, branches,
      functions and lines; `format`, `typecheck`, `lint`, `format:check` and
      `build` are green, and the backend gate still passes.

## Test cases

Automated — update `frontend/tests/assets/main.test.ts` (reads
`src/assets/main.css`):

1. **Primary is deep orange** — parse the `:root` block and assert `--primary` is
   `oklch(0.553 0.195 38.402)`.
2. **Ring matches primary** — assert `--ring` is the same orange value.
3. **Foreground unchanged** — assert `--primary-foreground` is
   `oklch(0.985 0 0)`.
4. **Reference-dimension blue is untouched** — assert `--dimension-reference` is
   still `oklch(0.488 0.243 264.376)`.
5. **Green brand value absent** — assert the stylesheet does not contain green-600
   (`oklch(0.627 0.194 149.214)`), as the deep-blue spec already did.

Existing suites (must stay green, no edits expected):

6. `Button` / `buttonVariants` — semantic `bg-primary` classes still resolve.
7. `EditorRibbon.test.ts` — active tool/constraint still uses `bg-primary`.
8. `PatternCanvas.test.ts` — selected/picked points still use `fill-primary`;
   selected entities and previews use `text-primary` / `stroke-primary`.
9. `EditorSidebar.test.ts` — resize handle still uses `bg-primary`.
10. Projects/auth focus-ring behavior — `ring-ring` utility still present.

Manual / build verification:

11. `npm run build`, confirm the built CSS carries the orange value for
    `--primary`/`--ring`, and no blue brand value remains.
12. Browser pass: default button, ribbon with an active tool, a selected canvas
    point/entity, a focused input — all orange; compare a cut dimension's amber
    next to the selection.
13. Backend gate still runs: Pest with `--coverage --min=100` and Pint.

## Out of scope

- Changing `--dimension-reference` (blue-700) or `--dimension-derived`
  (amber-700), even though they sit near the new hue.
- Recoloring `PIECE_COLORS` or the export-layer colors (`SEAM_ALLOWANCE_COLOR`,
  `FOLD_COLOR`).
- Adding a dark theme, a palette overhaul, user-configurable themes or brand-color
  settings.
- Component redesigns, spacing/typography changes, or accessibility work beyond
  the token swap.

## Open Questions

- **Orange-700 vs a darker orange-800.** AA is met by both; 700 keeps the weight
  of the accent it replaces, 800 raises contrast further but reads browner. If a
  reviewer prefers 800, it is a one-line change to
  `oklch(0.47 0.157 37.304)` in the same spec.

## Phasing

- **Phase 1 — Token change.** Update `--primary` and `--ring` in `main.css`;
  update the token regression test; run the frontend gate.
- **Phase 2 — Verification.** Build the production bundle, grep for the orange
  value and remaining blue reference, confirm the affected surfaces in a browser.
  Mark this spec `Status: implemented` when the implementation PR lands.

## Implementation Plan

0. Confirm the base: `--primary` is blue-700 (`oklch(0.488 0.243 264.376)`). If it
   is green-600, the worktree is stale — reset the branch to `origin/develop`
   before editing.
1. Edit `frontend/src/assets/main.css`: set both `--primary` and `--ring` to
   `oklch(0.553 0.195 38.402)`. Do not touch any other token.
2. Update `frontend/tests/assets/main.test.ts`: replace the blue constant with
   orange-700, rename the primary/ring cases, keep the foreground assertion, add
   the `--dimension-reference` assertion, and keep green-600 absent. Read values
   from the `:root` block.
3. Run `npm run format`, then `npm run typecheck`, `npm run lint`,
   `npm run format:check`, `npm run test:coverage`, `npm run build`.
4. Run the unchanged backend gate (Pest 100 % coverage + Pint).
5. Verify in a browser and attach before/after screenshots if a test environment
   is available.
6. Tick the acceptance criteria, set `Status: implemented`, and note the orange
   value in the implementation PR so it can be reverted mechanically.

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
- `.ai/specs/<YYYY-MM-DD>-primary-color-deep-orange.md` — this spec, committed as
  the first commit by the implementation run


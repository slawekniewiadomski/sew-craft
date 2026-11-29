# Primary color: deep blue

Status: **implemented** — landed in the implementation PR that closes
[#188](https://github.com/slawekniewiadomski/sew-craft/issues/188); the blue-700
value can be reverted mechanically to green-600.

Implements: [#188 — Change primary color to deep blue](https://github.com/slawekniewiadomski/sew-craft/issues/188)
Supersedes: the brand-color decision of
[`2026-10-19-primary-color-green.md`](2026-10-19-primary-color-green.md) — that
spec's green tokens no longer apply after this change; its structure and test
approach are reused.

## 📝 TLDR

Who needs this: every maker using SewCraft, who sees the brand color on primary
buttons, the active ribbon tool, selected canvas entities and focus rings. Today
the accent is Tailwind green-600; issue #188 asks to change the primary color to
**deep blue**.

Proposed: set `--primary` and `--ring` in `frontend/src/assets/main.css` to
Tailwind **blue-700** (`oklch(0.488 0.243 264.376)` / `#1d4ed8`), leave
`--primary-foreground` near-white, and update the existing token regression test
to assert the new value. Components already consume only the semantic tokens, so
this is a two-line stylesheet change plus test edits — no component, API,
command, geometry or database changes.

## 📝 Problem Statement

- **Who needs it:** the maker drafting a pattern in the editor. The primary color
  is the app's single accent: it marks the default action, the active tool, the
  current selection and keyboard focus.
- **What happens today:** `frontend/src/assets/main.css:8` sets
  `--primary: oklch(0.627 0.194 149.214)` (Tailwind green-600) and line 31 sets
  `--ring` to the same green. Those values were restored in PR #27 (spec and
  implementation shipped together) in response to issue #26.
- **Evidence it matters:** [issue #188](https://github.com/slawekniewiadomski/sew-craft/issues/188)
  states plainly: "Change primary color to deep blue." The decision reverses the
  green brand direction; the exact shade, ring behavior and scope were settled
  with the maintainer before drafting (see below).
- **Constraint:** brand color is consumed only through theme tokens. A grep of
  `frontend/src` finds no hard-coded brand literals outside `main.css`; the other
  blues are intentional non-brand values (see Out of scope).

## 📝 Proposed Solution

| Token                  | Today (green-600)             | Proposed (blue-700)           | Tailwind name |
| ---------------------- | ----------------------------- | ----------------------------- | ------------- |
| `--primary`            | `oklch(0.627 0.194 149.214)`  | `oklch(0.488 0.243 264.376)`  | blue-700      |
| `--ring`               | `oklch(0.627 0.194 149.214)`  | `oklch(0.488 0.243 264.376)`  | blue-700      |
| `--primary-foreground` | `oklch(0.985 0 0)`            | unchanged                     | near-white    |

Decisions taken with the maintainer in the spec session:

1. **Shade** — Tailwind blue-700 (`#1d4ed8`), the standard "deep blue" on the
   same palette tier (700) as the existing reference-dimension blue.
2. **Focus ring** — `--ring` moves with `--primary`, so there is one accent and
   no leftover green focus outline.
3. **Scope** — brand tokens only. `--dimension-reference`, the stored piece
   palette and export colors keep their current values.

Why this shade:

- Blue-700 is a saturated, unmistakably deep blue and keeps the mid-dark weight
  of the green-600 it replaces, so buttons and active tools read with the same
  emphasis.
- White on `#1d4ed8` is approximately **6.7:1**, comfortably above the WCAG AA
  4.5:1 normal-text target — a contrast improvement over green-600 (~3.3:1).
- Keeping `--ring` in sync preserves the existing focus-ring treatment; leaving
  it green would strand a green accent on every focused control.

No component, test-id or behavior changes. `@theme inline` in `main.css` already
maps `--color-primary` and `--color-ring` to these tokens, so every utility
updates at once.

### Alternatives considered

| Alternative | Why it lost |
| --- | --- |
| Tailwind blue-800 (`oklch(0.424 0.199 265.638)`) | Deeper and higher contrast, but heavier than the requested "deep blue" and a darker step than the current accent weight; not selected. |
| Tailwind blue-900 (`oklch(0.379 0.146 265.522)`) | Reads as navy and shifts the app's overall tone; more than the request needs. |
| Go back to the pre-PR-#25 blue-600 (`oklch(0.546 0.245 262.881)`) | The issue asks for *deep* blue, and blue-600 was already rejected once; it is the shade this change moves away from. |
| Change only `--primary`, leave `--ring` green | Produces two competing accents and a green focus ring around blue controls. |
| Re-tint `--dimension-reference` at the same time | Out of the approved scope; borders a design-system pass and changes dimension-label semantics. |
| Override colors per component | Bypasses the semantic token layer and spreads one value across many files; `main.css` is the single source of truth. |

## 📝 Architecture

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

## 📝 API Contracts

None. No command, endpoint, event, payload or exported document shape changes.

## 📝 UI/UX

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

Visual target:

```text
Before (green-600)               After (blue-700)
┌──────────────┐                 ┌──────────────┐
│   Download   │  green fill     │   Download   │  deep-blue fill
└──────────────┘                 └──────────────┘
  focus ring: green               focus ring: deep blue
```

- **Foreground:** `--primary-foreground` stays near-white. On blue-700 the
  contrast is approximately **6.7:1**, meeting WCAG AA for normal text — the
  white button label becomes *more* legible than it is on green-600.
- **Focus visibility:** the ring changes with the primary, so the focus ring
  remains a strong accent against the light background.
- **No layout change:** only hue/chroma change; sizes, spacing and typography are
  untouched.
- **Reference dimensions share the hue:** `--dimension-reference` is already
  exactly blue-700, so dimension labels and the brand accent now match. They
  remain distinguishable by context and form (small dimension text and witness
  lines versus filled buttons, active-tool chrome and selection handles); this
  was accepted as part of the "brand tokens only" scope.

## 📝 Edge Cases & Failure Scenarios

- **Stale built CSS:** Vite/Tailwind may serve a cached bundle during local
  development. After the change, restart the dev server or hard-refresh, and
  verify the production build contains the new value.
- **Missed old value:** any hard-coded green brand literal would not follow the
  token. A repository grep for `0.627 0.194 149.214` is part of verification;
  today only `main.css` and the token test contain it.
- **Ring left behind:** changing `--primary` but not `--ring` would leave green
  focus outlines. Both are changed in the same commit and asserted by the test.
- **Token test drift:** `frontend/tests/assets/main.test.ts` currently asserts
  green-600 for `--primary`/`--ring` and forbids blue-600. It must be updated in
  the same commit, or the suite correctly fails.
- **Duplicate value in the stylesheet:** blue-700 appears twice after the change
  (`--primary` and `--dimension-reference`). The regression test must read token
  values from the `:root` block, not count raw occurrences.
- **Export colors stay blue:** `SEAM_ALLOWANCE_COLOR` and `FOLD_COLOR` in
  `packages/geometry/src/export.ts` are export-layer semantics, not brand
  tokens. Leave them untouched; changing them would alter exported SVG/DXF.
- **Stored piece colors stay as chosen:** `PIECE_COLORS` in
  `frontend/src/lib/tabs.ts` (`#2563eb` first) is stored per-piece data, not a
  theme token; it must not shift with the theme.
- **Color-blind users:** primary is never the only signal — active tools also
  carry `aria-pressed`, selected entities are outlined, and buttons have labels.
  The hue change does not remove those affordances.

## 📝 Risks & Impact Review

- **Blast radius:** one CSS file, two values, one test file. No runtime logic,
  data or contract.
- **Reversibility:** `git revert` restores green; the spec records the exact
  previous and new values, so either direction is mechanical.
- **Visual risk:** the accent appears in many places at once, so a wrong value is
  immediately visible in the editor. Verification includes a browser pass across
  the affected surfaces.
- **Test impact:** no existing test asserts a concrete color except the token
  test, which is updated here; component tests assert semantic classes
  (`bg-primary`, `fill-primary`), which remain valid.
- **Protected surfaces:** none — no pattern schema, command spec or API change
  (`BACKWARD_COMPATIBILITY.md` untouched).

## 📋 Acceptance criteria

- [x] `--primary` in `frontend/src/assets/main.css` is
      `oklch(0.488 0.243 264.376)` (blue-700), replacing the green value.
- [x] `--ring` uses the same blue value, so focus rings are deep blue.
- [x] `--primary-foreground` remains `oklch(0.985 0 0)`.
- [x] `frontend/tests/assets/main.test.ts` asserts the blue-700 value for
      `--primary` and `--ring`, keeps the foreground assertion, and no longer
      asserts green-600 as the brand value (green must be absent instead).
- [x] Default buttons, the active ribbon tool, selected canvas points/entities,
      the sidebar resize handle and focus rings render deep blue in a browser.
- [x] `--dimension-reference`, `PIECE_COLORS`, `SEAM_ALLOWANCE_COLOR` and
      `FOLD_COLOR` are unchanged.
- [x] `npm run test:coverage` stays at **100 %** for statements, branches,
      functions and lines; `format`, `typecheck`, `lint`, `format:check` and
      `build` are green, and the backend gate still passes.

## 🧪 Test cases

Automated — update `frontend/tests/assets/main.test.ts` (token regression test,
reads `src/assets/main.css`):

1. **Primary is deep blue** — parse the `:root` block and assert `--primary` is
   `oklch(0.488 0.243 264.376)`.
2. **Ring matches primary** — assert `--ring` is the same blue value (guards the
   "changed one, forgot the other" failure).
3. **Foreground unchanged** — assert `--primary-foreground` is
   `oklch(0.985 0 0)`.
4. **Green brand value is gone** — assert the stylesheet does not contain
   `oklch(0.627 0.194 149.214)`.

Existing suites (must stay green, no edits expected):

5. `Button` / `buttonVariants` tests — semantic `bg-primary` classes still
   resolve.
6. `EditorRibbon.test.ts` — active tool/constraint still uses `bg-primary`; all
   testids and emits unchanged.
7. `PatternCanvas.test.ts` — selected/picked points still use `fill-primary`;
   selected entities and previews still use `text-primary` / `stroke-primary`.
8. `EditorSidebar.test.ts` — resize handle still uses `bg-primary`.
9. `ProjectsView` / auth form focus-ring behavior — `ring-ring` utility still
   present.

Manual / build verification:

10. `npm run build`, then confirm the built CSS contains the blue-700 value for
    `--primary`/`--ring` and contains no green-600 brand value.
11. Browser pass in the running editor: capture a default button, the ribbon with
    an active tool, a selected canvas point/entity, and a focused input; all
    accents are deep blue and the focus ring is visible.
12. Backend gate is unchanged but still runs: Pest with `--coverage --min=100`
    and Pint.

## Out of scope

- Changing `--dimension-reference`, even though it shares blue-700 with the new
  primary.
- Recoloring the stored piece palette (`PIECE_COLORS`) or export-layer colors
  (`SEAM_ALLOWANCE_COLOR`, `FOLD_COLOR`).
- Adding a dark theme, a palette overhaul, user-configurable themes or brand-color
  settings.
- Component redesigns, spacing/typography changes, or accessibility work beyond
  the token swap.

## 📋 Phasing

- **Phase 1 — Token change.** Update `--primary` and `--ring` in `main.css`;
  update the token regression test; run the frontend gate.
- **Phase 2 — Verification.** Build the production bundle, grep for the blue value
  and absence of green, and confirm the affected surfaces in a browser. No
  documentation contract changes are expected; mark this spec `Status:
  implemented` when the implementation PR lands.

## 📋 Implementation Plan

1. Edit `frontend/src/assets/main.css`: replace both
   `oklch(0.627 0.194 149.214)` values (`--primary` and `--ring`) with
   `oklch(0.488 0.243 264.376)`. Do not touch any other token.
2. Update `frontend/tests/assets/main.test.ts`: replace the green constant with
   blue-700, rename the two primary/ring cases, keep the foreground assertion,
   and assert that green-600 is absent. Read token values from the `:root` block
   so the duplicated `--dimension-reference` value does not matter.
3. Run `npm run format`, then `npm run typecheck`, `npm run lint`,
   `npm run format:check`, `npm run test:coverage`, `npm run build`.
4. Run the unchanged backend gate (Pest 100 % coverage + Pint).
5. Verify in a browser and attach before/after screenshots if a test environment
   is available.
6. Tick the acceptance criteria, set `Status: implemented`, and note the blue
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
- `.ai/specs/2026-11-29-primary-color-deep-blue.md` (this spec)

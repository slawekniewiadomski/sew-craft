# Bigger point grips at line ends

Status: **proposed** — the size calls below were settled with the maintainer in the spec session; the spec and its implementation ship together on one PR (AGENTS.md feature route).

Implements: [#192 — line handles a little bigger](https://github.com/slawekniewiadomski/sew-craft/issues/192)

Target spec file: `.ai/specs/2026-11-29-line-handle-grips.md` (added by the implementation PR).

## Problem

> Line handles should be a little bigger

- **Who needs it:** the maker drafting or editing a pattern on the canvas, who grabs the endpoint of a line to select it, move it, dimension it or snap to it.
- **What happens today:** every authored point renders as a filled circle of radius **4 mm** in world units (`CanvasPointLayers.vue:41`). A selected point adds a primary ring of radius **7 mm** with a 1.5 stroke (`CanvasPointLayers.vue:78`). Both live inside the zoomed canvas group and therefore scale with the viewport; at the editor's default scale of 1 (`use-canvas-viewport.ts:37`) the dot is an 8 px diameter and the ring 14 px. Around a dense piece those grips read as small dots that are easy to miss and fiddly to hit.
- **Evidence it matters:** issue #192 says plainly that line handles should be "a little bigger". The maintainer confirmed in the spec session that the handles in question are the point grips at line ends (the authored-point dot and the selection ring), not the drafting preview dots, dimension pick handles or corner-round tangent handles.
- **Constraint:** the grips are pure presentation. They are view state, not pattern data, so no command, schema, API or export may change. `AGENTS.md` requires geometry math in `@sewcraft/geometry`, but this is not geometry math — it is two SVG radii in one canvas component, and the change must keep the 100 % Vitest coverage gate green.

## 📝 TLDR

Make the authored-point grips easier to see and grab: the point dot grows from radius 4 to **5 mm**, the selected-point ring from 7 to **9 mm**, and the corner-round feature point from 3 to **4 mm** so it stays exactly one step below the point grip. Sizes stay world-scaled, strokes and colors are untouched, and nothing outside `CanvasPointLayers.vue` changes except a regression test that now asserts the radii.

## 📝 Decisions

| #   | Decision                                                                                                                                                                        | Reason                                                                                                                          |
| --- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------- |
| D1  | The dot is radius **5 mm** (was 4) and the selected ring **9 mm** (was 7).                                                                                                        | A modest ~25 % bump, as requested; the 4 mm gap between dot edge and ring keeps the two shapes distinct.                        |
| D2  | Sizes stay **world-scaled**; no `vector-effect` or `/ viewportScale` division.                                                                                                    | The maintainer chose a size bump, not a behaviour change; grips keep moving with the geometry as they do today.                  |
| D3  | Corner-round feature points grow **3 → 4 mm**.                                                                                                                                   | `2026-10-23-corner-round-feature-points.md:174` documents them as "one step smaller than the 4 mm point marker"; after D1 that note needs a new pair, 4 under 5. |
| D4  | Scope is the authored-point dot, its selection ring and the feature point **only**. Drafting previews, ghosts, dimension pick handles and tangent handles are untouched.          | Keeps the diff to one component; the maintainer explicitly chose the targeted scope.                                            |
| D5  | Colors, stroke widths and state classes are unchanged.                                                                                                                           | The request is size, not styling; every selection/construction/annotation state already reads through the same radii.           |

## 📝 Proposed Solution

| Element                          | Source                         | Today | Proposed |
| -------------------------------- | ------------------------------ | ----- | -------- |
| Authored point dot               | `CanvasPointLayers.vue:41`     | `r="4"` | `r="5"` |
| Selected-point ring              | `CanvasPointLayers.vue:78`     | `r="7"` | `r="9"` |
| Corner-round feature point       | `CanvasPointLayers.vue:28`     | `r="3"` | `r="4"` |
| Point stroke widths              | `CanvasPointLayers.vue:29,42,80` | `1` / `1.5` | unchanged |
| Invisible dimension/round targets | `CanvasPointLayers.vue:58,68`  | `6 / viewportScale`, `6` | unchanged |

### Alternatives considered

| Alternative | Why it lost |
| --- | --- |
| Bigger bump (dot 6, ring 10) | Noticeably heavier than "a little bigger"; the maintainer chose the modest step. |
| Screen-fixed grips (divide by `viewportScale`) | Solves readability at low zoom but changes how grips read at every zoom level — a behaviour change the issue did not ask for. |
| Grow only the dot, leave the ring at 7 | The ring would sit only 2 mm outside the dot and the pair would merge visually; the maintainer chose to grow both. |
| Also grow drafting preview dots, ghosts and pick handles | Wider visual change across several components for no stated need; explicitly out of scope (D4). |
| Rewrite the historical feature-point note instead of resizing | The documented relationship would be stale; resizing to 4 mm preserves the intended hierarchy for two lines of code. |

## 📝 Architecture

One component changes: `frontend/src/components/canvas/CanvasPointLayers.vue`, a dumb presentation component fed by `PatternCanvas.vue` (`:points`, `:feature-points`, `:point-class`, `:selected-ids`). It renders three `<circle>` elements per point group; only their `r` attributes move.

```mermaid
flowchart LR
  PC["PatternCanvas.vue<br/>points, selection, classes"] --> PL["CanvasPointLayers.vue<br/>(changed: 3 radii)"]
  PL --> D["point dot r=5"]
  PL --> R["selected ring r=9"]
  PL --> F["feature point r=4"]
```

- **No logic layer change.** No new props, computed values, commands, geometry helpers or view-model fields.
- **State coverage is automatic.** Because `pointClass()` resolves fill/stroke by state, every state — default, selected, construction, annotation, picked, pending, marquee candidate — inherits the new dot radius without per-state work.
- **Hit area grows for free.** The visible circle carries `data-entity-id` and receives the canvas's pointer handling, so a larger dot is also a larger click target. The separate invisible targets (dimension pick and corner-round) keep their own radii and are not required to change.
- **Zoom behavior unchanged.** Radii are world millimetres inside the transformed `<g>`; they still scale with the viewport exactly as today.

## 📝 Data Model

None. Points, lines and the pattern schema are unchanged; no migration.

## 📝 API Contracts

None. No command, endpoint, payload, event or exported document shape changes.

## 📝 UI/UX

| State | Rendering after the change |
| --- | --- |
| Plain authored point | 5 mm filled dot, unchanged color (`fill-foreground`, or `fill-muted-foreground` for construction, `fill-background` with annotation stroke for text anchors) |
| Selected point | 5 mm filled dot plus a 9 mm primary ring with 1.5 stroke — 4 mm of background between dot and ring |
| Picked / pending / marquee candidate | Same 5 mm dot with the existing accent or opacity classes |
| Corner-round feature point | 4 mm muted mark, still one step below the 5 mm point grip |
| Read-only project | Identical, since this component has no role awareness |

- **Accessibility:** the visual target grows, which helps pointer users; selection is still confirmed by the ring, the sidebar inspector and `aria-pressed` ribbon state, so size is never the only signal.
- **No layout change:** nothing reflows; only SVG radii change.
- **No `Prototype:` line** — the decision was settled as two concrete radii in this session, so no mockup version is recorded.

## 📝 Edge Cases & Failure Scenarios

- **Dense areas:** larger dots can overlap on very tight geometry (points closer than ~10 mm at scale 1). The selected ring still separates the active point, and overlapping grips were already possible at 4 mm; no new interaction is introduced.
- **Heavy zoom:** the grips keep scaling, so at high zoom they become large, exactly as they do today; the change is proportional, not a clamp.
- **Low zoom:** dots remain small on a large drawing sheet, as before. Making them screen-constant was explicitly rejected (D2), so this is accepted behavior, not a regression.
- **Annotation and construction points:** they share the same dot and grow too. This is intended — the issue names line handles, and every authored point is a line endpoint or anchoring mark.
- **Dimension and corner-round tools:** their invisible 6 px pick targets still sit above the dot; the larger visible dot does not block them because their transparent circles are rendered after it and capture the pointer while armed.
- **Corner-round feature points:** after resizing, a feature mark at 4 mm and a point grip at 5 mm stay distinguishable at normal zoom; at very low zoom they may read as the same size, which was already true at 3 vs 4.
- **Test drift:** `frontend/tests/components/canvas/PatternCanvas.test.ts` asserts the selection ring's presence (`:554`) but not its radius; a new assertion pins 5/9/4 so a future edit cannot silently shrink them again.

## 📝 Risks & Impact Review

- **Blast radius:** one Vue component (three attribute values) and one test file. No runtime logic, data or contract.
- **Reversibility:** trivial — restore 4/7/3; the spec records both values.
- **Visual risk:** low. The grips appear on every canvas; the change is visible but confined to marker size and is easy to verify in a browser at default and fit zoom.
- **Test impact:** no existing test asserts a radius, so nothing breaks; the added assertions keep the 100 % coverage gate satisfied without new branches.
- **Protected surfaces:** none — `BACKWARD_COMPATIBILITY.md` surfaces (pattern schema, command spec, API) are untouched.

## 📋 Phasing

- **Phase 1 — bigger grips (single, independently shippable change):** update the three radii and pin them with assertions.

## 📋 Implementation Plan

**Phase 1 — bigger point grips**

1. **Update the radii in `CanvasPointLayers.vue`:** feature point `r="3"` → `"4"`, point dot `r="4"` → `"5"`, selection ring `r="7"` → `"9"`. Leave strokes, classes and the invisible targets untouched. App still works; every state renders.
2. **Pin the sizes in `frontend/tests/components/canvas/PatternCanvas.test.ts`:** assert `r` 5 on a plain point circle, 9 on the displayed `selection-handle`, and 4 on a `corner-round-feature-*` circle. Run `npm test -w @sewcraft/frontend`, `npm run test:coverage -w @sewcraft/frontend`, `npm run lint`, `npm run format:check` and `npm run typecheck`; all must pass.
3. **Browser check:** open the editor at default zoom and at fit zoom, select a point, and confirm the larger dot and ring read clearly and do not cover adjacent geometry; confirm a selected corner round still shows its 4 mm feature mark. No screenshot is required for approval, but the PR should note what was checked.

## 📋 Acceptance criteria

- [ ] The authored-point dot renders with `r="5"` and the selected-point ring with `r="9"` in `CanvasPointLayers.vue`.
- [ ] The corner-round feature point renders with `r="4"`, preserving its one-step-smaller relationship to the point grip.
- [ ] Stroke widths, fill/stroke classes and the invisible dimension/corner-round targets are unchanged.
- [ ] Drafting preview dots, ghost markers, dimension pick handles and corner-round tangent handles keep their current sizes.
- [ ] `frontend/tests/components/canvas/PatternCanvas.test.ts` asserts the 5/9/4 radii.
- [ ] `npm test`, `npm run test:coverage`, `npm run lint`, `npm run format:check` and `npm run typecheck` pass.
- [ ] A browser pass confirms the grips are visibly larger at default and fit zoom without obscuring adjacent geometry.


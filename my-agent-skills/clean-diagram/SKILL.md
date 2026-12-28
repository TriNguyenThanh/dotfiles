---
name: clean-diagram
description: Create minimalist, offline-ready HTML/SVG technical and analytical diagrams across 45 visual types (architecture, flow, sequence, state, ER, charts, maps, blueprints) with strict text minimalism, orthogonal connectors, and Vietnamese-safe typography.
---

# Clean Diagram

Produce self-contained HTML files with inline SVG across 45 diagram and chart types, enforcing strict text minimalism, orthogonal connector geometry, and offline Vietnamese-safe typography.

## 1. Core Philosophy

- **Visuals carry the weight, not prose.** Every node is one distinct idea; every arrow is a necessary relationship.
- **Zero skin-onboarding pause.** Default immediately to the light editorial skin (`assets/template.html`) unless dark mode (`assets/template-dark.html`) or a custom palette is requested. (Still pause for missing data/numbers per §2.)
- **No emojis or decorative icons** in diagram titles, labels, or legends.
- **Skip if prose/table wins.** If a 3-column table or one paragraph communicates the same thing better, do not draw.

## 2. Requirement & Data Clarification Gate (Pre-Draw)

Before drawing any diagram or chart, verify that the user's prompt and workspace context provide sufficient structure and data. **Never silently fabricate missing metrics, counts, benchmarks, dates, or system components.**

1. **All required data and structure are clear:** Proceed directly to §3–§8.
2. **Exact numbers or specifications are strictly required and cannot be derived** (e.g., missing experimental results, financial deltas, exact SLA/latency figures, unstated entities): **Pause and ask the user** to supply those exact values before rendering.
3. **Values or structure can be calculated or reasonably inferred from context** (e.g., totals/deltas computed from given inputs, or topology/steps inferred from an existing doc or codebase): **Present the calculated or proposed values clearly** (distinguishing derived vs. inferred items) and **ask the user to confirm** before drawing—unless the user explicitly requested an illustrative/conceptual draft.

## 3. Complexity & Text Budget (Per Diagram)

Global hard limits apply on top of the per-type rows in [references/layout-budget.md](references/layout-budget.md). Exception: system overview diagrams follow §9, where completeness beats the node and arrow limits.

| Element | Hard Limit |
|---|---|
| Nodes | Max 9 (split into overview + detail if exceeded; `faithful` imports max 24 zoned) |
| Arrows / transitions | Max 12 |
| Flat zones | Max 3 |
| Focal accent elements | Max 2 (`accent` reserved for primary path/nodes) |
| Annotation callouts | 0 by default; max 1 only if strictly essential |
| Node title | Max 3–4 words (short noun phrase, no full sentences) |
| Node sublabel | Optional, max 1 short line (`<= 30` chars); omit if redundant |
| Explanatory prose in canvas | 0 (place explanations in surrounding prose, not inside boxes) |
| Arrow label | Max 14 chars, 6–10px gap from stroke; omit if flow is obvious. Use the reader's language: Vietnamese in 11px sans; ALL-CAPS ASCII mono only for real technical tags |

## 4. Skin & Vietnamese-Safe Typography (Offline-Ready)

Never embed external CDN stylesheets (`fonts.googleapis.com`, etc.) so output works offline and under strict CSP. Full token table: [references/style-guide.md](references/style-guide.md).

- **Title (`h1`)**: `'Noto Serif', 'Liberation Serif', 'Times New Roman', serif`
- **Human & Vietnamese labels** (node titles, Vietnamese sublabels, legend text): `'Noto Sans', 'Segoe UI', Arial, sans-serif` (`>= 11px` for Vietnamese secondary text, `13px` semibold for node titles)
- **Pure ASCII technical tags** (`eyebrow`, `arrow-label`, ASCII `sublabel`): `'Noto Sans Mono', 'Consolas', monospace` (`8–10px`; never put Vietnamese diacritics into `<11px` monospace, and never use JetBrains Mono)
- **No shadows, no pill tags, no `rounded-2xl`:** `rx="6"` nodes, `rx="8"` zones, `rx="2"` rectangular type tags.

## 5. Visual-Type Guide (All 45 Types)

Always load the matching `references/type-*.md` before drawing. When behavior, state, enforcement, or risk carries the meaning, also load [references/semantic-patterns.md](references/semantic-patterns.md) first.

| If you are showing... | Type | Reference |
|---|---|---|
| Components + connections; nested admin/traffic scopes | Architecture | [type-architecture.md](references/type-architecture.md) |
| Before/After topology diff with Changes ledger | Architecture delta | [type-architecture-delta.md](references/type-architecture-delta.md) |
| Legacy IT landscape by phase or department | IT current-state | [type-it-state.md](references/type-it-state.md) |
| Decision logic with branches | Flowchart | [type-flowchart.md](references/type-flowchart.md) |
| Time-ordered messages between actors | Sequence | [type-sequence.md](references/type-sequence.md) |
| States + transitions + guards | State machine | [type-state.md](references/type-state.md) |
| Entities + fields + relationships | ER / data model | [type-er.md](references/type-er.md) |
| Events positioned in time | Timeline | [type-timeline.md](references/type-timeline.md) |
| Cross-functional process with handoffs | Swimlane | [type-swimlane.md](references/type-swimlane.md) |
| Two-axis positioning / 2x2 matrix | Quadrant | [type-quadrant.md](references/type-quadrant.md) |
| Multiple entities scored across 3–5 criteria | Radar / Spider | [type-radar.md](references/type-radar.md) |
| Cyclic quantitative series (angle + radius) | Polar chart | [type-polar.md](references/type-polar.md) |
| Reinforcing cycle / flywheel | Loop | [type-loop.md](references/type-loop.md) |
| Hierarchy through containment / scope | Nested | [type-nested.md](references/type-nested.md) |
| Parent -> children relationships | Tree | [type-tree.md](references/type-tree.md) |
| Ownership, reporting, routing | Org chart | [type-org-chart.md](references/type-org-chart.md) |
| Stacked abstraction levels | Layer stack | [type-layers.md](references/type-layers.md) |
| Parts pulled apart along one axis | Exploded axonometric | [type-exploded.md](references/type-exploded.md) |
| Floor or site seen from above at an angle | Axonometric plan | [type-axonometric-plan.md](references/type-axonometric-plan.md) |
| Overlap between sets | Venn | [type-venn.md](references/type-venn.md) |
| Ranked hierarchy or conversion drop-off | Pyramid / funnel | [type-pyramid.md](references/type-pyramid.md) |
| Quantitative comparison / dumbbell | Bar chart | [type-bar.md](references/type-bar.md) |
| Start total bridged to end total by deltas | Waterfall | [type-waterfall.md](references/type-waterfall.md) |
| Part-of-whole where area = size; Marimekko | Treemap | [type-treemap.md](references/type-treemap.md) |
| Cross-tabulated intensity matrix | Heatmap | [type-heatmap.md](references/type-heatmap.md) |
| Trends, slopegraph, ridgeline, streamgraph, bump | Line chart | [type-line.md](references/type-line.md) |
| Tasks and phases on a schedule | Gantt | [type-gantt.md](references/type-gantt.md) |
| Correlation, bubble, beeswarm, box plot | Scatter plot | [type-scatter.md](references/type-scatter.md) |
| End-to-end data stack on container cluster | High-Level | [type-high-level.md](references/type-high-level.md) |
| Multi-actor sequential process with handoffs | Process | [type-process.md](references/type-process.md) |
| Multi-tier data storage with quality levels | Medallion | [type-medallion.md](references/type-medallion.md) |
| Role-scoped data flow across pipeline steps | Data flow | [type-data-flow.md](references/type-data-flow.md) |
| Data platform sources -> core -> consumers | DP integration | [type-dp-integration.md](references/type-dp-integration.md) |
| Per-role / per-component permissions matrix | DP security matrix | [type-dp-security-matrix.md](references/type-dp-security-matrix.md) |
| Splitting/merging quantities (band width = amount) | Sankey | [type-sankey.md](references/type-sankey.md) |
| Root-cause analysis grouped by category | Fishbone | [type-fishbone.md](references/type-fishbone.md) |
| Value chain against evolution | Wardley map | [type-wardley.md](references/type-wardley.md) |
| Work-in-progress columns with WIP limits | Kanban | [type-kanban.md](references/type-kanban.md) |
| User actions and sentiment across stages | User journey | [type-journey.md](references/type-journey.md) |
| Frontstage vs backstage across service stages | Service blueprint | [type-service-blueprint.md](references/type-service-blueprint.md) |
| Zones, hosts, artifacts, replicas, ports | Deployment | [type-deployment.md](references/type-deployment.md) |
| Dependencies with fan-in and cycles | Dependency graph | [type-dependency.md](references/type-dependency.md) |
| Classes, operations, inheritance | UML class | [type-uml-class.md](references/type-uml-class.md) |
| Narrative backbone sliced into releases | Story map | [type-story-map.md](references/type-story-map.md) |
| SQL tables, types, constraints, FKs | Database schema | [type-db-schema.md](references/type-db-schema.md) |

## 6. Six Mandatory Connector Rules

Full markup & edge cases: [references/patterns.md](references/patterns.md) and [references/primitives-core.md](references/primitives-core.md).

1. **Orthogonal only.** Off-axis connectors use `r=8` elbows (`r=6` min in tight layouts). Plain `<line>` only when sharing `x` or `y`. Exit/enter perpendicularly `>= 8px` from corners. Zero diagonals.
2. **Label gap (6–10px).** Opaque `{paper}` mask behind every arrow label, 6–10px clear of its stroke. No vertical `writing-mode`.
3. **No overlapping connectors.** Offset parallel lines `>= 12px`; add an 8px hop (`a 8,8 0 0,1 16,0`) on the less important path at crossings.
4. **Fan shared edges.** Distinct ports at `L * k / (N + 1)`, `>= 12px` apart (`8px` min on tiny boxes).
5. **No transit behind boxes.** Reroute around non-endpoint boxes (if unavoidable: dashed `4,3`, label at visible end, no intermediate arrowhead).
6. **Draw order & mask safety.** `background -> zones -> arrows -> label masks/text -> node boxes -> bottom legend`. Label masks must never collide with later boxes.

## 7. Grid, Accessible SVG, Import & Export

- **4px grid:** Structural origins, widths, heights, gaps, padding divide by 4.
- **Responsive wrapper:** `.diagram-container { width: 100%; overflow-x: auto; }` with `svg { min-width: <viewBox-width>px; }` (reset `min-width: 0` in `@media print`). Size presets: [references/output-spec.md](references/output-spec.md).
- **Accessible SVG:** `<svg role="img" aria-labelledby="<slug>-title <slug>-desc">`, `<title>` first child before `<defs>` (`<= 60` chars), one-sentence `<desc>`.
- **Optional variants:** [animation.md](references/animation.md) (`assets/template-motion.html`), [primitive-annotation.md](references/primitive-annotation.md), [primitive-sketchy.md](references/primitive-sketchy.md), [primitive-terminal.md](references/primitive-terminal.md).
- **Importing existing diagrams:** `.drawio*` -> [import-drawio.md](references/import-drawio.md); Mermaid -> [import-mermaid.md](references/import-mermaid.md); `.excalidraw` -> [import-excalidraw.md](references/import-excalidraw.md) (extract via `scripts/*_extract.py`, then redraw cleanly).
- **Exporting to SVG/PNG (manual on request):** Follow [export.md](references/export.md) via `scripts/export_svg.py` / `scripts/export_png.py`.

## 8. Pre-Output Verification

Before delivering any diagram:
- Confirm all data/numbers were user-provided, derived/confirmed, or explicitly requested as illustrative (§2).
- Verify text minimalism (`<= 3–4` words/node, zero prose inside boxes, callouts `0` or `<= 1`).
- Run self-check:

```bash
uv run python .claude/skills/clean-diagram/scripts/self_check.py --offline <output.html>
```

- Screenshot the page and look at it (`google-chrome-stable --headless=new --screenshot=<png> file://<html>`). The self-check does not judge whether labels collide or the picture reads well.

## 9. System Overview Diagrams

Readers are teammates and graders who want to understand the system, not read its code.

**Completeness**
- List every module and every relationship from the design doc before drawing. Draw all of them.
- One box per module. Never merge two modules or drop an arrow to fit the budget.
- Tell the user which relationships you inferred and which the design leaves unclear.

**What gets a box**
- Inside the system boundary: our own modules. Outside: what they use (UI, models, database, file storage).
- No box for a library or CLI tool inside one module (`pdftotext`); mention it at most in that module's sublabel.
- No box for offline steps (training). Credit them in a footnote with the method used, and state only what is already done, or mark it as planned.
- No port numbers, unless the diagram is about deployment.

**Naming**
- Title: plain Vietnamese function name, phrased as an action (`Quản lý sổ`, not `Sổ tài liệu`, which reads as storage).
- Sublabel: the code or product name (`notebook`, `Qwen3`). Apply this to every box the same way.

**Arrows**
- An arrow means "who calls whom". When two modules point at the same box, label both with what each does (`lưu, đọc` / `xoá`).
- For the main user flow, add dashed return arrows labelled with what comes back, and number the steps `1..n` in the labels.
- Add a legend (solid = call, dashed = return) and one footnote line explaining the steps and any retry loop.

**Layout**
- Draw hubs that touch many modules (API gateway, database) as wide bars so their arrows stay straight.

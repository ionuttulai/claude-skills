---
description: Convert a Mermaid (.mmd) diagram file to a professionally styled, self-contained SVG with visual grouping, clean typography, and a polished design system.
allowed-tools: Bash, Read, Write, Glob
---

Convert the Mermaid diagram file provided as `$ARGUMENTS` into a professionally styled SVG. If no file is specified, ask the user which `.mmd` file to convert.

## Argument Parsing

Parse `$ARGUMENTS` before doing anything else:

```
$ARGUMENTS may contain:
  <file.mmd>          required — path to the source Mermaid file
  --clean             optional flag — suppress all delta annotations
```

Examples:
- `diagram.mmd`            → delta mode, outputs diagram-v{N}.svg
- `diagram.mmd --clean`    → clean mode, outputs diagram.svg (confirms if exists)
- `--clean diagram.mmd`    → same, flag order doesn't matter

Extract the `.mmd` file path and set `CLEAN_MODE = true` if `--clean` is present.

---

## Output File Naming

Derive `BASENAME` from the `.mmd` filename without extension (e.g. `arch` from `arch.mmd`).
All output SVGs go in the **same directory** as the source `.mmd`.

### Clean mode — canonical file
Output path: `{dir}/{BASENAME}.svg`

Before writing, check if this file already exists:
- **If it does not exist**: write directly, no prompt needed.
- **If it exists**: ask the user for confirmation before overwriting:
  > `{BASENAME}.svg` already exists. Overwrite it with a clean render? (yes/no)
  Only proceed if the user confirms. If they decline, abort and tell them to use delta mode instead.

### Delta mode — versioned file
Scan the output directory for all files matching `{BASENAME}-v*.svg`.
Extract the version numbers (the integer N from `{BASENAME}-vN.svg`).
Set `NEXT_VERSION = highest_found + 1`. If no versioned files exist yet, `NEXT_VERSION = 1`.
Output path: `{dir}/{BASENAME}-v{NEXT_VERSION}.svg`

This never overwrites an existing file. No confirmation needed.

---

## Rendering Mode

### Default mode (delta-aware)

**CRITICAL RULE — Always re-render from scratch.**
The output SVG is always a complete, fresh transform of the *current* MMD file. Never copy, reuse, or patch the prior SVG. The baseline is read only to discover what changed; the SVG content is always generated from the current MMD state.

**Step 1 — Build the current MMD inventory.**
Parse the current `.mmd` and extract:
- **Nodes**: set of `{id, label}` pairs
- **Edges**: set of `{from, to, label}` tuples (direction-aware; treat `A --> B` and `B --> A` as distinct)
- **Subgraphs**: set of `{id, label, members[]}` entries

**Step 2 — Build the baseline inventory.**
Read the most recent prior SVG — prefer `{BASENAME}-v{N-1}.svg` if it exists, otherwise fall back to `{BASENAME}.svg`. If no prior SVG exists at all, skip to Step 4 with an empty baseline (no annotations).

Extract from the prior SVG:
- **Nodes**: scan for node label text elements (e.g. `<text class="node-label">`)
- **Edges**: scan for edge-label text elements and their associated path data-attributes (e.g. `data-from`, `data-to`) if embedded; otherwise compare raw edge-label text
- **Subgraphs**: scan for group-label text elements

**Step 3 — Compute the diff.**
```
new_nodes     = current_nodes     − baseline_nodes      (by label, case-sensitive)
new_edges     = current_edges     − baseline_edges      (by from+to+label tuple)
new_subgraphs = current_subgraphs − baseline_subgraphs  (by label)
```

**Step 4 — Render the full SVG from the current MMD.**
Layout and draw every element as if rendering from scratch. Then apply annotations only to detected additions:

| Change type | Annotation |
|---|---|
| New node | Amber fill `#FFF8E8`, stroke `#D4900A`, "NEW" badge (pill, top-right corner) |
| New edge | Orange stroke `#D4900A`, dashed if originally solid; "NEW" label badge on edge mid-label |
| New subgraph | Amber-tinted panel fill `#FFF9F0`, border `#D4900A` dashed |

Keep all unchanged elements at their standard role-based colors.

**If the diff is empty** (no new nodes, edges, or subgraphs detected), render the entire SVG at standard colors with no annotations. Do not infer "no changes" means the MMD was unchanged — just that nothing structurally new was detected.

### Clean mode (`--clean`)
Render every node using only the standard role-based color system — no badges, no delta fills, no annotations. Treat the MMD as the definitive current state.

# Goal

Produce an SVG that is significantly more readable and professional than default Mermaid output:
- **Declutter**: generous spacing and breathing room between nodes
- **Group visually**: subgraphs get distinct background panels with subtle color fills
- **Consistent design language**: unified color palette, font stack, and curved edges
- **Self-contained**: all styles embedded, no external dependencies

---

## Step 1 — Read the Source File

Read the `.mmd` file. Understand:
- Diagram **type**: `flowchart`, `graph`, `sequenceDiagram`, `classDiagram`, `erDiagram`, `stateDiagram`, etc.
- **Nodes**: IDs, labels, shapes (rectangle `[]`, rounded `()`, diamond `{}`, stadium `([])`, cylinder `[()]`)
- **Edges**: direction, label text, style (solid `-->`, dotted `-.->`, thick `==>`)
- **Subgraphs / groups**: named clusters of nodes
- **Overall direction**: TD, LR, BT, RL

---

## Step 2 — Choose a Rendering Strategy

### Strategy A — mmdc CLI (preferred)
Check if `mmdc` is installed:
```bash
mmdc --version
```

If available, render a raw SVG first:
```bash
mmdc -i "$ARGUMENTS" -o output_raw.svg -t neutral -b transparent
```
Then proceed to post-process and style it per the design system below.

### Strategy B — Pure SVG generation (fallback)
If `mmdc` is not available, generate the SVG entirely by hand following the layout and design rules below.

---

## Step 3 — Layout Rules

### Spacing
- Minimum node padding: `16px` horizontal, `12px` vertical
- Minimum gap between sibling nodes: `48px`
- Minimum gap between ranks/levels: `64px`
- Subgraph internal padding: `32px` on all sides
- Canvas margin: `40px` on all sides

### Node Sizing
- Default node: minimum `160px` wide × `44px` tall; grow to fit label
- Diamond (decision): size to fit label + 20px clearance on each axis

### Edge Routing
- Use cubic bezier curves (`C` path commands), not straight lines
- Avoid routing edges through other nodes
- Edge labels get a small semi-transparent background rect behind the text

---

## Step 4 — Design System

### CSS Variables (embed in `<style>` inside `<defs>`)
```css
:root {
  --bg:              #F8F9FC;
  --border:          #D0D7E3;

  --node-default:    #FFFFFF;
  --node-stroke:     #4A6FA5;
  --node-text:       #1A2332;

  --node-primary:    #EBF2FF;
  --node-accent:     #FFF3E0;
  --node-decision:   #F3EBFF;
  --node-io:         #E8F5E9;
  --node-terminal:   #1A2332;
  --node-terminal-text: #FFFFFF;

  --group-1: #EEF4FF;  --group-border-1: #C5D8FF;
  --group-2: #FFF8EE;  --group-border-2: #FFE0A8;
  --group-3: #F0FFF4;  --group-border-3: #A8E6C0;
  --group-4: #FFF0F3;  --group-border-4: #FFBCCA;
  --group-5: #F5F0FF;  --group-border-5: #D4BCFF;

  --edge:            #7A94B8;
  --edge-thick:      #4A6FA5;
  --edge-dotted:     #A0B4CC;
  --edge-label-bg:   rgba(255,255,255,0.88);
  --edge-label-text: #3A5070;
}
```

### Typography
```css
font-family: 'Segoe UI', 'Inter', system-ui, -apple-system, sans-serif;
/* Node labels:    14px, weight 500 */
/* Edge labels:    12px, weight 400 */
/* Subgraph titles: 11px, weight 600, uppercase, letter-spacing 0.06em */
```

### Required `<defs>` Block
```xml
<defs>
  <style>/* CSS variables and class rules */</style>
  <filter id="shadow" x="-8%" y="-8%" width="116%" height="130%">
    <feDropShadow dx="0" dy="2" stdDeviation="3" flood-color="rgba(0,0,0,0.10)"/>
  </filter>
  <filter id="shadow-group" x="-4%" y="-4%" width="108%" height="116%">
    <feDropShadow dx="0" dy="1" stdDeviation="4" flood-color="rgba(0,0,0,0.06)"/>
  </filter>
  <marker id="arrow" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
    <polygon points="0 0, 10 3.5, 0 7" fill="#7A94B8"/>
  </marker>
  <marker id="arrow-thick" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
    <polygon points="0 0, 10 3.5, 0 7" fill="#4A6FA5"/>
  </marker>
</defs>
```

### Node Roles (auto-detect)
| Role | Fill | When |
|---|---|---|
| Primary | `--node-primary` | First node / entry point |
| Accent | `--node-accent` | Last node(s), no outgoing edges |
| Decision | `--node-decision` | Diamond `{}` shape |
| I/O | `--node-io` | Label contains: API, DB, database, external, service, queue, cache |
| Terminal | `--node-terminal` | Round start/end circles or stadiums |
| Default | `--node-default` | Everything else |

All nodes: `rx="8" ry="8"`, `stroke-width="1.5"`, `filter="url(#shadow)"` (except terminals: no rx on circles).

### Subgraph Panels
Draw **before** nodes (so nodes sit on top). Cycle colors 1–5:
```xml
<rect rx="12" ry="12"
  fill="var(--group-N)" stroke="var(--group-border-N)"
  stroke-width="1.5" stroke-dasharray="6 3"
  filter="url(#shadow-group)"/>
<text class="group-label">GROUP NAME</text>
```

---

## Step 5 — Diagram-Type Notes

**Flowchart/Graph**: apply node role colors; LR diagrams get extra horizontal spacing.

**Sequence Diagram**: actors as boxes, dashed lifelines, activation bars as narrow filled rects, `alt`/`opt`/`loop` frames as dashed group panels.

**Class Diagram**: 3-section rects (name / attributes / methods); correct relationship arrowheads (open triangle = inheritance, filled diamond = composition).

**State Diagram**: rounded rects for states, filled circle for initial, double circle for final.

**ER Diagram**: entity rects with bold titles, cardinality labels on relationship lines.

---

## Step 6 — Output

1. Write the SVG to the path determined in **Output File Naming** above.
2. Report: output path, canvas dimensions, and mode used (clean or delta-vN).
3. In delta mode, report a breakdown of detected changes: X new node(s), Y new edge(s), Z new subgraph(s) — or "no structural changes detected" if none. Either way, confirm the SVG was fully re-rendered from the current MMD.
4. Note any structures that couldn't be cleanly laid out.

Do **not** print the raw SVG XML to the chat unless the user asks to see it.

### Quality Checklist
- [ ] All nodes have `filter="url(#shadow)"`
- [ ] Subgraphs have distinct panel colors and dashed borders
- [ ] No edge routes through a node box
- [ ] Edge labels have background rects
- [ ] Terminals use dark fill + white text
- [ ] Canvas margin ≥ 40px on all sides
- [ ] `viewBox` matches drawn content + margins exactly
- [ ] File is fully self-contained

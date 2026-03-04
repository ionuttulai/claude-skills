---
name: make-svg
description: Use this skill when the user asks to convert a Mermaid diagram (.mmd file) to SVG, create an SVG from a mermaid file, render a diagram as SVG, or says "make svg", "convert to svg", "style this diagram", or "generate svg from mmd". Produces a professionally styled, visually grouped SVG with enhanced readability.
version: 1.0.0
---

# make-svg Skill

Convert a Mermaid (.mmd) diagram file into a professionally styled, self-contained SVG with visual grouping, clean typography, and a polished design system.

## Goal

Produce an SVG that is significantly more readable and professional than default Mermaid output. Key objectives:
- **Declutter**: generous spacing, breathing room between nodes
- **Group visually**: subgraphs get distinct background panels with subtle color fills
- **Consistent design language**: unified color palette, font stack, and edge style
- **Self-contained**: all styles embedded, no external dependencies

---

## Step 0 — Parse Arguments, Determine Mode, and Resolve Output Path

### 0a — Parse flags
Check whether the invocation includes `--clean`. Strip it before treating the remainder as the file path.

- **`--clean` present** → **Clean mode**
- **No flag** → **Delta mode** (default)

### 0b — Resolve output path

Derive `BASENAME` = source filename without `.mmd` extension. All SVGs go in the same directory as the `.mmd`.

**Clean mode — canonical file:**
Output: `{dir}/{BASENAME}.svg`
- If it does not exist: write directly.
- If it exists: **ask the user for confirmation before overwriting**:
  > `{BASENAME}.svg` already exists. Overwrite with a clean render? (yes/no)
  Abort if they decline; suggest delta mode as an alternative.

**Delta mode — versioned file:**
Scan the output directory for `{BASENAME}-v*.svg` files. Find the highest version number N.
Output: `{dir}/{BASENAME}-v{N+1}.svg` (start at v1 if none exist).
Never overwrites an existing file. No confirmation needed.

---

## Step 1 — Read the Source File

Read the `.mmd` file the user specified. Understand:
- Diagram **type**: `flowchart`, `graph`, `sequenceDiagram`, `classDiagram`, `erDiagram`, `stateDiagram`, etc.
- **Nodes**: IDs, labels, shapes (rectangle `[]`, rounded `()`, diamond `{}`, stadium `([])`, cylinder `[()]`, etc.)
- **Edges**: direction, label text, style (solid `-->`, dotted `-.->`, thick `==>`)
- **Subgraphs / groups**: named clusters of nodes
- **Overall direction**: TD, LR, BT, RL

---

## Step 2 — Rendering Strategy

Generate the SVG entirely by hand following the layout rules in Step 3. Do not attempt to invoke `mmdc` or any external tool.

---

## Step 3 — Layout Rules

### Spacing
- Minimum node padding: `16px` horizontal, `12px` vertical
- Minimum gap between sibling nodes: `48px`
- Minimum gap between ranks/levels: `64px`
- Subgraph internal padding: `32px` on all sides
- Canvas margin: `40px` on all sides

### Node Sizing
- Default node: minimum `160px` wide × `44px` tall
- Text wraps at `200px`; grow width to fit
- Diamond (decision): size to fit label + 20px clearance on each axis

### Delta Mode — Always Re-render, Then Annotate (CRITICAL)

**The output SVG is always a complete, fresh transform of the current MMD.**
Never copy or patch the prior SVG. Read the prior SVG only to build a baseline inventory for diffing. The SVG content is always generated entirely from the current MMD.

#### Step 1 — Build the current MMD inventory
Parse the current `.mmd` and extract:
- **Nodes**: set of `{id, label}` pairs
- **Edges**: set of `{from, to, label}` tuples (direction-aware)
- **Subgraphs**: set of `{id, label, members[]}` entries

#### Step 2 — Build the baseline inventory
Read the most recent prior SVG — prefer `{BASENAME}-v{N-1}.svg`, fall back to `{BASENAME}.svg`. If no prior SVG exists, skip to Step 4 with an empty baseline (no annotations).

Extract from the prior SVG's text elements:
- Node labels (text with class `node-label` or similar)
- Edge labels (text near path midpoints)
- Subgraph/group labels (text with class `group-label` or similar)

#### Step 3 — Compute the diff
```
new_nodes     = current_nodes     − baseline_nodes      (by label)
new_edges     = current_edges     − baseline_edges      (by from+to+label)
new_subgraphs = current_subgraphs − baseline_subgraphs  (by label)
```

#### Step 4 — Render the full SVG, then annotate additions

Render every element at standard role-based colors. Then overlay delta annotations:

**New node** — amber fill, orange stroke, "NEW" badge:
```xml
<!-- Node rect: amber fill, orange stroke -->
<rect ... fill="#FFF8E8" stroke="#D4900A" stroke-width="1.75" .../>

<!-- NEW badge: pill in top-right corner, half above node border -->
<rect x="{node_right - 32}" y="{node_top - 7}" width="28" height="14"
      rx="7" fill="#D4900A"/>
<text x="{node_right - 18}" y="{node_top + 3}"
      text-anchor="middle" font-size="8" font-weight="700" fill="#FFFFFF">NEW</text>
```

**New edge** — orange stroke; add "NEW" pill near the edge label:
```xml
<!-- Edge path: orange stroke -->
<path ... stroke="#D4900A" stroke-width="1.75" stroke-dasharray="5 3" .../>

<!-- NEW label badge near midpoint -->
<rect x="{mid_x - 14}" y="{mid_y - 8}" width="28" height="14" rx="7" fill="#D4900A"/>
<text x="{mid_x}" y="{mid_y + 3}"
      text-anchor="middle" font-size="8" font-weight="700" fill="#FFFFFF">NEW</text>
```

**New subgraph** — amber-tinted panel border:
```xml
<rect ... fill="#FFF9F0" stroke="#D4900A" stroke-width="2" stroke-dasharray="6 3" .../>
```

If no structural additions are detected, render entirely at standard colors with no annotations. This does **not** mean the MMD was unchanged — only that no additions were found.

In clean mode, none of this is emitted — every node uses only its standard role-based fill and stroke.

---

### Containment Check (CRITICAL — run before writing)
Every node must fit inside its containing subgraph panel. For each node:

```
node_right  = node_x + node_width   ≤  panel_x + panel_width  - panel_padding
node_left   = node_x                ≥  panel_x + panel_padding
node_bottom = node_y + node_height  ≤  panel_y + panel_height - panel_padding
node_top    = node_y                ≥  panel_y + panel_padding (title area)
```

If any node overflows:
1. **Prefer shrinking the node** — reduce its width so it fits with ≥ 12px margin on each side, then re-center it within the panel. Update any edge endpoints that referenced the old node boundary.
2. **If the label won't fit at the reduced size** — expand the panel width instead, keeping nodes centered, and re-check all sibling nodes still fit.

Common trigger: "hub" or "primary" nodes are given extra width for visual emphasis without checking the panel boundary. Always verify: `node_x + node_width < panel_x + panel_width - 12`.

### Edge Routing
- Use cubic bezier curves (`C` path commands), not straight lines
- Avoid routing edges through other nodes
- Label edges at their midpoint with a small white/semi-transparent background rect behind the text

---

## Step 4 — Design System

Apply this design system consistently across all diagram types.

### Color Palette (CSS variables)
```css
--bg:            #F8F9FC;
--canvas:        #FFFFFF;
--border:        #D0D7E3;
--shadow:        rgba(0,0,0,0.08);

/* Node fills by role */
--node-default:  #FFFFFF;
--node-stroke:   #4A6FA5;
--node-text:     #1A2332;

--node-primary:  #EBF2FF;   /* entry/start nodes */
--node-accent:   #FFF3E0;   /* output/result nodes */
--node-decision: #F3EBFF;   /* diamond/condition nodes */
--node-io:       #E8F5E9;   /* I/O, external system nodes */
--node-terminal: #1A2332;   /* start/end terminals — dark fill */
--node-terminal-text: #FFFFFF;

/* Subgraph panel fills — cycle through these */
--group-1:       #EEF4FF;
--group-2:       #FFF8EE;
--group-3:       #F0FFF4;
--group-4:       #FFF0F3;
--group-5:       #F5F0FF;

--group-border-1: #C5D8FF;
--group-border-2: #FFE0A8;
--group-border-3: #A8E6C0;
--group-border-4: #FFBCCA;
--group-border-5: #D4BCFF;

/* Edges */
--edge:          #7A94B8;
--edge-thick:    #4A6FA5;
--edge-dotted:   #A0B4CC;
--edge-label-bg: rgba(255,255,255,0.88);
--edge-label-text: #3A5070;

/* Sequence diagram lifelines */
--lifeline:      #B0BEC5;
--activation:    #4A6FA5;
--message:       #2D4A6E;
```

### Typography
```css
font-family: 'Segoe UI', 'Inter', system-ui, -apple-system, sans-serif;

/* Node labels */
--font-node:     14px / 1.4;
--font-weight-node: 500;

/* Edge labels */
--font-edge:     12px / 1.3;
--font-weight-edge: 400;

/* Subgraph titles */
--font-group:    13px / 1.2;
--font-weight-group: 600;
letter-spacing for group titles: 0.04em;
text-transform for group titles: uppercase;

/* Sequence actors */
--font-actor:    13px / 1.2;
--font-weight-actor: 600;
```

### Node Shape Styles
All nodes share:
```
rx="8" ry="8"           (rounded corners — omit for diamonds)
stroke-width="1.5"
filter="url(#shadow)"
```

Diamond nodes: use a `<polygon>` rotated 45°, no rx/ry.

Terminal nodes (start/end circles or stadiums):
- Fill: `var(--node-terminal)`
- Text: `var(--node-terminal-text)`
- stroke: none

### Drop Shadow Filter
Always include this `<defs>` block in the SVG:
```xml
<defs>
  <filter id="shadow" x="-8%" y="-8%" width="116%" height="130%">
    <feDropShadow dx="0" dy="2" stdDeviation="3" flood-color="rgba(0,0,0,0.10)"/>
  </filter>
  <filter id="shadow-group" x="-4%" y="-4%" width="108%" height="116%">
    <feDropShadow dx="0" dy="1" stdDeviation="4" flood-color="rgba(0,0,0,0.06)"/>
  </filter>
  <marker id="arrow" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
    <polygon points="0 0, 10 3.5, 0 7" fill="var(--edge)" />
  </marker>
  <marker id="arrow-thick" markerWidth="10" markerHeight="7" refX="9" refY="3.5" orient="auto">
    <polygon points="0 0, 10 3.5, 0 7" fill="var(--edge-thick)" />
  </marker>
</defs>
```

### Subgraph Panels
Draw subgraph backgrounds **before** nodes (so nodes render on top):
```xml
<rect
  x="..." y="..." width="..." height="..."
  rx="12" ry="12"
  fill="var(--group-N)"
  stroke="var(--group-border-N)"
  stroke-width="1.5"
  stroke-dasharray="6 3"
  filter="url(#shadow-group)"
/>
<text class="group-label" x="..." y="...">GROUP NAME</text>
```
Cycle through `--group-1` through `--group-5` for distinct subgraphs.

### SVG Root Attributes
```xml
<svg
  xmlns="http://www.w3.org/2000/svg"
  width="..." height="..."
  viewBox="0 0 W H"
  style="background: var(--bg); font-family: 'Segoe UI', 'Inter', system-ui, sans-serif;"
>
```

Include a full `<style>` block with all CSS variables and class rules inside `<defs>`.

---

## Step 5 — Diagram-Type Specifics

### Flowchart / Graph
- Assign node roles by position or label heuristics:
  - First node in the graph → `--node-primary`
  - Last node(s) with no outgoing edges → `--node-accent`
  - Diamond shapes → `--node-decision`
  - Nodes labeled with external/API/DB/IO keywords → `--node-io`
  - Round terminals (start/end) → `--node-terminal`
  - All others → `--node-default`
- Direction LR: lay out left-to-right with extra horizontal gap
- Direction TD: lay out top-to-bottom

### Sequence Diagram
- Actors: boxes with `--node-default` fill, bold labels
- Lifelines: dashed vertical lines using `--lifeline`
- Activation bars: narrow filled rectangles using `--activation`
- Messages: horizontal arrows with labels above the line
- Alternate `alt`/`opt`/`loop` frames: dashed box with `--group-N` background and label in top-left corner

### Class Diagram
- Each class: a 3-section rect (name / attributes / methods) with `--node-default` fill
- Relationships use appropriate arrowheads (inheritance: open triangle, composition: filled diamond, etc.)
- Interfaces/abstracts: italic name text

### State Diagram
- States: rounded rectangles
- Initial state: filled circle (`--node-terminal`)
- Final state: double circle
- Transitions: curved arrows with labels

### ER Diagram
- Entities: rectangles with bold title
- Attributes: plain text below entity or in a separate section
- Relationships: lines with cardinality labels (crow's foot or text notation)

---

## Step 6 — Output

1. Write the SVG to the path resolved in **Step 0b**.
2. Report: output path, canvas dimensions, and mode (clean or delta-v{N}).
3. In delta mode: report a breakdown — X new node(s), Y new edge(s), Z new subgraph(s) — or "no structural changes detected" if none. Confirm the SVG was fully re-rendered from the current MMD regardless.
4. Mention any nodes or structures that could not be cleanly laid out.

**Do not** output the raw SVG XML to the terminal/chat unless the user specifically asks to see the source.

---

## Quality Checklist

Before writing the file, verify:
- [ ] All nodes have shadow filter applied
- [ ] All subgraphs have distinct panel colors and dashed borders
- [ ] No edge crosses through a node box
- [ ] Edge labels have background rects
- [ ] Typography uses the defined font stack
- [ ] Terminals (start/end) use dark fill + white text
- [ ] Canvas has adequate margin (≥ 40px all sides)
- [ ] SVG `viewBox` exactly matches drawn content + margins
- [ ] File is self-contained (no external fonts or images)
- [ ] **Every node's right edge ≤ its panel's right edge − 12px** (containment check)
- [ ] **Every node's left edge ≥ its panel's left edge + 12px**
- [ ] After any node width change, all edge endpoints referencing that node's boundary are updated

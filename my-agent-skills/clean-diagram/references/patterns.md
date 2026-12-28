# Core SVG Patterns

Copy and resolve `{paper}`, `{ink}`, `{muted}`, `{soft}`, `{accent}`, `{accent-tint}`, `{link}` against `SKILL.md` §4.

## 1. Zone Container (painted before arrows)

Leave >= 16px between the bottom of the zone eyebrow and the top of the first enclosed node.

```svg
<rect x="X" y="Y" width="W" height="H" rx="8"
      fill="rgba(45,49,66,0.02)" stroke="rgba(45,49,66,0.12)" stroke-width="0.8"/>
<rect x="X+16" y="Y+4" width="LABEL_W" height="14" rx="2" fill="{paper}"/>
<text x="X+16+LABEL_W/2" y="Y+14" fill="{soft}" font-size="8"
      font-family="'Noto Sans Mono', 'Consolas', monospace"
      text-anchor="middle" letter-spacing="0.12em">ZONE</text>
```

## 2. Orthogonal Elbow Connectors (`r=8`)

```svg
<!-- Two-bend horizontal -> vertical -> horizontal (right+down), mid = (x1 + x2) / 2 -->
<path d="M x1,y1 H mid-8 Q mid,y1 mid,y1+8 V y2-8 Q mid,y2 mid+8,y2 H x2"
      fill="none" stroke="{muted}" stroke-width="1.2" marker-end="url(#arrow)"/>

<!-- Single-bend L-path entering bottom edge from side -->
<path d="M x_right,y_port H x2-8 Q x2,y_port x2,y_port-8 V y_dst"
      fill="none" stroke="{muted}" stroke-width="1.2" marker-end="url(#arrow)"/>

<!-- Crossing hop on horizontal line over vertical line at cx -->
<path d="M x1,y H cx-8 a 8,8 0 0,1 16,0 H x2"
      fill="none" stroke="{muted}" stroke-width="1" stroke-dasharray="4,3" marker-end="url(#arrow)"/>
```

## 3. Arrow Label Mask (6–10px gap)

```svg
<!-- Horizontal arrow at ARROW_Y: mask bottom sits 7px above line -->
<rect x="MID_X-36" y="ARROW_Y-20" width="72" height="13" rx="2" fill="{paper}"/>
<text x="MID_X" y="ARROW_Y-10" fill="{soft}" font-size="8.5"
      font-family="'Noto Sans Mono', 'Consolas', monospace"
      text-anchor="middle" letter-spacing="0.06em">LABEL</text>
```

## 4. Node Box

```svg
<!-- 1. Opaque paper mask -->
<rect x="X" y="Y" width="W" height="H" rx="6" fill="{paper}"/>
<!-- 2. Styled box (standard: fill="#ffffff" stroke="{ink}"; focal: fill="{accent-tint}" stroke="{accent}") -->
<rect x="X" y="Y" width="W" height="H" rx="6" fill="#ffffff" stroke="{ink}" stroke-width="1"/>
<!-- 3. Rectangular type tag -->
<rect x="X+8" y="Y+8" width="36" height="13" rx="2" fill="transparent" stroke="rgba(45,49,66,0.35)" stroke-width="0.8"/>
<text x="X+26" y="Y+18" fill="{soft}" font-size="8"
      font-family="'Noto Sans Mono', 'Consolas', monospace"
      text-anchor="middle" letter-spacing="0.06em">TAG</text>
<!-- 4. Short title (<= 3-4 words, Vietnamese-safe) -->
<text x="CX" y="Y+39" fill="{ink}" font-size="13" font-weight="600"
      font-family="'Noto Sans', 'Segoe UI', Arial, sans-serif" text-anchor="middle">Node Title</text>
<!-- 5. Optional short sublabel (omit if redundant; use Noto Sans 11px for Vietnamese, Noto Sans Mono 10px for ASCII) -->
<text x="CX" y="Y+58" fill="{muted}" font-size="11"
      font-family="'Noto Sans', 'Segoe UI', Arial, sans-serif" text-anchor="middle">Short detail</text>
```

## 5. Bottom Legend Strip

```svg
<line x1="24" y1="LEGEND_Y-26" x2="VIEWBOX_W-24" y2="LEGEND_Y-26"
      stroke="rgba(45,49,66,0.12)" stroke-width="0.8"/>
<text x="24" y="LEGEND_Y" fill="{muted}" font-size="9"
      font-family="'Noto Sans Mono', 'Consolas', monospace" letter-spacing="0.12em">LEGEND</text>
```

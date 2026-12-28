# Style Guide

Single source of truth for semantic colors, series palette, and offline Vietnamese-safe typography.

## Semantic Roles

| Role | Purpose | Light (Default) | Dark |
|---|---|---|---|
| `paper` | Page background, node mask | `#f5f5f5` | `#2d3142` |
| `paper-2` | Secondary container fill | `#ececec` | `#393e53` |
| `ink` | Primary text, primary stroke | `#2d3142` | `#f5f5f5` |
| `ink-strong` | High-contrast text on warm accent fills | `#111111` | `#111111` |
| `muted` | Secondary text, default arrows | `#4f5d75` | `#bfc0c0` |
| `soft` | Sublabels, boundary labels | `#5a6580` | `#949eb2` |
| `rule` | Hairline borders | `rgba(45,49,66,0.12)` | `rgba(245,245,245,0.12)` |
| `rule-solid` | Stronger borders, baselines | `#bfc0c0` | `rgba(191,192,192,0.25)` |
| `accent` | Focal / 1–2 elements max | `#bf4520` | `#f08a59` |
| `accent-tint` | Fill for focal boxes | `rgba(191,69,32,0.08)` | `rgba(240,138,89,0.10)` |
| `link` | External calls, tool/API arrows | `#2e5aa8` | `#739fdf` |

## Series Palette (Multi-series charts only)

Fills sit at `0.18` opacity light (`0.22` dark); strokes use the full color. Reserve `accent` for the single focal series.

| Token | Light | Dark |
|---|---|---|
| `series-1` | `#7c8f6f` | `#9caf8f` |
| `series-2` | `#5e7a9b` | `#82a0c0` |
| `series-3` | `#b8915a` | `#d3ad7a` |
| `series-4` | `#9c6b50` | `#b88670` |
| `series-5` | `#6e6479` | `#8d8298` |

## Typography (Offline & Vietnamese-Safe)

Omit external Google Fonts links (`Font source: system`).

| Role | Family Stack | Size | Weight | Usage |
|---|---|---|---|---|
| `title` | `'Noto Serif', 'Liberation Serif', 'Times New Roman', serif` | `1.5–1.95rem` | `600` | Page H1 |
| `node-name` | `'Noto Sans', 'Segoe UI', Arial, sans-serif` | `12–13px` | `600` | Human/Vietnamese node labels |
| `sublabel` | `'Noto Sans', sans-serif` (`>=11px` for Vietnamese) or `'Noto Sans Mono', 'Consolas', monospace` (`10px` ASCII only) | `10–11px` | `400` | Optional short detail |
| `eyebrow` | `'Noto Sans Mono', 'Consolas', monospace` | `8px` | `500` | ASCII zone/type tags |
| `arrow-label` | `'Noto Sans Mono', 'Consolas', monospace` | `8.5px` | `400` | Short ALL-CAPS ASCII labels |
| `callout` | `'Noto Serif', Georgia, serif` *italic* | `14px` | `400` | Marginalia only (0 by default, 1 max) |

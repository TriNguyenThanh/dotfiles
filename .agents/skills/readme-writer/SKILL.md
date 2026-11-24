---
name: readme-writer
description: Write, edit, or review software project READMEs. Default to English and adapt the structure to the project; honor explicit language and format requests.
---

# README Writer

## Language and Format

- Write README content in English unless the user explicitly requests another language. The language of the conversation alone does not change this default.
- Follow any format, template, section order, or style the user requests. These instructions override all defaults below, including the centered header, section coverage, and visual style. Do not add sections that conflict with the requested format.
- For targeted edits, keep unrelated content unchanged; do not translate or restructure the entire README unless requested.

## Default Structure

Use a concise, professional style without emoji or decorative icons. Use standard Markdown, fenced code blocks with language labels, and tables when useful.

Start with a centered HTML header (`<div align="center">`) containing the project title, a one-sentence description, relevant badges, and navigation links, followed by a horizontal rule. Prefer `flat-square` badges; include only verified values and working destinations.

Cover four areas, combining sections where appropriate:

1. **Header:** Project identity and purpose.
2. **Introduction:** The problem, intended users, and key features.
3. **Setup and Usage:** Prerequisites, installation, configuration, runnable examples, and deployment when applicable.
4. **Closing Sections:** Testing, contribution guidance, license, and contact details when available.

Choose sections for the project type. Read [references/templates.md](references/templates.md) only when an outline would help.

## Evidence and Examples

- Inspect existing documentation, manifests, source entry points, build scripts, and deployment files before drafting.
- Derive commands, runtime requirements, API details, and deployment steps from the project. Follow its package and environment tools; for Python setup, use `uv`, `.venv`, and `requirements.txt`.
- Include at least one minimal usage example when writing a complete README. For a CLI, show commands and verified expected output; for an API, show a request and response; for a library, show an import and basic call.
- Explain environment variables in a table with name, purpose, required status, and default. Use placeholders for secrets and distinguish local development from production.
- Link to existing detailed docs rather than duplicating them. Use relative links for repository files and correct heading anchors for navigation.
- Do not invent features, benchmark results, supported versions, passing builds, release numbers, licenses, authors, or contact details. Omit unavailable details or state material gaps plainly.

## Review

Confirm the requested language and format take precedence, commands match project scripts, links and anchors resolve, code fences render correctly, and claims have repository evidence. Report which commands were actually tested and any remaining uncertainty; a formatting check alone does not establish runtime correctness.

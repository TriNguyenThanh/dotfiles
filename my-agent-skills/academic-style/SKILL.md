---
name: academic-style
description: 'Enforce rigorous academic tone, concise scientific writing without fluff or unnecessary jargon, Vietnamese reports and English AI documentation, a strict no-emoji policy in code, and uv and requirements.txt environment management.'
---

# Academic Style & Clean Coding Standards

Defines strict standards for academic writing, clean code, and virtual environment management across machine learning and data science projects.

## 1. Academic Writing Tone

### 1.1. Evidence-Based, Objective, and Direct
- Present information strictly grounded in empirical data, mathematical formulations, and verifiable results.
- Write concisely and directly to the point; avoid conversational filler.

### 1.2. Zero Fluff or Hyperbole
- **Forbidden:** Emotional phrasing, literary embellishments, hyperbolic praise (e.g., "groundbreaking", "miraculous", "remarkable", "outstanding").
- **Required:** Precise numerical and empirical reporting (e.g., "achieved 96.5% accuracy", "converged after 50 epochs").

### 1.3. Clear and Essential Scientific Terminology
- Use standard, widely accepted scientific terminology in appropriate context.
- Avoid obscure or unnecessarily convoluted academic jargon when clear scientific explanations suffice.
- When introducing mathematical formulations, state the practical mechanism and intuition alongside the equations.

### 1.4. Documentation Language
- Write documents intended as reports for human readers in Vietnamese, including academic reports, experiment reports, and summaries of results.
- Write documentation intended to support AI agents in English, including context documents, agent handoff notes, rules, instructions, and skill definitions (`SKILL.md`).
- Choose the language by the document's intended purpose, regardless of the conversation language or file format. Use Vietnamese only for report documents; use English for other documentation.
- Follow an explicit language request for the current task when it overrides these defaults.

---

## 2. Coding Rules

### 2.1. Strictly No Emojis or Icons in Code
- **Never use decorative icons or emojis anywhere in:**
  - Standard output and logs (`print`, logging statements, table labels).
  - Source code comments (`# comment`).
  - Function names, attributes, docstrings.
  - Plot titles, labels, or legends (`plt.title`, `plt.xlabel`, `plt.ylabel`, `plt.legend`).
- Use plain text, standard alphanumeric characters, and conventional punctuation only.

### 2.2. Clean and Standardized Code Structure
- Use concise, self-documenting variable names following established libraries (e.g., `scikit-learn` conventions: `fit`, `predict`, `coef_`).
- Implement defensive programming: handle edge cases and numerical stability without unnecessary complexity.

---

## 3. Virtual Environment & Package Management

### 3.1. Mandatory Use of `uv` and `requirements.txt`
- Centralize all project dependencies in `requirements.txt`.
- Always use `uv` for environment setup and package management:
  - Create virtual environment: `uv venv` (creates `.venv`).
  - Install dependencies: `uv pip install -r requirements.txt`.
  - Add new dependencies: append to `requirements.txt` and synchronize via `uv pip install -r requirements.txt`.

### 3.2. Execution Inside Virtual Environment
- Never install packages into or run directly from the global system Python (`/usr/bin/python`).
- Always execute scripts and tests through the virtual environment interpreter: `.venv/bin/python <script.py>` or `uv run python <script.py>`.
- Ensure Jupyter Notebook kernels point explicitly to the `.venv` interpreter.

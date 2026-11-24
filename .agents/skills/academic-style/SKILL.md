---
name: academic-style
description: 'Enforce rigorous academic tone, concise scientific writing without fluff or unnecessary jargon, a strict no-emoji policy in code, uv and requirements.txt environment management, and the requested git commit format without co-author attribution.'
---

# Academic Style & Clean Coding Standards

Defines strict standards for academic writing, clean code, virtual environment management, and git workflows across machine learning and data science projects.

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

---

## 4. Git Commit Standards

### 4.1. Commit Message Format
- Strictly enforce the conventional commit structure:
  ```text
  <action>(<feature>): <message>
  ```
  - `<action>`: Standard action type (`feat`, `fix`, `docs`, `refactor`, `perf`, `test`, `chore`).
  - `<feature>`: Affected module, component, or pipeline stage (e.g., `preprocessing`, `training`, `loss`, `dataset`, `eval`).
  - `<message>`: Concise, imperative description of the change.

### 4.2. No Co-Author Attribution
- Never append `Co-Authored-By` or any co-author lines to git commit messages.

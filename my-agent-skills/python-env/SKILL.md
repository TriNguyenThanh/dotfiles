---
name: python-env
description: Always use uv and requirements.txt to manage virtual environments (.venv) and project dependencies in Python projects.
---

# Python Environment Management with uv & requirements.txt

Standardizes virtual environment creation and package dependency management for all Python projects.

## 1. Core Principles
- **Never use system Python:** Strictly forbid installing packages (`pip install`) into global system Python (`/usr/bin/python`).
- **Centralized dependencies:** Track all dependencies and version constraints inside `requirements.txt`.
- **Always use `uv`:** Leverage `uv` for high-performance environment management and deterministic package installation.

---

## 2. Standard Workflow

### 2.1. Initialize Virtual Environment (.venv)
```bash
uv venv
```

### 2.2. Install Dependencies from `requirements.txt`
```bash
uv pip install -r requirements.txt
```

### 2.3. Add or Update Packages
1. Add the package specification to `requirements.txt`.
2. Synchronize the environment:
   ```bash
   uv pip install -r requirements.txt
   ```
   Or if installed directly, immediately record it in `requirements.txt`:
   ```bash
   uv pip install <package_name>
   ```

---

## 3. Execution Rules

- **Run scripts:**
  ```bash
  .venv/bin/python script.py
  # or
  uv run python script.py
  ```
- **Run tests:**
  ```bash
  .venv/bin/pytest
  ```
- **Jupyter Notebook Kernel:**
  Register the virtual environment kernel when needed:
  ```bash
  .venv/bin/python -m ipykernel install --user --name=project_venv --display-name "Python (venv)"
  ```

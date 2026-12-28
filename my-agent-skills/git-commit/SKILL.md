---
name: git-commit
description: Write or revise Git commit messages with a conventional subject, concise change-detail bullets, and no co-author attribution. Use when drafting a commit message or creating a requested commit.
---

# Git Commit Messages

Use this format:

```text
<action>(<feature>): <message>

- <concise detail of a meaningful change>
- <another change detail, when needed>
```

- `<action>`: Use a standard type such as `feat`, `fix`, `docs`, `refactor`, `perf`, `test`, or `chore`.
- `<feature>`: Name the affected module, component, or pipeline stage.
- `<message>`: Write a concise, imperative summary.
- Separate the subject from the body with one blank line.
- Always include one or more body lines beginning with `- ` that describe the main changes in the commit.
- Keep each bullet short and concrete. Group related edits, omit trivial details, and avoid repeating the subject or listing every changed file. Use only as many bullets as needed to make the changes clear.
- Never append `Co-Authored-By` or any other co-author attribution lines.

Example:

```text
fix(sync): prevent duplicate answer writes

- Reuse the existing answer when its identity matches
- Preserve the original creation time during updates
```

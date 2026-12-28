---
name: code-learning-guide
description: Explain existing code for learning by translating its flow into pseudocode, breaking down the pseudocode's main parts, and describing the purpose and effects of configuration values.
---

# Code Learning Guide

Use this skill when a user wants to understand code, a function, a module, or configuration. Teach how the selected code works without changing it unless the user also requests an implementation change.

## Explanation workflow

1. Identify the requested scope and the code's role in the surrounding program. Read relevant definitions, callers, data structures, and configuration sources when they affect the explanation.
2. Trace the execution and data flow in source order. Group tightly related statements where that makes the explanation clearer; preserve meaningful branches, loops, early returns, side effects, and error paths.
3. Translate that flow into one coherent pseudocode block. Keep it language-neutral and close enough to the source that the learner can map its steps back to the code. Add source line references to the pseudocode or its surrounding explanation when available.
4. Explain the pseudocode's main parts in execution order. For each part, state its input, operation, and resulting value or side effect. Define unfamiliar terms briefly and explain why the step exists.
5. Cover configuration separately when it is present or relevant. For each important setting, state its current value, what behavior it controls, and what is likely to happen if it is increased, decreased, disabled, or changed to another valid value. Explain dependencies and trade-offs when supported by the code or documentation.
6. Distinguish verified behavior from inference. If the effect of a value depends on runtime conditions, framework behavior, or external services that cannot be confirmed from the available source, say what remains uncertain instead of presenting a guess as fact.

## Pseudocode requirements

- Use readable operations such as `IF`, `ELSE`, `FOR EACH`, `CALL`, `RETURN`, and `UPDATE`; do not copy source syntax line by line and relabel it as pseudocode.
- Preserve conditions, ordering, data transformations, and observable effects. Do not omit a branch or error case that changes the result.
- Prefer one block for a function or logical flow. For large scopes, split into named phases and state how the phases connect.
- Do not invent behavior that is absent from the source. Mark illustrative values and examples as examples.
- When the source is long, focus on the requested region and explain omitted helpers only to the extent needed to understand the flow.

## Configuration explanations

Configuration includes values from constants, environment variables, command-line options, configuration files, framework settings, and model or training parameters.

For each setting that materially affects the requested behavior, explain:

- the setting name and observed value or default;
- the subsystem or behavior it controls;
- the consequence of changing it to a relevant alternative;
- constraints, interactions, or trade-offs established by the source or project documentation.

Do not claim that every setting has an independent effect. Trace where a setting is read and how it is used. If alternatives are not obvious, describe only the consequences that can be established and identify the uncertainty.

## Teaching style

- Default to Vietnamese explanations unless the user requests another language. Preserve source identifiers and standard technical terms; define a term when it first matters.
- Be concise, direct, and evidence-based. Avoid filler, praise, and unexplained jargon.
- Start with a short statement of the code's purpose, then present pseudocode, explain its main parts, and finish with relevant configuration effects or a compact summary.
- Use small, concrete examples only when they clarify a condition, value transformation, or configuration effect.
- Do not expose secrets when explaining configuration. Refer to secret values by name or masked form.

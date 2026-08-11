# Domain docs

This repository uses a single-context domain-documentation layout.

## Before exploring

Read these sources when they exist:

- `CONTEXT.md` for the project glossary and domain model
- relevant ADRs under `docs/adr/`
- `PRD.md` for product requirements

Proceed silently when `CONTEXT.md` or `docs/adr/` does not exist. Create domain documentation only when terminology or an architectural decision needs to be recorded.

## Vocabulary

Use the terms defined by `CONTEXT.md` in issues, implementation plans, tests, and code. Do not introduce synonyms for established concepts. If a required concept is missing, identify the gap before inventing terminology.

## Architectural decisions

Surface conflicts with existing ADRs explicitly. Do not silently override a recorded decision.

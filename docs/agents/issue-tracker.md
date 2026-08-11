# Issue tracker: GitHub

Issues and specs for this repository live in GitHub Issues at `spockey4711/QuotaNotch`. Use the `gh` CLI for all operations.

## Conventions

- Create one GitHub issue per independently deliverable ticket.
- Create issues in dependency order so blocking relationships can reference existing issue numbers.
- Read an issue and all comments with `gh issue view <number> --comments`.
- Apply and remove labels with `gh issue edit`.
- Apply `ready-for-agent` to tickets that are fully specified and can be implemented independently once their blockers are closed.
- Do not close or modify a parent issue while publishing child tickets.

## Blocking relationships

Use GitHub's native issue dependencies where available. If native dependencies are unavailable, add a `Blocked by` section containing links to the blocking issues.

A ticket is ready to start when all of its blockers are closed. Work the ready frontier rather than relying only on issue-number order.

## Pull requests as a triage surface

**PRs as a request surface: no.**

## Repository resolution

Run tracker commands inside this clone so `gh` resolves `spockey4711/QuotaNotch` from the `origin` remote. When that is not possible, pass `--repo spockey4711/QuotaNotch` explicitly.

# QuotaNotch agent instructions

## Project

QuotaNotch is a native macOS 14+ app that combines media controls with Codex and Claude usage limits in the notch. `PRD.md` is the product source of truth.

- Keep the application native to macOS and use SwiftUI where practical.
- Preserve media and display behavior inherited from Boring Notch unless the PRD explicitly reduces it.
- Keep QuotaNotch-specific provider data and UI modules separate from retained upstream logic.
- Treat CodexBar output as untrusted input.
- Never persist or log credentials, account identities, raw provider output, or unfiltered standard error.
- Do not add telemetry, external crash reporting, provider network access, shell execution, or automatic updates.
- Keep Codex and Claude querying independent so one provider cannot block or break the other.
- Keep the full fork GPLv3 and preserve required upstream and dependency attribution.

## Agent skills

### Issue tracker

Issues are tracked in GitHub at `spockey4711/QuotaNotch`. See `docs/agents/issue-tracker.md`.

### Triage labels

Use the default triage vocabulary. See `docs/agents/triage-labels.md`.

### Domain docs

This repository uses the single-context layout. See `docs/agents/domain.md`.

## Maintaining this file

Keep this file for knowledge useful to almost every future agent session in this project.
Do not repeat what the codebase already shows; point to the authoritative file or command instead.
Prefer rewriting or pruning existing entries over appending new ones.
When updating this file, preserve this bar for all agents and keep entries concise.

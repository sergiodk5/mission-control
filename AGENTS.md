# Repository Guidelines

## Project Structure & Module Organization

Mission Control is a personal Claude Code skill implemented with Bash and `jq`.

- `lib/` contains deterministic, standalone helpers. Keep business logic here when it can run without an MCP or network call.
- `test/` contains matching `test/test-*.sh` scripts and synthetic fixtures in `test/fixtures/`.
- `SKILL.md` defines MCP-driven orchestration and user-facing behavior; `daily-template.md` is the authoritative daily-report layout.
- `README.md` documents installation, commands, and configuration. `config.example.json` shows configuration shape.

## Build, Test, and Development Commands

There is no build step. Run the full test suite before submitting changes:

```bash
for f in test/test-*.sh; do bash "$f"; done
```

Run a focused test while developing a helper, for example:

```bash
bash test/test-config.sh
```

The local runtime dependencies are Bash, `jq`, and `git`; `gh` and the Slack, Linear, and Google Calendar MCPs are required for the installed skill's full workflow.

## Coding Style & Naming Conventions

Write portable Bash with `#!/usr/bin/env bash` and `set -eu`. Quote expansions unless intentional word splitting is required. Use lowercase, hyphenated helper names such as `render-asks.sh`; name each corresponding test `test/test-render-asks.sh`.

Keep helpers deterministic and input/output-focused. Put live Slack, Linear, Calendar, or GitHub orchestration in `SKILL.md`, not in `lib/`. Use `jq` for JSON transforms rather than fragile text parsing.

## Testing Guidelines

Every changed helper needs a focused fixture-driven test, with no live MCP calls. Add synthetic fixture data under `test/fixtures/` when necessary. Tests should exit nonzero on failure and print a concise `PASS:` result on success. Run the entire suite, not just the changed test, before opening a PR.

## Documentation, Privacy & Configuration

Keep documentation synchronized with behavior in the same PR: update README Usage and `lib/help.sh` for mode changes, README Configuration for config-key changes, and both `daily-template.md` and the report section of `SKILL.md` for report-shape changes.

Never commit credentials or real captured Slack/Calendar data. Fixtures must use synthetic names, IDs, channels, and messages. User state belongs under `~/.mission-control/`, outside this repository.

## Commits & Pull Requests

Branch from `main` and open a focused PR; do not commit directly to `main`. Use lowercase conventional-style subjects no longer than 72 characters, e.g. `fix: handle empty ask response` or `test: cover repo filter`. Include a clear description, linked issue when applicable, tests run, and screenshots only for user-visible rendered output.

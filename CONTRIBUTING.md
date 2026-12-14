# Contributing

mission-control is a small Bash + `jq` skill. Keep changes tight and the suite green.

## Architecture split

- **Deterministic logic → `lib/*.sh`.** Each helper is fixture-driven with **no live MCP**, and has a matching `test/test-*.sh`. Add or extend a test alongside any helper change.
- **MCP-driven orchestration + report shape → `SKILL.md`** (and `daily-template.md`). The LLM resolves tool ids and drives the MCP calls there; the deterministic helpers do the testable work.

If you can compute it without a network/MCP call, it belongs in `lib/` behind a test. If it needs Slack/Linear/Calendar/`gh`, it belongs in `SKILL.md` prose.

## Run the suite before a PR

```bash
for f in test/test-*.sh; do bash "$f"; done
```

All tests must pass. `master` stays green.

## PR-based norm

- Branch off `master`, open a PR — never commit straight to `master`.
- Lowercase, ≤72-char, prefixed commit messages (`feat:`, `fix:`, `docs:`, `test:`…).
- Keep diffs focused; one logical change per PR where practical.

## No real data, no secrets

- Fixtures under `test/fixtures/` are **synthetic only** — no real colleague names, user ids, channel ids, or message text. This is a personal tool; practice data-minimization.
- Never commit secrets/tokens. Captured Slack content is untrusted data — redact secrets before anything is stored or drafted.

## Doc-sync rule

Docs ship with behavior, in the **same PR**:

- A new/changed **mode** → update the README **Usage** section and `lib/help.sh`.
- A new/changed **config key** → update the README **Configuration** table.
- A change to the daily report's **structure** → update `daily-template.md` (authoritative) and §7 of `SKILL.md` together.

A feature the user can't discover is half-done.

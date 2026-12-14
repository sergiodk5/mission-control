# Mission Control

A personal Claude Code skill that tracks your work across many parallel/long-running
Claude sessions and multiple repos — for daily planning, standups, "why did we decide X",
open-loop tracking, and a cold-start resume brief at the end of each day.

It runs entirely on your machine: Bash + `jq` + `git` + the `gh` CLI, plus a few optional
MCP connectors (Slack, Linear, Google Calendar). No server, no database — just JSON files
under `~/.mission-control/`.

## How it works (shared code, private data)

Everyone runs their **own copy** with their **own** `~/.mission-control/` stores on their
own machine. We share the *logic* (this repo), never the *data*: your captured Slack asks,
decisions, and reports stay local to you. **Nobody sees anyone else's captures.** There is
no shared/synced state and no multi-tenant model — just a per-user config.

## Install

**Prerequisites** — all are **required**. `install` verifies them and fails (pointing you at
what's missing) rather than silently disabling features; connect everything, then re-run `install`.
- `jq` — (`brew install jq` or your package manager).
- `gh`, authenticated — for GitHub verification (`brew install gh` then `gh auth login`).
- MCP connectors (connect all three in your Claude settings):
  - **Slack** → inbound/outbound ask capture + decisions
  - **Linear** → cycle priorities, issue enrichment, `promote`
  - **Google Calendar** → meetings in `morning`/`standup`

If a required MCP or identifying ID is missing, the dependent feature **fails with a pointer to
`install`** instead of running in a half-configured state.

**Steps**
1. Clone into your Claude skills directory:
   ```bash
   git clone https://github.com/sergiodk5/mission-control.git ~/.claude/skills/mission-control
   ```
2. Run the guided installer in Claude Code:
   ```
   /mission-control install
   ```
   It detects your tools/MCPs (guiding you to connect any that are missing), auto-discovers
   your Slack user id + Linear team id (with your confirmation), scaffolds `~/.mission-control/`,
   and writes `config.json`. Re-run `install` (or `doctor`) anytime to repair/verify.
3. Try it:
   ```
   /mission-control morning
   ```

## Usage

Invoke any mode as `/mission-control <mode>`. **Nothing is mandatory** — the tool only ever *reads* your work; you decide when to ask it. The value compounds if you bookend your day with two of them.

### `morning` — start of day
- **When:** first thing, before you dive into a session.
- **Why:** across many parallel Claude sessions and repos it's easy to lose the thread of what's open and who's waiting on you.
- **You get:** where to resume (open/aging work + notes), today's PRs · meetings · 🎯 cycle priorities, and your open loops (📨 awaiting your reply · 👉 you're chasing) — in one glance.

### `wrap` — end of day
- **When:** before you stop. *(Optional — skip it and nothing breaks; you just won't have a resume brief.)*
- **Why:** so tomorrow-you (or a fresh Claude session) can pick up cold without reconstructing where you left off.
- **You get:** the day's report + a cold-start resume brief per open item (next step, key files, decisions) + what shipped / still open / tomorrow's plan.

### `standup` — when your team does standup
- **When:** at standup time. Add `eod` if you post at end of day for the next day.
- **Why:** hand-writing standups is tedious and easy to forget things.
- **You get:** a ready Slack **draft** (yesterday / today / blockers) built from your real activity — you review and post. It never posts for you.

### On-demand — reach for these when you need them
| Command | When & why you'd use it |
|---|---|
| `today` · `yesterday` · `YYYY-MM-DD` | Look up **one day's report** (verified vs. unconfirmed work). `morning` *plans* your day; `today` just *reports* one. (`wrap` already reports today.) |
| `note ask\|decision\|todo "…"` | The moment something lands you'll forget — an **ask** waiting on you, a **decision** (`--why "…"`), or a **to-do**. Captures it so it resurfaces. |
| `why <id\|topic>` | "Why did we decide X?" — pull it from your decision log instead of digging through Slack/Linear. |
| `promote <id>` | A caught ask/decision/todo deserves a ticket → drafts a Linear issue for your approval (never auto-creates). |
| `awaiting response` · `awaiting others` (`chase`) | When you want just the open loops: 📨 awaiting you · 👉 you're chasing — so nothing slips. |
| `done` · `dismiss <id>` | Once you've handled something, stop it from surfacing. |
| `ignore [kind] "<value>"` | Mute noise into a typed list — `meeting` (calendar event), `sender` (bot/person), `repo` (exclude from the report), or `channel` (skip in the Slack ask-scan). Confirms the target list before writing; omit the kind and it asks which list. E.g. `ignore meeting "Lunch"`, `ignore channel "#random"`. |
| `install` · `setup` · `doctor` | First run, or to re-check your setup (MCPs, ids, tools) anytime. |
| `help` | See every command with examples. |

> **Rule of thumb:** `morning` to start → work → `wrap` to close. Everything else is there when you need it.

> New here? Run `/mission-control help` for the full command reference with examples.

## Configuration (`~/.mission-control/config.json`)

`install` writes your `slack_user_id` + `linear_team_id`. The rest are optional overrides (see `config.example.json`); any unset key falls back to a built-in default:

| Key | Purpose | Default |
|---|---|---|
| `slack_user_id` / `linear_team_id` | your identity (required; set by `install`) | — |
| `linear_teams` | **extra** cross-squad Linear team ids for cycle priorities — `morning` 4b iterates the union of `linear_team_id` + these (primary first, deduped), so your home team is never dropped. Empty/unset → just `[linear_team_id]`. Set by `install` when you pick more than one team. | `[]` (uses `linear_team_id`) |
| `timezone` | IANA tz stamped in the report header | machine tz |
| `ignored_senders` | senders never treated as inbound asks (bots/digests) | `["automation-bot","daily update","reminder","digest"]` |
| `response_reactions` | emoji that count as "I answered this" | `["approved","white_check_mark","heavy_check_mark","+1","thumbsup","done"]` |
| `ask_words` | keywords that mark a message as an ask | `["can","could","would","please","pls","plz","need","kindly"]` |
| `ignored_meetings` | calendar summaries to never report (case-insensitive substring) — extend via `/mission-control ignore meeting "…"` | `[]` |
| `ignored_repos` | repos excluded from the daily report / aging (basename, case-insensitive) — extend via `/mission-control ignore repo "…"` | `[]` |
| `ignored_channels` | Slack channels skipped in the ask-scan (exact `channel_id` or lowercase name substring) — extend via `/mission-control ignore channel "…"` | `[]` |
| `repo_layers` | repo name → layer tag for `[BE]`/`[FE]` grouping; unmapped repo → no tag | `{}` |
| `working_days` | your working week (feeds last/next-working-day) | `["Mon","Tue","Wed","Thu","Fri"]` |
| `standup_eod_hour` | local hour after which plain `standup` recommends `standup eod` | `15` |

**Localizing ask-detection (`ask_words`).** A term only counts as an ask when it **leads a sentence** (start of message or after `.!?`), so a mid-sentence "would" in banter doesn't false-flag; a `?` always counts. The default is English — non-English users should override with their own verbs, e.g. German:

```json
"ask_words": ["can","could","would","please","pls","plz","need","kindly","kannst","könntest","würdest","bitte","brauche"]
```

(Terms are regex alternatives — use plain words. This makes "kannst du das reviewen" register as an ask even without a `?`.)

## Privacy

Data-minimization by design (not a compliance regime — it's a personal, local, single-user
tool): own DMs/threads only, store a gist + link rather than full message bodies, redact
secrets, keep everything local under `~/.mission-control/`. `config.json` is per-user and
git-ignored.

## Contributing

It's a small Bash + `jq` codebase with a fast test suite — every helper in `lib/` has a
matching `test/test-*.sh` (fixture-driven, no live MCP). Run the suite before sending a change:

```bash
for f in test/test-*.sh; do bash "$f"; done
```

Deterministic logic lives in `lib/*.sh`; MCP-driven orchestration lives in `SKILL.md` mode
sections. See **[CONTRIBUTING.md](CONTRIBUTING.md)** for the full guide — the architecture split, the PR norm, the no-real-data rule, and the doc-sync rule (a new mode or config key updates this README in the same PR).

## License

[MIT](LICENSE)

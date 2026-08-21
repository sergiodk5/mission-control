#!/usr/bin/env bash
# Prints the full command reference for mission-control.
# Single runtime source of truth for `/mission-control help` (and --help/-h).
set -eu
cat <<'EOF'
Mission Control — daily engineering review across all your Claude Code sessions & repos.

USAGE
  /mission-control <mode> [args]          (default mode: today)

DAILY RHYTHM
  morning                       Start-of-day rundown: recap last working day · open/aging work ·
                                🎯 cycle priorities · today's PRs + meetings · 📨 awaiting you ·
                                👉 awaiting others · 🗒️ to-dos
                                  e.g.  /mission-control morning
  wrap [day]                    End-of-day: write the report, save cold-start resume context,
                                summarize shipped / still-open / plan for next working day
                                  e.g.  /mission-control wrap
  standup [day] [eod]           Slack standup DRAFT (yesterday / today / blockers). `eod` pre-drafts
                                the next working day's post. Draft only — you post it.
                                  e.g.  /mission-control standup        /mission-control standup eod
  today | yesterday | YYYY-MM-DD
                                Daily report for that day (verified facts vs unconfirmed claims)
                                  e.g.  /mission-control today          /mission-control 2026-06-20

CAPTURE
  note ask "<text>"             Capture an inbound ask (someone is waiting on you)
                                  e.g.  /mission-control note ask "A teammate wants the PROJ-844 spec reviewed"
  note decision "<text>" --why "<rationale>"
                                Log a decision and why it was made
                                  e.g.  /mission-control note decision "Option A replaces option B" --why "the migration was reversed"
  note todo "<text>"            Jot a pre-issue to-do
                                  e.g.  /mission-control note todo "add retry to the enrichment lambda"
                                (note also accepts: --with <person> --work-item <id> --link <url>)

OPEN LOOPS
  awaiting response             📨 inbound — asks waiting on YOUR reply
  awaiting others | chase       👉 outbound — things YOU asked, waiting on someone else
  done | dismiss <id>           Close an ask/todo so it stops surfacing (dispatches by id: todo:… → todos, else asks)
                                  e.g.  /mission-control done C0BB3SEKT7G:1782307774.544619
                                        /mission-control done todo:2026-06-24:add-retry-to-enrichment
  ignore [kind] "<value>"       Mute noise into a typed list — kind is meeting | sender | repo | channel
                                (meeting=calendar event · sender=bot/person · repo=exclude from report ·
                                channel=skip in Slack ask-scan). Confirms the target list before writing;
                                omit the kind and it asks which list.
                                  e.g.  /mission-control ignore meeting "Lunch"
                                        /mission-control ignore channel "#random"

RECALL & PROMOTE
  why <id|topic>                Why a decision was made (decision-log lookup; re-finds the thread if the link is dead)
                                  e.g.  /mission-control why option a       /mission-control why dec-9a7b665c
  promote <id>                  Draft a Linear issue from a caught ask/decision/todo (draft-first, never auto-creates)
                                  e.g.  /mission-control promote C0BB3SEKT7G:1782307774.544619
                                        /mission-control promote dec-9a7b665c   /mission-control promote todo:2026-06-24:add-retry

SETUP
  install | setup               Onboarding: connect required MCPs, discover your ids, scaffold config
  doctor                        Re-runnable dependency healthcheck (read-only)
  help | --help | -h            This message

Data lives locally in ~/.mission-control/ (private to you). Nothing posts to Slack or
creates/updates Linear issues without showing you a draft and getting your approval first.
EOF

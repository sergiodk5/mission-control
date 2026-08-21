# Golden reference — `slack_search_public_and_private` DETAILED output (synthetic)

Representative shape of the **detailed** (`response_format="detailed"`, `include_context=false`)
search result that SKILL.md §A shapes into candidates. Synthetic data only (no real people/ids).
The exact bytes vary by host/MCP version — this is a *reference for the extraction rules*, not a
format to parse rigidly. Its shaped output is `slack-detailed-candidates.json` (validated in tests).

**Why detailed, not concise (issue #29):** on a real host `response_format="concise"` returns a flat
numbered list — `1. DM with … - Name: text 56486512-03-04` — with **no channel_id** and an
**obfuscated** trailing token (NOT a Slack ts), so candidates cannot be shaped. Only `detailed`
carries the real `Channel: (ID: …)`, `From: … (ID: …)`, `Message_ts:` and `Permalink:` fields below.

```
### Result 1 of 2
Channel: DM (ID: D09SAMPLE1)
Participants: Alice Anderson (ID: UALICE), You (ID: UME)
From: Alice Anderson <alice@example.com> (ID: UALICE)
Time: 2026-06-26 16:39:48 EEST
Message_ts: 1782307774.544619
Permalink: [link](https://example.slack.com/archives/D09SAMPLE1/p1782307774544619)
Text:
can you review the deploy checklist before 5? need your sign-off

---

### Result 2 of 2
Channel: #eng-platform (ID: C07SAMPLE9)
Participants: Bob Brown (ID: UBOB), You (ID: UME)
From: Bob Brown <bob@example.com> (ID: UBOB)
Time: 2026-06-26 16:40:01 EEST
Message_ts: 1782308001.119000
Permalink: [link](https://example.slack.com/archives/C07SAMPLE9/p1782308001119000)
Text:
@self could you take a look at PR 412 today?
it's blocking the release — same thread as the standup note

---
```

## Quirks this reference exercises
- **`Channel:` line carries the id in `(ID: …)`** — `DM (ID: D…/G…)` or `#channel (ID: C…)`. The id in parens → `channel_id`. (The human names live on the separate `Participants:` line, not the `Channel:` line — don't mine the name from `Channel:`.)
- **`From:` line is `<Display Name> <email> (ID: <UID>)`** — the `(ID: …)` → `ask_from_id`; the display name (before the `<email>`) → `ask_from`.
- **`Text:` value starts on the NEXT line** and may wrap onto several lines — join continuation lines into one `ask_text` (collapse leading indent to a single space).
- **`include_context=false` drops the bulky `Context before/after:` blocks** (the capture default — keeps tokens down while retaining the fields above). With context enabled, collapsed surrounding messages render as **`[See result above]`** lines — those are **not** candidate fields; **drop them**, never emit as `ask_text` or a `messages[]` entry.

<!-- AUTHORITATIVE STRUCTURE — do not reorder, rename, add, or drop sections.
     SKILL.md §7 fills each {{token}} deterministically. After a fill, NO {{…}} token
     may remain: a section with no content gets its explicit empty marker (e.g. `- None`).
     Repeatable sections (Work by Repo, Technical Decisions, Problems, Unconfirmed) repeat
     their item block per item; HTML comments are guidance and may stay in the output. -->
# Engineering Daily Report — {{DATE}} ({{TZ}}) · generated {{GENERATED_AT}}

## Executive Summary
- **Main outcome:** {{main_outcome}}
- **Top contribution:** {{top_contribution}}
- **Primary challenge:** {{primary_challenge}}
- **Next priority:** {{next_priority}}

## Work by Repo / Workstream
<!-- One ### block per repo touched that day. Confidence: ✅ verified | 🟡 corroborated | ⚪ inferred.
     If no verified work landed: replace the whole section body with `- None` -->
### {{repo}}
- **Objective:** {{objective}}
- **Shipped:** {{what_shipped}} {{confidence_tag}}
- **State:** {{state}}
- **Evidence:** {{source_links}}
- **Remaining:** {{remaining}}

## Technical Decisions
<!-- One bullet per decision; if none: `- None` -->
- **{{decision}}** — alternatives: {{alternatives}}; reasoning: {{reasoning}}

## Problems & Blockers
<!-- One bullet per problem; if none: `- None` -->
- **{{problem}}** — root cause: {{root_cause}}; attempts: {{attempts}}; status: {{resolution}}

## Collaboration
<!-- {{pr_reviews_authored}} = review-summary.sh markdown; if gh unavailable or no reviews in range,
     fill with that helper's empty/unavailable line -->
{{pr_reviews_authored}}

## 🗂 Open / Aging Work
<!-- {{open_aging}} = render-aging.sh output; if empty: `- None` -->
{{open_aging}}

## Learning & Friction
- **Learned:** {{learning}}
- **Friction:** {{friction}}

## ⚠️ Claimed but Unconfirmed
<!-- Transcript claims with no git/gh confirmation. NEVER list these as achievements.
     One bullet per claim; if none: `- None` -->
- {{unverified_claim}}

## Next-Day Plan
1. {{priority_outcome}}
2. {{secondary_task}}
3. **Blocker to resolve:** {{blocker}}
4. **Follow-up:** {{followup}}

---
_Sources scanned: {{session_count}} sessions across {{repo_count}} repos · GitHub via `gh` · generated {{GENERATED_AT}}._

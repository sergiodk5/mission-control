#!/usr/bin/env bash
set -eu
f="${1:?usage: extract-session.sh <transcript.jsonl>}"

session_id=$(jq -rc 'select(.sessionId!=null) | .sessionId' "$f" | head -1)
repo_path=$(jq -rc 'select(.cwd!=null) | .cwd' "$f" | head -1)
branch=$(jq -rc 'select(.gitBranch!=null and .gitBranch!="") | .gitBranch' "$f" | head -1)
started_at=$(jq -rc 'select(.timestamp!=null) | .timestamp' "$f" | head -1)
ended_at=$(jq -rc 'select(.timestamp!=null) | .timestamp' "$f" | tail -1)

objective=$(jq -rc '
  select(.type=="user" and ((.isMeta // false)|not) and ((.isSidechain // false)|not))
  | (if (.message.content|type=="string") then .message.content
     else ([.message.content[]? | select(.type=="text") | .text] | join(" ")) end)
  | select(type=="string" and length>0)
  | select(test("^<command-|^<local-command")|not)
  | select(test("^Caveat:")|not)
' "$f" | head -1)
final_summary=$(jq -rc 'select(.type=="assistant") | .message.content[]? | select(.type=="text") | .text' "$f" | tail -1)
message_count=$(jq -rc 'select(.type=="user" or .type=="assistant")' "$f" | wc -l | tr -d ' ')

pr_links=$(jq -rc 'select(.type=="pr-link") | {number:.prNumber,url:.prUrl,repo:.prRepository}' "$f" | jq -sc 'unique_by(.number)')
git_commits=$(jq -c 'select(.type=="assistant") | .message.content[]? | select(.type=="tool_use" and .name=="Bash") | .input.command | select(type=="string" and test("(^|[;&|])\\s*git commit"))' "$f" | jq -sc '.')
skills=$(jq -rc 'select(.attributionSkill!=null) | .attributionSkill' "$f" | sort -u | jq -Rsc 'split("\n") | map(select(length>0))')
tools=$(jq -rc 'select(.type=="assistant") | .message.content[]? | select(.type=="tool_use") | .name' "$f" | sort | uniq -c | awk '{print $2"\t"$1}' | jq -Rsc 'split("\n") | map(select(length>0) | split("\t") | {(.[0]): (.[1]|tonumber)}) | add // {}')

# edited file paths from Write/Edit/MultiEdit tool_use — used to detect tooling vs repo work
edited_paths=$(jq -rc 'select(.type=="assistant") | .message.content[]? | select(.type=="tool_use" and (.name=="Write" or .name=="Edit" or .name=="MultiEdit")) | .input.file_path // empty' "$f" | sort -u | jq -Rsc 'split("\n") | map(select(length>0))')
# mission-control's own runs: any Bash command invoking the mission-control skill
# or its store. Such a session is meta/tooling, never product work — keeps the
# tool from deep-reading its own footprint.
mc_hits=$(jq -rc 'select(.type=="assistant") | .message.content[]? | select(.type=="tool_use" and .name=="Bash") | .input.command // empty' "$f" \
  | grep -Ec '\.claude/skills/mission-control/lib/' || true)
is_mission_control=$(jq -n --argjson n "${mc_hits:-0}" '$n > 0')
# is_tooling: there were edits, but NONE under the session's repo (e.g. all under ~/.claude/skills or docs) → not real repo work
is_tooling=$(jq -n --argjson ep "$edited_paths" --arg rp "$repo_path" --argjson mc "$is_mission_control" \
  '$mc or (($ep|length>0) and ($rp|length>0) and ([$ep[] | select(startswith($rp + "/"))] | length == 0))')

high_signal=$(jq -n \
  --argjson pr "$pr_links" --argjson gc "$git_commits" \
  --argjson tl "$tools" --argjson mc "$is_mission_control" \
  '(($mc)|not) and (($pr|length>0) or ($gc|length>0) or (($tl.Write//0)>0) or (($tl.Edit//0)>0) or (($tl.MultiEdit//0)>0))')

jq -n \
  --arg session_id "$session_id" --arg transcript "$f" \
  --arg repo_path "$repo_path" --arg branch "$branch" \
  --arg started_at "$started_at" --arg ended_at "$ended_at" \
  --arg objective "$objective" --arg final_summary "$final_summary" \
  --argjson pr_links "$pr_links" --argjson git_commits "$git_commits" \
  --argjson skills "$skills" --argjson tools "$tools" \
  --argjson edited_paths "$edited_paths" --argjson is_tooling "$is_tooling" \
  --argjson message_count "$message_count" --argjson high_signal "$high_signal" \
  --argjson is_mission_control "$is_mission_control" \
  '{session_id:$session_id,transcript:$transcript,repo_path:$repo_path,branch:$branch,started_at:$started_at,ended_at:$ended_at,objective:$objective,final_summary:$final_summary,pr_links:$pr_links,git_commits:$git_commits,skills:$skills,tools:$tools,edited_paths:$edited_paths,is_tooling:$is_tooling,message_count:$message_count,high_signal:$high_signal,is_mission_control:$is_mission_control}'

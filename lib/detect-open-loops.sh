#!/usr/bin/env bash
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
input="${1:--}"
me="${2:-$(bash "$here/config.sh" slack_user_id)}"
ignored="$(bash "$here/config.sh" ignored_senders)"
[ -n "$ignored" ] || ignored='[]'
ignored_channels="$(bash "$here/config.sh" ignored_channels)"
[ -n "$ignored_channels" ] || ignored_channels='[]'
ask_words="$(bash "$here/config.sh" ask_words)"
[ -n "$ask_words" ] || ask_words='[]'
if [ "$input" = "-" ]; then data="$(cat)"; else data="$(cat "$input")"; fi

printf '%s' "$data" | jq -c --arg me "$me" --argjson ignored "$ignored" --argjson ignored_channels "$ignored_channels" --argjson ask_words "$ask_words" '
  # An ask is: a message containing "?", OR an ask-word that LEADS a sentence (start of the
  # message or right after .!?). Sentence-initial (not "anywhere") is what stops a mid-sentence
  # "would"/"can" in banter from false-flagging — the real false-positive in issue #5 item 4.
  # ask_words is config-driven (lib/config.sh default; localize via config.json) → regex alternatives.
  def is_ask($t; $words):
    ($t | test("\\?"))
    or (($words | length) > 0
        and ($t | test("(^|[.!?]\\s+)(" + ($words | join("|")) + ")\\b"; "i")));
  # Drop bot/digest/app senders: exact user_id match OR lowercase name substring.
  def is_ignored($thread):
    ($thread.ask_from_id // "") as $fid
    | ($thread.ask_from // "" | ascii_downcase) as $fname
    | ($ignored | any(. as $e | ($fid == $e) or ($fname | contains($e | ascii_downcase))));
  # Drop muted Slack channels (issue #26): exact channel_id match OR lowercase channel name substring.
  def is_ignored_channel($thread):
    ($thread.channel_id // "") as $cid
    | ($thread.channel_name // "" | ascii_downcase) as $cname
    | ($ignored_channels | any(. as $e
        | ($cid == $e)
        or (($cname | length) > 0 and ($cname | contains($e | ascii_downcase)))));
  [ .[]
    | . as $thread
    | ($thread.direction // "inbound") as $dir
    | select($dir == "outbound" or (($thread.ask_from_id // "") != $me))
    | select(is_ignored($thread) | not)
    | select(is_ignored_channel($thread) | not)
    | select(is_ask($thread.ask_text // ""; $ask_words))
    | (($thread.messages // [])
        | map(select(((.ts|tonumber) > ($thread.message_ts|tonumber))
                     and (if $dir == "outbound" then (.user_id != $me) else (.user_id == $me) end)))
        | length) as $replies
    | (if $dir == "outbound" then ($thread.counterpart_ack_reaction // false)
       else ($thread.my_ack_reaction // false) end) as $acked
    | { channel_id: $thread.channel_id,
        message_ts: $thread.message_ts,
        from: ($thread.ask_from // ""),
        gist: ($thread.ask_text // ""),
        link: ($thread.link // null),
        source: "slack",
        direction: $dir,
        responded: (($replies > 0) or $acked) }
  ]'

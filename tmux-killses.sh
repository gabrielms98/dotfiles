#!/usr/bin/env bash

current_session=$(rex whoami --json | jq -r '.session_id')

next_session=$(rex ls --json | jq -r --arg current "$current_session" '
    [.sessions[].session_id] as $ids
    | ($ids | index($current)) as $position
    | if ($ids | length) > 1 then $ids[($position + 1) % ($ids | length)] else empty end')

app=$(rex client ls --json | jq -r 'first(.clients[] | select(.info.kind == "app") | .client_id) // empty')

if [[ -n $next_session && -n $app ]]; then
    rex -C "$app" do session.select session_id="$next_session"
fi

rex kill "$current_session"

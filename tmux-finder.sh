#!/usr/bin/env bash

if [[ $# -eq 1 ]]; then
    selected=$1
else
    selected=$(find ~/Documents ~/.config/nvim ~/.config ~/Documents/personal ~/ ~/Documents/monument ~/Documents/lexyta -mindepth 1 -maxdepth 1 -type d | fzf)
fi

if [[ -z $selected ]]; then
    exit 0
fi

selected_name=$(basename "$selected" | tr . _)

session_id=$(rex ls --json | jq -r --arg name "$selected_name" 'first(.sessions[] | select(.label == $name) | .session_id) // empty')

if [[ -z $session_id ]]; then
    session_id=$(rex new "$selected_name" -c "$selected" --json | jq -r '.session_id')
fi

app=$(rex client ls --json | jq -r 'first(.clients[] | select(.info.kind == "app") | .client_id) // empty')

if [[ -z $app ]]; then
    echo "Session $selected_name is ready; open the Rex app to see it."
    exit 0
fi

rex -C "$app" do session.select session_id="$session_id"

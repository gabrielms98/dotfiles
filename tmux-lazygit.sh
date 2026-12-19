#!/usr/bin/env bash

# The server makes the new window active, but the app keeps showing the old
# tab unless told to select it.
win=$(rex window new lazygit -c "$PWD" --json -- lazygit | jq -r .window_id)
sid=$(rex whoami --json | jq -r .session_id)
rex do session.select session_id="$sid" window_id="$win" >/dev/null

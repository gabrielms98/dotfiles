#!/usr/bin/env bash

# Open difftree in a pane on the right, 30% wide, inside Rex; in place elsewhere.
if [ -n "$REX_BLOCK" ]; then
  rex split -b "$REX_BLOCK" --split=right --ratio 30 -c "$PWD" --label difftree -- ~/.config/difftree.sh "$@" >/dev/null
else
  exec ~/.config/difftree.sh "$@"
fi

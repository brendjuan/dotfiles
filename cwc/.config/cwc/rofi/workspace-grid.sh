#!/usr/bin/env bash
# open a 2x2 kitty grid in ~/Workspace/<name>
NAME="${1:-1}"
DIR="$HOME/Workspace/$NAME"
mkdir -p "$DIR"

kitty --session - <<EOF
layout grid
cd $DIR
launch
launch
launch
launch
EOF

#!/usr/bin/env bash
# Скриншот активного окна: geometry в глобальных координатах, затем swappy.
set -euo pipefail

geom=$(swaymsg -t get_tree | jq -r '
  first(
    .. | select(.focused? == true) | .rect
    | "\(.x),\(.y) \(.width)x\(.height)"
  )')

if [ -z "$geom" ] || [ "$geom" = "null" ]; then
    echo "не удалось определить геометрию активного окна" >&2
    exit 1
fi

grim -g "$geom" - | swappy -f -

#!/usr/bin/env bash
# Switch the desktop theme: desktop-theme [name]; without a name, pick one in noctalia's launcher.
set -euo pipefail

themes="${XDG_CONFIG_HOME:-$HOME/.config}/desktop-themes"
link="${XDG_CONFIG_HOME:-$HOME/.config}/umbriel/theme.toml"
state="${XDG_STATE_HOME:-$HOME/.local/state}/desktop-theme"

name="${1:-}"
if [ -z "$name" ]; then
  name="$(find -L "$themes" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort | noctalia dmenu -p Theme)" || exit 0
  [ -n "$name" ] || exit 0
fi
if [ ! -f "$themes/$name/umbriel.toml" ]; then
  echo "desktop-theme: unknown theme '$name'" >&2
  exit 1
fi

# also fails here, before anything changes, when noctalia isn't running
wallpaper="$(noctalia msg wallpaper-get)"
mkdir -p "$state"
current="$(cat "$state/current" 2>/dev/null || echo default)"
echo "$wallpaper" > "$state/$current.wallpaper"

# before noctalia.sh: a theme may derive its colors from the wallpaper
# shortcut: one wallpaper for all outputs, save per connector if monitors ever differ
saved="$(cat "$state/$name.wallpaper" 2>/dev/null || true)"
if [ -f "$saved" ]; then
  noctalia msg wallpaper-set "$saved"
fi
# before the steps that can fail: a retry must not save this wallpaper under the previous theme
echo "$name" > "$state/current"

# noctalia can time out while busy recoloring; the commands are safe to repeat
apply() {
  bash -e "$1" || { sleep 2; bash -e "$1"; }
}

# noctalia can't unset a key, so start from default's values and let the theme override them
apply "$themes/default/noctalia.sh"
if [ "$name" != default ] && [ -f "$themes/$name/noctalia.sh" ]; then
  apply "$themes/$name/noctalia.sh"
fi
if [ "$name" = default ]; then
  # config.toml always includes default, and umbriel rejects a file included twice
  rm -f "$link"
else
  ln -sfn "$themes/$name/umbriel.toml" "$link"
fi
umbriel msg config-reload

#!/usr/bin/env bash
# Self-check for desktop-theme.sh with fake noctalia/umbriel; run: bash assets/desktop-theme-test.sh
set -euo pipefail

script="$(dirname "$(realpath "$0")")/desktop-theme.sh"
HOME="$(mktemp -d)"
trap 'rm -rf "$HOME"' EXIT
unset XDG_CONFIG_HOME XDG_STATE_HOME
export HOME LOG="$HOME/log" FAKE_WALL="" FAKE_PICK="" FAKE_DOWN=0 FAKE_BROKEN=""
themes="$HOME/.config/desktop-themes"
state="$HOME/.local/state/desktop-theme"

mkdir -p "$HOME/bin" "$HOME/.config/umbriel" "$themes"/{default,aero}
cat > "$HOME/bin/noctalia" <<'F'
#!/usr/bin/env bash
[ "$FAKE_DOWN" = 1 ] && exit 1
[ "$*" = "msg applied-$FAKE_BROKEN" ] && exit 1
echo "noctalia $*" >> "$LOG"
if [ "$*" = "msg applied-aero" ] && [ -e "$HOME/busy" ]; then rm "$HOME/busy"; exit 1; fi
case "$*" in
  "msg wallpaper-get") echo "$FAKE_WALL" ;;
  dmenu*) cat > /dev/null; echo "$FAKE_PICK" ;;
esac
F
printf '#!/usr/bin/env bash\necho "umbriel $*" >> "$LOG"\n' > "$HOME/bin/umbriel"
chmod +x "$HOME/bin/"*
export PATH="$HOME/bin:$PATH"
for t in default aero; do
  touch "$themes/$t/umbriel.toml"
  echo "noctalia msg applied-$t" > "$themes/$t/noctalia.sh"
done
touch "$HOME/a.jpg" "$HOME/b.jpg"

fail() { echo "FAIL: $*" >&2; exit 1; }
run() { : > "$LOG"; rc=0; bash "$script" "$@" 2> "$HOME/err" || rc=$?; }
active() {
  [ "$(cat "$state/current")" = "$1" ] || fail "current is not $1"
  # default is always included, and umbriel rejects a file included twice
  local want="$themes/$1/umbriel.toml"
  [ "$1" != default ] || want=""
  [ "$(readlink "$HOME/.config/umbriel/theme.toml" || true)" = "$want" ] || fail "link is not $1"
}
logged() { grep -qxF "$1" "$LOG" || fail "not logged: $1"; }
no_wallpaper_set() { ! grep -q wallpaper-set "$LOG" || fail "unexpected wallpaper-set"; }

FAKE_WALL="$HOME/a.jpg"; run aero
[ "$rc" = 0 ] || fail "aero exited $rc: $(cat "$HOME/err")"
active aero; logged "noctalia msg applied-aero"; logged "umbriel msg config-reload"; no_wallpaper_set
[ "$(cat "$state/default.wallpaper")" = "$HOME/a.jpg" ] || fail "default wallpaper not saved"

FAKE_WALL="$HOME/b.jpg"; run default
active default; logged "noctalia msg wallpaper-set $HOME/a.jpg"
[ "$(cat "$state/aero.wallpaper")" = "$HOME/b.jpg" ] || fail "aero wallpaper not saved"

FAKE_WALL="$HOME/a.jpg"; FAKE_PICK=aero; run
active aero; logged "noctalia msg wallpaper-set $HOME/b.jpg"

FAKE_PICK=""; run
[ "$rc" = 0 ] || fail "cancel exited $rc"; active aero

run nope
[ "$rc" = 1 ] || fail "unknown theme exited $rc"; [ -s "$HOME/err" ] || fail "no error message"; active aero

FAKE_DOWN=1; run default
[ "$rc" != 0 ] || fail "noctalia down exited 0"; active aero
FAKE_DOWN=0

rm "$HOME/a.jpg"; FAKE_WALL="$HOME/b.jpg"; run default
[ "$rc" = 0 ] || fail "deleted wallpaper exited $rc"; active default; no_wallpaper_set

# a theme without noctalia.sh gets default's settings, not leftovers from the previous theme
mkdir "$themes/plain"; touch "$themes/plain/umbriel.toml"
run plain
[ "$rc" = 0 ] || fail "plain exited $rc"; active plain; logged "noctalia msg applied-default"

# retrying a switch that failed halfway keeps the previous theme's wallpaper
run default
touch "$HOME/c.jpg"; FAKE_WALL="$HOME/c.jpg"; FAKE_BROKEN=aero; run aero
[ "$rc" != 0 ] || fail "broken theme exited 0"
FAKE_WALL="$HOME/b.jpg"; FAKE_BROKEN=""; run aero
active aero
[ "$(cat "$state/default.wallpaper")" = "$HOME/c.jpg" ] || fail "retry overwrote default's wallpaper"

# noctalia can time out once while busy; the switch still completes
run default
touch "$HOME/busy"; run aero
[ "$rc" = 0 ] || fail "busy noctalia exited $rc"; active aero

echo ok

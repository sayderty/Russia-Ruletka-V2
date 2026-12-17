#!/bin/sh
set -eu
cd "$(dirname "$0")/../game"
# Never write test progress into a player's profile.
root="$(mktemp -d)"
export XDG_DATA_HOME="$root" HOME="$root" XDG_CACHE_HOME="$root" VERA_TEST_ROOT="$root"
"${GODOT:-godot}" --headless -s tests/ui.gd

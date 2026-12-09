#!/usr/bin/env bash
# luacheck over the released plugins and both shared libs (.luacheckrc).
#   scripts/dev/check_lua.sh            # blocking checks; exit 1 on a finding
#   scripts/dev/check_lua.sh --report   # every warning, never fails
# Blocking: syntax errors, unreachable code and loops that run at most once
# (5xx), a table field set twice (314), writing a read-only field (12x).
# The report adds unused or shadowed variables (2xx, 3xx, 4xx): worth a look,
# not worth a release of every plugin on their own.
# Needs luacheck (luarocks --lua-version 5.1 install luacheck; it does not run
# on Lua 5.5). Env: REPO, LUACHECK.
set -uo pipefail
DEV_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="${REPO:-$(cd "$DEV_DIR/../.." && pwd -P)}"
LUACHECK="${LUACHECK:-$(command -v luacheck || echo "$HOME/.luarocks/bin/luacheck")}"
[[ -x "$LUACHECK" ]] || { echo "error: luacheck not found (set LUACHECK)" >&2; exit 2; }
cd "$REPO" || exit 2
mapfile -t files < <(git ls-files --recurse-submodules '*.lua')
if [[ "${1:-}" == "--report" ]]; then
  "$LUACHECK" --no-color --codes --quiet -- "${files[@]}"
  exit 0
fi
"$LUACHECK" --no-color --codes --quiet --only 0 12 314 5 -- "${files[@]}"

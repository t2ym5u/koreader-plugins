#!/usr/bin/env bash
# Check the fleet against a newer KOReader: sync the local KOReader checkout,
# rebuild the emulator, link every plugin, then run specs, checks and the
# startup probe against that build. Nothing is pushed or published.
#
#   scripts/dev/koreader_upgrade_check.sh              # sync + build + checks
#   scripts/dev/koreader_upgrade_check.sh --no-sync    # checks only, current build
#
# Sync = fast-forward the checkout's master to upstream/master (the checkout
# must be on master, clean, with an `upstream` remote on koreader/koreader).
# Known traps handled here (2026-12-07):
#   - `kodev fetch-thirdparty` fails when a submodule's recorded commit is gone
#     from its shallow clone (l10n): the commit is fetched directly, then retry;
#   - the build's wget gives GitHub's release CDN 10 s and times out: a failed
#     download is fetched with curl, md5-checked, and the build is retried.
# At the end it prints the repo-radar command recording the check, to run
# yourself once the results are good.
# Env: REPO (monorepo root), KOREADER (checkout, default $REPO/../koreader),
#      WORK (scratch dir, default ${TMPDIR:-/tmp}/koplugins-dev),
#      RADAR (repo-radar CLI, default ~/Projets/github/repo-radar/src/cli.js).
set -uo pipefail
DEV_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO="${REPO:-$(cd "$DEV_DIR/../.." && pwd -P)}"
KOREADER="${KOREADER:-$(cd "$REPO/../koreader" 2>/dev/null && pwd -P)}"
WORK="${WORK:-${TMPDIR:-/tmp}/koplugins-dev}"
RADAR="${RADAR:-$HOME/Projets/github/repo-radar/src/cli.js}"
SKIP=" kakuro arrowwords startmenu boggleparty doubleornothing chesscourse _skeleton "
LOGS="$WORK/upgrade-check"

usage() { sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
SYNC=1
case "${1:-}" in
  "") ;;
  --no-sync) SYNC=0 ;;
  *) usage ;;
esac
[[ -d "$KOREADER/.git" ]] || { echo "KOReader checkout not found: $KOREADER (set KOREADER)" >&2; exit 1; }
mkdir -p "$LOGS"
step() { printf '\n== %s\n' "$*"; }
fail() { echo "FAILED: $*" >&2; exit 1; }

sync_checkout() {
  step "Sync $KOREADER with upstream/master"
  cd "$KOREADER" || exit 1
  [[ "$(git branch --show-current)" == master ]] || fail "checkout is not on master"
  [[ -z "$(git status --porcelain --untracked-files=no)" ]] || fail "checkout has local changes"
  git remote get-url upstream >/dev/null 2>&1 ||
    fail "no upstream remote: git -C $KOREADER remote add upstream https://github.com/koreader/koreader.git"
  GIT_TERMINAL_PROMPT=0 git fetch --quiet --no-tags upstream || fail "git fetch upstream"
  # Release tags only: upstream moves its `ota` tag, which would clobber the local one.
  GIT_TERMINAL_PROMPT=0 git fetch --quiet upstream 'refs/tags/v*:refs/tags/v*' || fail "git fetch tags"
  git merge --ff-only --quiet upstream/master || fail "master cannot fast-forward to upstream/master"
  echo "now at $(git describe --tags --match 'v*')"
}

fetch_thirdparty() {
  step "Submodules (kodev fetch-thirdparty)"
  cd "$KOREADER" || exit 1
  GIT_TERMINAL_PROMPT=0 ./kodev fetch-thirdparty >"$LOGS/fetch.log" 2>&1 && return 0
  # A recorded commit missing from a shallow submodule clone: fetch it by hash, retry once.
  git submodule status | sed -n 's/^[-+ ]\([0-9a-f]\{40\}\) \([^ ]*\).*/\1 \2/p' |
    while read -r sha path; do
      git -C "$path" cat-file -e "$sha^{commit}" 2>/dev/null && continue
      echo "fetching $path @ ${sha:0:9}"
      GIT_TERMINAL_PROMPT=0 git -C "$path" fetch --quiet origin "$sha"
    done
  GIT_TERMINAL_PROMPT=0 ./kodev fetch-thirdparty >"$LOGS/fetch.log" 2>&1 ||
    fail "fetch-thirdparty, see $LOGS/fetch.log"
}

build_emulator() {
  step "Build the emulator (kodev build)"
  cd "$KOREADER" || exit 1
  local attempt line dest md5 url
  for attempt in $(seq 1 15); do
    ./kodev build >"$LOGS/build-$attempt.log" 2>&1 && { echo "built (attempt $attempt)"; return 0; }
    line=$(grep -o "run download_archive [^ ]* [0-9a-f]\{32\} [^ ]*" "$LOGS/build-$attempt.log" | tail -1)
    [[ -n "$line" ]] || fail "build, see $LOGS/build-$attempt.log"
    read -r _ _ dest md5 url <<<"$line"
    echo "download failed: prefetching $(basename "$dest") with curl"
    mkdir -p "$(dirname "$dest")"
    curl -sSL --retry 3 --max-time 600 -o "$dest" "$url" || fail "curl $url"
    [[ "$(md5 -q "$dest" 2>/dev/null || md5sum "$dest" | cut -d' ' -f1)" == "$md5" ]] ||
      { rm -f "$dest"; fail "md5 mismatch for $dest"; }
  done
  fail "build still failing after 15 attempts"
}

[[ $SYNC == 1 ]] && { sync_checkout; fetch_thirdparty; build_emulator; }

# The newest emulator build, whatever the OS triple (older ones stay around).
KOREADER_EMU="$(ls -dt "$KOREADER"/koreader-emulator-*/koreader 2>/dev/null | head -1)"
[[ -n "$KOREADER_EMU" ]] || fail "no emulator build in $KOREADER (run without --no-sync)"
export KOREADER_EMU REPO WORK
VERSION="$(git -C "$KOREADER" describe --tags --match 'v*')"
echo
echo "KOReader $VERSION — emulator $KOREADER_EMU"

step "Link every plugin into $KOREADER/plugins"
"$REPO/scripts/link_plugins.sh" "$KOREADER/plugins" >"$LOGS/link.log" 2>&1 || fail "link_plugins.sh"
echo "$(grep -cE '^ +linked ' "$LOGS/link.log") new or updated links"

STATUS=0
run_check() {
  local name="$1"; shift
  step "$name"
  if "$@" >"$LOGS/$name.log" 2>&1; then echo "ok"; else echo "FAILED (see $LOGS/$name.log)"; STATUS=1; fi
  tail -3 "$LOGS/$name.log"
}
run_check specs "$DEV_DIR/run_specs.sh" --all
run_check globals "$DEV_DIR/check_globals.sh"
run_check i18n "$DEV_DIR/check_i18n.sh"
step "startup probe (every plugin loaded in a headless FileManager)"
"$DEV_DIR/kolua.sh" startup_cost.lua >"$LOGS/startup.log" 2>&1
if grep -q "^SUM(" "$LOGS/startup.log"; then
  grep -E "^SUM\(|OVER BUDGET|: [0-9]+ KB > " "$LOGS/startup.log"
  grep -q "OVER BUDGET" "$LOGS/startup.log" && echo "(memory budget: a warning, not a KOReader incompatibility)"
else
  echo "FAILED: the probe did not finish (see $LOGS/startup.log)"; STATUS=1
fi

step "Result"
if [[ $STATUS != 0 ]]; then
  echo "Some checks failed against KOReader $VERSION: fix them before recording the check."
  exit 1
fi
PATHS=("$REPO")
for dir in "$REPO"/*.koplugin; do
  id="$(basename "$dir" .koplugin)"
  [[ "$SKIP" == *" $id "* ]] || PATHS+=("$dir")
done
echo "Every check passed against KOReader $VERSION. Record it in repo-radar:"
echo
printf 'node %q audit' "$RADAR"
printf ' %q' "${PATHS[@]}"
printf ' --scope koreader --koreader-version %q --summary %q\n' "$VERSION" \
  "specs, globals, i18n and startup probe pass on the emulator"

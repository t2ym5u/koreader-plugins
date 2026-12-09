# Pitfalls (each one was hit for real)

## Loading and shared code

- **One `package.loaded` slot per shared module.** The first copy loaded
  wins. An outdated plugin left on the device (it can stay even after Plugin
  Manager's "remove") imposed its old `screen_base` on every game.
  - Fixed by `module_guard` (game-common 1.14.0).
  - Never load shared modules any other way. Test with
    `scripts/dev/realinstall_test.sh` plus a stale plugin.
- **Plugin-own modules must use `lrequire`, never `require("board")`.** The
  names collide across plugins.
- **KOReader restores `package.path` after loading plugins.** Any module
  loaded later (lazily) needs the plugin's own dirs prepended, which
  `lazyrequire` does.
- **Shared-lib files are listed from the lib's committed HEAD.** An
  uncommitted new module (for example `keyboard_widget.lua` in 2026-10)
  never ships, and Wordle/Hangman crashed on the device.
- **`_meta.lua` must not set `name`** (deprecated since KOReader 2026.03).
  KOReader keys a plugin on its directory name, which must equal
  `main.lua`'s `name`, or settings and stats go to the wrong file.
- **Raw FFI arrays have no bounds check.** textadventure keeps the story in
  an FFI `uint8_t[]`: an address taken from a crafted or damaged file wrote
  outside it and crashed KOReader (busted, without FFI, only raised an
  error). Validate the file's header at load, keep a margin past the end,
  check the pc and anything that can walk further (textadventure 1.1.11,
  checked against 12 real IF Archive stories on 2026-12-09).
- **A Blitbuffer colour compared with `==` to nil raises on the device.**
  `Blitbuffer.COLOR_*` are cdata whose `__eq` fails against a non-colour;
  busted (Lua 5.5, no FFI) cannot show it. Use `rawequal` or test for nil
  first (`keyboard_widget.lua`'s `sameColor`, found in a render 2026-12-09).
- **A field named like a method hides the method.** `self.undo = UndoStack`
  hides `Board:undo()`, so screens must call `Board.undo(self.board)`.
  nonogram, numberlink and slitherlink crashed on Undo because of this.
- **A plugin that patches KOReader's own code breaks on KOReader updates,
  with no error until the patched path runs.** opdsdir wraps `OPDSBrowser`;
  KOReader's "OPDS update" (2026-10-31) changed `checkSyncDownload`'s
  argument and `fetchFeed`'s return values, so the long-press Sync crashed
  KOReader and the catalog cache stopped working (fixed 2026-12-09).
  - Wrap with `...` and return every value; feature-detect the new API
    (opdsdir checks `setCatalogDownloadDir`) and keep both versions working.
  - Prefer wrapping a KOReader dialog to replacing it, or its new buttons
    disappear.
  - Specs with a stand-in class are not enough: also run the patched path
    against the real module of the KOReader checkout under the emulator
    (`kolua.sh`), on the current and the last stable versions.
- **Plugin Manager updating itself with parts not loaded yet.** Its methods
  live in parts loaded on first use (1.9.0). Once it has replaced its own
  folder, a part loaded afterwards is the new version's file running against
  the old code in memory, or a file that no longer exists. So before it
  installs, restores, removes or re-downloads its own folder, it loads every
  part (`PluginManager.loadAllParts`, test_lazy_parts_spec.lua).
- **The i18n table is global.** One key, one translation fleet-wide, so keep
  `scripts/dev/check_i18n.sh` at 0. "Classic" in one plugin is « Classiques »
  in another: use whole-phrase keys.

## Releases

- `bump_versions.sh` and the fleet bump re-bump plugins you just committed:
  they are no longer dirty, so run the fleet bump FIRST.
- `git push --follow-tags` does not push lib tags. Push tags explicitly.
- The manifest CI may push a `chore: regenerate manifest.json [skip ci]`
  commit. Fetch and rebase, keeping your manifest.
- `dist/` is gitignored, so use `git add -f dist/*.zip`. build_release does
  not delete zips of removed plugins.
- `raw_base_url` is manual. GitHub's raw CDN answers 200 even for a wrong
  branch, so check it.
- Archived repos cannot be pushed: unarchive through REST, push, then
  archive again. The release CI of a just-unarchived repo may fail on a tag
  race, which is harmless for a retired plugin.
- Forks have Actions and Issues disabled by default.
- A commit made in an archived plugin's checkout cannot be pushed, and a
  monorepo pointer to it breaks `git submodule update` on every fresh clone.
  arrowwords stayed that way from 2026-08 to 2026-11-12 (pointer to a commit
  that was never on GitHub): push first, then move the pointer.
- A category change makes update_manifest.py rewrite
  `game-common/game_categories.lua` without committing it, and
  `build_release.sh` packs that working copy into every zip it builds, while
  the manifest keeps the sha of the committed file. Unless you release
  game-common in the same batch, run `git -C game-common checkout --
  game_categories.lua` before building, and again after the second
  update_manifest pass (2026-11-19, Letter Pyramid: the new plugin passes
  its category to `GamesMenu.add` itself, so it did not need the new table).
  Commit the new table in the next game-common release: Letter Pyramid's
  was left out until 1.19.1 (2026-11-24), so every run rewrote it.
- A new plugin's category in `categories.json` does not reach the Dashboard
  with the plugin. The Dashboard files each game with its own `common/`
  copy of `game_categories.lua`, refreshed only when the Dashboard itself is
  updated. A game-common release alone is not enough: Plugin Manager
  refreshes a shared library from the smallest consumer zip, whose files
  are not hash-checked, so a table release without rebuilt consumer zips
  can install the old table under the new version. Before Dashboard 1.8.4,
  every new plugin showed under "Other" (2026-12-01: the seven plugins of
  phase J, although each passes `category` to `GamesMenu.add`). Since
  1.8.4 the Dashboard falls back to the `category = "..."` a game declares
  in its `main.lua` when its table says "other", so a new plugin must
  declare its category there (Letter Pyramid and the phase J plugins do).
  Check with a scan against the committed table, not the regenerated one.
- For a release of one or a few plugins, build only them
  (`./scripts/build_release.sh <id>`). A full build rezips every plugin and
  changes every zip's sha256 in the manifest without changing a single
  version (Spelling Bee 1.2.11, 2026-11-24).
- `fleet_patch_bump.py --push` handles one family at a time, game-common by
  default: after a release of both libraries, run it with `--lib common`
  and again with `--lib sudoku_common`, or the sudoku family's bumps stay
  local while the monorepo already points at them (2026-11-30: seven
  plugins, caught by the release check, pushed 20 minutes later). Check
  afterwards that every pointer's commit is on its remote.
- `build_release.sh` takes one plugin id: `build_release.sh a b c` builds
  `a` only and says "1 plugin(s) built" without a warning. Loop over the ids
  (2026-11-26, a six-plugin release).
- A parallel Claude session may work in the same tree. Never commit its work
  in progress.
- The reverse also happens: a parallel release can reset your uncommitted
  `manifest.json` and `dist/` changes. On 2026-11-13, Book Drop 1.0.2 got its
  pointer on master while the manifest still said 1.0.1, so the Plugin Manager
  offered no update. Run update_manifest, build and commit in one go, then
  check the pushed manifest (`git show origin/master:manifest.json`).
- A build zips the working tree, not the commits: a parallel session's build
  ships your uncommitted files. On 2026-11-24 a fleet-wide build packed
  Spelling Bee's unreleased French word list into the zip published as
  1.2.12, until 1.3.0 replaced it 25 minutes later. Before building, check
  `git status` in every submodule you build and leave out any plugin with
  someone else's changes; build only the plugins you release (above).

## Generators and gameplay

- **A time bound measured under Lua 5.5 says little about the Kobo.** The
  specs run on Homebrew's Lua 5.5 with the pure-Lua `bit` shim, much slower
  than the device's LuaJIT on bit-heavy generators, and Lua 5.5's
  `math.random` draws other grids than LuaJIT's for the same seed. Dot
  Sudoku's consecutive Hard took 7.8 s there against an 8 s bound (flaky),
  and 0.02-0.26 s under the emulator's LuaJIT (2026-12-09). Measure the
  device cost with the emulator's `luajit` × 25, and keep the spec bound
  at least twice the worst grid measured under Lua 5.5.
- **French word lists have two sources (2026-11-24).**
  `boggle.koplugin/words_fr.lua` keeps its original list in its first
  `[[...]]` block, and the Grammalecte lexicon's forms in a second one
  (`boggle.koplugin/tools/lexicon_fr.py`). The build scripts of anagram,
  letterpyramid and spellingbee take their drawn and common words from the
  first block only, and the lexicon only for accepted words. Merging the two
  blocks would change their puzzles and the Daily Challenge. Additions go
  through `lexicon_fr.py`'s family filter; a bad word found later goes in
  `boggle.koplugin/tools/lexicon_blocklist_fr.txt` (its lemma is enough).
- **Spelling Bee's puzzle banks are not reproducible.** They were pruned by
  hand after generation (1.1.0, 1.2.3), so `build_words.py` keeps them unless
  given `--new-puzzles`, which adds sets back and changes the Daily Challenge.

- **Uniqueness checks:**
  - Check clues as early as possible: skyscraper's cell-by-cell check
    took 6 s, and row-at-a-time takes 0.02 s.
  - Count each solution once: nurikabe counted island growth orders.
  - Apply the rules exactly as the game states them. cave assumed "black
    cells form one group", while the in-game rule is "reach the edge".
- **No guessing.** The owner rejects puzzles that need "assume X, find a
  contradiction". Use a no-trial solver to grade difficulty. Nonogram now
  requires pure line logic.
- **Difficulty must really differ.** Measure clue counts and the deduction
  depth needed per level. These were all caught:
  - shikaku's three levels produced identical puzzles;
  - cave Hard was no harder than Medium;
  - nurikabe 15×15 Hard degenerated to one island.
- **Throwaway or double generation.** `Board:new()` generating, then the
  screen loading the save, or generating again. Use `Board:new{ empty = true }`.
- **Two readers must deal the same game from one code.** Two Kobos may run
  different KOReader (and LuaJIT) builds. Detective shuffled its clue lists
  in `pairs()` order, which a build may change (fixed 2026-11-10). Draw from
  `Duo.rng`, iterate in a fixed order, sort with no ties, compare strings by
  bytes (Lua's `<` follows the locale), and pin a few draws in a spec.
- **Hexagonal offset coordinates: 0- or 1-based decides the row shift.**
  game-common's hex grids shift even 1-based rows (odd 0-based ones). A cube
  conversion written for one base and fed the other gives distances that
  are wrong on every other row: Hidato's hex solver then "proved" puzzles
  with two solutions (2026-11-30, caught by the exhaustive counter). Use
  `grid_topology.hexDistance` or check a copy against it, as
  `hidato.koplugin/test_hex_spec.lua` does.
- **Generators must not use time budgets.** That breaks the Daily Challenge
  across devices.
- **Daily Challenge:** any change to a generator's random draws changes the
  daily puzzle once. Say so in the CHANGELOG.
- **Dashboard tiles:** call `showGame("solo")` explicitly for party-capable
  games. PluginBase remembers the last mode.

## Developer tools

- **`kolua.sh` runs from the emulator's directory**, so a relative output
  path for `render_screen.lua` lands there, or nowhere if that folder does
  not exist, and the tool still prints "ok". Pass absolute paths
  (2026-11-30: four README screenshots were missing until regenerated).

## UI on e-ink

- Big touch targets, minimal repaints (`"ui"`/`"fast"` refresh of the changed
  widget only), no animations. Cap live updates at 1 per second (stopwatch).
- `UIManager:setDirty(widget, ...)` only repaints top-level widgets (the
  screen). On a child board it just refreshes the old pixels: the tap seems
  ignored, unless something else (`updateStatus`) also dirties the screen.
  Pass the screen and keep the board's rectangle as the region
  (spellingbee 2026-11-18: letter taps showed nothing until Enter).
- KOReader's Button shrinks wide letters or wraps them, so keyboards set one
  font size for every key.
- In landscape the side panel is narrow. Keyboard games opt into
  `landscape_controls_ratio`.
- Long tile and menu labels: let them wrap onto two lines instead of "…".
  Party tiles use two lines.
- Never `UIManager:scheduleIn` from a game screen: the callback runs even
  after the screen closed or "New game" replaced the game (Othello's AI
  moved twice, Memory flipped back cards of the next grid). Use
  `self:schedule` and call `self:cancelScheduled()` when a new game starts
  (2026-11-24, game-common 1.20.0).
- Grid line widths: read `Size.line.*` inside `paintTo` (or pass a width of
  your own through `self:lineWidth(w)`), never into a module-level local.
  The Display setting's thick lines scale `Size.line` only while the screen
  paints (`game_display.lua` `withLines`); a width cached at load (as
  sudokukiller's `LINE_W` was) or a literal `1` stays thin (2026-12-09).
- `Blitbuffer:viewport()` does not keep fills inside the viewport: a
  `paintRect` clipped to the viewport's width still painted pixels left of
  it (measured 2026-12-09 on the emulator's BB8). To paint a widget into
  part of a buffer, paint it into a buffer of its own and `blitFrom` it
  (`board_zoom.lua` does).
- A board drawn bigger than its rectangle (`board_zoom.lua`) clips its
  drawing to the buffer, but `paintCircle` clips pixel by pixel: circles
  out of view still cost their full area unless skipped first.
- A zoomed view with frozen clue strips must stop on cell edges: scrolled
  half a row, the strip showed a sliver of that row's clue under the frozen
  corner, read as a stray line (nonogram, fixed 2026-12-09). `board_zoom.lua`
  snaps the view when a screen gives both `frozen` and `locate`; give both.
- The Kobo Aura has no sound. Alerts are screen flashes plus a frontlight
  blink.

## Device and environment

- Do not write the settings file after every move: a write is a full dump,
  a backup and an fsync (13-170 ms of CPU a move on the Kobo, measured
  2026-11-24). `saveState` defers it; code that calls `self.settings:flush()`
  itself on every move brings the cost back.

- **`verify = "none"` turns off a check KOReader would make.** KOReader
  ships a CA list (`data/ca-bundle.crt`, since mid-2026), and its LuaSec
  checks certificates by default from its October 2026 builds. On
  v2026.07.2 and older, `verify = "peer"` with that `cafile` checks the
  chain but **not the host name**. Plugin Manager's `tls.lua` (1.8.0) does
  both and also limits the hosts; reuse it for any new download code.
  converter (exchange rates) and bookdrop (WebDAV password) still connect
  unchecked (audit 2026-12-08).

- Kobo Aura: 256 MB RAM, single core, landscape possible, an accelerometer
  that KOReader does not use, no physical page-turn buttons.
- A Kobo may not know its time zone, so converter / almanac offer a home
  city.
- Plugin Manager left Wi-Fi on after downloading (no `afterWifiAction`) up to
  1.7.4; since 1.7.5 closing its home screen hands Wi-Fi back to KOReader's
  setting. Suspected cause of the "sluggish until restart" report; not confirmed.
- In this sandbox, foreground `sleep` is blocked. Use `until …; do sleep 5; done`
  or background runs.

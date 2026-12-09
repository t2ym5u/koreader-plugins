-- luacheck configuration for the monorepo (scripts/dev/check_lua.sh, CI).
-- Plugins run on KOReader's LuaJIT. Globals are checked separately, from
-- bytecode, by scripts/dev/check_globals.sh, so luacheck leaves them alone.
std = "luajit"
allow_defined_top = true
max_line_length = false
read_globals = {
    "G_reader_settings", "G_defaults",
    table = { fields = { "unpack", "pack" } },   -- guarded by `or unpack` where used
}
globals = { "parse_json" }                         -- pluginmanager, on purpose (main.lua)
ignore = {
    "1",            -- globals: check_globals.sh does it from bytecode
    "212", "213",   -- unused argument / loop variable: method signatures, ipairs
    "542",          -- empty if branch (commented-out cases)
    "581",          -- `not (a < b)`: kept where it reads closer to the rule
    "61", "62",     -- whitespace
}
exclude_files = {
    "**/test_*.lua", "**/*_spec.lua", "scripts/**", "spec/**",
    "**/common/**",                              -- symlinks to the shared libs
    "kakuro.koplugin/**", "arrowwords.koplugin/**", "startmenu.koplugin/**",
    "boggleparty.koplugin/**", "doubleornothing.koplugin/**", "chesscourse.koplugin/**",
    "_skeleton.koplugin/**",
}

-- Loaded before every spec run (LUA_INIT, set by run_specs.sh) when
-- SPEC_TIME_FACTOR is set: os.clock() then reads the CPU time divided by that
-- factor. Time bounds in the specs are measured on the owner's Mac (and
-- scaled ×25 for the Kobo where they say so); on a slower machine -- the CI
-- runner is about 2-3x slower -- they would fail for no reason. With the
-- factor, a bound keeps meaning "this long on the Mac", and an engine whose
-- search is capped in CPU time does the same amount of work as on the Mac.
local f = tonumber(os.getenv("SPEC_TIME_FACTOR"))
if f and f > 0 and f ~= 1 then
    local clock = os.clock
    os.clock = function() return clock() / f end -- luacheck: ignore 122
end

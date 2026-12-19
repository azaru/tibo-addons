local _, ns = ...

-- What the session's runs cost and why they started, for the dump: kept in
-- memory from login (or /reload) on, never reset by a run, and written into
-- ns.db.debug.timing by Core.Dump (Measure.Into) next to the last run's own
-- values (Core.timing):
--   stretches  the longest stretches of the job without yielding, longest
--              first (at most TOP, each over STRETCH_MIN):
--              { { ms, run (Measure's count when it was seen), tail, stack } };
--              stack: a few frames of debugstack at the Breathe that ended
--              it; `tail` true: it ended with a resume instead, the stack
--              the job's where it yielded (none where it ended)
--   calls      name -> { n, total, max (ms), arg (the first argument of the
--              slowest call, when a number or a string) }, for the calls
--              wrapped with Measure.Timed or Measure.Proxy. Inclusive: a
--              call's time holds the timed calls it makes. The job's own
--              frames don't count while it is suspended, so a call that
--              yields (one handed Breathe) sums its work over several frames:
--              a freeze shows in `stretches`
--   runs       how many runs started
--   starts     the last RING run starts, oldest first: { { at (GetTime),
--              run, why, passes (Gather and Build rounds: one, and one more
--              per batch of items that arrived) } }
--   staleBy    why -> how many times the window, closed, was told the route
--              is out of date (Core.Stale, and Core's Later)
-- Times in ms from debugprofilestop, rounded to 0.01. Not tested in game.
-- License: GPL-3.0-or-later.

local Measure = {}
ns.Measure = Measure

local TOP = 5
local STRETCH_MIN = 10 -- ms: a shorter stretch is no freeze, and takes no stack
local RING = 20

local calls = {}
local stretches = {}
local starts = {}
local staleBy = {}
local runs = 0
local current        -- the latest entry of `starts`
local mark           -- debugprofilestop at the job's last Breathe, or the start of its resume
local ended          -- ...at the end of its last resume
local away = 0       -- ms the job has spent suspended, since login

local function Round(ms)
    return math.floor(ms * 100 + 0.5) / 100
end

local function Finish(name, began, away0, arg, ...)
    local ms = debugprofilestop() - began - (away - away0)
    local c = calls[name]
    if not c then
        c = { n = 0, total = 0, max = -1 }
        calls[name] = c
    end
    c.n, c.total = c.n + 1, c.total + ms
    if ms > c.max then
        local kind = type(arg)
        c.max, c.arg = ms, (kind == "number" or kind == "string") and tostring(arg):sub(1, 80) or nil
    end
    return ...
end

local function Time(name, fn, ...)
    if not debugprofilestop then return fn(...) end
    local began = debugprofilestop()
    return Finish(name, began, away, (...), fn(...))
end

-- Function `fn`, its calls timed under `name`; arguments and answers pass
-- through as they are.
function Measure.Timed(name, fn)
    return function(...) return Time(name, fn, ...) end
end

-- A stand-in for table `t` (a TiboHub surface: it is never written to) whose
-- functions named in `keys` are timed as "<prefix>.<key>", each looked up in
-- `t` when called; every other key reads `t`'s.
function Measure.Proxy(prefix, t, keys)
    local proxy = setmetatable({}, { __index = t })
    for _, key in ipairs(keys) do
        local name = prefix .. "." .. key
        proxy[key] = function(...) return Time(name, t[key], ...) end
    end
    return proxy
end

-- A few frames of the stack from level `start` (1: Stack itself), or of
-- suspended coroutine `thread`, trimmed; nil without debugstack. (Its
-- arguments as documented; the thread form not seen in game, so in pcall)
local function Stack(start, thread)
    if type(debugstack) ~= "function" then return nil end
    local text
    if thread then
        local ok, got = pcall(debugstack, thread, 1, 5, 0)
        text = ok and got
    else
        text = debugstack(start, 5, 0)
    end
    if type(text) ~= "string" then return nil end
    text = text:gsub('%[string "@?', ""):gsub('"%]', ""):gsub("Interface[/\\]AddOns[/\\]", "")
        :gsub("\n+$", ""):gsub("\n", " < ")
    return (text:sub(1, 400))
end

-- Keeps stretch `ms` if it is among the longest, and says so. `thread`, for
-- a stretch that ended where a resume did: the job while suspended (its
-- stack), false once it has ended (none); nil: the stack starts at the
-- Breathe that ended it. (Not tail calls: each level counts)
local function Stretch(ms, thread)
    local last = stretches[TOP]
    if ms <= STRETCH_MIN or (last and ms <= last.ms) then return false end
    -- (levels: 1 Stack, 2 Stretch, 3 Measure.Breathe, 4 Core's Breathe, 5 its caller)
    local entry = { ms = ms, run = runs, tail = thread ~= nil or nil }
    if thread ~= false then entry.stack = Stack(4, thread) end
    local at = #stretches + 1
    while at > 1 and stretches[at - 1].ms < ms do at = at - 1 end
    table.insert(stretches, at, entry)
    stretches[TOP + 1] = nil
    return true
end

-- The job resumes at `now` (debugprofilestop).
function Measure.Resume(now)
    if ended then away = away + (now - ended) end
    mark = now
end

-- The job, running, calls Breathe at `now`.
function Measure.Breathe(now)
    local ms = now - (mark or now)
    mark = now
    -- (the time a stack takes is not the next stretch's)
    local kept = Stretch(ms)
    if kept then mark = debugprofilestop() end
end

-- The job's resume ends at `now`; `job`, while it is still suspended.
function Measure.Yielded(now, job)
    Stretch(now - (mark or now), job or false)
    ended = now
end

-- A run starts, for reason `why`.
function Measure.Run(why)
    runs = runs + 1
    current = { at = Round(GetTime()), run = runs, why = why or "?", passes = 0 }
    starts[#starts + 1] = current
    if #starts > RING then table.remove(starts, 1) end
end

-- The run makes another round of Gather and Build.
function Measure.Pass()
    if current then current.passes = current.passes + 1 end
end

-- The closed window is told the route is out of date, for reason `why`.
function Measure.Stale(why)
    staleBy[why] = (staleBy[why] or 0) + 1
end

-- Writes the session's measures into `timing`, as copies.
function Measure.Into(timing)
    local out = {}
    for name, c in pairs(calls) do
        out[name] = { n = c.n, total = Round(c.total), max = Round(c.max), arg = c.arg }
    end
    timing.calls = out
    out = {}
    for i, s in ipairs(stretches) do out[i] = { ms = Round(s.ms), run = s.run, tail = s.tail, stack = s.stack } end
    timing.stretches = out
    out = {}
    for i, s in ipairs(starts) do out[i] = { at = s.at, run = s.run, why = s.why, passes = s.passes } end
    timing.starts = out
    out = {}
    for why, n in pairs(staleBy) do out[why] = n end
    timing.staleBy = out
    timing.runs = runs
end

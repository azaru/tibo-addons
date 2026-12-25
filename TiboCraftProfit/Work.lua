local addonName, ns = ...

-- Long work spread over frames, so that the game never waits for it: ns.Work(fn, done, waiting) runs fn() in a
-- coroutine, up to BUDGET of each frame, then done(); waiting(), if given, is called once when it doesn't end in the
-- first one. One work at a time: a new one, or ns.StopWork, drops the one under way (the window's list). ns.Later(fn)
-- runs fn() the same way beside it, from the next frame, and nothing drops it (what a scan found). fn's loops call ns.Breathe, which
-- stops there until the next frame when this one's time is spent; outside a work it does nothing, so the same loops
-- can be called from anywhere.
-- The game's Lua can't stop inside a pcall, a table.sort or a metamethod: no ns.Breathe under one (Advice.lua's With,
-- Known.lua's ns.PlanAll). tools/ui_smoke.lua checks it, stopping at every ns.Breathe.
-- License: GPL-3.0-or-later.
local BUDGET = 8 -- ms of a frame
local job -- ns.Work's: { thread }
local running, deadline -- the one whose turn it is, and the debugprofilestop() it stops at

-- What the calculations keep in ns while they run (Advice.lua, Known.lua, Core.lua's ns.PricePass): put away while the
-- work waits, as the window's details and tooltips calculate meanwhile.
local function Swap(all, size, disenchant, bought, prices)
  local a, s, d, b = ns.planAll, ns.planSize, ns.planDisenchant, ns.planBought
  ns.planAll, ns.planSize, ns.planDisenchant, ns.planBought = all, size, disenchant, bought
  return a, s, d, b, ns.PricePass(prices)
end

function ns.Working() return job ~= nil end
-- Whether the code running is the work's own.
function ns.InWork() return running ~= nil and coroutine.running() == running.thread end
function ns.StopWork() job = nil end

function ns.Breathe()
  if not (running and debugprofilestop) or debugprofilestop() < deadline or not ns.InWork() then return end
  local all, size, disenchant, bought, prices = Swap()
  coroutine.yield()
  Swap(all, size, disenchant, bought, prices)
end

-- What runs `mine` ({ thread }) to its end, then done(), unless dropped() says to leave it.
local function Start(mine, done, waiting, dropped)
  local function Step()
    if dropped() then return end
    running, deadline = mine, debugprofilestop and debugprofilestop() + BUDGET
    local ok, err = coroutine.resume(mine.thread)
    running = nil
    if ok and coroutine.status(mine.thread) == "suspended" then
      if waiting then waiting() end
      waiting = nil
      C_Timer.After(0, Step)
      return
    end
    if job == mine then job = nil end
    if not ok then
      Swap()
      error(err, 0)
    end
    done()
  end
  return Step
end
function ns.Work(fn, done, waiting)
  local mine = { thread = coroutine.create(fn) }
  job = mine
  Start(mine, done, waiting, function() return job ~= mine end)()
end
function ns.Later(fn)
  C_Timer.After(0, Start({ thread = coroutine.create(fn) }, function() end, nil, function() return false end))
end

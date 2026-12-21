-- Offline test, not part of the addon: loads TiboKit, then TiboTips' files
-- in its .toc's order, against the widget mock of TiboRoleBind's preview
-- tool (the part above "-- TiboKit first"), with stand-ins of its own for
-- TooltipDataProcessor (its three registration functions, keeping what
-- reaches them, and a dispatch the test calls), debugstack (the stack each
-- case sets), issecretvalue, C_AddOns, Enum.TooltipDataType and tooltips.
-- Cases: a registrant named from a forward-slash and a backslash stack, our
-- own folder skipped, the game's registration reaching the game untouched,
-- arguments and return values passed through both ways, an owner switched
-- off and on by command and by its row's switch (only its callbacks, nothing
-- registered again), the switch read when a callback runs, a secret,
-- non-string, failing and folderless stack named "?" and left untouched, an
-- erroring callback still raising, a callback that is not a function left
-- alone, the processor missing, a function missing and a field that does not
-- take, the addons loaded before, malformed saved variables (off, offKinds),
-- the probe written at logout; the main window: its footer (the hint, what
-- off and on changed, an unknown folder), the tabs with their counts and
-- order, each tab's rows (titles without colour codes, icons or a square of
-- the owner's colour, the line under the title, the tip), an all-types owner
-- under every kind, Other's rows per kind, Game's own lines, without
-- Enum.TooltipDataType, nothing registered; one kind switched off (by its
-- row, read from the data for an all-types owner, the lines' key), an owner
-- wholly off as an older file saves it with one kind switched on, /tibotips
-- on and All on clearing both, a saved kind off before the files load, the
-- report's partly off; stable colours; labels: off unless saved true, the
-- check box, a label in the owner's colour only under what an addon added,
-- never for line calls or an owner off, none and no error for a first
-- argument that is not a tooltip or a failing, secret or refusing tooltip,
-- return values and errors unchanged; captures: off until the window shows
-- (the tooltip not even counted) and after it hides, the game's lines and
-- colours, each owner's block, lines from no callback, an owner off, one that
-- added nothing, secret and non-string text as placeholders, an unreadable
-- line left out, a hidden right side not read, comparison tooltips left out,
-- the link tooltip, the kind from the data, none kept without a kind, a new
-- capture on a rebuilt tooltip, eight kept and the same first line replacing
-- the newest, labels not taken for outside lines, a callback that raises,
-- saved at logout as plain data; the breakdown drawn (rows per line, blocks'
-- titles and colours, an off block dimmed, placeholders) and each row's line
-- about it, < and > walking the captures (a new capture keeping the one in
-- view, the redraw at most every quarter second), Units, an empty tab, Other;
-- /tibotips report and the usage in the kit's text window; Spanish; and a
-- window that fails to build leaving the wrapping and the switch alone; the
-- minimap button made from the saved state (shown, at its angle), a click
-- opening and closing the window, a right-click the report, shown = false
-- leaving it hidden, /tibotips minimap showing and hiding it, malformed
-- saved state, and no Minimap frame or a failing Kit.MinimapButton leaving
-- the wrappers, the window and the command working; the window laid out
-- again at its least size and at a large one (the columns' widths, the rows in
-- view, the lines' width, a long tooltip scrolling in the panel's whole height
-- at the least and fitting at the large one, the hint on one line).
-- Hidden lines: labels (colour and texture codes, an empty left side, secret
-- and non-string text), malformed saved rules, every owner's block handed to
-- the engine once any rule needs it, with each line's label, only the
-- owner's own lines and never for line calls, no label under a block wholly
-- hidden, a failing
-- engine, a secret line and a nameless tooltip leaving the values intact, the
-- capture flagging a hidden line with its text and label; the window's check
-- box per line (set and cleared, the row's count, the summary, All on, none
-- for the game's lines or secret text); the engine (Lines.lua) on plain-table
-- tooltips with named font strings and anchors, through stand-ins for
-- hooksecurefunc and a queued C_Timer.After: a middle line hidden and the
-- next one hung from the last shown, the last line parked, a run, regions
-- hanging from a hidden line faded (through a child and its region), the busy
-- flag, one hook per tooltip, one more pass on the next frame and only one,
-- OnTooltipCleared putting anchors and alphas back but not texts, OnHide
-- putting texts back only into empty font strings, a line written to since
-- forgotten with its mark, a secret or unchained anchor parking instead, a
-- failing GetText, SetPoint or NumLines, no OnTooltipCleared, no
-- hooksecurefunc, and a hidden line through the gate (a test's Mark hands
-- the engine one block whose labels' rules are true). Rules with a key,
-- order and tidying: rules read and set (true and a key, old saved data, the
-- line calls' key stored as true, a kind's key on an addon wholly off), the
-- key rules listed, All on keeping keyed lines and the order, the orders
-- and tidy options set and their saved forms cleaned, Arrange (blocks and
-- lines in order, two blocks of one owner, the capture untouched), the
-- tooltip not counted with nothing configured nor with the hint alone and
-- counted with each rule that needs it, a keyed addon or kind running its
-- callback with its block's key, its line calls running, the capture's
-- keyed, dropped and duplicate flags; the engine with keys (blanked, back on
-- MODIFIER_STATE_CHANGED with texts only where unwritten, a hidden tooltip
-- not shown by a key, a missing key function, a block's key, a line's own
-- rule first, a label line following its block), the hint (written faint,
-- named by ns.KeyName or the key, never over text or a secret, taken off on
-- clearing, hiding or a key held, off by its option), the order (listed
-- owners' blocks first, the rest and lines from no callback after, the
-- game's lines untouched, a block's listed lines, with a hidden line in one
-- pass, put back by index, a secret point keeping the built order or
-- parking, no order from line 1, nothing changed not shown again, a new
-- build), duplicates (the game's never, colour codes aside, lines with no
-- label or a secret right side never, compared only with lines shown) and
-- blanks (the game's kept, runs collapsed, a blank last line parked),
-- secret text never blank nor compared, a keyed block's unlabelled line
-- waiting with it, and labels, an addon's key and an order through the gate;
-- order end to end: a line and a block dragged in the window (a stand-in
-- cursor and mouse button), stored, and the next tooltip hung by the engine
-- as ns.Arrange and the window order it; the engine, Arrange and the window
-- agreeing after a first gated callback that added nothing, was skipped or
-- raised (its lines kept on top), and from line 1 (line 1 moved or kept first,
-- hidden, behind a key held or not), no SetPoint making an anchor loop (the fake
-- widget refuses one), a blank line 1 left last not trying the order;
-- owners' colours unique for twelve and kept across a reload of the saved
-- table; ns.Reorder and ns.DropIndex; a row behind a key (its badge, its
-- detail, the summary, a left click turning it off), a line's right-click
-- menu (its rows, a key picked, Move up disabled first, Move down stored and
-- drawn), Game's own lines' menu with only always and never, the options'
-- check boxes (the tidy options, the minimap button), and the report's key
-- rules, both orders and the tidy options.
-- Fails if the addon prints anything to the chat.
-- Prints one line per failed case and a summary; exits non-zero on a failure
-- or an error.
-- Usage (from the addon's folder, needs LuaJIT or Lua 5.1):
--   luajit tools/test.lua
-- License: GPL-3.0-or-later.
local say = print -- (the mock silences print)

local function Read(path)
    local file = assert(io.open(path, "rb"))
    local text = file:read("*a")
    file:close()
    return text
end

-- The mock is the part of the preview tool before it loads TiboKit and TiboRoleBind.
local preview = Read("../TiboRoleBind/tools/preview.lua")
local cut = assert(preview:find("\n-- TiboKit first", 1, true), "mock marker not found in preview.lua")
arg = { [0] = arg[0], ".", "enUS", "ROGUE" } -- (the mock reads its locale and class from arg)
assert(loadstring(preview:sub(1, cut), "=mock"))()

-- The .lua files a .toc lists, in its order.
local function TocFiles(path)
    local list = {}
    for line in io.lines(path) do
        line = line:gsub("\r$", "")
        if line:match("%.lua$") then
            list[#list + 1] = (line:gsub("\\", "/"))
        end
    end
    return list
end

-- TiboKit first, as the game loads a dependency.
local kit = {}
for _, file in ipairs(TocFiles("../TiboKit/TiboKit.toc")) do
    assert(loadfile("../TiboKit/" .. file))("TiboKit", kit)
end
local FILES = TocFiles("!TiboTips.toc")

-- Every frame made, with the events it registers, for Send.
local frames = {}
local Create = CreateFrame
function CreateFrame(...)
    local w = Create(...)
    w._events = {}
    w.RegisterEvent = function(self, event) self._events[event] = true end
    frames[#frames + 1] = w
    return w
end

local function Send(event, ...)
    for _, w in ipairs(frames) do
        if w._events[event] and w._scripts.OnEvent then
            w._scripts.OnEvent(w, event, ...)
        end
    end
end

-- What reaches the chat, one entry per line: nothing should, checked at the end.
local chat = {}
print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do
        parts[i] = tostring((select(i, ...)))
    end
    chat[#chat + 1] = table.concat(parts, " ")
end
DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) chat[#chat + 1] = tostring(text) end }

-- Runs /tibotips `text`; returns what the main window's footer says.
local function Slash(text)
    SlashCmdList.TIBOTIPS(text)
    return TiboTipsFrame and TiboTipsFrame.hint:GetText() or ""
end

-- Runs /tibotips report (or `text`); returns the text the report's window shows.
local function Report(text)
    SlashCmdList.TIBOTIPS(text or "report")
    return TiboTipsReportFrame and TiboTipsReportFrame.edit:GetText() or ""
end

-- Clicks `button` as the player would.
local function Click(button)
    button._scripts.OnClick(button, "LeftButton")
end

-- Whether a switch shows on: its knob at the right, or shown in the classic theme.
local function SwitchOn(switch)
    if switch.look then
        return switch.knob:IsShown()
    end
    return switch.knob._points[1].point == "RIGHT"
end

-- The main window's rows of the tab shown: { owner, key, name, detail, on, row } each.
local function Rows()
    local list = {}
    for _, row in ipairs(TiboTipsFrame.rows) do
        if row:IsShown() then
            list[#list + 1] = { owner = row.entry.owner, key = row.entry.key, name = row.name:GetText(),
                detail = row.detail:GetText(), on = SwitchOn(row.switch), row = row }
        end
    end
    return list
end

-- Shows tab `id` ("Item", "Unit", "Spell", "Object", "Other" or "Lines").
local function Tab(id)
    Click(TiboTipsFrame.tabs[id])
end

-- The breakdown shown: one entry per row object, in order down the panel:
-- { left, right, block (its title, nil for the game's lines) }; and the blocks'
-- titles in order.
local function Breakdown()
    local list, titles = {}, {}
    for _, frame in ipairs(TiboTipsFrame.blocks) do
        if frame:IsShown() then
            titles[#titles + 1] = frame.title:GetText()
        end
    end
    for _, row in ipairs(TiboTipsFrame.lines) do
        if row:IsShown() then
            list[#list + 1] = { left = row.left:GetText(), right = row.right:GetText(), block = row.block, row = row }
        end
    end
    return list, titles
end

local failed, cases = 0, 0
local function Check(name, ok, detail)
    cases = cases + 1
    if not ok then
        failed = failed + 1
        say("FAIL " .. name .. (detail and (": " .. tostring(detail)) or ""))
    end
end

-- The game's stand-ins ----------------------------------------------------------

local FUNCTIONS = { "AddTooltipPostCall", "AddLinePreCall", "AddLinePostCall" }

local function Pack(...)
    return { n = select("#", ...), ... }
end

-- A processor whose registration functions keep each call in `got` ({ func,
-- kind, fn, extra = the arguments after fn }) and answer two values. Run
-- calls, in registration order, every callback of `func` whose kind is `kind`
-- or AllTypes. Not tested in game: the game's order between all-types and
-- per-type callbacks, which this dispatch does not model.
local function Processor()
    local p = { AllTypes = "ALL", got = {} }
    for _, name in ipairs(FUNCTIONS) do
        p[name] = function(kind, fn, ...)
            p.got[#p.got + 1] = { func = name, kind = kind, fn = fn, extra = { n = select("#", ...), ... } }
            return "answer", name
        end
    end
    function p.Run(func, kind, ...)
        local answers = {}
        for _, entry in ipairs(p.got) do
            if entry.func == func and (entry.kind == kind or entry.kind == p.AllTypes) then
                answers[#answers + 1] = Pack(entry.fn(...))
            end
        end
        return answers
    end
    return p
end

-- The call stack the next registration sees: a string, or a function whose
-- result (or error) debugstack gives.
local STACK
debugstack = function()
    if type(STACK) == "function" then
        return STACK()
    end
    return STACK
end
local SECRET = '[string "@Interface/AddOns/Hidden/Core.lua"]:1: in main chunk'
issecretvalue = function(value) return value == SECRET end

local OWN = '[string "@Interface/AddOns/!TiboTips/Core.lua"]:120: in function <Interface/AddOns/!TiboTips/Core.lua:110>'
local PCALL = "[C]: in function `pcall'"
local function Stack(...)
    return table.concat({ OWN, PCALL, ... }, "\n")
end
local function Frame(folder, file)
    return '[string "@Interface/AddOns/' .. folder .. "/" .. file .. '"]:12: in main chunk'
end

-- The addon list C_AddOns answers: { name, loaded } each.
local function AddOns(list)
    return {
        GetNumAddOns = function() return #list end,
        GetAddOnInfo = function(i) return list[i][1], list[i][1] .. " title" end,
        IsAddOnLoaded = function(i) return list[i][2], list[i][2] end,
    }
end

-- Loads the addon's files afresh, in the .toc's order: the globals as given,
-- a new addon table, and, unless `early`, its ADDON_LOADED.
local NS -- the addon table of the last load
local function Load(processor, addons, db, early)
    TooltipDataProcessor, C_AddOns, TiboTipsDB = processor, addons, db
    frames, SLASH_TIBOTIPS1, SlashCmdList.TIBOTIPS, TiboTipsFrame, TiboTipsReportFrame = {}, nil, nil, nil, nil
    TiboTipsMinimapButton = nil
    local ns = {}
    NS = ns
    for _, file in ipairs(FILES) do
        assert(loadfile(file))("!TiboTips", ns)
    end
    if not early then
        Send("ADDON_LOADED", "SomethingElse")
        Send("ADDON_LOADED", "!TiboTips")
    end
end

local function Probe()
    Send("PLAYER_LOGOUT")
    return TiboTipsDB.probe
end

-- Registration and attribution --------------------------------------------------

local p = Processor()
local originals = {}
for _, name in ipairs(FUNCTIONS) do
    originals[name] = p[name]
end
Load(p, AddOns({ { "!TiboTips", true }, { "Zeta", false } }), nil)
Check("the slash command exists", SLASH_TIBOTIPS1 == "/tibotips" and type(SlashCmdList.TIBOTIPS) == "function")
for _, name in ipairs(FUNCTIONS) do
    Check(name .. " is wrapped", type(p[name]) == "function" and p[name] ~= originals[name])
end
Check("saved variables made", type(TiboTipsDB) == "table" and type(TiboTipsDB.off) == "table")

-- A forward-slash stack, our own frames above it.
local seenA
local function Alpha(...)
    seenA = { n = select("#", ...), ... }
    return true, nil, 3
end
STACK = Stack(Frame("AddonAlpha", "Tips.lua"), Frame("Blizzard_SharedXML", "Util.lua"))
local a, b, c = TooltipDataProcessor.AddTooltipPostCall(0, Alpha, "extra", nil)
Check("the original's answers come back", a == "answer" and b == "AddTooltipPostCall" and c == nil)
local entry = p.got[1]
Check("a named addon's callback is gated", entry and entry.fn ~= Alpha and type(entry.fn) == "function")
Check("the kind reaches the game", entry and entry.kind == 0)
Check("arguments after the callback reach the game",
    entry and entry.extra.n == 2 and entry.extra[1] == "extra" and entry.extra[2] == nil)

-- Arguments and return values through the gate.
local answer = Pack(entry.fn("tip", nil, "data", nil))
Check("every return value passes", answer.n == 3 and answer[1] == true and answer[2] == nil and answer[3] == 3,
    answer.n)
Check("every argument passes", seenA and seenA.n == 4 and seenA[1] == "tip" and seenA[2] == nil
    and seenA[3] == "data", seenA and seenA.n)

-- A backslash stack, in another case, with an all-types registration.
local ranB = 0
local function Beta() ranB = ranB + 1 end
STACK = table.concat({ "interface\\addons\\!TiboTips\\Core.lua:120: in function <...>", PCALL,
    "Interface\\AddOns\\AddonBeta\\Core.lua:5: in main chunk" }, "\n")
TooltipDataProcessor.AddTooltipPostCall("ALL", Beta)
Check("a backslash stack names its addon", p.got[2] and p.got[2].fn ~= Beta)
Check("a line pre-call from the same addon", (function()
    STACK = Stack(Frame("AddonBeta", "Lines.lua"))
    TooltipDataProcessor.AddLinePreCall(2, function() return true end)
    return p.got[3] and p.got[3].func == "AddLinePreCall" and p.got[3].kind == 2
end)())

-- The game: a Blizzard_ folder first after ours.
local function Game() end
STACK = Stack(Frame("Blizzard_SharedXML", "Tooltip/TooltipDataRules.lua"), Frame("AddonAlpha", "Tips.lua"))
TooltipDataProcessor.AddLinePostCall(1, Game)
Check("the game's callback reaches the game untouched", p.got[4] and p.got[4].fn == Game)

-- Not a function: left to the game as given, not recorded.
STACK = Stack(Frame("AddonAlpha", "Tips.lua"))
local notFunction = {}
TooltipDataProcessor.AddTooltipPostCall(99, notFunction)
Check("a callback that is not a function reaches the game as given", p.got[5] and p.got[5].fn == notFunction)

-- Switching ---------------------------------------------------------------------

local count = #p.got
local answers = p.Run("AddTooltipPostCall", 0, "tip", "data")
Check("both addons' post-calls run", #answers == 2 and answers[1].n == 3 and ranB == 1, #answers)

local said = Slash("off addonalpha")
Check("off says what changed on the status bar, the owner as registered",
    said == "AddonAlpha is off from the next tooltip.", said)
Check("the main window shows", TiboTipsFrame and TiboTipsFrame:IsShown())
Check("the main window's title", TiboTipsFrame.title:GetText() == "TiboTips", TiboTipsFrame.title:GetText())
Check("the row says off", Rows()[1] and Rows()[1].owner == "AddonAlpha" and not Rows()[1].on
    and Rows()[1].detail == "Off", Rows()[1] and Rows()[1].detail)
Check("the report says off", Report():find("^AddonAlpha, off, 1 registered: TooltipPostCall%(0%)%."), Report())
Check("the report's window says how to copy", TiboTipsReportFrame.help:GetText():find("Ctrl+C", 1, true),
    TiboTipsReportFrame.help:GetText())
local shown = TiboTipsFrame
seenA, ranB = nil, 0
answers = p.Run("AddTooltipPostCall", 0, "tip", "data")
Check("an owner off is skipped and returns nothing", seenA == nil and #answers == 2 and answers[1].n == 0)
Check("another owner still runs", ranB == 1)
Check("the switch is saved", TiboTipsDB.off.AddonAlpha == true)

said = Slash("on AddonAlpha")
Check("on says so", said == "AddonAlpha is on from the next tooltip.", said)
Check("the open window is refreshed, not made again", TiboTipsFrame == shown and shown:IsShown() and Rows()[1].on)
answers = p.Run("AddTooltipPostCall", 0, "tip", "data")
Check("an owner on runs again", seenA ~= nil and answers[1].n == 3)
Check("nothing registered again", #p.got == count)
Check("the switch is cleared", TiboTipsDB.off.AddonAlpha == nil)

said = Slash("off Nobody")
Check("an unknown folder is said", said == "No addon called Nobody has registered a tooltip callback.", said)
Check("an unknown folder changes nothing", TiboTipsDB.off.Nobody == nil and Rows()[1].on)
said = Report("sideways")
Check("a wrong command shows the usage over the report", said:find("^/tibotips opens the window; /tibotips off"
    .. " <folder> and /tibotips on <folder> switch one addon; /tibotips minimap shows or hides the minimap button;"
    .. " /tibotips report shows this report%.\n\nAddonAlpha"),
    said)
said = Report("off")
Check("off without a folder shows the usage", said:find("^/tibotips opens", 1), said)
said = Report("report extra")
Check("report with more words shows the usage", said:find("^/tibotips opens", 1), said)
said = Slash("")
Check("a plain /tibotips shows the hint", said == "Changes apply from the next tooltip.", said)

-- A row's switch: the same as the command, read by the gate.
Slash("on AddonAlpha")
local alphaRow = Rows()[1]
Click(alphaRow.row.switch)
Check("a row's switch turns its owner off for its kind", TiboTipsDB.off.AddonAlpha == nil
    and TiboTipsDB.offKinds.AddonAlpha and TiboTipsDB.offKinds.AddonAlpha[0] == true and not Rows()[1].on)
Check("and puts the hint back in the footer", TiboTipsFrame.hint:GetText() == "Changes apply from the next tooltip.",
    TiboTipsFrame.hint:GetText())
seenA = nil
answers = p.Run("AddTooltipPostCall", 0, "tip", "data")
Check("and the gate skips it", seenA == nil and answers[1].n == 0)
Click(alphaRow.row.switch)
Check("a row's switch turns it on again", TiboTipsDB.offKinds.AddonAlpha == nil and Rows()[1].on)
answers = p.Run("AddTooltipPostCall", 0, "tip", "data")
Check("and the gate runs it", seenA ~= nil and answers[1].n == 3)

-- An erroring callback.
STACK = Stack(Frame("AddonGamma", "Broken.lua"))
TooltipDataProcessor.AddTooltipPostCall(5, function() error("callback broke") end)
local gamma = p.got[#p.got].fn
local ok, err = pcall(gamma, "tip")
Check("an erroring callback still raises", not ok and tostring(err):find("callback broke", 1, true), err)

-- Unnamed registrants.
local function Hidden() end
local unnamed = {
    { "a secret stack", SECRET, "the stack is secret" },
    { "a non-string stack", {}, "the stack is a table" },
    { "a failing debugstack", function() error("no stack here") end, "no stack: " },
    { "a stack with no addon folder", Stack('[string "/run print(1)"]:1: in main chunk'),
        '[string "/run print(1)"]:1: in main chunk' },
}
for _, case in ipairs(unnamed) do
    STACK = case[2]
    local okRegister, why = pcall(TooltipDataProcessor.AddTooltipPostCall, 1, Hidden)
    Check(case[1] .. " does not error", okRegister, why)
    Check(case[1] .. " leaves the callback untouched", p.got[#p.got].fn == Hidden)
end

-- /tibotips and the probe -------------------------------------------------------

said = Report()
Check("the report starts with the first owner", said:find("^AddonAlpha, on, 1 registered: TooltipPostCall%(0%)%.\n"),
    said)
Check("the report lists a second owner", said:find("\nAddonBeta, on, 2 registered: TooltipPostCall(ALL),"
    .. " LinePreCall(2).\n", 1, true), said)
Check("the report counts the unnamed", said:find("\n4 registered by no addon that could be named, left untouched"
    .. " (TiboTipsDB.probe after a /reload).\n", 1, true), said)
Check("the report gives the game", said:find("\n1 registered by the game, left untouched.\n", 1, true), said)
Check("the report gives the wraps", said:find("\nAddTooltipPostCall: wrapped\nAddLinePreCall: wrapped\n"
    .. "AddLinePostCall: wrapped\n", 1, true), said)
Check("the report gives the addons before", said:find("\nAddons loaded before this one: none.\n", 1, true), said)
Check("owners sorted", (said:find("AddonAlpha", 1, true) or 0) < (said:find("AddonBeta", 1, true) or 0))

Slash("off AddonGamma")
Check("an owner off does not raise", pcall(gamma))
local probe = Probe()
Check("the probe is written", type(probe) == "table")
Check("probe: addons loaded before", type(probe.loadedBefore) == "table" and #probe.loadedBefore == 0)
Check("probe: wraps", probe.wrap.AddTooltipPostCall == "wrapped" and probe.wrap.AddLinePreCall == "wrapped"
    and probe.wrap.AddLinePostCall == "wrapped")
Check("probe: game count", probe.game == 1, probe.game)
local regs = probe.registrations
Check("probe: registrations in order", #regs == 8 and regs[1].owner == "AddonAlpha" and regs[2].owner == "AddonBeta"
    and regs[3].owner == "AddonBeta" and regs[4].owner == "AddonGamma", #regs)
Check("probe: function and kind", regs[1].func == "AddTooltipPostCall" and regs[1].kind == 0
    and regs[2].kind == "ALL" and regs[3].func == "AddLinePreCall" and regs[3].kind == 2)
Check("probe: no stack for a named owner", regs[1].stack == nil)
Check("probe: why for an unreadable stack", regs[5].owner == "?" and regs[5].stack == "the stack is secret"
    and regs[6].stack == "the stack is a table" and regs[7].stack:find("^no stack: "), regs[7].stack)
Check("probe: the stack's start without our frames", regs[8].owner == "?"
    and regs[8].stack == '[string "/run print(1)"]:1: in main chunk', regs[8].stack)
Check("probe: runs counted", probe.calls.AddonAlpha.ran == 4 and probe.calls.AddonAlpha.skipped == 2,
    probe.calls.AddonAlpha.ran .. "/" .. probe.calls.AddonAlpha.skipped)
Check("probe: skips counted", probe.calls.AddonGamma.ran == 1 and probe.calls.AddonGamma.skipped == 1)
Check("probe: no counts for the game or the unnamed", probe.calls["?"] == nil and probe.calls.Blizzard_SharedXML == nil)

-- A long stack is cut.
p = Processor()
Load(p, nil, nil)
STACK = Stack(string.rep("x", 500))
TooltipDataProcessor.AddTooltipPostCall(0, Hidden)
regs = Probe().registrations
Check("a long stack is cut to 200 characters", #regs[1].stack == 200)
Check("no C_AddOns is said", Probe().loadedBefore == "not read: no C_AddOns")

-- Saved variables ---------------------------------------------------------------

-- Off from the saved variables, read when the callback runs: registered before
-- ADDON_LOADED.
p = Processor()
Load(p, nil, { off = { AddonAlpha = true } }, true)
STACK = Stack(Frame("AddonAlpha", "Tips.lua"))
seenA = nil
TooltipDataProcessor.AddTooltipPostCall(0, Alpha)
Send("ADDON_LOADED", "!TiboTips")
answers = p.Run("AddTooltipPostCall", 0, "tip")
Check("a saved off applies to a callback registered before it loaded", seenA == nil and answers[1].n == 0)
said = Report()
Check("the report says off", said:find("^AddonAlpha, off, 1 registered"), said)
Slash("on alpha")
Check("on needs the whole folder name", TiboTipsDB.off.AddonAlpha == true)

-- An owner off from an earlier session that registered nothing yet.
p = Processor()
Load(p, nil, { off = { AddonOld = true } })
said = Report()
Check("an owner off with nothing registered is listed",
    said:find("^AddonOld, off, nothing registered this session%.\n"), said)
Check("an owner off counts as one in the report", said:find("no addon has registered", 1, true) == nil, said)
Slash("")
Check("an owner off from before with nothing registered has no tab nor row", #Rows() == 0
    and TiboTipsFrame.none:IsShown() and not TiboTipsFrame.tabs.Item:IsShown())
Slash("on addonold")
Check("an owner off from before can be switched on", TiboTipsDB.off.AddonOld == nil)
said = Slash("off AddonOld")
Check("once on, one that registered nothing is no longer known", said == "No addon called AddonOld has registered a"
    .. " tooltip callback." and TiboTipsDB.off.AddonOld == nil, said)
said = Report()
Check("with no owner the report says so", said:find("^No addon has registered a tooltip callback%.\n"), said)
Check("with nothing unnamed it is not said", said:find("no addon that could be named", 1, true) == nil, said)
Load(Processor(), nil, nil)
Slash("")
Check("with no owner the list says so", #Rows() == 0 and TiboTipsFrame.none:IsShown()
    and not TiboTipsFrame.panel:IsShown())
Check("with no owner the summary says none", TiboTipsFrame.summary:GetText() == "0 addons add to your tooltips",
    TiboTipsFrame.summary:GetText())

-- Malformed saved variables.
Load(Processor(), nil, "junk")
Check("a saved variable that is not a table is replaced", type(TiboTipsDB) == "table" and type(TiboTipsDB.off) == "table")
Load(Processor(), nil, { off = 5, offKinds = 7, probe = "old" })
Check("an off that is not a table is replaced", type(TiboTipsDB.off) == "table")
Check("an offKinds that is not a table is replaced", type(TiboTipsDB.offKinds) == "table")
Check("the old probe stays until logout", TiboTipsDB.probe == "old")
Load(Processor(), nil, { offKinds = { AddonX = 5, AddonY = { [0] = true } } })
Check("an owner's offKinds that is not a table is dropped, the others kept", TiboTipsDB.offKinds.AddonX == nil
    and TiboTipsDB.offKinds.AddonY[0] == true)

-- Addons loaded before ----------------------------------------------------------

Load(Processor(), AddOns({ { "Zeta", true }, { "!TiboTips", true }, { "Alpha", true }, { "Gamma", false } }), nil)
local before = Probe().loadedBefore
Check("the addons loaded before are listed, sorted, without ours", type(before) == "table" and #before == 2
    and before[1] == "Alpha" and before[2] == "Zeta")
Check("the report names them", Report():find("Addons loaded before this one: Alpha, Zeta.", 1, true))
Load(Processor(), { GetNumAddOns = function() return 1 end, GetAddOnInfo = function() error("no info") end,
    IsAddOnLoaded = function() return true end }, nil)
Check("a failing C_AddOns is said", tostring(Probe().loadedBefore):find("^not read: "), Probe().loadedBefore)
said = Report()
Check("the report says why they were not read", said:find("\nAddons loaded before this one: not read: .*no info"), said)

-- As the game loads it: TiboKit, its dependency, before it, every other after.
Load(Processor(), AddOns({ { "TiboKit", true }, { "!TiboTips", true }, { "TiboHub", false }, { "Zeta", false } }), nil)
before = Probe().loadedBefore
Check("TiboKit is the one addon loaded before", type(before) == "table" and #before == 1 and before[1] == "TiboKit")
Check("the report names TiboKit", Report():find("\nAddons loaded before this one: TiboKit.\n", 1, true))

-- No processor, or a broken one -------------------------------------------------

local okLoad, why = pcall(Load, nil, nil, nil)
Check("loads without TooltipDataProcessor", okLoad, why)
Check("each function says there is no processor", Probe().wrap.AddLinePreCall == "no TooltipDataProcessor")
Check("the report works without it", Report():find("\nAddTooltipPostCall: no TooltipDataProcessor\n", 1, true))

p = Processor()
p.AddLinePostCall = nil
Load(p, nil, nil)
Check("a missing function is said", Probe().wrap.AddLinePostCall == "missing" and Probe().wrap.AddLinePreCall == "wrapped")
Check("the report says it is missing", Report():find("\nAddLinePostCall: missing\n", 1, true))

local real = Processor()
local refusing = setmetatable({}, { __index = real, __newindex = function() error("read-only table") end })
okLoad, why = pcall(Load, refusing, nil, nil)
Check("a field that refuses loads", okLoad, why)
Check("a field that refuses is said", tostring(Probe().wrap.AddTooltipPostCall):find("^failed: .*read%-only table"),
    Probe().wrap.AddTooltipPostCall)
said = Report()
Check("the report says it failed, and why", said:find("\nAddTooltipPostCall: failed: [^\n]*read%-only table\n"), said)
local ignoring = setmetatable({}, { __index = real, __newindex = function() end })
Load(ignoring, nil, nil)
Check("a field that does not take is said", Probe().wrap.AddTooltipPostCall == "failed: the field did not take")
STACK = Stack(Frame("AddonAlpha", "Tips.lua"))
ignoring.AddTooltipPostCall(0, Alpha)
Check("with no wrap the game gets the callback itself", real.got[1] and real.got[1].fn == Alpha)

-- A window that cannot be built ------------------------------------------------

-- The wrapping is done before UI.lua loads, and a switch before the window is
-- built: an error building it reaches the game's handler and undoes neither.
local Shell = TiboKit.Shell
TiboKit.Shell = function() error("no window here") end
p = Processor()
local given = {}
for _, name in ipairs(FUNCTIONS) do
    given[name] = p[name]
end
Load(p, nil, nil)
for _, name in ipairs(FUNCTIONS) do
    Check(name .. " is wrapped with a broken window", type(p[name]) == "function" and p[name] ~= given[name])
end
STACK = Stack(Frame("AddonAlpha", "Tips.lua"))
seenA = nil
TooltipDataProcessor.AddTooltipPostCall(0, Alpha)
local okShow, whyShow = pcall(SlashCmdList.TIBOTIPS, "off AddonAlpha")
Check("a broken window raises its own error", not okShow and tostring(whyShow):find("no window here", 1, true), whyShow)
Check("the switch is made all the same", TiboTipsDB.off.AddonAlpha == true)
answers = p.Run("AddTooltipPostCall", 0, "tip")
Check("and the callback is skipped", seenA == nil and answers[1].n == 0)
TiboKit.Shell = Shell

-- The main window's tabs and rows ----------------------------------------------

-- C_AddOns with titles and icons: { [folder] = value, or a function that errors }.
local function Titled(titles, icons)
    local addons = AddOns({ { "TiboKit", true }, { "!TiboTips", true } })
    addons.GetAddOnMetadata = function(folder, field)
        local value = (field == "Title" and titles or field == "IconTexture" and icons or {})[folder]
        if type(value) == "function" then
            return value()
        end
        return value
    end
    return addons
end

-- How often each owner's callbacks ran, by the callbacks this section registers.
local ran = {}
local function Counted(owner)
    return function()
        ran[owner] = (ran[owner] or 0) + 1
    end
end

-- The text of tab `id`'s button, or nil when it is hidden.
local function TabText(id)
    local button = TiboTipsFrame.tabs[id]
    return button:IsShown() and button.text:GetText() or nil
end

local function Same(a, b)
    return a and b and a[1] == b[1] and a[2] == b[2] and a[3] == b[3]
end

Enum = { TooltipDataType = { Item = 0, Spell = 1, Unit = 2, Object = 4, Currency = 5 } }
p = Processor()
Load(p, Titled({ AddonAlpha = "|cff00ff00Alpha|r Tips |TInterface\\Icons\\X:12|t", AddonBeta = "AddonBeta",
    AddonGamma = function() error("no metadata") end }, { AddonAlpha = "Interface\\Icons\\INV_Alpha",
    AddonDelta = function() error("no icon") end }), { off = { AddonOld = true } })
for _, entry in ipairs({ { "AddonAlpha", "AddTooltipPostCall", 0 }, { "AddonAlpha", "AddTooltipPostCall", 2 },
    { "AddonAlpha", "AddTooltipPostCall", 0 }, { "AddonAlpha", "AddTooltipPostCall", 7 },
    { "AddonAlpha", "AddTooltipPostCall", 5 }, { "AddonBeta", "AddTooltipPostCall", "ALL" },
    { "AddonGamma", "AddLinePreCall", 0 }, { "AddonDelta", "AddTooltipPostCall", 1 },
    { "AddonDelta", "AddLinePostCall", 3 } }) do
    STACK = Stack(Frame(entry[1], "Tips.lua"))
    TooltipDataProcessor[entry[2]](entry[3], Counted(entry[1]))
end
Slash("")
Check("a tab per kind with owners, each with its count", TabText("Item") == "Items · 2"
    and TabText("Unit") == "Units · 2" and TabText("Spell") == "Spells · 2" and TabText("Object") == "World objects · 1"
    and TabText("Other") == "Other · 2" and TabText("Lines") == "Game's own lines · 2", TabText("Object"))
local tabs = TiboTipsFrame.tabs
Check("the tabs in order, left to right", tabs.Item._points[1].x < tabs.Unit._points[1].x
    and tabs.Unit._points[1].x < tabs.Spell._points[1].x and tabs.Object._points[1].x < tabs.Other._points[1].x
    and tabs.Other._points[1].x < tabs.Lines._points[1].x)
Check("the first tab is shown, its button gold", tabs.Item.state == "active" and tabs.Unit.state == "normal")
Check("the summary counts the owners registered", TiboTipsFrame.summary:GetText() == "4 addons add to your tooltips",
    TiboTipsFrame.summary:GetText())
Check("the left column's title", TiboTipsFrame.listTitle:GetText() == "Addons that add to item tooltips")
local rows = Rows()
local function Row(owner, key)
    for _, row in ipairs(rows) do
        if row.owner == owner and (key == nil or row.key == key) then
            return row
        end
    end
    return {}
end
Check("Items: its owners, an all-types one among them, by title", #rows == 2 and rows[1].owner == "AddonBeta"
    and rows[2].owner == "AddonAlpha", #rows)
Check("the title without colour codes or icons", Row("AddonAlpha").name == "Alpha Tips", Row("AddonAlpha").name)
Check("the folder when the title is the folder's or cannot be read", Row("AddonBeta").name == "AddonBeta")
Check("with nothing hovered yet, the line says so", Row("AddonAlpha").detail == "Nothing hovered yet"
    and Row("AddonBeta").detail == "On every kind of tooltip", Row("AddonBeta").detail)
Check("a row's icon: its IconTexture", Row("AddonAlpha").row.icon._tex == "Interface\\Icons\\INV_Alpha")
Check("a row without one: a square of its colour, its stripe the same", Row("AddonBeta").row.icon._tex == nil
    and Same(Row("AddonBeta").row.icon._c, NS.Color("AddonBeta"))
    and Same(Row("AddonBeta").row.stripe._c, NS.Color("AddonBeta")))
Check("a row's tip: the folder and what it adds to", Row("AddonAlpha").row.tipTitle == "Alpha Tips"
    and Row("AddonAlpha").row.tipText == "AddonAlpha\nAdds to 7, Currency, Item, Unit", Row("AddonAlpha").row.tipText)
Check("an all-types owner's tip", Row("AddonBeta").row.tipText == "Adds to every tooltip", Row("AddonBeta").row.tipText)
Tab("Spell")
rows = Rows()
Check("Spells: the all-types owner and the spell one", #rows == 2 and Row("AddonDelta").owner
    and Row("AddonBeta").owner and tabs.Spell.state == "active" and tabs.Item.state == "normal")
Check("a row whose icon cannot be read: its colour", Row("AddonDelta").row.icon._tex == nil)
Check("Delta's tip: post-calls and line calls", Row("AddonDelta").row.tipText
    == "Adds to Spell, and changes the game's own lines", Row("AddonDelta").row.tipText)
Tab("Other")
rows = Rows()
Check("Other: one row per owner and kind, by kind", #rows == 4 and rows[1].key == 5 and rows[3].key == 7
    and rows[1].owner == "AddonBeta" and rows[2].owner == "AddonAlpha", #rows)
Check("Other: the row says which kind", rows[1].detail == "Currency · On every kind of tooltip"
    and rows[3].detail == "7 · On every kind of tooltip" and rows[2].detail == "Currency · Nothing hovered yet",
    rows[1].detail)
Tab("Lines")
rows = Rows()
Check("Game's own lines: owners with line calls", #rows == 2 and rows[1].owner == "AddonDelta"
    and rows[2].owner == "AddonGamma" and rows[1].key == "lines", #rows)
Check("Game's own lines: what they do", rows[2].detail == "Changes or hides the game's own lines" and
    rows[2].name == "AddonGamma", rows[2].detail)
Check("Game's own lines: no tooltip panel, what these addons do", TiboTipsFrame.about:IsShown()
    and not TiboTipsFrame.panel:IsShown() and TiboTipsFrame.about:GetText():find("^These addons change or hide lines"),
    TiboTipsFrame.about:GetText())
Check("an owner off from before with nothing registered is not listed", #Rows() == 2)
Enum = nil
Slash("")
Check("without Enum.TooltipDataType: the same tabs, kinds by number", TabText("Item") == "Items · 2"
    and TabText("Object") == "World objects · 1")
Tab("Other")
Check("without it, Other's kinds by number", Rows()[1].detail == "5 · On every kind of tooltip", Rows()[1].detail)
Enum = { TooltipDataType = { Item = 0, Spell = 1, Unit = 2, Object = 4, Currency = 5 } }

-- Switching one kind ------------------------------------------------------------

Tab("Item")
rows = Rows()
Click(Row("AddonAlpha").row.switch)
Check("a row's switch: its owner off for that kind alone", TiboTipsDB.offKinds.AddonAlpha[0] == true
    and TiboTipsDB.off.AddonAlpha == nil and not Rows()[2].on and Rows()[2].detail == "Off", Rows()[2].detail)
Check("the summary counts it", TiboTipsFrame.summary:GetText() == "4 addons add to your tooltips  ·  1 off",
    TiboTipsFrame.summary:GetText())
ran = {}
p.Run("AddTooltipPostCall", 0, "tip", { type = 0 })
p.Run("AddTooltipPostCall", 2, "tip", { type = 2 })
Check("its callbacks of that kind skipped, of another run", ran.AddonAlpha == 1, ran.AddonAlpha)
Check("the off row is dimmed: its stripe faint, its title muted", Rows()[2].row.stripe._c[4] < 1
    and Rows()[2].row.name._tc[1] == TiboKit.C_MUTED[1])
Tab("Unit")
rows = Rows()
Check("on another tab the owner is on", Row("AddonAlpha").on and Row("AddonBeta").on)
Click(Row("AddonBeta").row.switch)
Check("an all-types owner switched off for units", TiboTipsDB.offKinds.AddonBeta[2] == true)
ran = {}
p.Run("AddTooltipPostCall", 2, "tip", { type = 2 })
Check("its call on a unit tooltip is skipped, read from the data", ran.AddonBeta == nil)
p.Run("AddTooltipPostCall", 0, "tip", { type = 0 })
Check("its call on an item tooltip runs", ran.AddonBeta == 1)
p.Run("AddTooltipPostCall", 2, "tip", nil)
p.Run("AddTooltipPostCall", 2, "tip", { type = SECRET })
p.Run("AddTooltipPostCall", 2, "tip", { type = "2" })
Check("a call whose kind cannot be read runs", ran.AddonBeta == 4, ran.AddonBeta)
Tab("Lines")
Click(Rows()[2].row.switch)
Check("a line-call owner switched off on its tab", TiboTipsDB.offKinds.AddonGamma.lines == true and not Rows()[2].on)
ran = {}
p.Run("AddLinePreCall", 0, "tip")
Check("its line calls are skipped", ran.AddonGamma == nil)
Click(Rows()[2].row.switch)
p.Run("AddLinePreCall", 0, "tip")
Check("and run again once on", ran.AddonGamma == 1 and TiboTipsDB.offKinds.AddonGamma == nil)
said = Slash("on addonalpha")
Check("/tibotips on: every kind on again", said == "AddonAlpha is on from the next tooltip."
    and TiboTipsDB.offKinds.AddonAlpha == nil)
said = Report()
Check("the report says partly off", said:find("\nAddonBeta, partly off (2), 1 registered: TooltipPostCall(ALL).\n",
    1, true), said)

-- An owner wholly off, as an older file saves it: off on every tab; one kind on.
Slash("off AddonBeta")
Tab("Unit")
rows = Rows()
Check("wholly off: off on every tab", not Row("AddonBeta").on and (function()
    Tab("Item")
    rows = Rows()
    return not Row("AddonBeta").on
end)())
Click(Row("AddonBeta").row.switch)
rows = Rows()
local kinds = TiboTipsDB.offKinds.AddonBeta or {}
Check("one kind on: the whole switch gives way to its other kinds, off", TiboTipsDB.off.AddonBeta == nil
    and kinds[0] == nil and kinds[1] and kinds[2] and kinds[4] and kinds[5] and kinds[7] and Row("AddonBeta").on)
ran = {}
p.Run("AddTooltipPostCall", 0, "tip", { type = 0 })
p.Run("AddTooltipPostCall", 2, "tip", { type = 2 })
Check("that kind runs, the others stay skipped", ran.AddonBeta == 1)
Slash("off AddonAlpha")
Tab("Item")
rows = Rows()
Click(Row("AddonAlpha").row.switch)
kinds = TiboTipsDB.offKinds.AddonAlpha or {}
Check("an owner of a few kinds: its other kinds off, no more", kinds[0] == nil and kinds[2] and kinds[5] and kinds[7]
    and kinds[1] == nil and kinds.lines == nil)
Slash("off AddonGamma")
Tab("Lines")
Click(Rows()[2].row.switch)
Check("a line-call owner wholly off, its lines on: nothing left off", TiboTipsDB.off.AddonGamma == nil
    and TiboTipsDB.offKinds.AddonGamma == nil)
Click(TiboTipsFrame.allOn)
Check("All on: every switch cleared, the one from before too", next(TiboTipsDB.off) == nil
    and next(TiboTipsDB.offKinds) == nil)
Check("All on says so", TiboTipsFrame.hint:GetText() == "Every addon and every line is on from the next tooltip.",
    TiboTipsFrame.hint:GetText())
Check("All on: every row on", Rows()[1].on and Rows()[2].on)

-- A kind switched off in the saved variables applies to callbacks registered before
-- they load.
p = Processor()
Load(p, nil, { offKinds = { AddonAlpha = { [0] = true } } }, true)
STACK = Stack(Frame("AddonAlpha", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, Counted("AddonAlpha"))
TooltipDataProcessor.AddTooltipPostCall(2, Counted("AddonAlpha"))
Send("ADDON_LOADED", "!TiboTips")
ran = {}
p.Run("AddTooltipPostCall", 0, "tip")
p.Run("AddTooltipPostCall", 2, "tip")
Check("a saved kind off applies to a callback registered before it loaded", ran.AddonAlpha == 1, ran.AddonAlpha)

-- Colours: the same for a folder every time, from a fixed palette.
local alpha = NS.Color("AddonAlpha")
Load(Processor(), nil, nil)
Check("an owner's colour is the same after a reload", Same(NS.Color("AddonAlpha"), alpha)
    and type(alpha[1]) == "number" and alpha[1] >= 0 and alpha[3] <= 1)
local distinct, colours = 0, {}
for _, owner in ipairs({ "AddonAlpha", "AddonBeta", "AddonGamma", "AddonDelta", "AddonEpsilon", "Zeta" }) do
    local colour = NS.Color(owner)
    if not colours[colour] then
        colours[colour], distinct = true, distinct + 1
    end
end
Check("different folders mostly get different colours", distinct >= 4, distinct)

-- Labels ---------------------------------------------------------------------------

-- A tooltip: its lines, NumLines and AddDoubleLine as the game's (a label is the
-- only double line), AddLine for the addons' own lines. `how` changes it:
-- "failing" NumLines errors, "secret" its first count is secret, "secret after"
-- its second, "refusing" AddDoubleLine errors.
local secretCount
local function Tip(how)
    local tip = { lines = {}, counted = 0 }
    function tip:NumLines()
        if how == "failing" then
            error("no count")
        end
        self.counted = self.counted + 1
        if (how == "secret" and self.counted == 1) or (how == "secret after" and self.counted == 2) then
            secretCount = #self.lines
        end
        return #self.lines
    end
    function tip:AddLine(text)
        self.lines[#self.lines + 1] = { text }
    end
    function tip:AddDoubleLine(left, right, ...)
        if how == "refusing" then
            error("no double line")
        end
        self.lines[#self.lines + 1] = { left, right, label = { ... } }
    end
    return tip
end
local Secret = issecretvalue
issecretvalue = function(value) return value == SECRET or (secretCount ~= nil and value == secretCount) end

local function Adds(text)
    return function(tip)
        if type(tip) == "table" and tip.AddLine then
            tip:AddLine(text)
        end
        return true, nil, 3
    end
end
p = Processor()
Load(p, nil, { off = {}, labels = "yes" })
STACK = Stack(Frame("AddonAlpha", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, Adds("alpha"))
STACK = Stack(Frame("AddonBeta", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, function() end)
STACK = Stack(Frame("AddonGamma", "Lines.lua"))
TooltipDataProcessor.AddLinePostCall(0, Adds("gamma"))
STACK = Stack(Frame("AddonBroken", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(9, function(tip)
    tip:AddLine("broken")
    error("post-call broke")
end)

local tip = Tip()
p.Run("AddTooltipPostCall", 0, tip, "data")
Check("labels off unless saved exactly true: no label", #tip.lines == 1 and tip.counted == 0, #tip.lines)
Slash("")
Check("the check box shows labels off", not TiboTipsFrame.labels.on)
Click(TiboTipsFrame.labels)
Check("the check box turns labels on and saves it", TiboTipsDB.labels == true and TiboTipsFrame.labels.on)

tip = Tip()
answers = p.Run("AddTooltipPostCall", 0, tip, "data")
local label = tip.lines[2]
Check("a label under what an addon added, its folder name on the right", #tip.lines == 2 and label[1] == " "
    and label[2] == "AddonAlpha", #tip.lines)
local colour = NS.Color("AddonAlpha")
Check("the label: grey on the left, the folder in the owner's colour", label and #label.label == 6
    and label.label[1] == 0.5 and label.label[3] == 0.5 and label.label[4] == colour[1]
    and label.label[6] == colour[3])
Check("no label for an addon that added nothing", #tip.lines == 2)
Check("return values unchanged with labels on", answers[1].n == 3 and answers[1][1] == true
    and answers[1][2] == nil and answers[1][3] == 3 and answers[2].n == 0)
p.Run("AddLinePostCall", 0, tip)
Check("never a label for a line call", #tip.lines == 3 and tip.lines[3][1] == "gamma" and tip.lines[3][2] == nil)

answers = p.Run("AddTooltipPostCall", 0, "tip", "data")
Check("a first argument that is not a tooltip: no label, no error", answers[1].n == 3)
local notTip = { NumLines = function() return 0 end }
answers = p.Run("AddTooltipPostCall", 0, notTip)
Check("a table without AddDoubleLine: no label", answers[1].n == 3 and #notTip == 0)
for _, how in ipairs({ "failing", "secret", "secret after", "refusing" }) do
    secretCount = nil
    tip = Tip(how)
    local okRun, whyRun = pcall(p.Run, "AddTooltipPostCall", 0, tip)
    Check("a " .. how .. " tooltip: no error", okRun, whyRun)
    Check("a " .. how .. " tooltip: no label, the values as given", okRun and #tip.lines == 1
        and whyRun[1].n == 3 and whyRun[1][3] == 3, #tip.lines)
    if how == "refusing" then
        Check("a refusing tooltip was counted before and after each post-call", tip.counted == 4, tip.counted)
    end
end
secretCount = nil

tip = Tip()
local okBroken, whyBroken = pcall(p.Run, "AddTooltipPostCall", 9, tip)
Check("an erroring post-call still raises with labels on", not okBroken
    and tostring(whyBroken):find("post-call broke", 1, true), whyBroken)
Check("and gets no label", #tip.lines == 1)

Slash("off AddonAlpha")
tip = Tip()
p.Run("AddTooltipPostCall", 0, tip)
Check("an owner off adds nothing and gets no label", #tip.lines == 0)
Slash("on AddonAlpha")
Click(TiboTipsFrame.labels)
Check("the check box turns labels off", TiboTipsDB.labels == nil and not TiboTipsFrame.labels.on)
tip = Tip()
p.Run("AddTooltipPostCall", 0, tip)
Check("labels off: the gate as before, the tooltip not even counted", #tip.lines == 1 and tip.counted == 0)
issecretvalue = Secret

-- Captures ---------------------------------------------------------------------------

-- A tooltip as the game's: named `name`, its lines { left, right, leftColor,
-- rightColor, rightShown = false (a right side hidden, its text kept), fail = "left"
-- (its GetText errors) }, read through font strings <name>TextLeft<i> and
-- TextRight<i> (IsShown, GetText, GetTextColor) in the globals; NumLines counted in
-- `counted`.
local function NamedTip(name, lines)
    local tip = { lines = {}, counted = 0 }
    function tip:GetName() return name end
    function tip:NumLines()
        self.counted = self.counted + 1
        return #self.lines
    end
    function tip:AddLine(text, r, g, b)
        self.lines[#self.lines + 1] = { left = text, leftColor = r and { r, g, b } }
    end
    function tip:AddDoubleLine(left, right, lr, lg, lb, rr, rg, rb)
        self.lines[#self.lines + 1] = { left = left, right = right, leftColor = lr and { lr, lg, lb },
            rightColor = rr and { rr, rg, rb }, label = { lr, lg, lb, rr, rg, rb } }
    end
    function tip:Clear()
        self.lines = {}
    end
    for index = 1, 40 do
        for _, side in ipairs({ "Left", "Right" }) do
            local key = side:lower()
            _G[name .. "Text" .. side .. index] = {
                IsShown = function()
                    local line = tip.lines[index]
                    return line ~= nil and line[key] ~= nil and line[key .. "Shown"] ~= false
                end,
                GetText = function()
                    local line = tip.lines[index]
                    if line and line.fail == key then
                        error("no text")
                    end
                    return line and line[key]
                end,
                GetTextColor = function()
                    local color = tip.lines[index] and tip.lines[index][key .. "Color"] or { 1, 1, 1 }
                    return color[1], color[2], color[3], 1
                end,
            }
        end
    end
    for _, line in ipairs(lines or {}) do
        tip.lines[#tip.lines + 1] = line
    end
    return tip
end

-- An item tooltip's own lines, its first `first`.
local function Item(first)
    return { { left = first, leftColor = { 0.12, 1, 0 } }, { left = "One-Hand", right = "Mace" },
        { left = "21 - 40 Damage" }, { left = "Sell Price:", right = "14s 22c" } }
end

-- Runs every callback of `func` for `kind` as the game does, each on its own: an
-- error stops only that one. Returns { ok, values... } per callback.
local function RunEach(func, kind, ...)
    local answers = {}
    for _, entry in ipairs(p.got) do
        if entry.func == func and (entry.kind == kind or entry.kind == p.AllTypes) then
            answers[#answers + 1] = Pack(pcall(entry.fn, ...))
        end
    end
    return answers
end

-- Whether `value` holds only strings, numbers, booleans and tables of them.
local function Plain(value)
    local kind = type(value)
    if kind == "table" then
        for key, inner in pairs(value) do
            if not (Plain(key) and Plain(inner)) then
                return false
            end
        end
        return true
    end
    return kind == "string" or kind == "number" or kind == "boolean"
end

local Tooltip, Shopping, ItemRef = GameTooltip, ShoppingTooltip1, ItemRefTooltip
local Secret = issecretvalue
issecretvalue = function(value) return value == SECRET end
Enum = { TooltipDataType = { Item = 0, Spell = 1, Unit = 2, Object = 4, Currency = 5 } }
p = Processor()
Load(p, Titled({ AddonAlpha = "Alpha Tips" }, {}), { off = {} })
STACK = Stack(Frame("AddonAlpha", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, function(tip)
    tip:AddDoubleLine("Auction", "1g 80s", 1, 1, 1, 1, 1, 1)
    tip:AddDoubleLine("Disenchant", "42s", 1, 1, 1, 0.5, 0.5, 0.5)
    return true, nil, 3
end)
STACK = Stack(Frame("Blizzard_SharedXML", "Tooltip.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, function(tip) tip:AddLine("Game extra") end)
STACK = Stack(Frame("AddonBeta", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall("ALL", function() end)
STACK = Stack(Frame("AddonGamma", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, function(tip) tip:AddLine("Gamma line") end)
STACK = Stack(Frame("AddonDelta", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, function(tip)
    tip.lines[#tip.lines + 1] = { left = SECRET, right = "shown" }
    tip.lines[#tip.lines + 1] = { left = {} }
    tip.lines[#tip.lines + 1] = { left = "unreadable", fail = "left" }
    tip.lines[#tip.lines + 1] = { left = "Delta", right = "stale", rightShown = false }
end)
STACK = Stack(Frame("AddonEpsilon", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(1, function(tip) tip:AddLine("Epsilon") end)
TooltipDataProcessor.AddTooltipPostCall(5, function(tip) tip:AddLine("Epsilon currency") end)
STACK = Stack(Frame("AddonEta", "Lines.lua"))
TooltipDataProcessor.AddLinePostCall(0, function() end)

-- Off by default: the tooltip is not even counted.
local tip = NamedTip("GameTooltip", Item("Shadowhide Mace"))
GameTooltip = tip
RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
Check("capture is off until the window shows: the tooltip not counted", tip.counted == 0
    and #NS.Captures(0) == 0 and NS.CaptureVersion() == 0, tip.counted)

-- The window open: one tooltip, as each owner built it.
Slash("")
NS.SetKindOff("AddonGamma", 0, true)
tip = NamedTip("GameTooltip", Item("Shadowhide Mace"))
GameTooltip = tip
local answers = RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
Check("a capture changes nothing a callback returns", answers[1][1] == true and answers[1].n == 4
    and answers[1][2] == true and answers[1][3] == nil and answers[1][4] == 3)
local capture = NS.Captures(0)[1]
Check("a capture is kept under its kind", capture and capture.kind == 0 and #NS.Captures(0) == 1)
capture = capture or { game = {}, blocks = {} }
local game, blocks = capture.game, capture.blocks
Check("the game's own lines, in their colours", #game == 4 and game[1].left == "Shadowhide Mace"
    and game[1].leftColor[2] == 1 and game[2].right == "Mace" and game[4].right == "14s 22c", #game)
Check("an owner's block: the lines it added, left and right", blocks[1] and blocks[1].owner == "AddonAlpha"
    and #blocks[1].lines == 2 and blocks[1].lines[1].left == "Auction" and blocks[1].lines[1].right == "1g 80s"
    and blocks[1].lines[2].rightColor[1] == 0.5)
Check("lines from no gated callback: a block of their own", blocks[2] and blocks[2].outside
    and #blocks[2].lines == 1 and blocks[2].lines[1].left == "Game extra")
Check("an owner that added nothing: a block with no lines", blocks[3] and blocks[3].owner == "AddonBeta"
    and #blocks[3].lines == 0 and not blocks[3].off)
Check("an owner off for this kind: an off block, no lines", blocks[4] and blocks[4].owner == "AddonGamma"
    and blocks[4].off and blocks[4].lines == nil)
local delta = blocks[5] and blocks[5].lines or {}
Check("secret text: a placeholder, never kept", #delta == 3 and delta[1].left == nil and delta[1].leftHidden
    and delta[1].right == "shown")
Check("text that is not a string: a placeholder", delta[2] and delta[2].left == nil and delta[2].leftHidden)
Check("a line that cannot be read is left out", delta[3] and delta[3].left == "Delta")
Check("a right side not shown is not read", delta[3] and delta[3].right == nil and not delta[3].rightHidden)
Check("nothing more", #blocks == 5, #blocks)
Check("the off owner's lines stay off the tooltip", #tip.lines == 4 + 2 + 1 + 4, #tip.lines)

-- What the window draws of it.
TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 1)
local lines, titles = Breakdown()
Check("the breakdown: the game's lines first", lines[1] and lines[1].left == "Shadowhide Mace"
    and lines[1].block == nil and lines[2].right == "Mace" and lines[4].left == "Sell Price:")
Check("then a block per owner, the outside block, the one off; none for nothing added",
    titles[1] == "Alpha Tips" and titles[2] == "Added by other means: cannot be switched here"
    and titles[3] == "AddonGamma · off" and titles[4] == "AddonDelta" and #titles == 4, table.concat(titles, "|"))
Check("each line its own row, with its block", lines[5] and lines[5].left == "Auction"
    and lines[5].right == "1g 80s" and lines[5].block.owner == blocks[1].owner
    and lines[5].row.line == blocks[1].lines[1])
Check("a placeholder where the text was hidden", lines[8] and lines[8].left == "(hidden by the game)"
    and lines[9].left == "(hidden by the game)", lines[8] and lines[8].left)
Check("a block's title and stripe in its owner's colour", Same(TiboTipsFrame.blocks[1].title._tc,
    NS.Color("AddonAlpha")) and Same(TiboTipsFrame.blocks[1].stripe._c, NS.Color("AddonAlpha")))
Check("an off block dimmed", (TiboTipsFrame.blocks[3]._alpha or 1) < 1)
rows = Rows()
Check("the rows say what each added to it", Row("AddonAlpha").detail == "2 lines on this tooltip"
    and Row("AddonBeta").detail == "Nothing on this tooltip" and Row("AddonGamma").detail == "Off"
    and Row("AddonDelta").detail == "3 lines on this tooltip", Row("AddonDelta").detail)
NS.SetKindOff("AddonGamma", 0, false)
Slash("")
rows = Rows()
Check("an owner on now, off then, says so", Row("AddonGamma").detail == "Off when this tooltip was shown",
    Row("AddonGamma").detail)
STACK = Stack(Frame("AddonZeta", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, function() end)
Slash("")
rows = Rows()
Check("an owner not called for it", Row("AddonZeta").detail == "Not on this tooltip", Row("AddonZeta").detail)
Check("one capture: no walking, the note shown", not TiboTipsFrame.older:IsShown()
    and TiboTipsFrame.note:IsShown() and not TiboTipsFrame.message:IsShown())
Check("the right column's title", TiboTipsFrame.shownTitle:GetText() == "Last item you hovered: who added what")

-- Comparison tooltips are left out; the link tooltip is captured.
local version = NS.CaptureVersion()
local shopping = NamedTip("ShoppingTooltip1", Item("Worn Mace"))
ShoppingTooltip1 = shopping
RunEach("AddTooltipPostCall", 0, shopping, { type = 0 })
Check("a comparison tooltip: not counted, not captured", shopping.counted == 0 and NS.CaptureVersion() == version
    and NS.Captures(0)[1].game[1].left == "Shadowhide Mace")
local linked = NamedTip("ItemRefTooltip", Item("Linked Sword"))
ItemRefTooltip = linked
RunEach("AddTooltipPostCall", 0, linked, { type = 0 })
Check("the link tooltip is captured", NS.Captures(0)[1].game[1].left == "Linked Sword" and #NS.Captures(0) == 2)

-- An all-types owner first: the kind from the data; none known, nothing kept.
tip = NamedTip("GameTooltip", { { left = "Mailbox" } })
GameTooltip = tip
RunEach("AddTooltipPostCall", 4, tip, { type = 4 })
Check("a capture's kind from the data when the first owner takes every kind", NS.Captures(4)[1]
    and NS.Captures(4)[1].blocks[1].owner == "AddonBeta")
local count = #NS.CaptureKinds()
tip = NamedTip("GameTooltip", { { left = "Something" } })
GameTooltip = tip
RunEach("AddTooltipPostCall", 4, tip, {})
Check("a capture of no known kind is not kept", #NS.CaptureKinds() == count)

-- A new capture when the tooltip is built again for the same data.
local data = { type = 0 }
tip = NamedTip("GameTooltip", Item("First Build"))
GameTooltip = tip
RunEach("AddTooltipPostCall", 0, tip, data)
tip:Clear()
for _, line in ipairs(Item("Second Build")) do
    tip.lines[#tip.lines + 1] = line
end
RunEach("AddTooltipPostCall", 0, tip, data)
Check("fewer lines than the last end: a new capture", NS.Captures(0)[1].game[1].left == "Second Build"
    and NS.Captures(0)[2].game[1].left == "First Build")

-- At most KEPT a kind, newest first; the same first line replaces the newest.
for index = 1, 10 do
    tip = NamedTip("GameTooltip", Item("Item " .. index))
    GameTooltip = tip
    RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
end
local list = NS.Captures(0)
Check("eight kept a kind, newest first", #list == 8 and list[1].game[1].left == "Item 10"
    and list[8].game[1].left == "Item 3", #list)
local newest = list[1].seq
tip = NamedTip("GameTooltip", Item("Item 10"))
GameTooltip = tip
RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
list = NS.Captures(0)
Check("the same first line again replaces the newest", #list == 8 and list[1].seq > newest
    and list[2].game[1].left == "Item 9")

-- < and >: walk the captures; a new one keeps the one in view.
Slash("")
Check("walking: where it is", TiboTipsFrame.older:IsShown() and TiboTipsFrame.position:GetText() == "1 of 8"
    and TiboTipsFrame.newer.state == "disabled" and TiboTipsFrame.older.state == "normal")
Click(TiboTipsFrame.older)
lines = Breakdown()
Check("> shows the one before", TiboTipsFrame.position:GetText() == "2 of 8" and lines[1].left == "Item 9",
    TiboTipsFrame.position:GetText())
tip = NamedTip("GameTooltip", Item("Item 11"))
GameTooltip = tip
RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 0.1)
Check("redrawn at most every quarter second", TiboTipsFrame.position:GetText() == "2 of 8")
TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 0.2)
lines = Breakdown()
Check("a new capture keeps the one in view", TiboTipsFrame.position:GetText() == "3 of 8"
    and lines[1].left == "Item 9", TiboTipsFrame.position:GetText())
Click(TiboTipsFrame.newer)
Click(TiboTipsFrame.newer)
lines = Breakdown()
Check("< back to the newest", TiboTipsFrame.position:GetText() == "1 of 8" and lines[1].left == "Item 11")
for _ = 1, 9 do
    Click(TiboTipsFrame.older)
end
Check("> stops at the oldest", TiboTipsFrame.position:GetText() == "8 of 8"
    and TiboTipsFrame.older.state == "disabled")
Click(TiboTipsFrame.newer)
tip = NamedTip("GameTooltip", Item("Item 12"))
GameTooltip = tip
RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
Slash("")
Check("one in view that is no longer kept: the newest", TiboTipsFrame.position:GetText() == "8 of 8"
    or TiboTipsFrame.position:GetText() == "1 of 8", TiboTipsFrame.position:GetText())

-- The other tabs: units, an empty one, other kinds.
tip = NamedTip("GameTooltip", { { left = "Grimtooth" }, { left = "Level 30 Elite" } })
GameTooltip = tip
RunEach("AddTooltipPostCall", 2, tip, { type = 2 })
Slash("")
Tab("Unit")
lines, titles = Breakdown()
Check("Units: its own capture", lines[1] and lines[1].left == "Grimtooth" and #titles == 0
    and TiboTipsFrame.shownTitle:GetText() == "Last unit you hovered: who added what")
rows = Rows()
Check("Units: the all-types owner added nothing", #rows == 1 and rows[1].detail == "Nothing on this tooltip",
    rows[1] and rows[1].detail)
Tab("Spell")
Check("no capture yet: what to do, per kind", TiboTipsFrame.message:IsShown()
    and TiboTipsFrame.message:GetText() == "Hover a spell with this window open and it shows here."
    and not TiboTipsFrame.note:IsShown() and not TiboTipsFrame.older:IsShown() and #Breakdown() == 0)
tip = NamedTip("GameTooltip", { { left = "Gold Coin" } })
GameTooltip = tip
RunEach("AddTooltipPostCall", 5, tip, { type = 5 })
Slash("")
Tab("Other")
lines, titles = Breakdown()
rows = Rows()
Check("Other: the capture of another kind", lines[1] and lines[1].left == "Gold Coin" and titles[1] == "AddonEpsilon")
Check("Other: a row of that kind says what it added", Row("AddonEpsilon").detail == "Currency · 1 line on this tooltip",
    Row("AddonEpsilon").detail)

-- With labels on: the label is not taken for lines from no callback.
Click(TiboTipsFrame.labels)
tip = NamedTip("GameTooltip", Item("Labelled"))
GameTooltip = tip
RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
blocks = NS.Captures(0)[1].blocks
Check("labels on: the owner's block without its label", #blocks[1].lines == 2 and tip.lines[7].right == "AddonAlpha")
Check("labels on: the outside block holds only what came from no callback", blocks[2].outside
    and #blocks[2].lines == 1 and blocks[2].lines[1].left == "Game extra", blocks[2].lines[1] and blocks[2].lines[1].left)
Click(TiboTipsFrame.labels)

-- An owner whose callback raises: its lines found at the next callback.
p = Processor()
Load(p, nil, nil)
STACK = Stack(Frame("AddonBroken", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip)
    tooltip:AddLine("broken line")
    error("post-call broke")
end)
STACK = Stack(Frame("AddonAfter", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip) tooltip:AddLine("after") end)
Slash("")
tip = NamedTip("GameTooltip", Item("Breaking"))
GameTooltip = tip
answers = RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
Check("a callback that raises still raises while capturing", answers[1][1] == false
    and tostring(answers[1][2]):find("post-call broke", 1, true), answers[1][2])
blocks = NS.Captures(0)[1].blocks
Check("its block: raised, its lines read at the next callback", blocks[1].raised and #blocks[1].lines == 1
    and blocks[1].lines[1].left == "broken line" and blocks[2].owner == "AddonAfter" and #blocks[2].lines == 1)
Slash("")
local _, raisedTitles = Breakdown()
Check("its block says so", raisedTitles[1] == "AddonBroken · stopped with an error", raisedTitles[1])

-- Saved at logout, plain data only.
local saved = Probe().captures
Check("the captures are saved at logout", saved and saved[0] and saved[0][1].game[1].left == "Breaking")
Check("saved captures are plain data", Plain(saved))

-- The window hidden: capture stops, nothing counted.
TiboTipsFrame:Hide()
TiboTipsFrame._scripts.OnHide(TiboTipsFrame)
tip = NamedTip("GameTooltip", Item("Hidden Window"))
GameTooltip = tip
RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
Check("the window hidden: capture stops, the tooltip not counted", tip.counted == 0
    and NS.Captures(0)[1].game[1].left == "Breaking")
GameTooltip, ShoppingTooltip1, ItemRefTooltip = Tooltip, Shopping, ItemRef
issecretvalue = Secret

-- Hidden lines: labels ---------------------------------------------------------------

issecretvalue = function(value) return value == SECRET end
local LineLabel = NS.LineLabel
Check("a label without colour and texture codes, trimmed",
    LineLabel("  |cff1eff00Auction|r |TInterface\\Icons\\X:12|t ", "1g") == "Auction"
    and LineLabel("|A:atlas:12:12|a|cnGREEN_FONT_COLOR:Disenchant|r", nil) == "Disenchant",
    LineLabel("  |cff1eff00Auction|r |TInterface\\Icons\\X:12|t ", "1g"))
Check("an empty left side: the right one", LineLabel(" ", "|cffffffff42s|r") == "42s" and LineLabel(nil, "x") == "x")
Check("no text: no label", LineLabel(nil, nil) == nil and LineLabel("", " ") == nil)
Check("a secret or non-string left side: no label, its right not read", LineLabel(SECRET, "x") == nil
    and LineLabel({}, "x") == nil and LineLabel(12, "x") == nil)
Check("an empty left and a secret right: no label", LineLabel("", SECRET) == nil)

-- Hidden lines: marking in the gate ---------------------------------------------------

-- A tooltip whose font strings count their reads (`reads`), else as NamedTip.
local function CountingTip(name, lines)
    local tip = NamedTip(name, lines)
    tip.reads = 0
    for index = 1, 40 do
        for _, side in ipairs({ "Left", "Right" }) do
            local region = _G[name .. "Text" .. side .. index]
            local GetText, IsShown = region.GetText, region.IsShown
            region.GetText = function(...) tip.reads = tip.reads + 1 return GetText(...) end
            region.IsShown = function(...) tip.reads = tip.reads + 1 return IsShown(...) end
        end
    end
    return tip
end

p = Processor()
Load(p, nil, { hiddenLines = { AddonRule = { Disenchant = true }, AddonBad = 5, [7] = { x = true },
    AddonOdd = { [1] = true, Other = "yes" } } })
Check("saved hidden lines: malformed owners and labels dropped", TiboTipsDB.hiddenLines.AddonRule.Disenchant == true
    and TiboTipsDB.hiddenLines.AddonBad == nil and TiboTipsDB.hiddenLines[7] == nil
    and TiboTipsDB.hiddenLines.AddonOdd == nil)
local marked = {}
local function Recorder(tooltip, block) marked[#marked + 1] = { tooltip = tooltip, block = block } end
NS.Lines.Add = Recorder
local function AddsTwo(first, second)
    return function(tooltip)
        tooltip:AddDoubleLine(first, "1g", 1, 1, 1, 1, 1, 1)
        tooltip:AddDoubleLine(second, "42s", 1, 1, 1, 1, 1, 1)
        return true, nil, 3
    end
end
STACK = Stack(Frame("AddonZero", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, AddsTwo("Auction", "Disenchant"))
STACK = Stack(Frame("AddonRule", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(1, AddsTwo("Auction", "|cff808080Disenchant|r"))
TooltipDataProcessor.AddTooltipPostCall(2, AddsTwo("Auction", "Disenchant"))
STACK = Stack(Frame("AddonLine", "Lines.lua"))
TooltipDataProcessor.AddLinePostCall(1, function(tooltip) tooltip:AddLine("Disenchant") end)

tip = CountingTip("GameTooltip", Item("Plain"))
answers = RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
Check("an owner with no rule while another has one: its block handed too (orders need every block)",
    #marked == 1 and marked[1].block.owner == "AddonZero" and marked[1].block.from == 5 and marked[1].block.to == 6
    and answers[1][1] and answers[1][4] == 3, #marked)
marked = {}
tip = CountingTip("GameTooltip", Item("Ruled"))
answers = RunEach("AddTooltipPostCall", 1, tip, { type = 1 })
do
local handed = marked[1] and marked[1].block or {}
Check("an owner's block handed with each line's label by index, colour codes aside", #marked == 1
    and marked[1].tooltip == tip and handed.from == 5 and handed.to == 6 and handed.labels[6] == "Disenchant"
    and handed.labels[5] == "Auction" and handed.key == nil and handed.labelAt == nil,
    handed.labels and handed.labels[6])
Check("the rule read for its line: hidden", NS.LineRuleOf("AddonRule", "Disenchant") == true
    and NS.LineRuleOf("AddonRule", "Auction") == nil)
end
Check("its callback's values as given", answers[1][1] == true and answers[1].n == 4 and answers[1][2] == true
    and answers[1][3] == nil and answers[1][4] == 3)
Check("nothing taken off the tooltip by the gate", #tip.lines == 6 and tip.lines[6].left == "|cff808080Disenchant|r")
marked = {}
tip = NamedTip("GameTooltip", { { left = "Disenchant" }, { left = "One-Hand" } })
RunEach("AddTooltipPostCall", 2, tip, { type = 2 })
Check("only the lines the owner added, not the same text above them", #marked == 1
    and marked[1].block.from == 3 and marked[1].block.labels[1] == nil
    and marked[1].block.labels[4] == "Disenchant", marked[1] and marked[1].block.from)
marked = {}
p.Run("AddLinePostCall", 1, NamedTip("GameTooltip", {}))
Check("never for a line call", #marked == 0)

-- Labels on: none for a block wholly hidden; one when a line of it shows.
NS.SetLineHidden("AddonRule", "Auction", true)
NS.SetLabels(true)
tip = NamedTip("GameTooltip", Item("Signed"))
RunEach("AddTooltipPostCall", 1, tip, { type = 1 })
Check("labels on: no label under a block wholly hidden", #tip.lines == 6, #tip.lines)
NS.SetLineHidden("AddonRule", "Auction", false)
tip = NamedTip("GameTooltip", Item("Signed"))
RunEach("AddTooltipPostCall", 1, tip, { type = 1 })
Check("labels on: a label when one of its lines shows", #tip.lines == 7 and tip.lines[7].right == "AddonRule")
NS.SetLabels(false)

-- A failing engine, a secret line, a tooltip that cannot be named: the values as given.
NS.Lines.Add = function() error("engine broke") end
tip = NamedTip("GameTooltip", Item("Broken engine"))
local okBroke, why = pcall(RunEach, "AddTooltipPostCall", 1, tip, { type = 1 })
Check("an engine that raises: no error, the values and lines as given", okBroke and why[1][1] and why[1][4] == 3
    and #tip.lines == 6, why)
NS.Lines.Add = Recorder
marked = {}
STACK = Stack(Frame("AddonRule", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(4, function(tooltip)
    tooltip.lines[#tooltip.lines + 1] = { left = SECRET, right = "Disenchant" }
end)
RunEach("AddTooltipPostCall", 4, NamedTip("GameTooltip", {}), { type = 4 })
Check("a secret left side is never matched, its right side aside", #marked == 1
    and marked[1].block.labels[1] == nil)
marked = {}
local nameless = Tip()
local okNameless = pcall(RunEach, "AddTooltipPostCall", 1, nameless, { type = 1 })
Check("a tooltip without a name: nothing marked, no error", okNameless and #marked == 0)

-- The capture: the hidden line kept with its text, dropped, its label read.
GameTooltip = nil
tip = NamedTip("GameTooltip", Item("Captured"))
GameTooltip = tip
Slash("")
RunEach("AddTooltipPostCall", 1, tip, { type = 1 })
local block = NS.Captures(1)[1] and NS.Captures(1)[1].blocks[1]
local lines1 = block and block.lines or {}
Check("the capture: a hidden line kept with its text, flagged", lines1[2] and lines1[2].dropped
    and lines1[2].left == "|cff808080Disenchant|r" and lines1[2].label == "Disenchant", lines1[2] and lines1[2].label)
Check("the capture: a shown line with its label, not flagged", lines1[1] and not lines1[1].dropped
    and lines1[1].label == "Auction")
Check("the capture: the game's lines carry no label", NS.Captures(1)[1].game[1].label == nil)

-- The window: the line's check box, the counts, All on.
Tab("Other")
Tab("Spell")
local function LineOf(left)
    for _, row in ipairs(TiboTipsFrame.lines) do
        if row:IsShown() and row.left:GetText() == left then
            return row
        end
    end
end
local hiddenRow, shownRow = LineOf("|cff808080Disenchant|r"), LineOf("Auction")
Check("an owner's lines have a check box, ticked while shown", hiddenRow and shownRow and hiddenRow.check:IsShown()
    and shownRow.check:IsShown() and shownRow.check.on and not hiddenRow.check.on)
Check("a hidden line stays listed, faint and ruled through", hiddenRow and hiddenRow.strike:IsShown()
    and hiddenRow.left._tc[1] == TiboKit.C_FAINT[1] and not shownRow.strike:IsShown())
Check("the game's own lines have none", not LineOf("Captured").check:IsShown())
rows = Rows()
Check("the row counts what shows and what is hidden", Row("AddonRule").detail == "1 line on this tooltip · 1 hidden",
    Row("AddonRule").detail)
Check("the summary counts the lines hidden", TiboTipsFrame.summary:GetText():find("  ·  1 line hidden$"),
    TiboTipsFrame.summary:GetText())
Click(shownRow.check)
Check("unticking a line hides it by its label", TiboTipsDB.hiddenLines.AddonRule.Auction == true
    and TiboTipsFrame.hint:GetText() == "Changes apply from the next tooltip.")
rows = Rows()
Check("and the window follows at once", Row("AddonRule").detail == "0 lines on this tooltip · 2 hidden"
    and TiboTipsFrame.summary:GetText():find("  ·  2 lines hidden$"), Row("AddonRule").detail)
Click(LineOf("Auction").check)
Click(LineOf("|cff808080Disenchant|r").check)
Check("ticking it again shows it, the owner's rules gone with the last", TiboTipsDB.hiddenLines.AddonRule == nil
    and not TiboTipsFrame.summary:GetText():find("hidden", 1, true))
NS.SetLineHidden("AddonRule", "Disenchant", true)
NS.SetLineHidden("AddonZero", "Auction", true)
Click(TiboTipsFrame.allOn)
Check("All on shows every hidden line", next(TiboTipsDB.hiddenLines) == nil and NS.HiddenCount() == 0)
tip = NamedTip("GameTooltip", Item("Secret line"))
GameTooltip = tip
RunEach("AddTooltipPostCall", 4, tip, { type = 4 })
Slash("")
Tab("Object")
local secretRow = LineOf("(hidden by the game)")
Check("a line with secret text has no check box", secretRow and not secretRow.check:IsShown())
TiboTipsFrame:Hide()
TiboTipsFrame._scripts.OnHide(TiboTipsFrame)
GameTooltip = Tooltip

-- Hidden lines: the engine -----------------------------------------------------------

-- A widget as plain data: its points, alpha, text and shown state, each method
-- counted in `calls`; `fail` names a method that raises.
local function Widget(kind)
    local w = { kind = kind, points = {}, alpha = 1, shown = true, calls = {} }
    local function Count(name)
        w.calls[name] = (w.calls[name] or 0) + 1
        if w.fail == name then
            error(name .. " broke")
        end
    end
    function w:GetNumPoints() Count("GetNumPoints") return #self.points end
    function w:GetPoint(at)
        Count("GetPoint")
        local point = self.points[at]
        if point then
            return point[1], point[2], point[3], point[4], point[5]
        end
    end
    -- Whether `from`'s anchors lead to `target` (the game refuses such a SetPoint).
    local function Reaches(from, target, depth)
        if rawequal(from, target) then
            return true
        end
        if depth > 50 or type(from) ~= "table" or type(from.points) ~= "table" then
            return false
        end
        for _, point in ipairs(from.points) do
            if Reaches(point[2], target, depth + 1) then
                return true
            end
        end
        return false
    end
    function w:SetPoint(point, relative, relativePoint, x, y)
        Count("SetPoint")
        if Reaches(relative, self, 0) then
            self.loop = true
            error("SetPoint would make an anchor loop")
        end
        for _, old in ipairs(self.points) do
            if old[1] == point then
                old[2], old[3], old[4], old[5] = relative, relativePoint, x, y
                return
            end
        end
        self.points[#self.points + 1] = { point, relative, relativePoint, x, y }
    end
    function w:ClearAllPoints() Count("ClearAllPoints") self.points = {} end
    function w:GetAlpha() Count("GetAlpha") return self.alpha end
    function w:SetAlpha(alpha) Count("SetAlpha") self.alpha = alpha end
    function w:IsShown() Count("IsShown") return self.shown end
    function w:Show() Count("Show") self.shown = true end
    function w:Hide() Count("Hide") self.shown = false end
    function w:GetText() Count("GetText") return self.text end
    function w:SetText(text) Count("SetText") self.text = text end
    return w
end

-- A tooltip named `name` of `texts` lines ({ left, right } each), its font strings
-- in the globals, each left one hung by TOPLEFT from the BOTTOMLEFT of the one above
-- (0, -2), the first from the tooltip; extra regions in `tip.extra`, children in
-- `tip.kids`; scripts it has in `scripts`, hooked handlers in `tip.hooks`; Show
-- counted in `shows`, running `onShow(shows)` when set.
local function EngineTip(name, texts, scripts)
    local tip = Widget("GameTooltip")
    tip.n, tip.shows, tip.hooks, tip.extra, tip.kids, tip.regions = 0, 0, {}, {}, {}, {}
    local has = scripts or { OnHide = true, OnTooltipCleared = true }
    function tip:GetName() return name end
    function tip:NumLines()
        if self.fail == "NumLines" then
            error("no count")
        end
        return self.n
    end
    function tip:Show()
        self.shows = self.shows + 1
        if self.onShow then
            self.onShow(self.shows)
        end
    end
    function tip:HasScript(script) return has[script] == true end
    function tip:HookScript(script, handler) self.hooks[script] = handler end
    function tip:Fire(script) self.hooks[script](self) end
    function tip:GetRegions()
        local list = {}
        for _, region in ipairs(self.regions) do
            list[#list + 1] = region
        end
        for _, region in ipairs(self.extra) do
            list[#list + 1] = region
        end
        return unpack(list)
    end
    function tip:GetNumRegions() return #self.regions + #self.extra end
    function tip:GetChildren() return unpack(self.kids) end
    function tip:GetNumChildren() return #self.kids end
    function tip:AddDoubleLine(left, right) self:AddLine(left, right) end
    function tip:AddLine(left, right)
        self.n = self.n + 1
        local index = self.n
        local leftRegion, rightRegion = _G[name .. "TextLeft" .. index], _G[name .. "TextRight" .. index]
        if not leftRegion then
            leftRegion, rightRegion = Widget("FontString"), Widget("FontString")
            _G[name .. "TextLeft" .. index], _G[name .. "TextRight" .. index] = leftRegion, rightRegion
            local above = index == 1 and tip or _G[name .. "TextLeft" .. (index - 1)]
            leftRegion.points = { { "TOPLEFT", above, index == 1 and "TOPLEFT" or "BOTTOMLEFT", index == 1 and 10 or 0,
                index == 1 and -10 or -2 } }
            rightRegion.points = { { "RIGHT", leftRegion, "LEFT", 200, 0 } }
            self.regions[#self.regions + 1] = leftRegion
            self.regions[#self.regions + 1] = rightRegion
        end
        leftRegion.text, leftRegion.shown = left, true
        rightRegion.text, rightRegion.shown = right, right ~= nil
    end
    for _, line in ipairs(texts) do
        tip:AddLine(line[1], line[2])
    end
    return tip
end

local function Left(name, index) return _G[name .. "TextLeft" .. index] end
local function Right(name, index) return _G[name .. "TextRight" .. index] end
-- The tooltip `tip` built again with `texts`, as after it is cleared.
local function Rebuild(tip, texts)
    tip.n = 0
    for _, line in ipairs(texts) do
        tip:AddLine(line[1], line[2])
    end
end
local function PointIs(region, point, relative, relativePoint, x, y)
    local got = region.points[1]
    return #region.points == 1 and got[1] == point and rawequal(got[2], relative) and got[3] == relativePoint
        and got[4] == x and got[5] == y
end

local Hooksecure, Timer = hooksecurefunc, C_Timer
local installs, queue = 0, {}
hooksecurefunc = function(object, method, post)
    local original = object[method]
    assert(type(original) == "function", "hooksecurefunc: not a function")
    installs = installs + 1
    object[method] = function(...)
        original(...)
        post(...)
    end
end
C_Timer = { After = function(_, fn) queue[#queue + 1] = fn end }

-- Five lines, the middle one hidden: blanked, the next one hung from the last shown.
-- Mark(tip, { [index] = label }) hands one block over those lines with those labels,
-- each label's rule true.
Load(Processor(), nil, nil)
local function Mark(tip, marks)
    local from, to = math.huge, 0
    for index, label in pairs(marks) do
        from, to = math.min(from, index), math.max(to, index)
        NS.SetLineRule("EngineOwner", label, true)
    end
    NS.Lines.Add(tip, { owner = "EngineOwner", from = from, to = to, labels = marks })
end
local FIVE = { { "Shadowhide Mace" }, { "Auction", "1g" }, { "Disenchant", "42s" }, { "Bought at", "1g 12s" },
    { "Sell Price:", "14s" } }
local et = EngineTip("EngineA", FIVE)
local A = function(index) return Left("EngineA", index) end
Mark(et, { [3] = "Disenchant" })
Check("marking alone changes nothing until the tooltip shows", A(3).text == "Disenchant" and A(3).shown)
et:Show()
Check("a hidden line: both sides emptied and hidden", A(3).text == "" and not A(3).shown
    and Right("EngineA", 3).text == "" and not Right("EngineA", 3).shown)
Check("its font, height and alpha untouched", (A(3).calls.SetAlpha or 0) == 0 and A(3).alpha == 1)
Check("the next line hung from the last shown one, offsets kept", PointIs(A(4), "TOPLEFT", A(2), "BOTTOMLEFT", 0, -2))
Check("the lines above it and the hidden one not moved", PointIs(A(2), "TOPLEFT", A(1), "BOTTOMLEFT", 0, -2)
    and PointIs(A(3), "TOPLEFT", A(2), "BOTTOMLEFT", 0, -2) and PointIs(A(5), "TOPLEFT", A(4), "BOTTOMLEFT", 0, -2))
Check("shown again once, to take its size (the busy flag stops the hook's own Show)", et.shows == 2, et.shows)
Check("the hooks installed once", installs == 1 and et.hooks.OnHide and et.hooks.OnTooltipCleared, installs)
et:Show()
Check("shown again: still hidden, its text not saved as empty", A(3).text == "" and PointIs(A(4), "TOPLEFT", A(2),
    "BOTTOMLEFT", 0, -2) and et.shows == 4)

-- Cleared: anchors and alphas back, the text left for the next tooltip, the marks gone.
et:Fire("OnTooltipCleared")
Check("cleared: the anchors put back", PointIs(A(4), "TOPLEFT", A(3), "BOTTOMLEFT", 0, -2))
Check("cleared: the text not put back", A(3).text == "")
et.n = 0
for _, line in ipairs(FIVE) do
    et:AddLine(line[1], line[2])
end
et:Show()
Check("cleared: the marks gone with that build", A(3).text == "Disenchant" and A(3).shown and installs == 1)
Mark(et, { [3] = "Disenchant" })
Check("a second build marked: no second hook", installs == 1)
et:Show()

-- Hidden: texts back where still empty.
et:Fire("OnHide")
Check("on hiding: the hidden line's texts and shown states back", A(3).text == "Disenchant" and A(3).shown
    and Right("EngineA", 3).text == "42s" and Right("EngineA", 3).shown)
Check("on hiding: the anchors back", PointIs(A(4), "TOPLEFT", A(3), "BOTTOMLEFT", 0, -2))
et:Show()
A(3).text = "Someone else"
et:Fire("OnHide")
Check("on hiding: a side written to since keeps its text, the empty one gets its own back",
    A(3).text == "Someone else" and Right("EngineA", 3).text == "42s" and Right("EngineA", 3).shown, A(3).text)
et:Fire("OnTooltipCleared")
Rebuild(et, FIVE)

-- A line written to since: forgotten with its mark, nothing put back over it.
Mark(et, { [3] = "Disenchant" })
et:Show()
A(3).text, A(3).shown = "Another tooltip's line", true
et:Show()
Check("a line written to since: left as written, not hidden again", A(3).text == "Another tooltip's line"
    and A(3).shown and PointIs(A(4), "TOPLEFT", A(3), "BOTTOMLEFT", 0, -2))
et:Fire("OnTooltipCleared")
Rebuild(et, FIVE)
Mark(et, { [3] = "Disenchant" })
et:Show()
A(3).text, A(3).shown = "Disenchant", true
et:Show()
Check("written to since with the same text: its mark gone too, not blanked again", A(3).text == "Disenchant"
    and A(3).shown)
et:Fire("OnTooltipCleared")

-- A mark whose label is no longer there: nothing hidden.
Mark(et, { [3] = "Auction" })
et:Show()
Check("a mark whose line's label changed hides nothing", A(3).text == "Disenchant" and A(3).shown)
et:Fire("OnTooltipCleared")

-- The last line hidden: parked under the last shown one.
Mark(et, { [5] = "Sell Price:" })
et:Show()
Check("the last line hidden: parked by its bottom on the last shown line's bottom, x kept",
    PointIs(A(5), "BOTTOMLEFT", A(4), "BOTTOMLEFT", 0, 0) and A(5).text == "")
et:Fire("OnTooltipCleared")
Check("parked: put back", PointIs(A(5), "TOPLEFT", A(4), "BOTTOMLEFT", 0, -2))

-- A run of two: the line after hung from the one before both.
Mark(et, { [3] = "Disenchant", [4] = "Bought at" })
et:Show()
Check("a run hidden: the next line hung from the last shown one", PointIs(A(5), "TOPLEFT", A(2), "BOTTOMLEFT", 0, -2)
    and A(3).text == "" and A(4).text == "")
et:Fire("OnTooltipCleared")
Rebuild(et, FIVE)

-- Regions hanging from a hidden line faded; others left alone.
local icon, other, holder, money = Widget("Texture"), Widget("Texture"), Widget("Frame"), Widget("Texture")
icon.points = { { "LEFT", A(3), "RIGHT", 4, 0 } }
icon.alpha = 0.8
other.points = { { "LEFT", A(2), "RIGHT", 4, 0 } }
holder.points = { { "TOPLEFT", icon, "BOTTOMLEFT", 0, 0 } }
holder.GetRegions = function() return money end
money.points = { { "CENTER", holder, "CENTER", 0, 0 } }
et.extra, et.kids = { icon, other }, { holder }
Mark(et, { [3] = "Disenchant" })
et:Show()
Check("a region hung from a hidden line faded", icon.alpha == 0)
Check("one hung from another chain faded too (a child, a child's region)", holder.alpha == 0 and money.alpha == 0)
Check("a region hung from a shown line left alone", other.alpha == 1 and (other.calls.SetAlpha or 0) == 0)
Check("a line font string never faded", A(4).alpha == 1 and Right("EngineA", 3).alpha == 1)
local walks = et.calls.GetRegions or 0
et:Show()
Check("faded again on the next Show from its kept alpha", icon.alpha == 0)
et:Fire("OnTooltipCleared")
Check("cleared: alphas put back", icon.alpha == 0.8 and holder.alpha == 1 and money.alpha == 1)
et.extra, et.kids = {}, {}

-- One more pass on the next frame when the count changes during Show; at most one.
local first = et.shows
et.onShow = function(shows)
    if shows == first + 2 then
        et:AddLine("Added late")
    end
end
Rebuild(et, FIVE)
Mark(et, { [3] = "Disenchant" })
local count = et.n
et:Show()
Check("lines added during its own Show: one more pass waits for the next frame", et.n == count + 1 and #queue == 1,
    #queue)
local before = et.shows
local run = table.remove(queue, 1)
run()
Check("the waiting pass runs and, while it runs, starts no other", et.shows == before + 1 and #queue == 0
    and A(3).text == "", #queue)
first = et.shows
et:Show()
Check("once it ran, the next change waits for its own pass", #queue == 1, #queue)
queue = {}
et.onShow = nil
et:Fire("OnTooltipCleared")
et:Fire("OnHide")

-- Anchors that cannot be read: every hidden line parked instead.
local eb = EngineTip("EngineB", FIVE)
local B = function(index) return Left("EngineB", index) end
B(4).points[1][2] = SECRET
Mark(eb, { [3] = "Disenchant" })
eb:Show()
Check("a secret anchor: the hidden line parked, the next line left as it was",
    PointIs(B(3), "BOTTOMLEFT", B(2), "BOTTOMLEFT", 0, 0) and B(4).points[1][2] == SECRET and B(3).text == "")
eb:Fire("OnTooltipCleared")
Rebuild(eb, FIVE)
B(4).points[1][2] = eb
Mark(eb, { [3] = "Disenchant" })
eb:Show()
Check("a line not hung from the one above: parked too", PointIs(B(3), "BOTTOMLEFT", B(2), "BOTTOMLEFT", 0, 0)
    and rawequal(B(4).points[1][2], eb))
eb:Fire("OnTooltipCleared")
Rebuild(eb, FIVE)

-- Failing calls: no error, nothing half done.
B(4).points[1][2] = B(3)
B(3).fail = "GetText"
local written = B(3).calls.SetText or 0
Mark(eb, { [3] = "Disenchant" })
local okShow = pcall(eb.Show, eb)
Check("a line that cannot be read: no error, left as it is", okShow and B(3).shown
    and (B(3).calls.SetText or 0) == written
    and PointIs(B(4), "TOPLEFT", B(3), "BOTTOMLEFT", 0, -2))
B(3).fail = nil
eb:Fire("OnTooltipCleared")
Rebuild(eb, FIVE)
B(4).fail = "SetPoint"
Mark(eb, { [3] = "Disenchant" })
okShow = pcall(eb.Show, eb)
Check("a SetPoint that raises: no error, the line still hidden", okShow and B(3).text == "")
B(4).fail = nil
eb:Fire("OnTooltipCleared")
Rebuild(eb, FIVE)
eb.fail = "NumLines"
Mark(eb, { [3] = "Disenchant" })
okShow = pcall(eb.Show, eb)
Check("a count that raises: no error, nothing hidden", okShow and B(3).text == "Disenchant")
eb.fail = nil
eb:Fire("OnTooltipCleared")

-- No OnTooltipCleared: the marks go when it hides. No hooksecurefunc: nothing at all.
local ec = EngineTip("EngineC", FIVE, { OnHide = true })
Mark(ec, { [3] = "Disenchant" })
ec:Show()
ec:Fire("OnHide")
ec:Show()
Check("without OnTooltipCleared the marks go on hiding", Left("EngineC", 3).text == "Disenchant"
    and ec.hooks.OnTooltipCleared == nil)
hooksecurefunc = nil
local ed = EngineTip("EngineD", FIVE)
local okMark = pcall(Mark, ed, { [3] = "Disenchant" })
ed:Show()
Check("without hooksecurefunc: no error, nothing hidden", okMark and Left("EngineD", 3).text == "Disenchant")

-- Through the gate: an owner's callback on a tooltip of the engine, its values intact.
hooksecurefunc = function(object, method, post)
    local original = object[method]
    object[method] = function(...)
        original(...)
        post(...)
    end
end
p = Processor()
Load(p, nil, { hiddenLines = { AddonRule = { Disenchant = true } } })
STACK = Stack(Frame("AddonRule", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip)
    tooltip:AddLine("Auction", "1g")
    tooltip:AddLine("Disenchant", "42s")
    return "kept", nil, 3
end)
local ee = EngineTip("EngineE", { { "Shadowhide Mace" }, { "One-Hand" } })
answers = RunEach("AddTooltipPostCall", 0, ee, { type = 0 })
ee:Show()
Check("through the gate: the owner's line hidden when the tooltip shows", Left("EngineE", 4).text == ""
    and Left("EngineE", 3).text == "Auction" and ee.n == 4)
Check("through the gate: its values as given", answers[1][1] and answers[1][2] == "kept" and answers[1].n == 4
    and answers[1][4] == 3)
-- Rules with a key, order and tidying ------------------------------------------------

do
    -- Rules read, set and kept from older saved data.
    Load(Processor(), nil, { off = { AddonA = "ALT", AddonB = true, AddonC = "junk" },
        offKinds = { AddonA = { [0] = "SHIFT", lines = "CTRL" } },
        hiddenLines = { AddonA = { Extra = "LCTRL", Gone = true, Odd = "nope" } },
        ownerOrder = { "AddonB", 5, "AddonB", "" }, lineOrder = { AddonA = { "x", 3, "x" }, AddonD = {}, [4] = { "y" } },
        tidy = { duplicates = "yes", blanks = true, other = true } })
    Check("rules: true and a key read back, anything else as none", NS.Rule("AddonA") == "ALT"
        and NS.Rule("AddonB") == true and NS.Rule("AddonC") == nil and NS.Rule("AddonA", 0) == "SHIFT"
        and NS.Rule("AddonA", 1) == nil)
    Check("rules: the line calls' key saved as a key kept as never", NS.Rule("AddonA", "lines") == true,
        tostring(NS.Rule("AddonA", "lines")))
    Check("rules: line rules read, a malformed one dropped", NS.LineRule("AddonA", "Extra") == "LCTRL"
        and NS.LineRule("AddonA", "Gone") == true and NS.LineRule("AddonA", "Odd") == nil
        and TiboTipsDB.hiddenLines.AddonA.Odd == nil)
    Check("rules: off means true only", NS.IsOff("AddonB") and not NS.IsOff("AddonA") and not NS.IsOff("AddonA", 0)
        and NS.IsOff("AddonA", "lines") and NS.IsLineHidden("AddonA", "Gone")
        and not NS.IsLineHidden("AddonA", "Extra") and not NS.AnyOff("AddonC"))
    Check("rules: hidden lines count true ones, keys counted apart", NS.HiddenCount() == 1 and NS.KeyCount() == 3,
        NS.KeyCount())
    Check("saved order and tidy: malformed entries dropped", #TiboTipsDB.ownerOrder == 1
        and TiboTipsDB.ownerOrder[1] == "AddonB" and #TiboTipsDB.lineOrder.AddonA == 1
        and TiboTipsDB.lineOrder.AddonD == nil and TiboTipsDB.lineOrder[4] == nil
        and TiboTipsDB.tidy.duplicates == nil and TiboTipsDB.tidy.other == nil and TiboTipsDB.tidy.blanks == true)
    NS.SetRule("AddonA", 1, "RALT")
    NS.SetRule("AddonA", 2, "bogus")
    NS.SetRule("AddonA", "lines", "ALT")
    Check("rules: a kind's key set, a bad one none, the line calls' stored as true", NS.Rule("AddonA", 1) == "RALT"
        and NS.Rule("AddonA", 2) == nil and TiboTipsDB.offKinds.AddonA.lines == true)
    NS.SetRule("AddonB", 0, "ALT")
    Check("rules: a kind's key on an addon wholly off: the addon's switch into its kinds",
        TiboTipsDB.off.AddonB == nil and NS.Rule("AddonB", 0) == "ALT")
    NS.SetLineRule("AddonA", "Wait", "SHIFT")
    NS.SetLineRule("AddonA", "", "SHIFT")
    Check("rules: a line's key set, an empty label nothing", NS.LineRule("AddonA", "Wait") == "SHIFT"
        and NS.LineRule("AddonA", "") == nil)
    local text = {}
    for _, entry in ipairs(NS.KeyRules()) do
        text[#text + 1] = entry.owner .. ":" .. tostring(entry.kind) .. ":" .. tostring(entry.label) .. ":"
            .. entry.rule
    end
    text = table.concat(text, " ")
    Check("every key rule listed, sorted", text == "AddonA:nil:nil:ALT AddonA:0:nil:SHIFT AddonA:1:nil:RALT"
        .. " AddonA:nil:Extra:LCTRL AddonA:nil:Wait:SHIFT AddonB:0:nil:ALT", text)
    NS.SetOwnerOrder({ "AddonA" })
    NS.AllOn()
    Check("All on: addons' and kinds' rules gone, keys too", next(TiboTipsDB.off) == nil
        and next(TiboTipsDB.offKinds) == nil)
    Check("All on: lines hidden outright shown, lines waiting for a key and the order kept",
        NS.LineRule("AddonA", "Gone") == nil and NS.LineRule("AddonA", "Extra") == "LCTRL"
        and NS.OwnerOrder()[1] == "AddonA" and NS.KeyCount() == 2)

    -- Order and tidy setters.
    NS.SetOwnerOrder({ "B", "A", "B", 5, "" })
    local copy = NS.OwnerOrder()
    copy[1] = "Z"
    Check("owner order: each once, strings only, a copy given", NS.OwnerOrder()[1] == "B" and #NS.OwnerOrder() == 2)
    NS.SetLineOrder("A", { "two", "one" })
    copy = NS.LineOrder("A")
    copy[1] = "Z"
    Check("line order: set, a copy given", NS.LineOrder("A")[1] == "two" and #NS.LineOrder("Nobody") == 0)
    NS.SetLineOrder("A", {})
    Check("line order: an empty list removes it", TiboTipsDB.lineOrder.A == nil)
    Load(Processor(), nil, nil)
    Check("tidy: duplicates and blanks off, the hint on, by default", not NS.Tidy("duplicates")
        and not NS.Tidy("blanks") and NS.Tidy("hint"))
    NS.SetTidy("hint", false)
    NS.SetTidy("blanks", true)
    NS.SetTidy("bogus", true)
    Check("tidy: set and saved", not NS.Tidy("hint") and NS.Tidy("blanks") and TiboTipsDB.tidy.hint == false
        and TiboTipsDB.tidy.bogus == nil and not NS.Tidy("bogus"))

    -- Arrange: blocks and lines in the tooltip's order, the capture left as it was.
    Load(Processor(), nil, { ownerOrder = { "AddonB" }, lineOrder = { AddonB = { "b2" } } })
    local a1, a2, o1, b1, b2, b0, b3 = { label = "a1" }, { label = "a2" }, { left = "o" }, { label = "b1" },
        { label = "b2" }, { left = " " }, { label = "b3" }
    local capture = { kind = 0, game = { { left = "Mace" } }, blocks = {
        { owner = "AddonA", lines = { a1, a2 } }, { outside = true, lines = { o1 } },
        { owner = "AddonB", lines = { b1, b0, b2 } }, { owner = "AddonC", off = true },
        { owner = "AddonB", lines = { b3 } } } }
    local arranged = NS.Arrange(capture)
    local owners = {}
    for _, block in ipairs(arranged) do
        owners[#owners + 1] = block.outside and "outside" or block.owner
    end
    owners = table.concat(owners, " ")
    Check("Arrange: listed owners first (both blocks of one, as they came), then the rest as they came",
        owners == "AddonB AddonB AddonA outside AddonC", owners)
    Check("Arrange: a block's listed lines first, the rest (unlabelled too) as they came",
        arranged[1].lines[1] == b2 and arranged[1].lines[2] == b1 and arranged[1].lines[3] == b0
        and arranged[3].lines[1] == a1 and arranged[3].lines[2] == a2 and #arranged[4].lines == 1)
    Check("Arrange: a block skipped keeps its fields, with no lines", arranged[5].off == true
        and #arranged[5].lines == 0)
    Check("Arrange: the capture untouched, the blocks copied", capture.blocks[1].owner == "AddonA"
        and capture.blocks[3].lines[1] == b1 and capture.blocks[3].lines[3] == b2
        and arranged[1] ~= capture.blocks[3] and arranged[1].lines ~= capture.blocks[3].lines
        and capture.blocks[4].lines == nil and #NS.Arrange({}) == 0 and #NS.Arrange(nil) == 0)

    -- Nothing configured: the tooltip not even counted; any rule that needs it, counted.
    p = Processor()
    Load(p, nil, nil)
    STACK = Stack(Frame("AddonCount", "Tips.lua"))
    local ran = 0
    TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip)
        ran = ran + 1
        tooltip:AddDoubleLine("Auction", "1g")
    end)
    local counted = NamedTip("CountedTooltip", Item("Plain"))
    RunEach("AddTooltipPostCall", 0, counted, { type = 0 })
    Check("nothing configured: not counted", counted.counted == 0 and ran == 1, counted.counted)
    NS.SetTidy("hint", true)
    RunEach("AddTooltipPostCall", 0, counted, { type = 0 })
    Check("the hint alone: not counted", counted.counted == 0)
    local turns = {
        { "an owner order", function(on) NS.SetOwnerOrder(on and { "AddonX" } or {}) end },
        { "a line order", function(on) NS.SetLineOrder("AddonX", on and { "x" } or {}) end },
        { "duplicates", function(on) NS.SetTidy("duplicates", on) end },
        { "blanks", function(on) NS.SetTidy("blanks", on) end },
        { "a line rule", function(on) NS.SetLineRule("AddonX", "x", on and "ALT" or nil) end },
        { "a line hidden", function(on) NS.SetLineHidden("AddonX", "x", on) end },
        { "an addon's key", function(on) NS.SetRule("AddonX", nil, on and "ALT" or nil) end },
        { "a kind's key", function(on) NS.SetRule("AddonX", 3, on and "ALT" or nil) end },
    }
    for _, turn in ipairs(turns) do
        counted.counted = 0
        turn[2](true)
        RunEach("AddTooltipPostCall", 0, counted, { type = 0 })
        local on = counted.counted
        turn[2](false)
        counted.counted = 0
        RunEach("AddTooltipPostCall", 0, counted, { type = 0 })
        Check("counted with " .. turn[1] .. ", not once it is gone", on == 2 and counted.counted == 0,
            on .. " " .. counted.counted)
    end
    NS.SetRule("AddonX", nil, true)
    counted.counted = 0
    RunEach("AddTooltipPostCall", 0, counted, { type = 0 })
    Check("an addon off for good is not a rule that counts", counted.counted == 0)
    NS.SetRule("AddonX", nil, nil)

    -- A keyed addon or kind runs its callback, its block handed with the key.
    local handedBlocks = {}
    NS.Lines.Add = function(_, block) handedBlocks[#handedBlocks + 1] = block end
    NS.SetRule("AddonCount", nil, "ALT")
    ran = 0
    RunEach("AddTooltipPostCall", 0, NamedTip("KeyedTooltip", Item("Keyed")), { type = 0 })
    Check("a keyed addon: its callback runs, its block waits for the key", ran == 1 and #handedBlocks == 1
        and handedBlocks[1].key == "ALT" and handedBlocks[1].labels[5] == "Auction", #handedBlocks)
    NS.SetRule("AddonCount", 0, "SHIFT")
    RunEach("AddTooltipPostCall", 0, NamedTip("KeyedTooltip", Item("Keyed")), { type = 0 })
    Check("a kind's own key beats the addon's", ran == 2 and handedBlocks[2].key == "SHIFT")
    NS.SetRule("AddonCount", 0, true)
    RunEach("AddTooltipPostCall", 0, NamedTip("KeyedTooltip", Item("Keyed")), { type = 0 })
    Check("true still skips the callback", ran == 2 and #handedBlocks == 2)
    NS.SetRule("AddonCount", nil, nil)
    local lineRan = 0
    STACK = Stack(Frame("AddonCount", "Lines.lua"))
    TooltipDataProcessor.AddLinePostCall(1, function() lineRan = lineRan + 1 end)
    NS.SetRule("AddonCount", nil, "ALT")
    p.Run("AddLinePostCall", 1, NamedTip("KeyedTooltip", {}))
    Check("a keyed addon's line calls run (they have no key)", lineRan == 1)
    NS.SetRule("AddonCount", nil, nil)

    -- The capture's flags: keyed, dropped, duplicate.
    STACK = Stack(Frame("AddonFlag", "Tips.lua"))
    TooltipDataProcessor.AddTooltipPostCall(2, function(tooltip)
        tooltip:AddDoubleLine("Sell Price:", "14s 22c")
        tooltip:AddDoubleLine("Waits", "1g")
        tooltip:AddDoubleLine("Gone", "2g")
        tooltip:AddDoubleLine("Twice", "3g")
        tooltip:AddDoubleLine("Twice", "3g")
        tooltip:AddLine(" ")
        tooltip:AddLine(" ")
    end)
    NS.SetLineRule("AddonFlag", "Waits", "CTRL")
    NS.SetLineRule("AddonFlag", "Gone", true)
    NS.SetTidy("duplicates", true)
    local keep = GameTooltip
    local flagged = NamedTip("GameTooltip", Item("Flagged"))
    GameTooltip = flagged
    NS.SetCapturing(true)
    RunEach("AddTooltipPostCall", 2, flagged, { type = 2 })
    NS.SetCapturing(false)
    GameTooltip = keep
    local lines = NS.Captures(2)[1] and NS.Captures(2)[1].blocks[1].lines or {}
    Check("the capture: a line the game has too flagged duplicate", lines[1] and lines[1].duplicate
        and not lines[1].dropped and not lines[1].keyed)
    Check("the capture: a keyed line flagged with its key, one hidden outright dropped",
        lines[2] and lines[2].keyed == "CTRL" and not lines[2].duplicate and lines[3] and lines[3].dropped)
    Check("the capture: the second of two same lines flagged, the first not, never a line with no label",
        lines[4] and not lines[4].duplicate and lines[5] and lines[5].duplicate and lines[7]
        and not lines[7].duplicate)
    NS.SetRule("AddonFlag", nil, "ALT")
    GameTooltip = NamedTip("GameTooltip", Item("Keyed block"))
    NS.SetCapturing(true)
    RunEach("AddTooltipPostCall", 2, GameTooltip, { type = 2 })
    NS.SetCapturing(false)
    GameTooltip = keep
    local block = NS.Captures(2)[1] and NS.Captures(2)[1].blocks[1] or {}
    Check("the capture: a keyed addon's block and lines carry its key, a line's own rule first",
        block.keyed == "ALT" and block.lines[1].keyed == "ALT" and block.lines[2].keyed == "CTRL"
        and block.lines[3].dropped and not block.lines[3].keyed)
    NS.SetTidy("duplicates", false)
end

-- The engine: keys, the hint, order, duplicates and blanks -------------------------

do
    p = Processor()
    Load(p, nil, nil)
    local windowNames = NS.KeyName
    NS.KeyName = nil -- (the key names as given, until the case that sets them)
    local held = {}
    for key, fn in pairs({ CTRL = "IsControlKeyDown", ALT = "IsAltKeyDown", SHIFT = "IsShiftKeyDown" }) do
        _G[fn] = function() return held[key] end
    end
    local function Lines6()
        return { { "Shadowhide Mace" }, { "One-Hand", "Mace" }, { "Auction", "1g" }, { "Disenchant", "42s" },
            { "Bought at", "1g 12s" }, { "Sell Price:", "14s" } }
    end
    -- Two blocks: AddonA lines 3-4 (its callback under `key`), AddonB line 5.
    local function Hand(tip, key)
        NS.Lines.Add(tip, { owner = "AddonA", from = 3, to = 4, labels = { [3] = "Auction", [4] = "Disenchant" },
            key = key })
        NS.Lines.Add(tip, { owner = "AddonB", from = 5, to = 5, labels = { [5] = "Bought at" } })
    end
    local ek = EngineTip("EngineK", Lines6())
    local K = function(index) return Left("EngineK", index) end
    local H = function() return Right("EngineK", 1) end
    NS.SetLineRule("AddonA", "Disenchant", "ALT")
    Hand(ek)
    ek:Show()
    Check("a keyed line, its key not held: blanked, the next line hung above it", K(4).text == "" and not K(4).shown
        and PointIs(K(5), "TOPLEFT", K(3), "BOTTOMLEFT", 0, -2))
    Check("the hint in the first line's right side, faint", H().text == "|cff808080ALT +1|r" and H().shown,
        H().text)
    local shows = ek.shows
    held.ALT = true
    Send("MODIFIER_STATE_CHANGED", "LALT", 1)
    Check("its key pressed: text and shown state back, anchors back, the hint gone",
        K(4).text == "Disenchant" and K(4).shown and Right("EngineK", 4).text == "42s" and Right("EngineK", 4).shown
        and PointIs(K(5), "TOPLEFT", K(4), "BOTTOMLEFT", 0, -2) and H().text == nil and not H().shown)
    Check("re-passed in place, shown again once to take its size", ek.shows == shows + 1, ek.shows - shows)
    held.ALT = false
    Send("MODIFIER_STATE_CHANGED", "LALT", 0)
    Check("let go: blanked again, the hint back", K(4).text == "" and not K(4).shown
        and H().text == "|cff808080ALT +1|r")
    K(4).text = "Someone else's"
    held.ALT = true
    Send("MODIFIER_STATE_CHANGED", "LALT", 1)
    Check("a blanked line written to since: nothing put back over it", K(4).text == "Someone else's")
    held.ALT = false
    Send("MODIFIER_STATE_CHANGED", "LALT", 0)
    Check("and not blanked again in this build", K(4).text == "Someone else's")
    ek:Fire("OnTooltipCleared")
    Check("cleared: the hint taken off", H().text == nil and not H().shown)
    Rebuild(ek, Lines6())

    -- A hidden tooltip is not shown by a key.
    Hand(ek)
    ek:Show()
    ek:Fire("OnHide")
    ek.shown = false
    shows = ek.shows
    held.ALT = true
    Send("MODIFIER_STATE_CHANGED", "LALT", 1)
    Check("a hidden tooltip: no pass on a key, not shown", ek.shows == shows and not ek.shown)
    Check("hidden: the hint and the line put back", H().text == nil and K(4).text == "Disenchant")
    held.ALT = false
    ek.shown = true
    ek:Fire("OnTooltipCleared")
    Rebuild(ek, Lines6())

    -- The key's name from the window; a hint not written over text, nor when off.
    NS.KeyName = function(key) return key == "ALT" and "Alt" or nil end
    Hand(ek)
    ek:Show()
    Check("the hint names the key as the window says", H().text == "|cff808080Alt +1|r", H().text)
    ek:Fire("OnTooltipCleared")
    NS.KeyName = function() error("no name") end
    Rebuild(ek, Lines6())
    Hand(ek)
    ek:Show()
    Check("a failing name: the key itself", H().text == "|cff808080ALT +1|r")
    ek:Fire("OnTooltipCleared")
    NS.KeyName = nil
    Rebuild(ek, Lines6())
    H().text, H().shown = "Epic", true
    Hand(ek)
    ek:Show()
    Check("no hint over a right side with text", H().text == "Epic" and K(4).text == "")
    ek:Fire("OnTooltipCleared")
    Rebuild(ek, Lines6())
    H().text = SECRET
    Hand(ek)
    ek:Show()
    Check("no hint over a secret right side", H().text == SECRET and K(4).text == "")
    ek:Fire("OnTooltipCleared")
    Rebuild(ek, Lines6())
    NS.SetTidy("hint", false)
    Hand(ek)
    ek:Show()
    Check("the hint off: none", H().text == nil and K(4).text == "")
    NS.SetTidy("hint", true)
    ek:Fire("OnTooltipCleared")
    Rebuild(ek, Lines6())

    -- A key whose function is missing reads as not held; a block's key; a line's own rule first.
    NS.SetLineRule("AddonA", "Disenchant", "LSHIFT")
    Hand(ek)
    ek:Show()
    Check("a key with no function: not held", K(4).text == "")
    ek:Fire("OnTooltipCleared")
    Rebuild(ek, Lines6())
    NS.SetLineRule("AddonA", "Disenchant", true)
    Hand(ek, "SHIFT")
    ek:Show()
    Check("a block's key: every line of it waits", K(3).text == "" and K(4).text == ""
        and H().text == "|cff808080SHIFT +1|r", H().text)
    held.SHIFT = true
    Send("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    Check("its key held: the lines back but one hidden outright", K(3).text == "Auction" and K(4).text == ""
        and H().text == nil)
    held.SHIFT = false
    ek:Fire("OnTooltipCleared")
    Rebuild(ek, Lines6())
    NS.SetLineRule("AddonA", "Disenchant", nil)

    -- A label line shows while a line of its block shows.
    local el = EngineTip("EngineL", { { "Mace" }, { "Auction", "1g" }, { " ", "AddonA" }, { "Sell Price:", "14s" } })
    NS.Lines.Add(el, { owner = "AddonA", from = 2, to = 2, labelAt = 3, labels = { [2] = "Auction" }, key = "CTRL" })
    el:Show()
    Check("a label line hidden with its block's last line", Left("EngineL", 2).text == ""
        and Left("EngineL", 3).text == "" and PointIs(Left("EngineL", 4), "TOPLEFT", Left("EngineL", 1),
            "BOTTOMLEFT", 0, -2))
    held.CTRL = true
    Send("MODIFIER_STATE_CHANGED", "LCTRL", 1)
    Check("and back with it", Left("EngineL", 2).text == "Auction" and Right("EngineL", 3).text == "AddonA")
    held.CTRL = false
    el:Fire("OnTooltipCleared")

    -- Order: blocks of listed owners first, then the rest; a block's listed lines first.
    local function Lines7()
        return { { "Mace" }, { "A one", "1" }, { "A two", "2" }, { "Other means" }, { "B one", "3" },
            { "B two", "4" }, { "Last" } }
    end
    local eo = EngineTip("EngineO", Lines7())
    local O = function(index) return Left("EngineO", index) end
    local function HandO(tip)
        NS.Lines.Add(tip, { owner = "AddonA", from = 2, to = 3, labels = { [2] = "A one", [3] = "A two" } })
        NS.Lines.Add(tip, { owner = "AddonB", from = 5, to = 6, labels = { [5] = "B one", [6] = "B two" } })
    end
    NS.SetOwnerOrder({ "AddonB" })
    HandO(eo)
    eo:Show()
    Check("order: the listed owner's block under the game's lines", PointIs(O(5), "TOPLEFT", O(1), "BOTTOMLEFT", 0, -2)
        and PointIs(O(6), "TOPLEFT", O(5), "BOTTOMLEFT", 0, -2))
    Check("order: the other block, then lines from no callback, as they came",
        PointIs(O(2), "TOPLEFT", O(6), "BOTTOMLEFT", 0, -2) and PointIs(O(3), "TOPLEFT", O(2), "BOTTOMLEFT", 0, -2)
        and PointIs(O(4), "TOPLEFT", O(3), "BOTTOMLEFT", 0, -2)
        and PointIs(O(7), "TOPLEFT", O(4), "BOTTOMLEFT", 0, -2))
    Check("order: the game's lines untouched, every text kept", PointIs(O(1), "TOPLEFT", eo, "TOPLEFT", 10, -10)
        and O(5).text == "B one" and O(2).text == "A one" and eo.shows == 2, eo.shows)
    eo:Fire("OnTooltipCleared")
    Check("order: put back on clearing", PointIs(O(5), "TOPLEFT", O(4), "BOTTOMLEFT", 0, -2)
        and PointIs(O(2), "TOPLEFT", O(1), "BOTTOMLEFT", 0, -2) and PointIs(O(6), "TOPLEFT", O(5), "BOTTOMLEFT", 0, -2))
    Rebuild(eo, Lines7())
    NS.SetLineOrder("AddonB", { "B two" })
    HandO(eo)
    eo:Show()
    Check("order: a block's listed line first", PointIs(O(6), "TOPLEFT", O(1), "BOTTOMLEFT", 0, -2)
        and PointIs(O(5), "TOPLEFT", O(6), "BOTTOMLEFT", 0, -2) and PointIs(O(2), "TOPLEFT", O(5), "BOTTOMLEFT", 0, -2))
    eo:Fire("OnTooltipCleared")
    Check("order: put back by index, each line from the one above", PointIs(O(5), "TOPLEFT", O(4), "BOTTOMLEFT", 0, -2)
        and PointIs(O(6), "TOPLEFT", O(5), "BOTTOMLEFT", 0, -2) and PointIs(O(2), "TOPLEFT", O(1), "BOTTOMLEFT", 0, -2))
    Rebuild(eo, Lines7())
    NS.SetLineRule("AddonB", "B one", true)
    HandO(eo)
    eo:Show()
    Check("order and a hidden line in one pass", O(5).text == "" and PointIs(O(6), "TOPLEFT", O(1), "BOTTOMLEFT", 0, -2)
        and PointIs(O(2), "TOPLEFT", O(6), "BOTTOMLEFT", 0, -2))
    eo:Fire("OnTooltipCleared")
    Rebuild(eo, Lines7())
    NS.SetLineRule("AddonB", "B one", nil)
    NS.SetLineOrder("AddonB", {})
    O(5).points[1][2] = SECRET
    HandO(eo)
    eo:Show()
    Check("a point that cannot be read: the order as built", O(5).points[1][2] == SECRET
        and PointIs(O(2), "TOPLEFT", O(1), "BOTTOMLEFT", 0, -2) and PointIs(O(6), "TOPLEFT", O(5), "BOTTOMLEFT", 0, -2))
    eo:Fire("OnTooltipCleared")
    Rebuild(eo, Lines7())
    O(5).points[1][2] = O(4)
    NS.SetLineRule("AddonB", "B one", true)
    O(6).points[1][2] = SECRET
    HandO(eo)
    eo:Show()
    Check("a point that cannot be read, a line hidden: hidden, parked", O(5).text == ""
        and PointIs(O(5), "BOTTOMLEFT", O(4), "BOTTOMLEFT", 0, 0))
    eo:Fire("OnTooltipCleared")
    Rebuild(eo, Lines7())
    O(6).points[1][2] = O(5)
    NS.SetLineRule("AddonB", "B one", nil)
    -- An order that changes nothing: no move, not shown again.
    NS.SetOwnerOrder({ "AddonA" })
    HandO(eo)
    shows = eo.shows
    eo:Show()
    Check("an order that changes nothing: no move, not shown again", eo.shows == shows + 1
        and PointIs(O(5), "TOPLEFT", O(4), "BOTTOMLEFT", 0, -2), eo.shows - shows)
    eo:Fire("OnTooltipCleared")
    -- A first block at line 1: no order.
    NS.SetOwnerOrder({ "AddonB" })
    local e1 = EngineTip("EngineOne", { { "A first", "1" }, { "B", "2" } })
    NS.Lines.Add(e1, { owner = "AddonA", from = 1, to = 1, labels = { [1] = "A first" } })
    NS.Lines.Add(e1, { owner = "AddonB", from = 2, to = 2, labels = { [2] = "B" } })
    e1:Show()
    Check("a first block at line 1: no order", PointIs(Left("EngineOne", 2), "TOPLEFT", Left("EngineOne", 1),
        "BOTTOMLEFT", 0, -2) and e1.shows == 1, e1.shows)
    e1:Fire("OnTooltipCleared")
    NS.SetOwnerOrder({})
    -- A block at or above the last one's end: a new build, the old blocks forgotten.
    NS.SetLineRule("AddonB", "B one", true)
    HandO(eo)
    NS.Lines.Add(eo, { owner = "AddonC", from = 2, to = 2, labels = { [2] = "A one" } })
    eo:Show()
    Check("a block starting above the last one's end: a new build", O(5).text == "B one" and O(5).shown)
    eo:Fire("OnTooltipCleared")
    NS.SetLineRule("AddonB", "B one", nil)

    -- Duplicates: a block's line equal to an earlier shown one hidden; the game's never.
    NS.SetTidy("duplicates", true)
    local ed = EngineTip("EngineDup", { { "Mace" }, { "Sell Price:", "14s" }, { "Sell Price:", "14s" },
        { "|cffffffffSell Price:|r", "14s" }, { "Auction", "1g" }, { "Auction", "2g" }, { "Auction", "1g" },
        { "" }, { "" }, { "Secret", SECRET }, { "Secret", SECRET } })
    local D = function(index) return Left("EngineDup", index).text end
    NS.Lines.Add(ed, { owner = "AddonA", from = 4, to = 6, labels = { [4] = "Sell Price:", [5] = "Auction",
        [6] = "Auction" } })
    NS.Lines.Add(ed, { owner = "AddonB", from = 7, to = 11, labels = { [7] = "Auction", [10] = "Secret",
        [11] = "Secret" } })
    ed:Show()
    Check("duplicates: the game's own two same lines both kept", D(2) == "Sell Price:" and D(3) == "Sell Price:")
    Check("duplicates: a block's line like a game's hidden, colour codes aside", D(4) == "")
    Check("duplicates: another block's same line hidden, a different right side kept", D(5) == "Auction"
        and D(6) == "Auction" and D(7) == "")
    Check("duplicates: lines with no label, or a secret right side, never", Left("EngineDup", 8).shown
        and Left("EngineDup", 9).shown and D(10) == "Secret" and D(11) == "Secret")
    NS.SetLineRule("AddonA", "Sell Price:", "CTRL")
    ed:Fire("OnTooltipCleared")
    Rebuild(ed, { { "Mace" }, { "Auction", "1g" }, { "Auction", "1g" } })
    NS.Lines.Add(ed, { owner = "AddonA", from = 2, to = 2, labels = { [2] = "Auction" }, key = "CTRL" })
    NS.Lines.Add(ed, { owner = "AddonB", from = 3, to = 3, labels = { [3] = "Auction" } })
    ed:Show()
    Check("duplicates: compared only with lines still shown", D(2) == "" and D(3) == "Auction")
    held.CTRL = true
    Send("MODIFIER_STATE_CHANGED", "LCTRL", 1)
    Check("duplicates: the key held, the first shows and the second goes", D(2) == "Auction" and D(3) == "")
    held.CTRL = false
    ed:Fire("OnTooltipCleared")
    NS.SetTidy("duplicates", false)

    -- Blanks: runs of blank lines from the first block down collapse; a blank last one goes.
    NS.SetTidy("blanks", true)
    local eb2 = EngineTip("EngineBlank", { { "Mace" }, { " " }, { " " }, { "A", "1" }, { " " }, { "", " " },
        { "B", "2" }, { "" } })
    local E = function(index) return Left("EngineBlank", index) end
    NS.Lines.Add(eb2, { owner = "AddonA", from = 4, to = 6, labels = { [4] = "A" } })
    NS.Lines.Add(eb2, { owner = "AddonB", from = 7, to = 8, labels = { [7] = "B" } })
    eb2:Show()
    Check("blanks: the game's own blank lines kept", E(2).shown and E(3).shown)
    Check("blanks: the second of two blank lines hidden, the first kept", E(5).shown and not E(6).shown
        and PointIs(E(7), "TOPLEFT", E(5), "BOTTOMLEFT", 0, -2))
    Check("blanks: a blank line left last hidden, parked", not E(8).shown
        and PointIs(E(8), "BOTTOMLEFT", E(7), "BOTTOMLEFT", 0, 0))
    eb2:Fire("OnTooltipCleared")
    NS.SetTidy("blanks", false)

    -- A keyed block's line without a label waits with the others.
    local es = EngineTip("EngineSpacer", { { "Mace" }, { " " }, { "Auction", "1g" }, { "Sell Price:", "14s" } })
    NS.Lines.Add(es, { owner = "AddonA", from = 2, to = 3, labels = { [3] = "Auction" }, key = "ALT" })
    es:Show()
    Check("a keyed block's unlabelled line hidden with it", not Left("EngineSpacer", 2).shown
        and Left("EngineSpacer", 3).text == "" and Right("EngineSpacer", 1).text == "|cff808080ALT +2|r",
        Right("EngineSpacer", 1).text)
    held.ALT = true
    Send("MODIFIER_STATE_CHANGED", "LALT", 1)
    Check("and back with it", Left("EngineSpacer", 2).text == " " and Left("EngineSpacer", 2).shown
        and Left("EngineSpacer", 3).text == "Auction")
    held.ALT = false
    es:Fire("OnTooltipCleared")

    -- Secret text: never blank, never compared.
    NS.SetTidy("blanks", true)
    NS.SetTidy("duplicates", true)
    local ex = EngineTip("EngineSecret", { { "Mace" }, { "A", "1" }, { " " }, { SECRET }, { " " }, { SECRET } })
    NS.Lines.Add(ex, { owner = "AddonA", from = 2, to = 6, labels = { [2] = "A" } })
    ex:Show()
    Check("secret text: not a blank line, not a duplicate", Left("EngineSecret", 3).shown
        and Left("EngineSecret", 4).text == SECRET and Left("EngineSecret", 5).shown
        and Left("EngineSecret", 6).text == SECRET)
    ex:Fire("OnTooltipCleared")
    NS.SetTidy("blanks", false)
    NS.SetTidy("duplicates", false)

    -- Through the gate: labels on, an addon behind a key, an order.
    STACK = Stack(Frame("AddonFirst", "Tips.lua"))
    TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip)
        tooltip:AddLine("First one", "1g")
        tooltip:AddLine("First two", "2g")
    end)
    STACK = Stack(Frame("AddonSecond", "Tips.lua"))
    TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip)
        tooltip:AddLine("Second", "3g")
        return "kept"
    end)
    NS.SetLabels(true)
    NS.SetRule("AddonFirst", nil, "SHIFT")
    NS.SetOwnerOrder({ "AddonSecond" })
    local eg = EngineTip("EngineGate", { { "Mace" }, { "One-Hand" } })
    local G = function(index) return Left("EngineGate", index) end
    local gateAnswers = RunEach("AddTooltipPostCall", 0, eg, { type = 0 })
    Check("through the gate: both callbacks ran, a label under each block", eg.n == 7
        and Right("EngineGate", 5).text == "AddonFirst" and Right("EngineGate", 7).text == "AddonSecond"
        and gateAnswers[2][2] == "kept", eg.n)
    eg:Show()
    Check("through the gate: the keyed addon's lines and label blanked, the hint", G(3).text == "" and G(4).text == ""
        and G(5).text == "" and Right("EngineGate", 1).text == "|cff808080SHIFT +2|r", Right("EngineGate", 1).text)
    Check("through the gate: the listed addon's block under the game's lines",
        PointIs(G(6), "TOPLEFT", G(2), "BOTTOMLEFT", 0, -2) and PointIs(G(7), "TOPLEFT", G(6), "BOTTOMLEFT", 0, -2))
    held.SHIFT = true
    Send("MODIFIER_STATE_CHANGED", "LSHIFT", 1)
    Check("through the gate: the key held, its lines and label back after the listed block",
        G(3).text == "First one" and G(5).text == " " and PointIs(G(3), "TOPLEFT", G(7), "BOTTOMLEFT", 0, -2)
        and PointIs(G(6), "TOPLEFT", G(2), "BOTTOMLEFT", 0, -2) and Right("EngineGate", 1).text == nil)
    held.SHIFT = false
    eg:Fire("OnTooltipCleared")
    NS.SetLabels(false)
    NS.SetRule("AddonFirst", nil, nil)
    NS.SetOwnerOrder({})

    for _, fn in ipairs({ "IsControlKeyDown", "IsAltKeyDown", "IsShiftKeyDown" }) do
        _G[fn] = nil
    end
    NS.KeyName = windowNames
end

-- Order end to end: a drag in the window, Arrange and the engine agree ---------------

do
    -- The left texts of `tip` (an EngineTip named `name`) in the order they hang, from
    -- the tooltip down, shown lines only (a hidden one followed when no shown one
    -- hangs there), and whether any SetPoint was refused as a loop.
    local function Chain(name, tip)
        local out, current, looped = {}, tip, false
        for index = 1, tip.n do
            looped = looped or Left(name, index).loop == true
        end
        for _ = 1, tip.n do
            local found, hidden
            for index = 1, tip.n do
                local region = Left(name, index)
                if region.points[1] and rawequal(region.points[1][2], current) then
                    if region.shown then
                        found = region
                        break
                    end
                    hidden = hidden or region
                end
            end
            if not (found or hidden) then
                break
            end
            out[#out + 1] = found and found.text or nil
            current = found or hidden
        end
        return table.concat(out, " / "), looped
    end
    -- The left texts of `capture` as ns.Arrange orders it: the game's lines, then each
    -- block's; `gone`, a text the tooltip does not show, left out.
    local function Arranged(capture, gone)
        local out = {}
        for _, line in ipairs(capture.game) do
            out[#out + 1] = line.left
        end
        for _, block in ipairs(NS.Arrange(capture)) do
            for _, line in ipairs(block.lines) do
                out[#out + 1] = line.left ~= gone and line.left or nil
            end
        end
        return table.concat(out, " / ")
    end
    local function Drawn(gone)
        local out = {}
        for _, row in ipairs((Breakdown())) do
            out[#out + 1] = row.left ~= gone and row.left or nil
        end
        return table.concat(out, " / ")
    end
    local function LineRowOf(text)
        for _, row in ipairs(TiboTipsFrame.lines) do
            if row:IsShown() and row.left:GetText() == text then
                return row
            end
        end
    end
    local function BlockOf(owner)
        for _, frame in ipairs(TiboTipsFrame.blocks) do
            if frame:IsShown() and frame.block and frame.block.owner == owner then
                return frame
            end
        end
    end

    p = Processor()
    Load(p, nil, nil)
    STACK = Stack(Frame("AddonE1", "Tips.lua"))
    TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip)
        tooltip:AddLine("E1 one", "1")
        tooltip:AddLine("E1 two", "2")
        tooltip:AddLine("E1 three", "3")
    end)
    STACK = Stack(Frame("Blizzard_SharedXML", "Tooltip.lua"))
    TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip) tooltip:AddLine("Game extra") end)
    STACK = Stack(Frame("AddonE2", "Tips.lua"))
    TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip)
        tooltip:AddLine("E2 one", "4")
        tooltip:AddLine("E2 two", "5")
    end)
    local keep = GameTooltip
    local first = EngineTip("EngineDrag", { { "Mace" }, { "One-Hand", "Mace" } })
    GameTooltip = first
    Slash("")
    RunEach("AddTooltipPostCall", 0, first, { type = 0 })
    TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 1)

    -- A drag as the player makes it: the cursor `y` (content offset `offset`, the content's
    -- top at 1000), the button held, the ticker following, let go on the frame pressed.
    local content, down, cursorY = TiboTipsFrame.breakdown.content, false, 0
    content.GetTop, content.GetEffectiveScale = function() return 1000 end, function() return 1 end
    GetCursorPosition = function() return 0, cursorY end
    IsMouseButtonDown = function() return down end
    local function DragTo(press, release, from, to)
        cursorY, down = 1000 - from, true
        press()
        cursorY = 1000 - to
        TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 0.016)
        TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 0.016)
        down = false
        release()
    end
    local three, one = LineRowOf("E1 three"), LineRowOf("E1 one")
    Check("drag: the lines with labels are drawn", three and one and three.movable, Drawn())
    if three and one then
        DragTo(function() three._scripts.OnMouseDown(three, "LeftButton") end,
            function() three._scripts.OnMouseUp(three, "LeftButton") end, three.top + 2, one.top + 1)
    end
    Check("drag: a line dropped above its block's first, stored through SetLineOrder",
        table.concat(NS.LineOrder("AddonE1"), ",") == "E1 three,E1 one,E1 two",
        table.concat(NS.LineOrder("AddonE1"), ","))
    local e1, e2 = BlockOf("AddonE1"), BlockOf("AddonE2")
    if e1 and e2 then
        DragTo(function() e2.heading._scripts.OnMouseDown(e2.heading, "LeftButton") end,
            function() e2.heading._scripts.OnMouseUp(e2.heading, "LeftButton") end, e2.top + 2, e1.top + 1)
    end
    Check("drag: a block dropped above the other by its heading, stored through SetOwnerOrder",
        table.concat(NS.OwnerOrder(), ",") == "AddonE2,AddonE1", table.concat(NS.OwnerOrder(), ","))
    Check("drag: the gold line hidden once let go", not TiboTipsFrame.insert:IsShown())

    -- The next tooltip, through the gate: captured and planned by the engine.
    local second = EngineTip("EngineDragged", { { "Mace" }, { "One-Hand", "Mace" } })
    GameTooltip = second
    RunEach("AddTooltipPostCall", 0, second, { type = 0 })
    second:Show()
    TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 1)
    local capture = NS.Captures(0)[1]
    local want = "Mace / One-Hand / E2 one / E2 two / E1 three / E1 one / E1 two / Game extra"
    local engine, arranged = Chain("EngineDragged", second), capture and Arranged(capture) or ""
    Check("end to end: the engine hangs the lines in the stored order", engine == want, engine)
    Check("end to end: Arrange agrees with the engine", arranged == engine, arranged)
    Check("end to end: the window draws that order", Drawn() == engine, Drawn())
    second:Fire("OnTooltipCleared")
    TiboTipsFrame:Hide()
    TiboTipsFrame._scripts.OnHide(TiboTipsFrame)
    GetCursorPosition, IsMouseButtonDown = nil, nil

    -- Engine, Arrange and the window agree where the engine's first block is not the
    -- capture's first: Core hands the engine a block only for an owner's callback that
    -- ran, did not raise and added lines, and the engine keeps every line above the
    -- first one handed on top as the game's (here a line the game's own callback added,
    -- after a first gated callback that added nothing, was skipped or raised). When that
    -- first block starts at line 1 the engine ranks no block, and orders a block's lines
    -- only while line 1 stays first.
    local cases = {
        { variant = "added nothing", texts = { { "Mace" } }, first = function() end,
            want = "Mace / Between / M2 line / M1 line" },
        { variant = "skipped", texts = { { "Mace" } }, first = function(tooltip) tooltip:AddLine("Off") end,
            off = true, want = "Mace / Between / M2 line / M1 line" },
        { variant = "raised", texts = { { "Mace" } }, first = function(tooltip)
            tooltip:AddLine("Raised", "0")
            error("raised on purpose")
        end, want = "Mace / Raised / Between / M2 line / M1 line" },
        { variant = "line 1, line 1 moved", texts = {}, lineOrder = { "M0 two" }, first = function(tooltip)
            tooltip:AddLine("M0 one", "a")
            tooltip:AddLine("M0 two", "b")
            tooltip:AddLine("M0 three", "c")
        end, want = "M0 one / M0 two / M0 three / Between / M1 line / M2 line" },
        { variant = "line 1, line 1 kept first", texts = {}, lineOrder = { "M0 one", "M0 three" },
            first = function(tooltip)
                tooltip:AddLine("M0 one", "a")
                tooltip:AddLine("M0 two", "b")
                tooltip:AddLine("M0 three", "c")
            end, want = "M0 one / M0 three / M0 two / Between / M1 line / M2 line" },
        -- Line 1 with a rule (hidden, or behind a key held or not): the lines as built,
        -- so no line hangs from one still hanging from it.
        { variant = "line 1 hidden, moved", texts = {}, lineOrder = { "M0 three" }, rule = true,
            gone = "M0 one", want = "M0 two / M0 three / Between / M1 line / M2 line" },
        { variant = "line 1 hidden, kept first", texts = {}, lineOrder = { "M0 one", "M0 three" }, rule = true,
            gone = "M0 one", want = "M0 two / M0 three / Between / M1 line / M2 line" },
        { variant = "line 1 behind a key not held", texts = {}, lineOrder = { "M0 three" }, rule = "SHIFT",
            gone = "M0 one", want = "M0 two / M0 three / Between / M1 line / M2 line" },
        { variant = "line 1 behind a key held", texts = {}, lineOrder = { "M0 one", "M0 three" }, rule = "SHIFT",
            held = true, want = "M0 one / M0 two / M0 three / Between / M1 line / M2 line" },
    }
    for _, case in ipairs(cases) do
        case.first = case.first or function(tooltip)
            tooltip:AddLine("M0 one", "a")
            tooltip:AddLine("M0 two", "b")
            tooltip:AddLine("M0 three", "c")
        end
    end
    for at, case in ipairs(cases) do
        local variant = case.variant
        p = Processor()
        Load(p, nil, nil)
        STACK = Stack(Frame("AddonM0", "Tips.lua"))
        TooltipDataProcessor.AddTooltipPostCall(0, case.first)
        STACK = Stack(Frame("Blizzard_SharedXML", "Tooltip.lua"))
        TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip) tooltip:AddLine("Between") end)
        STACK = Stack(Frame("AddonM1", "Tips.lua"))
        TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip) tooltip:AddLine("M1 line", "1") end)
        STACK = Stack(Frame("AddonM2", "Tips.lua"))
        TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip) tooltip:AddLine("M2 line", "2") end)
        NS.SetOwnerOrder({ "AddonM0", "AddonM2" })
        if case.lineOrder then
            NS.SetLineOrder("AddonM0", case.lineOrder)
        end
        if case.off then
            NS.SetKindOff("AddonM0", 0, true)
        end
        if case.rule then
            NS.SetLineRule("AddonM0", "M0 one", case.rule)
        end
        IsShiftKeyDown = case.held and function() return true end or nil
        local name = "EngineAgree" .. at
        local tip = EngineTip(name, case.texts)
        GameTooltip = tip
        Slash("")
        RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
        tip:Show()
        TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 1)
        local engine, looped = Chain(name, tip)
        local arranged = NS.Captures(0)[1] and Arranged(NS.Captures(0)[1], case.gone) or ""
        Check("engine first block (" .. variant .. "): the engine's order, no anchor loop",
            engine == case.want and not looped, engine)
        Check("engine first block (" .. variant .. "): Arrange agrees with the engine", arranged == engine, arranged)
        Check("engine first block (" .. variant .. "): the window draws that order", Drawn(case.gone) == engine,
            Drawn(case.gone))
        tip:Fire("OnTooltipCleared")
        TiboTipsFrame:Hide()
        TiboTipsFrame._scripts.OnHide(TiboTipsFrame)
        IsShiftKeyDown = nil
    end
    GameTooltip = keep

    -- A first block at line 1 with a line order: no line moved either.
    NS.SetLineOrder("AddonL1", { "L1 two" })
    local l1 = EngineTip("EngineLineOne", { { "L1 one", "1" }, { "L1 two", "2" }, { "Last" } })
    NS.Lines.Add(l1, { owner = "AddonL1", from = 1, to = 2, labels = { [1] = "L1 one", [2] = "L1 two" } })
    l1:Show()
    Check("a first block at line 1: its own line order not applied either", PointIs(Left("EngineLineOne", 2),
        "TOPLEFT", Left("EngineLineOne", 1), "BOTTOMLEFT", 0, -2) and PointIs(Left("EngineLineOne", 3), "TOPLEFT",
        Left("EngineLineOne", 2), "BOTTOMLEFT", 0, -2) and l1.shows == 1, Chain("EngineLineOne", l1))
    l1:Fire("OnTooltipCleared")

    -- Line 1 blanked by the blanks option (a blank left last) under a line order that
    -- puts line 3 first: the order is not tried, so line 2 never hangs from line 3.
    NS.SetTidy("blanks", true)
    NS.SetLineOrder("AddonL1", { "L1 three", "L1 two" })
    l1 = EngineTip("EngineBlankOne", { { " " }, { "L1 two", "2" }, { "L1 three", "3" } })
    NS.Lines.Add(l1, { owner = "AddonL1", from = 1, to = 3, labels = { [2] = "L1 two", [3] = "L1 three" } })
    l1:Show()
    ;(function(text, looped)
        Check("a blank line 1 left last under a line order: the lines as built, no anchor loop",
            text == "L1 two / L1 three" and not looped and not Left("EngineBlankOne", 1).shown, text)
    end)(Chain("EngineBlankOne", l1))
    l1:Fire("OnTooltipCleared")
    NS.SetTidy("blanks", false)
    NS.SetLineOrder("AddonL1", {})
end

hooksecurefunc, C_Timer = Hooksecure, Timer
issecretvalue = Secret

-- Colours: unique while any is free, kept across a reload ------------------------

local saved = { colors = { Stale = "x", Big = 40, Half = 1.5 } }
Load(Processor(), nil, saved)
Check("saved colours: malformed ones dropped", saved.colors.Stale == nil and saved.colors.Big == nil
    and saved.colors.Half == nil)
local owners12, seenColours, unique = {}, {}, 0
for index = 1, 12 do
    owners12[index] = "Owner" .. index
end
local given = {}
for _, owner in ipairs(owners12) do
    local colour = NS.Color(owner)
    given[owner] = colour
    if not seenColours[colour] then
        seenColours[colour], unique = true, unique + 1
    end
end
Check("twelve owners, twelve colours", unique == 12, unique)
local thirteenth = NS.Color("Owner13")
Check("a thirteenth shares one, all being taken", seenColours[thirteenth])
Load(Processor(), nil, saved)
local stable = true
for _, owner in ipairs(owners12) do
    stable = stable and Same(NS.Color(owner), given[owner])
end
Check("the same colours after a reload of the saved table", stable)
local hash = 0
for at = 1, #"AddonAlpha" do
    hash = (hash * 31 + ("AddonAlpha"):byte(at)) % 65521
end
local hashed = hash % 12 + 1
Load(Processor(), nil, { colors = {} })
NS.Color("AddonAlpha")
Check("a new owner takes its hashed colour when free", TiboTipsDB.colors.AddonAlpha == hashed)
Load(Processor(), nil, { colors = { Taken = hashed } })
NS.Color("AddonAlpha")
Check("and the next free one when a kept owner has it", TiboTipsDB.colors.AddonAlpha == hashed % 12 + 1,
    TiboTipsDB.colors.AddonAlpha)

-- The window's size ------------------------------------------------------------
-- Laid out again at the least size and at a large one, as the kit gives them (a
-- saved size and Fit); a drag of the grip on both axes, every tab following, the
-- least size kept and the size saved; made again at the size saved, and without one
-- at 65% of the room on the screen. Not tested in game: the grip, the size taken
-- from the screen and the size remembered across sessions.

p = Processor()
Load(p, nil, {})
for at = 1, 20 do
    STACK = Stack(Frame(("Addon%02d"):format(at), "Tips.lua"))
    TooltipDataProcessor.AddTooltipPostCall(0, function(tip)
        if at == 1 then
            for line = 1, 25 do
                tip:AddLine("Long line " .. line)
            end
        end
    end)
end
local KitDB, screenW, screenH = TiboKitDB, UIParent._w, UIParent._h
TiboKitDB = { sizes = { TiboTipsFrame = { 860, 520 } } }
local sizedOk = pcall(Slash, "")
-- (the mock's Show runs no OnShow: the kit's tells onResize from then on)
TiboTipsFrame._scripts.OnShow(TiboTipsFrame)
tip = NamedTip("GameTooltip", Item("Shadowhide Mace"))
GameTooltip = tip
RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
TiboTipsFrame.ticker._scripts.OnUpdate(TiboTipsFrame.ticker, 1)
local function Laid(width, height, left, right, rows)
    local w, at = TiboTipsFrame, TiboTipsFrame.layout or {}
    local body = height - 120 - 52
    Check(("size %dx%d: the window's size"):format(width, height), w:GetWidth() == width and w:GetHeight() == height,
        w:GetWidth() .. "x" .. w:GetHeight())
    Check(("size %dx%d: the columns 45%% and the rest"):format(width, height), at.left == left and at.right == right
        and w.list:GetWidth() == left - 10 and w.panel:GetWidth() == right and w.rows[1]:GetWidth() == left - 10,
        tostring(at.left) .. " " .. tostring(at.right))
    Check(("size %dx%d: the list as tall as the room, %d rows in view"):format(width, height, rows),
        at.body == body and w.list:GetHeight() == body and at.rows == rows and #w.rows == 20, at.rows)
    Check(("size %dx%d: the breakdown's lines as wide as the panel"):format(width, height),
        w.lines[1]:GetWidth() == right - 30, w.lines[1]:GetWidth())
    return w.panel:GetHeight(), at.most, w.breakdown.content:GetHeight(), w.breakdown:GetHeight()
end
local panelH, most, inner, view = Laid(860, 520, 369, 451, 8)
Check("least size: opens without an error", sizedOk)
Check("least size: a long tooltip takes the panel's whole height and scrolls", panelH == most and most == 264
    and inner > view, panelH .. " " .. most .. " " .. inner .. " " .. view)
Check("least size: the hint on one line beside the labels' box",
    TiboTipsFrame.hint:GetWidth() >= TiboTipsFrame.hint:GetStringWidth(), TiboTipsFrame.hint:GetWidth())
UIParent._w, UIParent._h = 2838, 1200
TiboKitDB.sizes.TiboTipsFrame = { 1300, 800 }
TiboTipsFrame:Fit()
panelH, most, inner, view = Laid(1300, 800, 567, 693, 14)
Check("large size: the same tooltip fits the panel, no scrolling", panelH < most and inner <= view,
    panelH .. " " .. most .. " " .. inner .. " " .. view)

-- The grip: a drag on both axes, saved; every tab laid out at the new size (its
-- rows, the panel and its lines, the check boxes' rows, Game's own lines' text).
for kind, folder in pairs({ [2] = "UnitAddon", [1] = "SpellAddon", [4] = "ObjectAddon", [5] = "OtherAddon" }) do
    STACK = Stack(Frame(folder, "Tips.lua"))
    TooltipDataProcessor.AddTooltipPostCall(kind, function() end)
end
STACK = Stack(Frame("LinesAddon", "Tips.lua"))
TooltipDataProcessor.AddLinePreCall(0, function() end)
local w = TiboTipsFrame
w.GetLeft, w.GetTop = function() return 100 end, function() return 1100 end -- (the mock places nothing)
-- The player drags the grip to `width` by `height` and lets go.
local function Drag(width, height)
    local grip, hovered = w.grip, GameTooltip
    GameTooltip = Tooltip -- (the grip hides its tip: the mock's tooltip, not the plain table hovered)
    grip._scripts.OnMouseDown(grip, "LeftButton")
    w:SetSize(width, height) -- (the game sizing it, and its OnSizeChanged)
    w._scripts.OnSizeChanged(w, width, height)
    grip._scripts.OnUpdate(grip, 0.016)
    grip._scripts.OnMouseUp(grip, "LeftButton")
    GameTooltip = hovered
end
-- Whether window `frame` is `width` by `height`, its columns worked out for it.
local function Columns(frame, width, height)
    local at = frame.layout or {}
    local left = math.floor((width - 2 * 14 - 12) * 0.45 + 0.5)
    return frame:GetWidth() == width and frame:GetHeight() == height and at.left == left
        and at.right == width - (14 + left + 12) - 14 and at.body == height - 120 - 52
end
Drag(1100, 700)
local saved = TiboKitDB.sizes.TiboTipsFrame
Check("dragged to 1100x700: saved", saved and saved[1] == 1100 and saved[2] == 700)
Laid(1100, 700, 477, 583, 12)
local checks, tabs = 0, 0
for _, id in ipairs({ "Item", "Unit", "Spell", "Object", "Other", "Lines" }) do
    local button, at = w.tabs[id], w.layout
    if button._shown then
        tabs = tabs + 1
        button._scripts.OnClick(button)
        local ok = Columns(w, 1100, 700) and w.panel:GetWidth() == at.right and w.list:GetHeight() == at.body
            and w.listTitle:GetWidth() == at.left - 4
        for _, row in ipairs(w.rows) do
            ok = ok and (not row._shown or row:GetWidth() == at.left - 10)
        end
        for _, row in ipairs(w.lines) do
            -- (a block's lines start INDENT, 10, past its stripe)
            ok = ok and (not row._shown or row:GetWidth() == at.right - 30 or row:GetWidth() == at.right - 40)
            checks = checks + ((row._shown and row.check._shown) and 1 or 0)
        end
        if id == "Lines" then
            ok = ok and w.about:GetWidth() == at.right - 4
        end
        Check("dragged to 1100x700: the " .. id .. " tab laid out at that size", ok)
    end
end
Check("dragged to 1100x700: every tab shown, lines with check boxes drawn", tabs == 6 and checks > 0, tabs .. " " .. checks)
Drag(500, 300)
Check("dragged under the least size: kept at 860x520", Columns(w, 860, 520) and TiboKitDB.sizes.TiboTipsFrame[1] == 860
    and TiboKitDB.sizes.TiboTipsFrame[2] == 520, w:GetWidth() .. "x" .. w:GetHeight())
Drag(1200, 740)
w.GetLeft, w.GetTop = nil, nil

-- Made again (a reload): the size saved; without one, 65% of the room on the screen
-- on both axes, never under the base 860 by 560.
Load(Processor(), nil, {})
pcall(Slash, "")
TiboTipsFrame._scripts.OnShow(TiboTipsFrame)
Check("made again: the size saved, laid out", TiboTipsFrame ~= w and Columns(TiboTipsFrame, 1200, 740),
    TiboTipsFrame:GetWidth() .. "x" .. TiboTipsFrame:GetHeight())
TiboKitDB = {}
Load(Processor(), nil, {})
pcall(Slash, "")
TiboTipsFrame._scripts.OnShow(TiboTipsFrame)
Check("no size saved, 2838x1200: 65% of the screen, 1845x780", Columns(TiboTipsFrame, 1845, 780),
    TiboTipsFrame:GetWidth() .. "x" .. TiboTipsFrame:GetHeight())
UIParent._w, UIParent._h = 1366, 768
Load(Processor(), nil, {})
pcall(Slash, "")
TiboTipsFrame._scripts.OnShow(TiboTipsFrame)
Check("no size saved, 1366x768: 65% of its width, the base height, 888x560", Columns(TiboTipsFrame, 888, 560),
    TiboTipsFrame:GetWidth() .. "x" .. TiboTipsFrame:GetHeight())
UIParent._w, UIParent._h, TiboKitDB = screenW, screenH, KitDB

-- The minimap button ----------------------------------------------------------

local MAP = CreateFrame("Frame", "Minimap")
MAP._w, MAP._h = 140, 140
MAP.GetEffectiveScale = function() return 1 end
MAP.GetCenter = function() return 1200, 650 end
Minimap = MAP

-- Loads the addon with `db` saved, sends PLAYER_LOGIN; returns whether that raised,
-- and whether the three wrappers are in.
local function LoadWithMap(db)
    local processor = Processor()
    local before = {}
    for _, name in ipairs(FUNCTIONS) do
        before[name] = processor[name]
    end
    Load(processor, nil, db)
    local ok = pcall(Send, "PLAYER_LOGIN")
    local wrapped = true
    for _, name in ipairs(FUNCTIONS) do
        wrapped = wrapped and type(processor[name]) == "function" and processor[name] ~= before[name]
    end
    return ok, wrapped
end

local loggedIn = LoadWithMap(nil)
local mapButton = TiboTipsMinimapButton
Check("minimap: the saved state made, shown", loggedIn and type(TiboTipsDB.minimap) == "table"
    and TiboTipsDB.minimap.shown == true and TiboTipsDB.minimap.angle == nil)
Check("minimap: the button made and shown", mapButton ~= nil and mapButton:IsShown())
mapButton._scripts.OnClick(mapButton, "LeftButton")
Check("minimap: a click opens the window", TiboTipsFrame ~= nil and TiboTipsFrame:IsShown())
mapButton._scripts.OnClick(mapButton, "LeftButton")
Check("minimap: a second click closes it", not TiboTipsFrame:IsShown())
mapButton._scripts.OnClick(mapButton, "RightButton")
Check("minimap: a right-click opens the report", TiboTipsReportFrame ~= nil and TiboTipsReportFrame:IsShown()
    and TiboTipsReportFrame.edit:GetText():find("AddTooltipPostCall: wrapped", 1, true),
    TiboTipsReportFrame and TiboTipsReportFrame.edit:GetText())
Check("minimap: the right-click leaves the window closed", not TiboTipsFrame:IsShown())

LoadWithMap({ minimap = { shown = true, angle = 90 } })
local mapPoint = TiboTipsMinimapButton and TiboTipsMinimapButton._points[#TiboTipsMinimapButton._points]
Check("minimap: placed at the saved angle", mapPoint ~= nil and math.abs(mapPoint.x) < 0.001
    and math.abs(mapPoint.y - 75) < 0.001, mapPoint and (mapPoint.x .. ", " .. mapPoint.y))

LoadWithMap({ minimap = { shown = false, angle = 90 } })
Check("minimap: shown = false leaves it hidden", TiboTipsMinimapButton == nil
    or not TiboTipsMinimapButton:IsShown())
said = Slash("minimap")
Check("minimap: /tibotips minimap shows it", TiboTipsDB.minimap.shown == true and TiboTipsMinimapButton ~= nil
    and TiboTipsMinimapButton:IsShown() and TiboTipsFrame:IsShown())
Check("minimap: and says so", said == "The minimap button is shown.", said)
said = Slash("minimap")
Check("minimap: again hides it", TiboTipsDB.minimap.shown == false and not TiboTipsMinimapButton:IsShown())
Check("minimap: and says how to show it", said == "The minimap button is hidden: /tibotips minimap shows it again.",
    said)
Check("minimap: the angle kept", TiboTipsDB.minimap.angle == 90)

LoadWithMap({ minimap = "yes" })
Check("minimap: a saved non-table replaced", type(TiboTipsDB.minimap) == "table" and TiboTipsDB.minimap.shown == true)
LoadWithMap({ minimap = { shown = "no", angle = "left" } })
Check("minimap: a malformed shown and angle", TiboTipsDB.minimap.shown == true and TiboTipsDB.minimap.angle == nil)

Minimap = nil
local mapOk, mapWrapped = LoadWithMap(nil)
Check("minimap: no Minimap frame raises nothing", mapOk)
Check("minimap: no Minimap frame, no button", TiboTipsMinimapButton == nil)
Check("minimap: no Minimap frame, the wrappers in", mapWrapped)
Slash("")
Check("minimap: no Minimap frame, the window opens", TiboTipsFrame ~= nil and TiboTipsFrame:IsShown())
said = Slash("minimap")
Check("minimap: no Minimap frame, the command still answers", said == "The minimap button is hidden: /tibotips"
    .. " minimap shows it again.", said)
Minimap = MAP

local MinimapButton = TiboKit.MinimapButton
TiboKit.MinimapButton = function() error("no button") end
mapOk, mapWrapped = LoadWithMap(nil)
Check("minimap: a failing Kit.MinimapButton raises nothing", mapOk)
Check("minimap: a failing Kit.MinimapButton, the wrappers in", mapWrapped)
Slash("")
Check("minimap: a failing Kit.MinimapButton, the window opens", TiboTipsFrame ~= nil and TiboTipsFrame:IsShown())
Check("minimap: a failing Kit.MinimapButton, the command still answers", pcall(Slash, "minimap")
    and pcall(Slash, "minimap"))
TiboKit.MinimapButton = MinimapButton

-- The window's order, keys, menu, options and report ----------------------------

-- (a function of its own: the main chunk is at Lua's 200 locals)
local function WindowCases()
    -- ns.Reorder and ns.DropIndex, pure.
    local function Joined(list) return table.concat(list, ",") end
    local R = NS.Reorder
    for _, case in ipairs({
        { {}, { "A", "B", "C" }, "C", "A", "C,A,B" },
        { { "A", "X", "B" }, { "A", "B" }, "B", "A", "B,A,X" },
        { { "X" }, { "A", "B" }, "A", nil, "X,B,A" },
        { { "A", "B" }, { "A", "B" }, "A", "B", "A,B" },
        { { "A", "B", "C" }, { "A", "B", "C" }, "A", nil, "B,C,A" },
        { { "A", "B" }, { "A", "B" }, "Z", nil, "A,B" },
        { { "X", "A", "Y" }, { "A", "C" }, "C", "A", "X,C,A,Y" },
        { {}, { "A", "B", "C" }, "A", "C", "B,A,C" },
    }) do
        local got = Joined(R(case[1], case[2], case[3], case[4]))
        Check(("Reorder({%s}, {%s}, %s, %s)"):format(Joined(case[1]), Joined(case[2]), case[3], tostring(case[4])),
            got == case[5], got)
    end
    local kept = { "A", "B" }
    local copy = R(kept, { "A", "B" }, "Z", nil)
    Check("Reorder: a key not shown gives a copy, not the same table", copy ~= kept and Joined(kept) == "A,B")
    local slots = { { top = 0, bottom = 15 }, { top = 15, bottom = 30 } }
    for _, case in ipairs({ { 3, 1 }, { 10, 2 }, { 25, 3 }, { 40, 3 } }) do
        Check(("DropIndex at %d: slot %d"):format(case[1], case[2]), NS.DropIndex(slots, case[1]) == case[2],
            NS.DropIndex(slots, case[1]))
    end

    -- The window: an addon behind a key, a line's menu, Game's own lines' menu.
    LoadWithMap(nil)
    p = TooltipDataProcessor
    STACK = Stack(Frame("AddonKeyed", "Tips.lua"))
    TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip) tooltip:AddDoubleLine("Keyed", "1g") end)
    STACK = Stack(Frame("AddonLined", "Tips.lua"))
    TooltipDataProcessor.AddTooltipPostCall(0, function(tooltip)
        tooltip:AddDoubleLine("First", "1")
        tooltip:AddDoubleLine("Second", "2")
        tooltip:AddDoubleLine("Third", "3")
    end)
    STACK = Stack(Frame("AddonGame", "Lines.lua"))
    TooltipDataProcessor.AddLinePreCall(0, function() end)
    NS.SetRule("AddonKeyed", 0, "SHIFT")
    local keep = GameTooltip
    Slash("")
    tip = NamedTip("GameTooltip", Item("Keyed Mace"))
    GameTooltip = tip
    RunEach("AddTooltipPostCall", 0, tip, { type = 0 })
    Tab("Item")
    local function RowOf(owner)
        for _, row in ipairs(Rows()) do
            if row.owner == owner then
                return row
            end
        end
        return {}
    end
    local keyed = RowOf("AddonKeyed")
    Check("a keyed row: the badge names the key", keyed.row and keyed.row.badge:IsShown()
        and keyed.row.badge.text:GetText() == "Shift")
    Check("a keyed row: the detail counts its line behind the key",
        keyed.detail == "0 lines on this tooltip · 1 with Shift", keyed.detail)
    Check("the summary counts the rules behind a key", TiboTipsFrame.summary:GetText():find("  ·  1 behind a key$"),
        TiboTipsFrame.summary:GetText())
    keyed.row.switch._scripts.OnClick(keyed.row.switch, "LeftButton")
    keyed = RowOf("AddonKeyed")
    Check("a left click on a keyed switch turns it off, the key dropped", NS.Rule("AddonKeyed", 0) == true
        and not keyed.row.badge:IsShown() and not keyed.on and keyed.detail == "Off", keyed.detail)

    local function LineOf(left)
        for _, row in ipairs(TiboTipsFrame.lines) do
            if row:IsShown() and row.left:GetText() == left then
                return row
            end
        end
    end
    -- The menu's row whose text is `text`, while it shows.
    local function MenuRow(text)
        for _, row in ipairs(TiboTipsMenu.rows) do
            if row:IsShown() and row.item and row.item.text == text then
                return row
            end
        end
    end
    local function Texts()
        local list = {}
        for _, item in ipairs(TiboTipsMenu.items or {}) do
            list[#list + 1] = item.text
        end
        return table.concat(list, "|")
    end
    TiboTipsMenu = nil
    local second = LineOf("Second")
    second.check._scripts.OnClick(second.check, "RightButton")
    Check("a right click on a line's check box opens TiboTipsMenu", TiboTipsMenu ~= nil and TiboTipsMenu:IsShown()
        and TiboTipsMenu == TiboTipsFrame.menu and TiboTipsMenu.title:GetText() == "Second")
    Check("the line's menu: always, the keys, never, Move up and Move down", Texts() == "Always show|Only while Ctrl"
        .. " is held|Only while Alt is held|Only while Shift is held|Only the left or the right key:|Left Ctrl|"
        .. "Right Ctrl|Left Alt|Right Alt|Left Shift|Right Shift|Never show|Move up|Move down", Texts())
    local pick = MenuRow("Only while Ctrl is held")
    pick._scripts.OnClick(pick)
    Check("picking Ctrl: the line's rule CTRL, the menu closed", NS.LineRule("AddonLined", "Second") == "CTRL"
        and not TiboTipsMenu:IsShown())
    Check("and the line drawn behind it: its badge", LineOf("Second").badge:IsShown()
        and LineOf("Second").badge.text:GetText() == "Ctrl")
    local firstRow = LineOf("First")
    firstRow.check._scripts.OnClick(firstRow.check, "RightButton")
    Check("the first line's menu: Move up disabled, Move down not", MenuRow("Move up").item.disabled
        and not MenuRow("Move down").item.disabled)
    pick = MenuRow("Move down")
    pick._scripts.OnClick(pick)
    Check("Move down: the line order stored", table.concat(NS.LineOrder("AddonLined"), ",") == "Second,First,Third",
        table.concat(NS.LineOrder("AddonLined"), ","))
    local order = {}
    for _, row in ipairs((Breakdown())) do
        if row.block and row.block.owner == "AddonLined" then
            order[#order + 1] = row.left
        end
    end
    Check("Move down: the panel follows at once", table.concat(order, ",") == "Second,First,Third",
        table.concat(order, ","))
    Tab("Lines")
    local game = RowOf("AddonGame")
    game.row.switch._scripts.OnClick(game.row.switch, "RightButton")
    Check("the menu on a Game's own lines row: only always and never", TiboTipsMenu:IsShown()
        and Texts() == "Always show|Never show", Texts())
    TiboTipsMenu.rows[1]._scripts.OnClick(TiboTipsMenu.rows[1]) -- (Always show)
    Tab("Item")

    -- The options panel's check boxes.
    local function Option(label)
        for _, frame in ipairs(frames) do
            if frame.label and frame.SetOn and frame.label:GetText() == label then
                return frame
            end
        end
    end
    TiboTipsFrame.options._scripts.OnClick(TiboTipsFrame.options, "LeftButton")
    Check("Options: the panel shows", TiboTipsFrame.side:IsShown())
    for _, case in ipairs({ { "Hide repeated lines", "duplicates", false }, { "Merge blank lines", "blanks", false },
        { "Show a hint for lines behind a key", "hint", true } }) do
        local check = Option(case[1])
        Check("Options: " .. case[1] .. " shows the option", check and check.on == case[3])
        if check then
            check._scripts.OnClick(check, "LeftButton")
            Check("Options: " .. case[1] .. " sets it", NS.Tidy(case[2]) == not case[3] and check.on == not case[3])
        end
    end
    local map = Option("Minimap button")
    Check("Options: the minimap's box shows it shown", map and map.on and NS.MinimapShown())
    if map then
        map._scripts.OnClick(map, "LeftButton")
        Check("Options: the minimap's box hides the button", not NS.MinimapShown() and not map.on
            and not TiboTipsMinimapButton:IsShown())
        map._scripts.OnClick(map, "LeftButton")
        Check("Options: and shows it again", NS.MinimapShown() and map.on and TiboTipsMinimapButton:IsShown())
    end
    TiboTipsFrame.options._scripts.OnClick(TiboTipsFrame.options, "LeftButton")

    -- The report: the key rules, both orders, the tidy options; the summary's keys.
    NS.SetRule("AddonKeyed", 0, "SHIFT")
    NS.SetRule("AddonKeyed", nil, nil)
    NS.SetRule("AddonKeyed", 0, "SHIFT")
    NS.SetOwnerOrder({ "AddonLined", "AddonKeyed" })
    Slash("")
    Check("the summary: a kind's key and a line's key", TiboTipsFrame.summary:GetText():find("  ·  2 behind a key$"),
        TiboTipsFrame.summary:GetText())
    local report = Report()
    Check("the report: an addon's kind behind a key", report:find("\nBehind a key: AddonKeyed, Item, only while"
        .. " Shift is held.\n", 1, true), report)
    Check("the report: a line behind a key", report:find("\nBehind a key: AddonLined, the line \"Second\", only"
        .. " while Ctrl is held.\n", 1, true))
    Check("the report: the addons' order", report:find("\nAddons' order in tooltips: AddonLined, AddonKeyed.\n", 1,
        true))
    Check("the report: an addon's line order", report:find("\nOrder of AddonLined's lines: Second | First | Third.\n",
        1, true))
    Check("the report: the tidy options", report:find("\nHide repeated lines: on.\nMerge blank lines: on.\nHint for"
        .. " lines behind a key: off.$"), report:sub(-120))
    NS.SetRule("AddonKeyed", 0, nil)
    NS.SetLineRule("AddonLined", "Second", nil)
    NS.SetOwnerOrder({})
    NS.SetLineOrder("AddonLined", {})
    Check("the report with none: no rule waits, as they come", Report():find("\nNo rule waits for a key.\nAddons'"
        .. " order in tooltips: as they come.\n", 1, true))
    TiboTipsFrame:Hide()
    TiboTipsFrame._scripts.OnHide(TiboTipsFrame)
    GameTooltip = keep
end
WindowCases()

-- In Spanish -------------------------------------------------------------------

local Locale = GetLocale
GetLocale = function() return "esES" end
Load(Processor(), AddOns({ { "TiboKit", true }, { "!TiboTips", true } }), { off = { AddonAlpha = true } })
STACK = Stack(Frame("AddonAlpha", "Tips.lua"))
TooltipDataProcessor.AddTooltipPostCall(0, function() end)
said = Slash("on addonalpha")
Check("Spanish: what changed", said == "AddonAlpha queda activado desde el próximo tooltip.", said)
Check("Spanish: a row", Rows()[1] and Rows()[1].detail == "Aún no se ha señalado nada", Rows()[1] and Rows()[1].detail)
Check("Spanish: a tab", TiboTipsFrame.tabs.Item.text:GetText() == "Objetos · 1", TiboTipsFrame.tabs.Item.text:GetText())
Check("Spanish: the summary", TiboTipsFrame.summary:GetText() == "1 addon añade a tus tooltips",
    TiboTipsFrame.summary:GetText())
Check("Spanish: the panel", TiboTipsFrame.message:GetText() == "Pasa el ratón por un objeto con esta ventana abierta y"
    .. " aparecerá aquí.", TiboTipsFrame.message:GetText())
Check("Spanish: the check box", TiboTipsFrame.labels.label:GetText() == "Firmar las líneas de cada addon",
    TiboTipsFrame.labels.label:GetText())
Check("Spanish: the hint", Slash("") == "Los cambios se aplican desde el próximo tooltip.", Slash(""))
said = Report()
Check("Spanish: the report", said:find("^AddonAlpha, activado, funciones registradas: 1 %(TooltipPostCall%(0%)%)%.\n")
    and said:find("\nRegistros del juego, sin tocar: 0.\n", 1, true)
    and said:find("\nAddTooltipPostCall: envuelta\n", 1, true)
    and said:find("\nAddons cargados antes que este: TiboKit.\n", 1, true), said)
said = Slash("minimap")
Check("Spanish: the minimap command", said == "El botón del minimapa queda oculto: /tibotips minimap lo vuelve a"
    .. " mostrar.", said)
Check("Spanish: how to copy", TiboTipsReportFrame.help:GetText():find("pulsa Ctrl+C", 1, true),
    TiboTipsReportFrame.help:GetText())
GetLocale = Locale

Check("nothing reaches the chat", #chat == 0, chat[1])

say(("%d cases, %d failed"):format(cases, failed))
os.exit(failed == 0 and 0 or 1)

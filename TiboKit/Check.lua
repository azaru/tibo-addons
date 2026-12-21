-- TiboKit's /tibo check: asks the game what the offline checks can only
-- infer, and keeps the answers for tools/check.sh to compare
-- (tools/methods_check.lua): which methods the game's widgets have, whether
-- the events the kit registers under pcall exist, and how a kit window is
-- placed and scaled. It moves, shows and saves no window of the player's;
-- /reload writes the answers to disk.
--
-- Account-wide, in TiboKitDB (the kit's SavedVariables; its other keys are
-- Theme.lua's, Window.lua's and Rested.lua's), replaced on every run:
--   check.build = GetBuildInfo()'s answers joined with ", ", or "error: ..."
--   check.at = time() of the run
--   check.objects[i] = { label, type, live, meta, index, methods, levels,
--     count, own, ownError, error }, one per widget: `label` which ("Frame",
--     "Button", "CheckButton", "EditBox", "ScrollFrame", "Slider",
--     "Cooldown", "Texture", "FontString", "GameTooltip", "Minimap", "the
--     game's GameTooltip"), `type` its GetObjectType(), `live` true for the
--     game's own Minimap and GameTooltip, and for the fresh tooltip's record
--     when CreateFrame makes none; `meta` the type() of
--     getmetatable(widget), `index` that of its __index; when that is a
--     table, `methods` the sorted names of the functions in it and in the
--     tables it chains to (getmetatable(index).__index while a table),
--     `levels` how many tables were read, `count` how many names; `own` the
--     sorted names of the functions stored on the widget itself, empty when
--     none (a template's mixin may put its functions there; on a live
--     widget, another addon may have), `ownError` why they could not be
--     read; `error` what stopped the probe.
--   check.events[i] = { name, registered, answer, error, valid, validError }:
--     RegisterEvent(name) under pcall on a spare frame, then unregistered,
--     for each event the kit registers under pcall (Window.lua, Rested.lua)
--     and last a made-up one, TIBOKIT_NO_SUCH_EVENT: `registered` whether it
--     raised no error, `answer` what it returned, `error` the error; `valid`
--     C_EventUtils.IsEventValid(name) where that exists, `validError` its
--     error. When the made-up one registers too, registering proves nothing.
--   check.window = { numPoints, point, relativeTo, relativePoint, x, y,
--     scale, effectiveScale, screenScale, ownStop, dragStop }: a kit window
--     (Kit.Shell, TiboKitCheckWindow) never shown: GetNumPoints(),
--     GetPoint(1) with `relativeTo` "UIParent", "nil" or the frame's name
--     ("unnamed" without one), GetScale(), GetEffectiveScale() and
--     UIParent's (`screenScale`);
--     `ownStop` whether the frame's own StopMovingOrSizing (the kit's)
--     differs from its metatable's, `dragStop` whether
--     GetScript("OnDragStop") answers one.
--   A part that failed as a whole is { error = ... }; a nil answer leaves
--   its key out.
-- Not tested in game. That `pairs` lists a widget's __index table, and
-- whether that holds inherited methods or chains to another table, is not
-- known: other addons for this client only read it by name (Poncho-2.0,
-- LibTime-1.0). Nor is what `pairs` finds on a widget itself.
-- License: GPL-3.0-or-later.
local Kit = TiboKit
local L = select(2, ...).L

-- The frame types the Tibo addons make (a Frame first), and CheckButton,
-- whose GetChecked and SetChecked are on the offline checks' list.
local FRAME_TYPES = { "Button", "CheckButton", "EditBox", "ScrollFrame", "Slider", "Cooldown" }
-- The events the kit registers under pcall (Window.lua, Rested.lua), then
-- one no client has.
local EVENTS = { "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED", "PLAYER_ENTERING_WORLD", "PLAYER_UPDATE_RESTING",
    "UPDATE_EXHAUSTION", "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "TRAIT_CONFIG_UPDATED", "TRAIT_NODE_CHANGED",
    "TIBOKIT_NO_SUCH_EVENT" }

-- Made at the first run and kept: a frame cannot be destroyed.
local probes, spare, window

-- An error as text without the file and line in front, for chat.
local function Short(err)
    return (tostring(err):gsub("^[^:]*:%d+: ", ""))
end

-- The widgets whose methods are listed: { label, object, live } or
-- { label, error }. Every frame is a child of the first, which is hidden,
-- so none shows: a bare EditBox may take the keyboard as it shows (not
-- tested in game).
local function Probes()
    if probes then
        return probes
    end
    probes = {}
    local holder
    local function Add(label, make)
        local ok, object, live = pcall(make)
        probes[#probes + 1] = ok and { label = label, object = object, live = live }
            or { label = label, error = tostring(object) }
    end
    Add("Frame", function()
        holder = CreateFrame("Frame")
        holder:Hide()
        return holder
    end)
    for _, kind in ipairs(FRAME_TYPES) do
        Add(kind, function()
            -- Not inlined: assert also returns its message, which CreateFrame
            -- would take as a template.
            local parent = assert(holder, "no Frame")
            local frame = CreateFrame(kind, nil, parent)
            if frame.SetAutoFocus then
                frame:SetAutoFocus(false) -- (an EditBox's)
            end
            return frame
        end)
    end
    Add("Texture", function() return assert(holder, "no Frame"):CreateTexture() end)
    Add("FontString", function() return assert(holder, "no Frame"):CreateFontString() end)
    Add("GameTooltip", function()
        local ok, tooltip = pcall(CreateFrame, "GameTooltip", nil, holder)
        if ok and tooltip then
            return tooltip
        end
        return assert(GameTooltip, "no GameTooltip"), true
    end)
    return probes
end

-- The sorted names of the functions in `index`, a metatable's __index
-- table, and in the tables it chains to; and how many tables were read.
-- Not tested in game: that pairs lists a widget's __index.
local function Methods(index)
    local names, found, seen, levels = {}, {}, {}, 0
    while type(index) == "table" and not seen[index] do
        seen[index] = true
        levels = levels + 1
        for name, value in pairs(index) do
            if type(name) == "string" and type(value) == "function" and not found[name] then
                found[name] = true
                names[#names + 1] = name
            end
        end
        local meta = getmetatable(index)
        index = type(meta) == "table" and rawget(meta, "__index") or nil
    end
    table.sort(names)
    return names, levels
end

-- The sorted names of the functions stored on `object` itself, which its
-- metatable's __index never answers for. Not tested in game.
local function Own(object)
    local names = {}
    for name, value in pairs(object) do
        if type(name) == "string" and type(value) == "function" then
            names[#names + 1] = name
        end
    end
    table.sort(names)
    return names
end

-- The record of `object`, one of check.objects.
local function Describe(label, object, live)
    local record = { label = label, live = live }
    if object ~= nil then
        local read, own = pcall(Own, object)
        if read then
            record.own = own
        else
            record.ownError = tostring(own)
        end
    end
    local ok, err = pcall(function()
        assert(object, "no " .. label)
        local meta = getmetatable(object)
        record.meta = type(meta)
        if type(meta) == "table" then
            local index = rawget(meta, "__index")
            record.index = type(index)
            if type(index) == "table" then
                record.methods, record.levels = Methods(index)
                record.count = #record.methods
            end
        end
        record.type = object:GetObjectType()
    end)
    if not ok then
        record.error = tostring(err)
    end
    return record
end

local function ProbeObjects()
    local list = {}
    for _, probe in ipairs(Probes()) do
        list[#list + 1] = probe.error and { label = probe.label, error = probe.error }
            or Describe(probe.label, probe.object, probe.live)
    end
    list[#list + 1] = Describe("Minimap", Minimap, true)
    -- Last: tools/check_test.lua reads the records above by their place.
    -- The fresh tooltip, made without a template, lacks what a template may
    -- copy onto this one.
    list[#list + 1] = Describe("the game's GameTooltip", GameTooltip, true)
    return list
end

local function ProbeEvents()
    spare = spare or CreateFrame("Frame")
    local list = {}
    for _, event in ipairs(EVENTS) do
        local record = { name = event }
        local ok, answer = pcall(spare.RegisterEvent, spare, event)
        record.registered = ok
        if ok then
            record.answer = answer
        else
            record.error = tostring(answer)
        end
        pcall(spare.UnregisterEvent, spare, event)
        if C_EventUtils and C_EventUtils.IsEventValid then
            local asked, valid = pcall(C_EventUtils.IsEventValid, event)
            if asked then
                record.valid = valid
            else
                record.validError = tostring(valid)
            end
        end
        list[#list + 1] = record
    end
    return list
end

-- A kit window made as addons make theirs, resizable on both axes. Only a
-- drag or frame:StopMovingOrSizing() saves its place, and neither is done
-- here; nor is its grip used.
local function ProbeWindow()
    window = window or Kit.Shell("TiboKitCheckWindow", { width = 400, height = 300, title = "TiboKit check",
        icon = "Interface\\Icons\\INV_Misc_QuestionMark",
        resize = { minWidth = 300, minHeight = 200, maxWidth = 4000, maxHeight = 4000 } })
    local point, relativeTo, relativePoint, x, y = window:GetPoint(1)
    local meta = getmetatable(window)
    local index = type(meta) == "table" and rawget(meta, "__index") or nil
    local stop
    if type(index) == "table" then
        stop = index.StopMovingOrSizing
    elseif type(index) == "function" then
        stop = index(window, "StopMovingOrSizing")
    end
    local own = rawget(window, "StopMovingOrSizing")
    return {
        numPoints = window:GetNumPoints(),
        point = point,
        relativeTo = relativeTo == nil and "nil" or relativeTo == UIParent and "UIParent"
            or relativeTo:GetName() or "unnamed",
        relativePoint = relativePoint,
        x = x,
        y = y,
        scale = window:GetScale(),
        effectiveScale = window:GetEffectiveScale(),
        screenScale = UIParent:GetEffectiveScale(),
        ownStop = own ~= nil and own ~= stop,
        dragStop = window:GetScript("OnDragStop") ~= nil,
    }
end

local function Part(probe)
    local ok, result = pcall(probe)
    return ok and result or { error = tostring(result) }
end

-- Why the methods of `record`, one of check.objects, were not listed.
local function NotListed(record)
    if record.error then
        return Short(record.error)
    elseif record.meta ~= "table" then
        return "metatable " .. tostring(record.meta)
    end
    return "__index " .. tostring(record.index)
end

local function Run()
    local check = { at = time() }
    local ok, version, build, date, interface = pcall(GetBuildInfo)
    check.build = ok and table.concat({ tostring(version), tostring(build), tostring(date), tostring(interface) }, ", ")
        or "error: " .. tostring(version)
    check.objects = Part(ProbeObjects)
    check.events = Part(ProbeEvents)
    check.window = Part(ProbeWindow)
    TiboKitDB = type(TiboKitDB) == "table" and TiboKitDB or {}
    TiboKitDB.check = check

    local names, count, listed, failed = {}, 0, 0, {}
    for _, record in ipairs(check.objects) do
        if record.methods then
            listed = listed + 1
            for _, name in ipairs(record.methods) do
                if not names[name] then
                    names[name] = true
                    count = count + 1
                end
            end
        else
            failed[#failed + 1] = record.label .. " (" .. NotListed(record) .. ")"
        end
    end
    for _, part in ipairs({ "objects", "events", "window" }) do
        if check[part].error then
            failed[#failed + 1] = part .. " (" .. Short(check[part].error) .. ")"
        end
    end
    print(L["TiboKit: /tibo check recorded %d widget methods from %d of %d widgets; failed: %s"]:format(count, listed,
        #check.objects, #failed > 0 and table.concat(failed, ", ") or L["none"]))
    print(L["TiboKit: /reload writes it to disk, where tools/check.sh reads it."])
end

Kit.AddCommand("check", "",
    function() return L["records the game's widget methods and how it places a window, for the offline checks; /reload"
        .. " to save"] end,
    Run)

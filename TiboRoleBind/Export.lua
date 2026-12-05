-- Template export/import as a single line of text.
-- License: GPL-3.0-or-later.
--
-- Format: "TiboRoleBind1" followed by one token per template entry, separated by
-- spaces:   <role>[@<target>][#<rank>]=k:<WoW key>   or   <role>[@<target>][#<rank>]=m:[<MOD>-]<mouse button id>
-- Example:  TiboRoleBind1 interrupt=m:WHEEL_UP interrupt@focus=m:SHIFT-WHEEL_UP
local _, ns = ...

local HEADER = "TiboRoleBind1"
local TARGETS = { player = true, focus = true, mouseover = true }
local MODS = { ["SHIFT-"] = true, ["CTRL-"] = true, ["ALT-"] = true, ["META-"] = true }
-- Keys a shared layout may never take: the player could not click, chat or
-- close a window until TiboRoleBind was turned off.
local FORBIDDEN = { BUTTON1 = true, BUTTON2 = true, ENTER = true, ESCAPE = true,
    LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true }

-- A WoW key name: modifiers in the game's order, then one upper-case key.
local function IsKeyName(value)
    local base = value:gsub("^ALT%-", ""):gsub("^CTRL%-", ""):gsub("^SHIFT%-", ""):gsub("^META%-", "")
    return base ~= "" and base == base:upper() and not FORBIDDEN[base]
        and (#base == 1 or not base:find("-", 1, true))
end

-- Writes what this character uses: the account template plus its differences.
function ns.ExportTemplate()
    local tokens = { HEADER }
    for _, entry in ipairs(ns.Template()) do
        local slot = entry.key and ("k:" .. entry.key) or ("m:" .. (entry.mod or "") .. entry.mouse)
        tokens[#tokens + 1] = entry.role .. (entry.target and ("@" .. entry.target) or "")
            .. (entry.rank and ("#" .. entry.rank) or "") .. "=" .. slot
    end
    return table.concat(tokens, " ")
end

-- Imported text is untrusted: it is parsed with patterns, never executed.
local function ParseToken(token)
    local role, target, rank, kind, value = token:match("^([%w_]+)@?(%a*)#?(%d*)=([km]):(.+)$")
    if not role or not ns.ROLE_SET[role] then
        return nil
    end
    local entry = { role = role, rank = tonumber(rank) }
    if entry.rank and (entry.rank < 1 or entry.rank > 99) then
        return nil
    end
    if target ~= "" then
        if not TARGETS[target] then
            return nil
        end
        entry.target = target
    end
    if kind == "k" then
        if not IsKeyName(value) then
            return nil
        end
        entry.key = value
    else
        local mod, id = value:match("^(%u+%-)([%w_]+)$")
        if mod then
            if not MODS[mod] then
                return nil
            end
            entry.mod = mod
        else
            id = value:match("^[%w_]+$")
        end
        if not id then
            return nil
        end
        entry.mouse = id
    end
    return entry
end

-- Replaces the whole account template (this character's own differences stay
-- on top; their count is the second result), or changes nothing and returns
-- nil, reason.
function ns.ImportTemplate(text)
    local template, seen = {}, {}
    local first = true
    for token in text:gmatch("%S+") do
        if first then
            if token ~= HEADER then
                return nil, "the text must start with " .. HEADER
            end
            first = false
        else
            local entry = ParseToken(token)
            if not entry then
                return nil, "cannot read \"" .. token .. "\""
            end
            -- One entry per key; a button missing on the active mouse is kept.
            local slot = ns.ResolvedKey(entry) or ("m:" .. (entry.mod or "") .. entry.mouse)
            if seen[slot] then
                return nil, "two entries use " .. slot
            end
            seen[slot] = true
            template[#template + 1] = entry
        end
    end
    if #template == 0 then
        return nil, "the text has no entries"
    end
    ns.SetAccountTemplate(template)
    ns.RequestApply()
    return #template, ns.CharDiffCount()
end

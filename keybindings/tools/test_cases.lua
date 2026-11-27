-- Test cases, run after the game mock with the addon loaded (`ns` is the
-- addon's private table). Returns the number of failed checks.
-- License: GPL-3.0-or-later.
local CLASS, LOCALE = arg[3], arg[2]
local failures = 0
local function Check(ok, what)
    if not ok then
        failures = failures + 1
        io.write("FAIL ", CLASS, " ", LOCALE, ": ", what, "\n")
    end
end

local data = RoleBindClassData[CLASS]
local api = RoleBind.API.v1

-- Class table: every candidate names a listed spell with a numeric ID.
do
    for key, spell in pairs(data.spells) do
        Check(type(spell.id) == "number", "spell " .. key .. " has no numeric id")
    end
    for role, candidates in pairs(data.roles) do
        Check(ns.ROLE_SET[role], "unknown role " .. role)
        for _, candidate in ipairs(candidates) do
            local options = type(candidate) == "table" and candidate or { spell = candidate }
            Check(data.spells[options.spell], role .. " lists the missing spell " .. tostring(options.spell))
            local first = options.first
            for _, key in ipairs(type(first) == "table" and first or { first }) do
                Check(data.spells[key], role .. " casts the missing spell " .. tostring(key) .. " first")
            end
            Check(not options.spec or (data.specs and data.specs[options.spec]), role .. " names a tree the class lacks")
        end
    end
    Check(data.specs and #data.specs == 3, "the class has no three talent trees")
end

-- Plan: one row per template entry, and macros within the game's limit.
do
    local rows = ns.Plan()
    Check(#rows == #ns.Template(), "the plan has " .. #rows .. " rows for " .. #ns.Template() .. " entries")
    for _, row in ipairs(rows) do
        if row.action then
            local text = ns.MacroText(row.action)
            Check(type(text) == "string" and #text > 0 and #text <= 255,
                "macro of " .. row.entry.role .. " is " .. #tostring(text) .. " characters")
        end
    end
end

-- Roles: the pet roles only for the classes with a pet, valid for everyone.
do
    local pet = CLASS == "HUNTER" or CLASS == "WARLOCK"
    Check(#ns.ROLES == (pet and 36 or 34), #ns.ROLES .. " roles listed")
    Check(ns.ROLE_SET.pet_attack and ns.ROLE_SET.pet_back, "pet roles are not valid roles")
    Check((ns.ResolveRole("pet_attack") ~= nil) == pet, "pet_attack resolves on the wrong class")
    for _, role in ipairs(ns.ROLES) do
        Check(ns.L["role." .. role] ~= "role." .. role, "no name for role " .. role)
        Check(ns.L["desc." .. role] ~= "desc." .. role, "no description for role " .. role)
    end
end

-- Languages: every translation has every Spanish key, with the same
-- placeholders.
do
    local function Placeholders(text)
        local found = {}
        for item in text:gmatch("%%[sd]") do
            found[#found + 1] = item
        end
        table.sort(found)
        return table.concat(found)
    end
    for code, texts in pairs(ns.LOCALES) do
        if code ~= "enUS" and code ~= "esES" then
            for key, spanish in pairs(ns.LOCALES.esES) do
                Check(texts[key] ~= nil, code .. " lacks \"" .. key .. "\"")
                Check(not texts[key] or Placeholders(texts[key]) == Placeholders(spanish),
                    code .. " changes the placeholders of \"" .. key .. "\"")
            end
        end
    end
end

-- Share: an exported layout imports back to the same layout.
do
    local text = ns.ExportTemplate()
    local count = ns.ImportTemplate(text)
    Check(count == #ns.Template(), "import read " .. tostring(count) .. " entries")
    Check(ns.ExportTemplate() == text, "export changed after importing it back")
    Check(ns.ImportTemplate("RoleBind1 nonsense=k:Q") == nil, "import accepted an unknown role")
    for _, bad in ipairs({ "k:BUTTON1", "k:ENTER", "k:SHIFT-ESCAPE", "k:q", "k:SHIFT-CTRL-Q", "k:" }) do
        Check(ns.ImportTemplate("RoleBind1 builder=" .. bad) == nil, "import accepted the key " .. bad)
    end
    Check(ns.ImportTemplate("RoleBind1 builder=k:ALT-CTRL-SHIFT-F10") == 1, "import refused a valid key")
    ns.ImportTemplate(text)
end

-- Keyboards: an untouched default layout follows the keyboard.
do
    local function KeyOf(role)
        for _, entry in ipairs(RoleBindDB.template) do
            if entry.role == role and entry.key then
                return entry.key
            end
        end
    end
    ns.ResetTemplate()
    ns.SetKeyboard("FR_AZERTY")
    Check(KeyOf("opener") == "A" and KeyOf("extra_6") == "W", "AZERTY default did not move Q and Z")
    ns.SetKeyboard("DE_QWERTZ")
    Check(KeyOf("opener") == "Q" and KeyOf("extra_6") == "Y", "QWERTZ default did not move Z")
    ns.SetKeyboard("US_ANSI")
    Check(KeyOf("opener") == "Q" and KeyOf("extra_6") == "Z", "QWERTY default did not come back")
    RoleBindDB.template[#RoleBindDB.template + 1] = { role = "utility", key = "H" }
    ns.SetKeyboard("FR_AZERTY")
    Check(KeyOf("opener") == "Q", "an edited layout was replaced on a keyboard switch")
    ns.SetKeyboard("US_ANSI")
    ns.ResetTemplate()
end

-- Public API.
do
    Check(#api.GetRoles("test") == #ns.ROLES, "API GetRoles")
    Check(not pcall(api.GetRoles, ""), "API accepted an empty caller")
    local action = api.GetRoleAction("test", "builder")
    Check(action and action.spells[1], "API GetRoleAction(builder)")
    local keys = api.GetKeysForRole("test", "builder")
    Check(keys[1] and keys[1].key == "BUTTON4" and keys[1].label == "M4", "API GetKeysForRole(builder)")
    Check(action and api.GetKeysForSpell("test", action.spells[1])[1], "API GetKeysForSpell")
    local changed, pressed = 0, nil
    api.RegisterCallback("test", "PLAN_CHANGED", function() changed = changed + 1 end)
    api.RegisterCallback("test", "KEY_PRESSED", function(key) pressed = key end)
    api.RegisterCallback("broken", "PLAN_CHANGED", function() error("boom") end)
    ns.ApplyBindings()
    ns.ApplyBindings()
    ns.FlashKey("BUTTON4")
    Check(changed == 2 and pressed == "BUTTON4", "API events")
    api.UnregisterCallback("test", "PLAN_CHANGED")
    ns.ApplyBindings()
    Check(changed == 2, "API unregister")
    Check(pcall(api.SetHint, "test", action and action.spells[1], 1, 0, 1) and pcall(api.ClearHint, "test"), "API hints")
end

-- Tree-dependent keys.
if CLASS == "MAGE" then
    RoleBindCharDB.spec = 2
    local fire = ns.ResolveRole("builder").clauses[1].id
    RoleBindCharDB.spec = 3
    local frost = ns.ResolveRole("builder").clauses[1].id
    RoleBindCharDB.spec = nil
    Check(fire == data.spells.FIREBALL.id and frost ~= fire, "mage builder does not follow the tree")
elseif CLASS == "PALADIN" then
    local finisher = ns.ResolveRole("finisher").clauses[1]
    Check(finisher.id == data.spells.HAMMER_OF_WRATH.id and finisher.first, "paladin finisher")
    local chained = ns.ResolveRole("builder").clauses[1].first
    Check(chained and chained[1] and chained[2], "paladin builder does not chain both Judgements")
    -- Outside Protection the slot is empty, or holds a moved racial.
    local function OnFree2()
        local action = ns.ResolveRole("extra_2")
        return action and action.id or (action and action.clauses and action.clauses[1].id)
    end
    RoleBindCharDB.spec = 2
    Check(OnFree2() == data.spells.RIGHTEOUS_FURY.id, "Righteous Fury missing for Protection")
    local function Seal()
        local action = ns.ResolveRole("maintain_buff")
        return action and action.id or (action and action.clauses and action.clauses[1].id)
    end
    Check(Seal() == data.spells.SEAL_OF_FURY.id, "Protection does not get Seal of Fury")
    RoleBindCharDB.spec = 3
    Check(OnFree2() ~= data.spells.RIGHTEOUS_FURY.id, "Righteous Fury bound outside Protection")
    Check(Seal() == data.spells.SEAL_OF_COMMAND.id, "Retribution does not get Seal of Command")
    RoleBindCharDB.spec = nil
end

-- Keys that follow the tree: the tagged tree gets its spell, and with no
-- tree known the key casts what it did before the tags.
do
    local CASES = {
        MAGE = { { 1, "extra_2", "ARCANE_MISSILES", "ICE_LANCE" }, { 3, "extra_3", "CONE_OF_COLD", "ARCANE_WRATH" } },
        PRIEST = { { 3, "cd_offensive", "INNER_FOCUS", "POWER_INFUSION" } },
        SHAMAN = { { 2, "extra_1", "ROCKBITER_WEAPON", "WINDFURY_WEAPON" },
            { 1, "extra_6", "MANA_SPRING_TOTEM", "HEALING_STREAM_TOTEM" } },
        WARLOCK = { { 1, "builder", "SHADOW_BOLT", "INCINERATE" }, { 1, "extra_2", "SIPHON_LIFE", "CONFLAGRATE" } },
        DRUID = { { 1, "utility", "MOONKIN_FORM", "DIRE_BEAR_FORM" } },
    }
    local function Cast(role)
        local action = ns.ResolveRole(role)
        return action and (action.id or (action.clauses and action.clauses[1].id))
    end
    for _, case in ipairs(CASES[CLASS] or {}) do
        local spec, role, tagged, plain = case[1], case[2], case[3], case[4]
        Check(Cast(role) == data.spells[plain].id, role .. " changed with no tree known")
        RoleBindCharDB.spec = spec
        Check(Cast(role) == data.spells[tagged].id, role .. " does not follow tree " .. spec)
        RoleBindCharDB.spec = nil
    end
end

-- Chaining off: no key casts a second spell first, and the spells that rode
-- along get a key of their own.
if CLASS == "PALADIN" then
    local function Id(role)
        local action = ns.ResolveRole(role)
        return action and (action.id or (action.clauses and action.clauses[1].id))
    end
    Check(Id("cd_offensive") ~= data.spells.SWIFT_JUDGEMENT.id, "Swift Judgement has its own key while chained")
    RoleBindDB.noChain = true
    Check(not ns.ResolveRole("builder").clauses[1].first, "the builder still chains with chaining off")
    Check(Id("finisher") == data.spells.JUDGEMENT.id and Id("cd_offensive") == data.spells.SWIFT_JUDGEMENT.id
        and Id("extra_7") == data.spells.HAMMER_OF_WRATH.id, "chained spells have no key of their own with chaining off")
    RoleBindDB.noChain = nil
end

-- Free slots 7 to 15 (the Shift layer) are roles.
do
    for index = 7, 15 do
        local role = "extra_" .. index
        Check(ns.ROLE_SET[role], role .. " is not a role")
    end
end

-- A recommended spell that only has a key on the Shift layer: the overlay
-- shows that bind and lights the Shift cell; a spell with a plain key does not.
if CLASS == "WARRIOR" then
    local shifted = api.GetRoleAction("test", "extra_8").spells[1] -- Sweeping Strikes, Shift+R
    local plain = api.GetRoleAction("test", "builder").spells[1]
    api.SetHint("test", shifted)
    Check(ns.HUDStatus():find("mods=SHIFT- lit=SHIFT-", 1, true), "a Shift-only recommendation does not light Shift")
    ns.SetHUDOption("hudHideMods", true)
    Check(ns.HUDStatus():find("mods=SHIFT%- lit=$"), "hidden modifier cells are still lit")
    ns.SetHUDOption("hudHideMods", nil)
    -- Each modifier cell is shown or hidden on its own; Cmd starts hidden
    -- off a Mac client.
    Check(ns.HUDModShown("ALT-") and not ns.HUDModShown("META-"), "default modifier cells")
    local icons = tonumber(ns.HUDStatus():match("icons=(%d+)"))
    ns.ToggleHUDMod("META-")
    Check(ns.HUDModShown("META-") and tonumber(ns.HUDStatus():match("icons=(%d+)")) == icons + 1, "Cmd cell not added")
    ns.ToggleHUDMod("SHIFT-")
    Check(ns.HUDStatus():find("mods=SHIFT%- lit=$"), "a hidden Shift cell is still lit")
    RoleBindDB.hudMods = nil
    ns.UpdateHUD(ns.Plan())
    api.SetHint("test", plain)
    Check(ns.HUDStatus():find("mods= lit=$"), "a plain recommendation lights a modifier")
    api.ClearHint("test")
end

-- A single key change can be undone, and undone again brings it back.
do
    local saved = RoleBindDB.template
    RoleBindDB.template = ns.DefaultTemplate()
    local slot = { key = "CTRL-H" }
    ns.SetSlot(slot, "builder")
    Check(ns.AccountEntry(slot) and ns.HasBackup(), "a key change keeps no undo")
    ns.RestoreTemplate()
    Check(ns.AccountEntry(slot) == nil, "undo did not remove the new key")
    ns.RestoreTemplate()
    Check(ns.AccountEntry(slot) ~= nil, "undo twice did not bring the key back")
    RoleBindDB.template = saved
end

-- The second layer moves to another modifier and back; the default
-- template follows it.
do
    local saved, diffs = RoleBindDB.template, RoleBindCharDB.keys
    RoleBindDB.template = ns.DefaultTemplate()
    RoleBindCharDB.keys = { ["k:SHIFT-G"] = { role = "extra_1", key = "SHIFT-G" } }
    table.insert(RoleBindDB.template, { role = "extra_1", key = "CTRL-G" })
    ns.SetLayerModifier("META-")
    Check(RoleBindDB.template[#RoleBindDB.template].key == "CTRL-G", "a key on another modifier moved with the layer")
    -- Undo brings the keys and the setting back together, both ways.
    ns.RestoreTemplate()
    Check(ns.LayerModifier() == "SHIFT-" and RoleBindDB.template[#RoleBindDB.template - 2].key == "SHIFT-X", "undo left the layer on Cmd")
    ns.RestoreTemplate()
    Check(ns.LayerModifier() == "META-", "redo left the layer on Shift")
    local meta, shift = 0, 0
    for _, entry in ipairs(RoleBindDB.template) do
        meta = meta + ((entry.key or ""):find("^META%-") and 1 or 0)
        shift = shift + ((entry.key or ""):find("^SHIFT%-") and 1 or 0)
    end
    Check(meta == 10 and shift == 0, "the Shift layer did not move to Cmd")
    Check(RoleBindCharDB.keys["k:META-G"] and not RoleBindCharDB.keys["k:SHIFT-G"], "a character's key did not follow the layer")
    Check(ns.DefaultTemplate()[#ns.DefaultTemplate() - 1].key == "META-X", "the default template ignores the layer modifier")
    OVERRIDES = {}
    ns.ApplyBindings()
    Check(next(OVERRIDES) and not OVERRIDES["SHIFT-Z"], "a Shift key is still bound after the move")
    local text = ns.ExportTemplate()
    Check(text:find("k:META-", 1, true) and ns.ImportTemplate(text), "a Cmd layout does not export and import")
    ns.SetLayerModifier("SHIFT-")
    Check(RoleBindDB.layerMod == nil and ns.DefaultTemplate()[#ns.DefaultTemplate() - 1].key == "SHIFT-X", "the layer did not come back to Shift")
    RoleBindDB.template, RoleBindCharDB.keys = saved, diffs
end

-- Shift + wheel zooms while a role sits on the wheel, unless the player put
-- a role there; without wheel roles nothing is bound.
do
    local saved = RoleBindDB.template
    OVERRIDES = {}
    ns.ApplyBindings()
    Check(OVERRIDES["SHIFT-MOUSEWHEELUP"] == "CAMERAZOOMIN" and OVERRIDES["SHIFT-MOUSEWHEELDOWN"] == "CAMERAZOOMOUT",
        "Shift + wheel does not zoom")
    -- The player's own game keybinds on Shift + wheel are left alone.
    OWN_KEYS["SHIFT-MOUSEWHEELUP"], OWN_KEYS["SHIFT-MOUSEWHEELDOWN"] = "CAMERAZOOMOUT", "CAMERAZOOMIN"
    OVERRIDES = {}
    ns.ApplyBindings()
    Check(OVERRIDES["SHIFT-MOUSEWHEELUP"] == nil and OVERRIDES["SHIFT-MOUSEWHEELDOWN"] == nil,
        "zoom overrides the player's own Shift + wheel keybinds")
    OWN_KEYS["SHIFT-MOUSEWHEELUP"], OWN_KEYS["SHIFT-MOUSEWHEELDOWN"] = nil, nil
    local own, bare = {}, {}
    for _, entry in ipairs(saved) do
        own[#own + 1] = entry
        if not (entry.mouse or ""):find("WHEEL_") then
            bare[#bare + 1] = entry
        end
    end
    own[#own + 1] = { role = "builder", mouse = "WHEEL_DOWN", mod = "SHIFT-" }
    ns.SetAccountTemplate(own)
    OVERRIDES = {}
    ns.ApplyBindings()
    Check(OVERRIDES["SHIFT-MOUSEWHEELDOWN"] == nil and OVERRIDES["SHIFT-MOUSEWHEELUP"] == "CAMERAZOOMIN",
        "zoom takes a Shift + wheel key the player uses")
    ns.SetAccountTemplate(bare)
    OVERRIDES = {}
    ns.ApplyBindings()
    Check(next(OVERRIDES) == nil, "zoom bound without wheel roles")
    ns.SetAccountTemplate(saved)
    ns.ApplyBindings()
end

-- Visuals tab: every overlay option applies without an error and keeps
-- the overlay alive.
do
    local options = { hudScale = 1.4, hudAlpha = 0.5, hudGap = 0, hudHideEmpty = true, hudHideTitle = true, hudHideMods = true,
        hudHideLabels = true, hudLabelSize = 14, hudNoFlash = true, hudHideNumbers = true, hudNoRange = true }
    for name, value in pairs(options) do
        Check(pcall(ns.SetHUDOption, name, value), "overlay option " .. name)
    end
    Check(pcall(ns.FlashKey, "BUTTON4") and ns.HUDStatus():find("shown=true", 1, true), "overlay with every option set")
    local narrow = tonumber(ns.HUDStatus():match("size (%d+)x"))
    ns.SetHUDOption("hudGap", 12)
    local wide = tonumber(ns.HUDStatus():match("size (%d+)x"))
    Check(narrow and wide and wide > narrow, "icon spacing does not change the overlay width")
    for name in pairs(options) do
        ns.SetHUDOption(name, nil)
    end
    -- Colours: a change is kept, no values puts the default back.
    local r = ns.HUDColor("Primary")
    ns.SetHUDColor("Primary", 1, 0, 1)
    Check(ns.HUDColor("Primary") == 1 and select(2, ns.HUDColor("Primary")) == 0, "overlay colour not kept")
    ns.SetHUDColor("Primary")
    Check(ns.HUDColor("Primary") == r, "overlay colour not reset")
    Check(pcall(ns.SetHUDColor, "flash", 0, 1, 0) and pcall(ns.SetHUDColor, "flash"), "flash colour")
    Check(pcall(ns.SetHUDOption, "hudGlowOffset", 6) and pcall(ns.SetHUDOption, "hudGlowOffset", nil), "highlight offset")
end

-- /rolebind check builds its report.
do
    InCombatLockdown = function() return false end
    Check(pcall(ns.ShowCheck) and RoleBindCheckFrame, "the check window failed")
    local report = RoleBindCheckFrame and RoleBindCheckFrame.box:GetText() or ""
    Check(report:find("class: " .. CLASS, 1, true) and not report:find("check failed", 1, true), "the check report failed")
end

return failures

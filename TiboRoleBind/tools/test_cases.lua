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

local data = TiboRoleBindClassData[CLASS]
local api = TiboRoleBind.API.v1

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
            for _, field in ipairs({ "first", "npcFirst" }) do
                local first = options[field]
                for _, key in ipairs(type(first) == "table" and first or { first }) do
                    Check(data.spells[key], role .. " casts the missing spell " .. tostring(key) .. " " .. field)
                end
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
        if row.action and not row.action.command then -- the zoom is a game command, not a macro
            local text = ns.MacroText(row.action)
            Check(type(text) == "string" and #text > 0 and #text <= 255,
                "macro of " .. row.entry.role .. " is " .. #tostring(text) .. " characters")
        end
    end
end

-- A healer's heals reach the group: the friend under the cursor, a friendly
-- target, then yourself; a key set to "player" stays a plain self-cast.
local HEAL_ROLE = { PRIEST = "self_heal_ooc", DRUID = "self_heal_ooc", SHAMAN = "self_heal_ooc", PALADIN = "defensive_minor" }
if HEAL_ROLE[CLASS] then
    local saved = TiboRoleBindDB.mouseover
    for _, row in ipairs(ns.Plan()) do
        if row.entry.role == HEAL_ROLE[CLASS] and row.action and not row.action.moved then
            TiboRoleBindDB.mouseover = true
            local text = ns.MacroText(row.action)
            Check(text:find("[@mouseover,help,nodead][help,nodead][@player]", 1, true), "the heal does not reach a friend: " .. text)
            TiboRoleBindDB.mouseover = false
            text = ns.MacroText(row.action)
            Check(text:find("[help,nodead][@player]", 1, true) and not text:find("@mouseover", 1, true),
                "the heal without mouseover casting is wrong: " .. text)
            for _, clause in ipairs(row.action.clauses or { row.action }) do
                clause.target = "player"
            end
            text = ns.MacroText(row.action)
            Check(text:find("[@player]", 1, true) and not text:find("help", 1, true), "a heal set to yourself is not a self-cast: " .. text)
        end
    end
    TiboRoleBindDB.mouseover = saved
end

-- Key target: focus is followed by the unit under the cursor, which casts on
-- that unit only, survives a share and then goes back to the default.
do
    local saved = TiboRoleBindDB.template
    TiboRoleBindDB.template = ns.DefaultTemplate()
    local slot = { mouse = "WHEEL_UP", mod = "CTRL-" }
    local function Entry()
        for _, entry in ipairs(TiboRoleBindDB.template) do
            if entry.mouse == slot.mouse and entry.mod == slot.mod then return entry end
        end
    end
    Check(Entry() and Entry().target == "focus", "the interrupt is not on focus by default")
    ns.CycleTarget(slot)
    Check(Entry().target == "mouseover", "focus is not followed by the unit under the cursor")
    for _, row in ipairs(ns.Plan()) do
        if row.entry == Entry() and row.action and not row.action.moved then -- a moved racial keeps its own target
            local text = ns.MacroText(row.action)
            Check(text:find("[@mouseover,exists", 1, true) and not text:find("[]", 1, true),
                "the mouseover macro falls back to something else: " .. text)
        end
    end
    local line = ns.ExportTemplate()
    Check(line:find("interrupt@mouseover=", 1, true) and ns.ImportTemplate(line), "a mouseover key does not survive a share")
    ns.CycleTarget(slot)
    Check(Entry().target == nil, "the unit under the cursor is not followed by the default")
    TiboRoleBindDB.template = saved
end

-- A spell the spellbook lists as learned later (greyed) is not known, even
-- when a lookup by its name answers.
do
    local book = C_SpellBook
    C_SpellBook = {
        FindSpellBookSlotForSpell = function() return 1, 0 end,
        GetSpellBookItemInfo = function() return { itemType = 2 } end,
    }
    local _, spell = next(data.spells)
    Check(ns.IsKnown(spell.id) == false, "a future spell counts as known")
    C_SpellBook.GetSpellBookItemInfo = function() return { itemType = 1 } end
    Check(ns.IsKnown(spell.id) == true, "a learned spell does not count as known")
    C_SpellBook = book
    -- Nor one the game teaches above your level, whatever the spellbook says.
    local level, learned = UnitLevel, C_Spell.GetSpellLevelLearned
    UnitLevel, C_Spell.GetSpellLevelLearned = function() return 10 end, function() return 20 end
    Check(spell.talent or ns.IsKnown(spell.id) == false, "a spell above your level counts as known")
    for _, other in pairs(data.spells) do
        if other.talent then
            Check(ns.IsKnown(other.id), "a talent is hidden by its level")
            break
        end
    end
    UnitLevel, C_Spell.GetSpellLevelLearned = level, learned
end

-- A racial known before any class spell sits where no class spell will ever
-- go, so learning one never moves it (the warrior fills every role).
do
    local racial = {}
    for _, ids in pairs(ns.RACIALS) do
        for _, id in ipairs(ids) do racial[id] = true end
    end
    local book, info = C_SpellBook, C_Spell.GetSpellInfo
    C_Spell.GetSpellInfo = function(x) return type(x) == "number" and info(x) or nil end
    for mine in pairs(racial) do -- one race at a time
        C_SpellBook = { FindSpellBookSlotForSpell = function(id) return id == mine and 1 or nil end }
        for _, row in ipairs(ns.Plan()) do
            if row.action and row.action.id == mine and CLASS ~= "WARRIOR" then
                Check(not ns.ClassFills(row.entry.role), "racial " .. mine .. " sits on " .. row.entry.role .. ", which a class spell will take")
            end
        end
    end
    C_SpellBook, C_Spell.GetSpellInfo = book, info
end

-- Rank on a key: the highest by default, then 1 up to one below the highest
-- known; the macro names the rank in the game's words, a share keeps it and
-- a new role on the key drops it.
do
    local saved = TiboRoleBindDB.template
    TiboRoleBindDB.template = ns.DefaultTemplate()
    local slot, row
    for _, candidate in ipairs(ns.Plan()) do
        if not slot and candidate.entry.key and ns.RankedSpell(candidate.action) then
            slot, row = { key = candidate.entry.key }, candidate
        end
    end
    Check(slot, "no key casts a spell to rank")
    if slot then
        local name = ns.RankedSpell(row.action).name
        SPELL_RANKS = { [name] = "Rank 3" }
        local function Rank()
            for _, other in ipairs(ns.Plan()) do
                if other.entry.key == slot.key then return other.entry.rank, ns.MacroText(other.action) end
            end
        end
        ns.CycleRank(slot, false, 3)
        local rank, text = Rank()
        Check(rank == 1 and text:find(name .. "(Rank 1)", 1, true), "rank 1 is not cast: " .. tostring(text))
        Check(ns.ExportTemplate():find("#1=k:" .. slot.key, 1, true), "the rank is not shared")
        Check(ns.ImportTemplate(ns.ExportTemplate()) and Rank() == 1, "a shared rank is not read back")
        ns.CycleRank(slot, false, 3)
        Check(Rank() == 2, "rank 2 does not follow rank 1")
        ns.CycleRank(slot, false, 3)
        rank, text = Rank()
        Check(rank == nil and not text:find("(Rank", 1, true), "the highest rank does not follow the one below it")
        ns.CycleRank(slot, false, 3)
        SPELL_RANKS = nil -- the rank is not known (or the spell has none): the plain cast
        rank, text = Rank()
        Check(rank == 1 and not text:find("(Rank", 1, true), "a rank is cast without a known rank")
        ns.SetSlot(slot, "utility")
        Check(Rank() == nil, "a new role keeps the old role's rank")
    end
    TiboRoleBindDB.template = saved
end

-- Roles: the pet roles only for the classes with a pet, valid for everyone.
do
    local pet = CLASS == "HUNTER" or CLASS == "WARLOCK"
    Check(#ns.ROLES == (pet and 38 or 36), #ns.ROLES .. " roles listed")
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
    Check(ns.ImportTemplate("TiboRoleBind1 nonsense=k:Q") == nil, "import accepted an unknown role")
    for _, bad in ipairs({ "k:BUTTON1", "k:ENTER", "k:SHIFT-ESCAPE", "k:q", "k:SHIFT-CTRL-Q", "k:" }) do
        Check(ns.ImportTemplate("TiboRoleBind1 builder=" .. bad) == nil, "import accepted the key " .. bad)
    end
    Check(ns.ImportTemplate("TiboRoleBind1 builder=k:ALT-CTRL-SHIFT-F10") == 1, "import refused a valid key")
    ns.ImportTemplate(text)
end

-- Keyboards: an untouched default layout follows the keyboard.
do
    local function KeyOf(role)
        for _, entry in ipairs(TiboRoleBindDB.template) do
            if entry.role == role and entry.key then
                return entry.key
            end
        end
    end
    ns.ResetTemplate()
    ns.SetKeyboard("FR_AZERTY")
    Check(KeyOf("opener") == "A" and KeyOf("extra_8") == "W", "AZERTY default did not move Q and Z")
    ns.SetKeyboard("DE_QWERTZ")
    Check(KeyOf("opener") == "Q" and KeyOf("extra_8") == "Y", "QWERTZ default did not move Z")
    ns.SetKeyboard("US_ANSI")
    Check(KeyOf("opener") == "Q" and KeyOf("extra_8") == "Z", "QWERTY default did not come back")
    TiboRoleBindDB.template[#TiboRoleBindDB.template + 1] = { role = "utility", key = "H" }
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
    TiboRoleBindCharDB.spec = 2
    local fire = ns.ResolveRole("builder").clauses[1].id
    TiboRoleBindCharDB.spec = 3
    local frost = ns.ResolveRole("builder").clauses[1].id
    TiboRoleBindCharDB.spec = nil
    Check(fire == data.spells.FIREBALL.id and frost ~= fire, "mage builder does not follow the tree")
elseif CLASS == "PALADIN" then
    local finisher = ns.ResolveRole("finisher").clauses[1]
    Check(finisher.id == data.spells.HAMMER_OF_WRATH.id and finisher.first, "paladin finisher")
    local chained = ns.ResolveRole("builder").clauses[1].first
    Check(chained and chained[1] and chained[2], "paladin builder does not chain both Judgements")
    -- Outside Protection the slot is empty, or holds a moved racial.
    local function OnFree2()
        local action = ns.ResolveRole("extra_7") -- Righteous Fury's slot
        return action and action.id or (action and action.clauses and action.clauses[1].id)
    end
    TiboRoleBindCharDB.spec = 2
    Check(OnFree2() == data.spells.RIGHTEOUS_FURY.id, "Righteous Fury missing for Protection")
    local function Seal()
        local action = ns.ResolveRole("maintain_buff")
        return action and action.id or (action and action.clauses and action.clauses[1].id)
    end
    Check(Seal() == data.spells.SEAL_OF_FURY.id, "Protection does not get Seal of Fury")
    TiboRoleBindCharDB.spec = 3
    Check(OnFree2() ~= data.spells.RIGHTEOUS_FURY.id, "Righteous Fury bound outside Protection")
    Check(Seal() == data.spells.SEAL_OF_COMMAND.id, "Retribution does not get Seal of Command")
    TiboRoleBindCharDB.spec = nil
end

-- Keys that follow the tree: the tagged tree gets its spell, and with no
-- tree known the key casts what it did before the tags.
do
    local CASES = {
        MAGE = { { 1, "extra_2", "ARCANE_MISSILES", "ICE_LANCE" }, { 3, "extra_3", "CONE_OF_COLD", "ARCANE_WRATH" } },
        PRIEST = { { 3, "cd_offensive", "INNER_FOCUS", "POWER_INFUSION" } },
        SHAMAN = { { 2, "extra_7", "ROCKBITER_WEAPON", "WINDFURY_WEAPON" },
            { 1, "extra_5", "MANA_SPRING_TOTEM", "HEALING_STREAM_TOTEM" } },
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
        TiboRoleBindCharDB.spec = spec
        Check(Cast(role) == data.spells[tagged].id, role .. " does not follow tree " .. spec)
        TiboRoleBindCharDB.spec = nil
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
    TiboRoleBindDB.noChain = true
    Check(not ns.ResolveRole("builder").clauses[1].first, "the builder still chains with chaining off")
    Check(Id("finisher") == data.spells.JUDGEMENT.id and Id("cd_offensive") == data.spells.SWIFT_JUDGEMENT.id
        and Id("extra_9") == data.spells.HAMMER_OF_WRATH.id, "chained spells have no key of their own with chaining off")
    -- With a shield, Holy Shield takes free slot 2 and Hammer of Wrath
    -- still has a key.
    local shield = TiboRoleBindCharDB.gear.shield
    TiboRoleBindCharDB.gear.shield = true
    local keyed = false
    for _, row in ipairs(ns.Plan()) do
        local action = row.action
        for _, clause in ipairs(action and (action.clauses or { action }) or {}) do
            keyed = keyed or (row.key ~= nil and clause.id == data.spells.HAMMER_OF_WRATH.id)
        end
    end
    Check(Id("extra_2") == data.spells.HOLY_SHIELD.id and keyed,
        "with Holy Shield and a shield, Hammer of Wrath has no key with chaining off")
    TiboRoleBindCharDB.gear.shield = shield
    TiboRoleBindDB.noChain = nil

    -- Chaining off on this character alone, and the other way round: the
    -- character's own nil is not the account's true.
    ns.SetSettingsScope("behaviour", true)
    ns.opt.noChain = true
    Check(TiboRoleBindDB.noChain == nil and Id("cd_offensive") == data.spells.SWIFT_JUDGEMENT.id
        and Id("extra_9") == data.spells.HAMMER_OF_WRATH.id, "chaining off on this character alone changed no role")
    ns.opt.noChain = nil
    TiboRoleBindDB.noChain = true
    Check(Id("cd_offensive") ~= data.spells.SWIFT_JUDGEMENT.id and Id("extra_9") == nil,
        "the account's chaining off reached a character with its own key settings")
    ns.SetSettingsScope("behaviour", false)
    Check(Id("cd_offensive") == data.spells.SWIFT_JUDGEMENT.id, "back to the account's key settings, chaining is not the account's")
    TiboRoleBindDB.noChain = nil
    TiboRoleBindCharDB.ownSettings.copies.behaviour = nil
elseif CLASS == "ROGUE" then
    -- Garrote after a Ghostly Strike: the next press of Ghostly Strike's key.
    -- No Garrote is tried before the strike: refused, it blocks the strike.
    local action = ns.ResolveRole("extra_2")
    local garrote, strike = ns.SpellName(data.spells.GARROTE.id), ns.SpellName(data.spells.GHOSTLY_STRIKE.id)
    local text = ns.MacroText(action)
    Check(action.clauses[1].cond == "stealth" and action.clauses[1].id == data.spells.GARROTE.id
        and action.clauses[2].id == data.spells.GHOSTLY_STRIKE.id
        and text:find("/castsequence [stealth] " .. garrote .. "; reset=7 " .. strike .. ", " .. garrote, 1, true)
        and not text:find("/cast ", 1, true), "Ghostly Strike's key is not the sequence Ghostly Strike, Garrote")
    Check(ns.ResolveRole("dot").clauses[1].id == data.spells.RUPTURE.id, "the dot key does not cast Rupture alone")
    -- Premeditation shares no key with Preparation, which is guarded.
    local alone, guarded = ns.ResolveRole("extra_4").clauses, ns.ResolveRole("extra_6").clauses
    Check(#alone == 1 and alone[1].id == data.spells.PREMEDITATION.id and not alone[1].cond, "Premeditation shares its key")
    Check(guarded[2] and guarded[2].id == data.spells.PREPARATION.id and guarded[2].cond == "combat", "Preparation is not guarded")
end

-- Settings of this character's own: a group switched to the character keeps
-- its values at the switch, then each side keeps its own; back to the
-- account, the account's values are read and the copy is kept.
do
    local own = TiboRoleBindCharDB.ownSettings
    local mouseover, gap, colors = TiboRoleBindDB.mouseover, TiboRoleBindDB.hudGap, TiboRoleBindDB.hudColors
    TiboRoleBindDB.mouseover, TiboRoleBindDB.hudGap = true, 6
    TiboRoleBindDB.hudColors = { Primary = { 1, 0, 0 } }
    Check(not ns.SettingsScope("behaviour") and not ns.SettingsScope("overlay") and ns.opt.mouseover == true,
        "a character does not start on the account's settings")
    ns.SetSettingsScope("behaviour", true)
    ns.SetSettingsScope("overlay", true)
    Check(ns.SettingsScope("behaviour") and ns.opt.mouseover == true and ns.opt.hudGap == 6
        and ns.HUDColor("Primary") == 1, "switching to this character's own settings changed a value")
    Check(ns.opt.hudColors ~= TiboRoleBindDB.hudColors, "this character's colours are the account's table")
    ns.opt.mouseover = false
    ns.SetHUDOption("hudGap", 2)
    ns.SetHUDColor("Primary", 0, 1, 0)
    Check(TiboRoleBindDB.mouseover == true and TiboRoleBindDB.hudGap == 6 and TiboRoleBindDB.hudColors.Primary[1] == 1,
        "an edit of this character's own settings reached the account")
    Check(ns.HUDColor("Primary") == 0 and ns.opt.hudGap == 2, "an edit of this character's own settings did not take")
    TiboRoleBindDB.mouseover = nil
    Check(ns.opt.mouseover == false, "an edit of the account reached this character's own settings")
    ns.SetSettingsScope("behaviour", false)
    ns.SetSettingsScope("overlay", false)
    Check(ns.opt.mouseover == nil and ns.opt.hudGap == 6 and ns.HUDColor("Primary") == 1,
        "back to the account, its settings are not read")
    Check(own.copies.behaviour.mouseover == false and own.copies.overlay.hudGap == 2, "this character's copy was not kept")
    ns.SetSettingsScope("overlay", true)
    Check(ns.opt.hudGap == 2 and ns.HUDColor("Primary") == 0, "this character's kept copy was not used again")
    ns.SetSettingsScope("overlay", false)
    own.copies.behaviour, own.copies.overlay = nil, nil
    TiboRoleBindDB.mouseover, TiboRoleBindDB.hudGap, TiboRoleBindDB.hudColors = mouseover, gap, colors
    ns.RefreshHUDSettings()
end

-- `npcFirst`: with its setting on, the rogue's stealth openers, and in
-- stealth its direct strikes, cast Pick Pocket first, only on a live enemy
-- NPC target and whatever chaining says; every other line stays as it was.
-- The keys are built again when the target's answer changes, once, never in
-- combat, and not for a class without such a spell or with the setting off.
do
    local applies, apply = 0, ns.ApplyBindings
    ns.ApplyBindings = function()
        applies = applies + 1
        return apply()
    end
    local function Fire(event)
        for _, w in ipairs(all) do
            if w._frame and w._scripts.OnEvent and not w._name then w._scripts.OnEvent(w, event) end
        end
    end
    local combat = InCombatLockdown
    ns.RequestApply() -- an apply this session, which the target event waits for
    if CLASS ~= "ROGUE" then
        Check(ns.NpcFirstSpell() == nil, "a class without Pick Pocket names an npcFirst spell")
        ns.opt.npcFirst = true
        apply()
        applies = 0
        for _, target in ipairs({ {}, { player = true }, false, {} }) do
            TARGET = target or nil
            Fire("PLAYER_TARGET_CHANGED")
        end
        Check(applies == 0, "a class without an npcFirst spell rebuilt its keys on a target change")
    else
        local pick = ns.SpellName(data.spells.PICK_POCKET.id)
        local line = "/cast [stealth,harm,nodead] " .. pick .. "\n"
        -- The roles with the line: stealth openers and direct strikes.
        local FIRST = { opener = true, stun_main = true, extra_2 = true, builder = true, extra_1 = true, extra_3 = true }
        -- role -> its macro, for every role with a key (one key per role here).
        local function Macros()
            local macros = {}
            for _, row in ipairs(ns.Plan()) do
                if row.action and not row.action.command then
                    macros[row.entry.role] = ns.MacroText(row.action)
                end
            end
            return macros
        end
        -- Only Pick Pocket's own key has it.
        local function None(what)
            for role, text in pairs(Macros()) do
                Check(role == "extra_6" or not text:find(pick, 1, true), what .. ": " .. role .. " casts Pick Pocket")
            end
        end
        -- The spells of `keys` unknown until the returned function is called.
        local function Forget(keys)
            local book, info = C_SpellBook.FindSpellBookSlotForSpell, C_Spell.GetSpellInfo
            local hidden = {}
            for _, key in ipairs(keys) do
                hidden[data.spells[key].id], hidden[ns.SpellName(data.spells[key].id)] = true, true
            end
            C_SpellBook.FindSpellBookSlotForSpell = function(x)
                if hidden[x] then return nil end
                return book(x)
            end
            C_Spell.GetSpellInfo = function(x)
                if hidden[x] then return nil end
                return info(x)
            end
            return function() C_SpellBook.FindSpellBookSlotForSpell, C_Spell.GetSpellInfo = book, info end
        end
        -- Each builder in turn, as a rogue knowing none above it has it.
        local BUILDERS = { {}, { "MUTILATE" }, { "MUTILATE", "HEMORRHAGE" }, { "MUTILATE", "HEMORRHAGE", "SINISTER_STRIKE" } }
        local CAST = { "MUTILATE", "HEMORRHAGE", "SINISTER_STRIKE", "BACKSTAB" }
        Check(ns.NpcFirstSpell() == pick, "the rogue's npcFirst spell is not Pick Pocket")
        TARGET = {}
        None("off by default")
        -- With the setting on, the line goes first (before /targetenemy could
        -- pick a player) and the rest is the macro the setting off gives.
        for _, noChain in ipairs({ false, true }) do
            local what = "chaining " .. (noChain and "off" or "on") .. ": "
            TiboRoleBindDB.noChain = noChain or nil
            local off = Macros()
            ns.opt.npcFirst = true
            for role, text in pairs(Macros()) do
                if FIRST[role] then
                    Check(text == line .. off[role] and #text <= 255, what .. role .. " lacks Pick Pocket first: " .. text)
                else
                    Check(text == off[role], what .. role .. " changed with Pick Pocket first: " .. text)
                end
            end
            for index, keys in ipairs(BUILDERS) do
                local restore = Forget(keys)
                ns.opt.npcFirst = nil
                local before = Macros().builder
                ns.opt.npcFirst = true
                local after = Macros().builder
                restore()
                local name = ns.SpellName(data.spells[CAST[index]].id)
                Check(before:find("/cast " .. name, 1, true) and after == line .. before and #after <= 255,
                    what .. CAST[index] .. " lacks Pick Pocket first: " .. after)
            end
            ns.opt.npcFirst = nil
        end
        TiboRoleBindDB.noChain = nil
        -- Ambush, the opener with a dagger.
        local dagger = TiboRoleBindCharDB.gear.dagger
        TiboRoleBindCharDB.gear.dagger = true
        local before = Macros().opener
        ns.opt.npcFirst = true
        local after = Macros().opener
        ns.opt.npcFirst = nil
        TiboRoleBindCharDB.gear.dagger = dagger
        Check(before:find(ns.SpellName(data.spells.AMBUSH.id), 1, true) and after == line .. before,
            "Ambush lacks Pick Pocket first: " .. after)
        -- Any other target: the keys as with the setting off.
        local off = Macros()
        ns.opt.npcFirst = true
        for _, target in ipairs({ { player = true }, { controlled = true }, { friend = true }, { dead = true }, false }) do
            TARGET = target or nil
            local what = not target and "no target" or next(target) .. " target"
            for role, text in pairs(Macros()) do
                Check(text == off[role], what .. ": " .. role .. " changed with Pick Pocket first: " .. text)
            end
        end
        -- Not known: no line.
        TARGET = {}
        local restore = Forget({ "PICK_POCKET" })
        Check(not Macros().opener:find(pick, 1, true), "the opener casts a Pick Pocket the rogue does not know")
        restore()

        -- The target's answer flipping rebuilds the keys once.
        apply()
        applies = 0
        Fire("PLAYER_TARGET_CHANGED")
        Check(applies == 0, "the same answer rebuilt the keys")
        TARGET = { player = true }
        Fire("PLAYER_TARGET_CHANGED")
        Check(applies == 1, "an enemy player after an NPC did not rebuild the keys")
        TARGET = { controlled = true }
        Fire("PLAYER_TARGET_CHANGED")
        TARGET = nil
        Fire("PLAYER_TARGET_CHANGED")
        Check(applies == 1, "a target that still admits no Pick Pocket rebuilt the keys")
        TARGET = {}
        Fire("PLAYER_TARGET_CHANGED")
        Check(applies == 2, "an NPC after no target did not rebuild the keys")
        -- In combat nothing changes; the end of combat reads the target again.
        InCombatLockdown = function() return true end
        TARGET = { player = true }
        Fire("PLAYER_TARGET_CHANGED")
        Check(applies == 2, "a target change rebuilt the keys in combat")
        InCombatLockdown = combat
        Fire("PLAYER_REGEN_ENABLED")
        local bound = ""
        for _, row in ipairs(ns.BoundRows()) do
            bound = row.entry.role == "opener" and ns.MacroText(row.action) or bound
        end
        Check(applies == 3 and bound ~= "" and not bound:find(pick, 1, true),
            "the end of combat did not rebuild the keys for the target then")
        -- Setting off: nothing follows the target.
        ns.opt.npcFirst = nil
        apply()
        applies = 0
        TARGET = {}
        Fire("PLAYER_TARGET_CHANGED")
        Check(applies == 0, "the target rebuilt the keys with the setting off")

        -- The Keys group's scope: this character's own value, then the account's.
        ns.SetSettingsScope("behaviour", true)
        ns.opt.npcFirst = true
        Check(TiboRoleBindDB.npcFirst == nil and Macros().opener:find(pick, 1, true),
            "Pick Pocket first on this character alone does not take")
        ns.opt.npcFirst = nil
        TiboRoleBindDB.npcFirst = true
        Check(not Macros().opener:find(pick, 1, true), "the account's Pick Pocket first reached this character's own copy")
        ns.SetSettingsScope("behaviour", false)
        Check(Macros().opener:find(pick, 1, true), "back to the account's setting, Pick Pocket first is not the account's")
        TiboRoleBindCharDB.ownSettings.copies.behaviour = nil
    end
    TARGET, InCombatLockdown = nil, combat
    TiboRoleBindDB.npcFirst = nil
    ns.ApplyBindings = apply
    apply()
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
    local shifted = api.GetRoleAction("test", "extra_10").spells[1] -- Sweeping Strikes, Shift+R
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
    TiboRoleBindDB.hudMods = nil
    ns.UpdateHUD(ns.Plan())
    api.SetHint("test", plain)
    Check(ns.HUDStatus():find("mods= lit=$"), "a plain recommendation lights a modifier")
    api.ClearHint("test")
end

-- Whether a key's click goes to one of the buttons that do nothing.
function Idle(name)
    return type(name) == "string" and name:find("^TiboRoleBindIdle%d+$") ~= nil
end

-- A key TiboRoleBind uses does only what the overlay shows: its spell where it
-- has one, nothing on every other combination with the modifiers (also over
-- a game keybind of the player's own) and nothing on a role without a spell.
do
    local saved = TiboRoleBindDB.template
    TiboRoleBindDB.template = ns.DefaultTemplate()
    table.insert(TiboRoleBindDB.template, { role = "potion", key = "F5" }) -- no potion in the mock
    OWN_KEYS["ALT-BUTTON4"] = "Own"
    CLICKS = {}
    ns.ApplyBindings()
    Check(CLICKS["BUTTON4"] and not Idle(CLICKS["BUTTON4"]), "the plain key lost its spell")
    for _, key in ipairs({ "SHIFT-BUTTON4", "META-BUTTON4", "ALT-BUTTON4", "CTRL-SHIFT-BUTTON4", "ALT-CTRL-SHIFT-META-BUTTON4" }) do
        Check(Idle(CLICKS[key]), key .. " still does something")
    end
    Check(ns.ResolveRole("potion") or Idle(CLICKS["F5"]), "a key whose role has no spell is not bound to nothing")
    -- A button the mouse software maps to a key is bound even without a role.
    for _, def in ipairs(ns.MICE[TiboRoleBindDB.mouse].buttons) do
        if def.ghub then
            Check(CLICKS[def.key] ~= nil, "the mouse button on " .. def.key .. " is left to the game")
        end
    end
    for _, row in ipairs(ns.Plan()) do
        if row.action and (row.key or ""):find("^SHIFT%-") then
            Check(not Idle(CLICKS[row.key]), "a key bound on Shift was blocked: " .. row.key)
        end
    end
    OWN_KEYS["ALT-BUTTON4"] = nil
    TiboRoleBindDB.template = saved
    ns.ApplyBindings()
end

-- "Empty keys" left to the game binds no key to nothing; "Keys with the
-- overlay" takes every key back while the overlay is hidden.
do
    TiboRoleBindDB.keepEmptyKeys = true
    CLICKS = {}
    ns.ApplyBindings()
    local idle = false
    for _, name in pairs(CLICKS) do
        idle = idle or Idle(name)
    end
    Check(next(CLICKS) and not idle, "empty keys are still bound to nothing")
    TiboRoleBindDB.keepEmptyKeys = nil
    TiboRoleBindDB.keysFollowHUD = true
    local shown = TiboRoleBindCharDB.hud.shown
    TiboRoleBindCharDB.hud.shown = false
    CLICKS, OVERRIDES = {}, {}
    ns.ApplyBindings()
    Check(next(CLICKS) == nil and next(OVERRIDES) == nil, "keys are bound while the overlay is hidden")
    TiboRoleBindCharDB.hud.shown = true
    ns.ApplyBindings()
    Check(next(CLICKS) ~= nil, "keys did not come back with the overlay")
    TiboRoleBindDB.keysFollowHUD, TiboRoleBindCharDB.hud.shown = nil, shown
    ns.ApplyBindings()
end

-- The Roles tab lists every role once, in the palette's order.
Check(#ns.UI.ROLE_ORDER == #ns.ROLES, "the palette order misses a role")

-- A single key change can be undone, and undone again brings it back.
do
    local saved = TiboRoleBindDB.template
    TiboRoleBindDB.template = ns.DefaultTemplate()
    local slot = { key = "CTRL-H" }
    ns.SetSlot(slot, "builder")
    Check(ns.AccountEntry(slot) and ns.HasBackup(), "a key change keeps no undo")
    ns.RestoreTemplate()
    Check(ns.AccountEntry(slot) == nil, "undo did not remove the new key")
    ns.RestoreTemplate()
    Check(ns.AccountEntry(slot) ~= nil, "undo twice did not bring the key back")
    TiboRoleBindDB.template = saved
end

local function KeyOf(template, role)
    for _, entry in ipairs(template) do
        if entry.role == role then
            return entry.key
        end
    end
end

-- A spell or an item put on a key: a key with a role gets that role's spell
-- chosen; a key without one takes an empty free slot as this character's own
-- key, and the account layout is untouched.
do
    local saved, overrides, keys = TiboRoleBindDB.template, TiboRoleBindCharDB.overrides, TiboRoleBindCharDB.keys
    TiboRoleBindDB.template, TiboRoleBindCharDB.overrides, TiboRoleBindCharDB.keys = ns.DefaultTemplate(), {}, nil
    local count = #TiboRoleBindDB.template
    Check(ns.CastOnSlot({ key = "5" }, "item:12345") == "extra_5" and TiboRoleBindCharDB.overrides.extra_5 == "item:12345",
        "an item dropped on a key with a role is not that role's choice")
    local action = ns.ResolveRole("extra_5")
    Check(action and action.kind == "item" and action.id == 12345, "the key does not cast the dropped item")
    local role = ns.CastOnSlot({ key = "H" }, "item:777")
    if role then
        Check(role:find("^extra_") and TiboRoleBindCharDB.overrides[role] == "item:777", "a key without a role got " .. tostring(role))
        Check(#TiboRoleBindDB.template == count and ns.CharDiff({ key = "H" }), "the new key is not this character's own")
    end
    -- Its target cycles even with account-wide edits selected.
    if role then
        ns.CycleTarget({ key = "H" })
        Check(ns.CharDiff({ key = "H" }).target == "player", "the target of this character's own key does not change")
    end
    TiboRoleBindDB.template, TiboRoleBindCharDB.overrides, TiboRoleBindCharDB.keys = saved, overrides, keys
end

-- An item on a key shows its cooldown sweep and goes grey when it cannot be used.
do
    local overrides = TiboRoleBindCharDB.overrides
    TiboRoleBindCharDB.overrides = { extra_5 = "item:4242" }
    ITEM_COOLDOWNS[4242], ITEM_UNUSABLE[4242] = { 100, 120 }, true
    local shown = TiboRoleBindCharDB.hud.shown
    TiboRoleBindCharDB.hud.shown = true
    ns.UpdateHUD(ns.Plan())
    local active
    for i = 1, 60 do
        local name, value = debug.getupvalue(ns.HUDStatus, i)
        if not name then break end
        if name == "active" then active = value end
    end
    local found
    for _, icon in ipairs(active or {}) do
        if icon.item == 4242 then found = icon end
    end
    Check(found, "the item's key has no icon on the overlay")
    if found then
        -- UpdateHUD ends with a pass that reads state and new cooldowns.
        Check(found.cooldown._cd and found.cooldown._cd[1] == 100 and found.cooldown._cd[2] == 120,
            "the item's cooldown is not shown")
        Check(found.tex._grey, "an item that cannot be used is not grey")
    end
    -- The hint mark of a modifier cell is as high as that cell, not a key.
    for _, icon in ipairs(active or {}) do
        if icon.modKey then
            local _, high = icon:GetSize()
            local _, glow = icon.glowBox:GetSize()
            Check(glow - high == 2 * (TiboRoleBindDB.hudGlowOffset or 3), "the modifier mark is " .. glow .. " high on a " .. high .. " cell")
        end
    end
    TiboRoleBindCharDB.overrides, TiboRoleBindCharDB.hud.shown = overrides, shown
    ITEM_COOLDOWNS[4242], ITEM_UNUSABLE[4242] = nil, nil
end

-- A layout saved with the old default places follows the new default; a key
-- the player took for something else stops that one move.
do
    local saved = TiboRoleBindDB.template
    local function Old()
        return {
            { role = "extra_2", key = "5" }, { role = "defensive_major", key = "V" }, { role = "potion", mouse = "G7" },
            { role = "extra_5", key = "X" }, { role = "extra_6", key = "Z" }, { role = "extra_7", key = "SHIFT-T" },
            { role = "extra_11", key = "SHIFT-1" }, { role = "builder", mouse = "THUMB_BACK" },
        }
    end
    local function Place(role)
        for _, entry in ipairs(TiboRoleBindDB.template) do
            if entry.role == role then
                return entry.mouse and ("m:" .. entry.mouse) or entry.key
            end
        end
    end
    TiboRoleBindDB.template = Old()
    ns.FollowDefaultMoves()
    Check(Place("extra_2") == "m:G8" and Place("defensive_major") == "m:G7" and Place("potion") == "m:G9",
        "the mouse buttons by the left click were not taken")
    Check(Place("extra_5") == "5" and Place("extra_6") == "V" and Place("extra_7") == "X" and Place("extra_11") == "SHIFT-F",
        "the free slots did not follow the new default")
    TiboRoleBindDB.template = Old()
    table.insert(TiboRoleBindDB.template, { role = "utility", mouse = "G8" }) -- the player's own use of that button
    ns.FollowDefaultMoves()
    Check(Place("extra_2") == "5" and Place("extra_5") == "X" and Place("extra_7") == "SHIFT-T" and Place("defensive_major") == "m:G7",
        "a move onto a key the player uses was not held back, with the chain behind it")
    -- A mouse without those buttons keeps the two roles on the keyboard.
    local mouse = TiboRoleBindDB.mouse
    TiboRoleBindDB.mouse = "GENERIC5"
    local fallback = ns.DefaultTemplate()
    TiboRoleBindDB.template = fallback
    Check(Place("defensive_major") == "V" and Place("extra_2") == "5" and Place("extra_5") == "SHIFT-1" and Place("extra_6") == "SHIFT-4",
        "the default layout of a mouse without the side buttons")
    TiboRoleBindDB.mouse, TiboRoleBindDB.template = mouse, saved
end

-- The second layer moves to another modifier and back; the default
-- template follows it.
do
    local saved, diffs = TiboRoleBindDB.template, TiboRoleBindCharDB.keys
    TiboRoleBindDB.template = ns.DefaultTemplate()
    TiboRoleBindCharDB.keys = { ["k:SHIFT-G"] = { role = "extra_1", key = "SHIFT-G" } }
    table.insert(TiboRoleBindDB.template, { role = "extra_1", key = "CTRL-G" })
    ns.SetLayerModifier("META-")
    Check(TiboRoleBindDB.template[#TiboRoleBindDB.template].key == "CTRL-G", "a key on another modifier moved with the layer")
    -- Undo brings the keys and the setting back together, both ways.
    ns.RestoreTemplate()
    Check(ns.LayerModifier() == "SHIFT-" and KeyOf(TiboRoleBindDB.template, "extra_15") == "SHIFT-X", "undo left the layer on Cmd")
    ns.RestoreTemplate()
    Check(ns.LayerModifier() == "META-", "redo left the layer on Shift")
    local meta, shift = 0, 0
    for _, entry in ipairs(TiboRoleBindDB.template) do
        meta = meta + ((entry.key or ""):find("^META%-") and 1 or 0)
        shift = shift + ((entry.key or ""):find("^SHIFT%-") and 1 or 0)
    end
    Check(meta == 8 and shift == 0, "the Shift layer did not move to Cmd")
    Check(TiboRoleBindCharDB.keys["k:META-G"] and not TiboRoleBindCharDB.keys["k:SHIFT-G"], "a character's key did not follow the layer")
    Check(KeyOf(ns.DefaultTemplate(), "extra_15") == "META-X", "the default template ignores the layer modifier")
    OVERRIDES = {}
    ns.ApplyBindings()
    Check(next(OVERRIDES) and not OVERRIDES["SHIFT-Z"], "a Shift key is still bound after the move")
    local text = ns.ExportTemplate()
    Check(text:find("k:META-", 1, true) and ns.ImportTemplate(text), "a Cmd layout does not export and import")
    ns.SetLayerModifier("SHIFT-")
    Check(TiboRoleBindDB.layerMod == nil and KeyOf(ns.DefaultTemplate(), "extra_15") == "SHIFT-X", "the layer did not come back to Shift")
    TiboRoleBindDB.template, TiboRoleBindCharDB.keys = saved, diffs
end

-- The zoom is two roles on Shift + wheel, bound to the game's commands;
-- without wheel entries nothing of the wheel is touched.
do
    local saved = TiboRoleBindDB.template
    TiboRoleBindDB.template = ns.DefaultTemplate()
    OVERRIDES, CLICKS = {}, {}
    ns.ApplyBindings()
    Check(OVERRIDES["SHIFT-MOUSEWHEELUP"] == "CAMERAZOOMIN" and OVERRIDES["SHIFT-MOUSEWHEELDOWN"] == "CAMERAZOOMOUT",
        "Shift + wheel does not zoom")
    Check(CLICKS["SHIFT-MOUSEWHEELUP"] == nil, "the zoom key was also bound to nothing")
    Check(Idle(CLICKS["ALT-MOUSEWHEELUP"]), "Alt + wheel still falls back")
    local bare = {}
    for _, entry in ipairs(TiboRoleBindDB.template) do
        if not (entry.mouse or ""):find("WHEEL_") then
            bare[#bare + 1] = entry
        end
    end
    TiboRoleBindDB.template = bare
    OVERRIDES, CLICKS = {}, {}
    ns.ApplyBindings()
    Check(next(OVERRIDES) == nil and CLICKS["MOUSEWHEELUP"] == nil and CLICKS["SHIFT-MOUSEWHEELUP"] == nil,
        "the wheel is touched without wheel roles")
    TiboRoleBindDB.template = saved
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

-- Dual talent: the tree chosen by hand and the roles' choices follow the
-- talent set; the free keys stay shared.
do
    local db = TiboRoleBindCharDB
    local savedInfo, savedSpec = C_SpecializationInfo, db.spec
    local savedOverrides, savedMacros, savedSet, savedSets = db.overrides, db.macros, db.talentSet, db.talentSets
    local active = 1
    C_SpecializationInfo = { GetActiveSpecGroup = function() return active end }
    db.overrides, db.macros, db.talentSet, db.talentSets, db.spec = {}, {}, nil, nil, nil
    Check(ns.SyncTalentSet() and db.talentSet == 1, "the first talent set is not taken")
    db.spec, db.overrides.aoe, db.macros.burst, db.overrides.extra_5 = 2, "spell:1", "/say a", "item:5"
    active = 2
    Check(ns.SyncTalentSet(), "a talent set change is not seen")
    Check(db.spec == nil and db.overrides.aoe == nil and db.macros.burst == nil, "set 2 kept set 1's choices")
    Check(db.overrides.extra_5 == "item:5", "a free key was not shared")
    db.spec, db.overrides.aoe = 3, "spell:2"
    active = 1
    ns.SyncTalentSet()
    Check(db.spec == 2 and db.overrides.aoe == "spell:1" and db.macros.burst == "/say a", "set 1's choices did not come back")
    active = 2
    ns.SyncTalentSet()
    Check(db.spec == 3 and db.overrides.aoe == "spell:2" and db.macros.burst == nil, "set 2's choices did not come back")
    Check(not ns.SyncTalentSet(), "the same set counts as a change")
    C_SpecializationInfo = {}
    Check(not ns.SyncTalentSet() and db.spec == 3, "a missing API changed the settings")
    C_SpecializationInfo, db.spec = savedInfo, savedSpec
    db.overrides, db.macros, db.talentSet, db.talentSets = savedOverrides, savedMacros, savedSet, savedSets
end

-- The minimap button (TiboKit's): the saved place and setting, the clicks,
-- the tooltip and the drag, against a stand-in minimap 140 wide centred on
-- (500, 300).
do
    local saved, savedCursor, savedTip = TiboRoleBindDB.minimap, GetCursorPosition, GameTooltip.AddLine
    TiboRoleBindDB.minimap = { shown = true, angle = 0 }
    Minimap = CreateFrame("Frame", "Minimap")
    Minimap:SetSize(140, 140)
    Minimap.GetEffectiveScale = function() return 2 end
    Minimap.GetCenter = function() return 500, 300 end
    ns.UpdateMinimapButton()
    local button = TiboRoleBindMinimapButton
    Check(button and button:IsShown() and button._parent == Minimap, "no minimap button")
    if button then
        local point = button._points[1]
        Check(point and point.rel == Minimap and point.x == 75 and point.y == 0, "the minimap button is not at its saved angle")
        local textures = 0
        for _, w in ipairs(all) do
            textures = textures + ((w._kind == "Texture" and w._parent == button) and 1 or 0)
        end
        Check(textures == 3, "the minimap button has " .. textures .. " textures")
        local lines = {}
        GameTooltip.AddLine = function(_, text) lines[#lines + 1] = text end
        button._scripts.OnEnter(button)
        Check(lines[1] == "TiboRoleBind" and lines[2] == ns.L["Left-click: settings"]
            and lines[3] == ns.L["Right-click: overlay on or off"] and lines[4] == kitNs.L["Drag: move"],
            "the minimap tooltip is not the kit's, with its line for dragging")
        -- Dragged to straight above the centre (the cursor is in screen pixels, twice the minimap's scale).
        GetCursorPosition = function() return 1000, 800 end
        button._scripts.OnDragStart(button)
        button._scripts.OnUpdate(button, 0.1)
        button._scripts.OnDragStop(button)
        point = button._points[1]
        Check(math.abs(TiboRoleBindDB.minimap.angle - 90) < 1e-9 and math.abs(point.x) < 1e-9 and math.abs(point.y - 75) < 1e-9,
            "the drag did not move the button to 90 degrees")
        Check(button._scripts.OnUpdate == nil, "the drag did not stop")
        -- This character's own addon settings: the same button, dragged to
        -- below the centre, moves the copy's angle only, and the account's
        -- comes back with the account.
        ns.SetSettingsScope("addon", true)
        GetCursorPosition = function() return 1000, 400 end
        button._scripts.OnDragStart(button)
        button._scripts.OnUpdate(button, 0.1)
        button._scripts.OnDragStop(button)
        Check(math.abs(TiboRoleBindDB.minimap.angle - 90) < 1e-9 and math.abs(ns.opt.minimap.angle + 90) < 1e-9
            and TiboRoleBindMinimapButton == button, "a drag on this character's own settings moved the account's button")
        ns.SetSettingsScope("addon", false)
        point = button._points[1]
        Check(math.abs(point.x) < 1e-9 and math.abs(point.y - 75) < 1e-9, "the button did not go back to the account's angle")
        TiboRoleBindCharDB.ownSettings.copies.addon = nil
        local hud = TiboRoleBindCharDB.hud.shown
        button._scripts.OnClick(button, "RightButton")
        Check(TiboRoleBindCharDB.hud.shown == not hud, "right-click did not toggle the overlay")
        ns.ToggleHUD()
        Check(ns.ToggleMinimapButton() == false and not button:IsShown() and TiboRoleBindDB.minimap.shown == false,
            "the minimap button was not hidden")
        ns.ToggleMinimapButton()
        Check(button:IsShown() and TiboRoleBindMinimapButton == button, "the minimap button did not come back as the same frame")
    end
    TiboRoleBindDB.minimap, GetCursorPosition, GameTooltip.AddLine, Minimap = saved, savedCursor, savedTip, nil
end

-- The highlight marks (ns.Glow, Integrations.lua, through TiboHub.Glow and
-- its LibCustomGlow provider), with a stand-in for LibCustomGlow-1.0: the
-- same calls as before, and the plain ring for good after the first failure,
-- reported once.
do
    local calls, errors = {}, 0
    local function Record(name) return function(...) calls[#calls + 1] = { name, ... } end end
    local lib = { PixelGlow_Start = Record("PixelGlow_Start"), PixelGlow_Stop = Record("PixelGlow_Stop"),
        ButtonGlow_Start = Record("ButtonGlow_Start"), ButtonGlow_Stop = Record("ButtonGlow_Stop"),
        ProcGlow_Start = Record("ProcGlow_Start"), ProcGlow_Stop = Record("ProcGlow_Stop") }
    local savedPrint, savedStyle = print, TiboRoleBindDB.hintStyle
    print = function(text) errors = errors + (tostring(text):find("TiboRoleBind error", 1, true) and 1 or 0) end
    Check(ns.HintStyle() == "ring" and not TiboHub.Glow.Ok(), "a highlight style other than the ring without the library")
    LibStub = function(name) return name == "LibCustomGlow-1.0" and lib or nil end
    local glowStatus = TiboHub.Glow.Status()
    Check(TiboHub.Glow.Ok() and glowStatus and glowStatus.key == "LibCustomGlow-1.0" and glowStatus.state == "ok",
        "TiboHub.Glow does not read the library")
    Check(ns.HintStyle() == "pixel" and table.concat(ns.HINT_STYLES, ",") == "pixel,glow,proc,ring", "highlight styles")
    local shown = TiboRoleBindCharDB.hud.shown
    TiboRoleBindCharDB.hud.shown = true
    ns.UpdateHUD(ns.Plan())
    local spell = api.GetRoleAction("test", "builder").spells[1]
    api.SetHint("glow test", spell, 1, 0, 0)
    local start = calls[#calls]
    Check(start and start[1] == "PixelGlow_Start" and start[3][1] == 1 and start[3][4] == 1 and start[4] == 8
        and start[11] == "TiboRoleBind", "the pixel mark is not drawn as before")
    local box = start and start[2]
    ns.SetHintStyle("proc")
    local stop, proc = calls[#calls - 1], calls[#calls]
    Check(stop[1] == "PixelGlow_Stop" and stop[2] == box and stop[3] == "TiboRoleBind", "the pixel mark is not taken away")
    Check(proc[1] == "ProcGlow_Start" and proc[2] == box and proc[3].key == "TiboRoleBind" and proc[3].startAnim == false,
        "the proc mark is not drawn as before")
    lib.ButtonGlow_Start = function() error("broken") end
    ns.SetHintStyle("glow")
    Check(errors == 1 and ns.HintStyle() == "ring", "a failing mark is not reported once and replaced by the ring")
    local ringShown = false
    for _, w in ipairs(all) do
        if w.glowBox == box then ringShown = w.ring:IsShown() end
    end
    Check(ringShown, "the key has no ring after the mark failed")
    local count = #calls
    api.SetHint("glow test", api.GetRoleAction("test", "finisher").spells[1])
    Check(#calls == count and errors == 1, "the failed library is still called")
    api.ClearHint("glow test")
    LibStub, print, TiboRoleBindDB.hintStyle, TiboRoleBindCharDB.hud.shown = nil, savedPrint, savedStyle, shown
    ns.UpdateHUD(ns.Plan())
end

-- The overlay icons' skins (ns.SkinIcon, Integrations.lua, through
-- TiboHub.Skins and its Masque provider), with a stand-in for Masque: one
-- group, each icon added as a plain icon with its own regions, and no more
-- skinning after the first failure, reported once.
do
    local groups, added, errors = {}, {}, 0
    local group = {}
    function group:AddButton(...) added[#added + 1] = { self, ... } end
    local masque = {}
    function masque:Group(owner, name) groups[#groups + 1] = owner .. "/" .. name return group end
    local savedPrint = print
    print = function(text) errors = errors + (tostring(text):find("TiboRoleBind error", 1, true) and 1 or 0) end
    local function Icon() return { tex = {}, cooldown = {} } end
    ns.SkinIcon(Icon())
    Check(#groups == 0 and #added == 0, "an icon was skinned without a skinning addon")
    LibStub = function(name, silent) return name == "Masque" and silent and masque or nil end
    local first, second = Icon(), Icon()
    ns.SkinIcon(first)
    ns.SkinIcon(second)
    Check(table.concat(groups, ",") == "TiboRoleBind/Overlay", "the skin group is not asked once: " .. table.concat(groups, ","))
    local a = added[1]
    Check(#added == 2 and a[1] == group and a[2] == first and a[3].Icon == first.tex and a[3].Cooldown == first.cooldown
        and a[4] == "Aura" and a[5] == true and added[2][2] == second, "the icons are not skinned as before")
    group.AddButton = function() error("broken") end
    ns.SkinIcon(Icon())
    group.AddButton = function(...) added[#added + 1] = { ... } end
    ns.SkinIcon(Icon())
    Check(errors == 1 and #added == 2, "a failing skin is not reported once and skinning stopped")
    LibStub, print = nil, savedPrint
end

-- The rotation helper (TiboHub's Rotation.lua and Providers/Hekili.lua,
-- Recommendations.lua), with a stand-in for Hekili Forever that keeps its
-- contract (v1.0.3 Integrations/Recommendations.lua and Buttons.lua): a
-- method call that returns true, five displays, payload[1].actionID; a
-- listener given a display hears only it, at most 8 such, the same function
-- again moves; button providers by name, scanned with add(button, kind, id,
-- binding, page). `old`: an older Hekili, which ignores the display and has
-- no button providers.
do
    local function Fire(event, ...) -- to every frame, as the preview's ADDON_LOADED
        for _, w in ipairs(all) do
            if w._frame and w._scripts.OnEvent and not w._name then w._scripts.OnEvent(w, event, ...) end
        end
    end
    local function FakeHelper(old, taken)
        local fake = { listeners = {}, filters = {}, chosen = {}, State = { spec = {} }, providers = {}, changed = 0,
            taken = taken or 0 }
        function fake:RegisterRecommendationListener(fn, display)
            if old then display = nil end
            local active = self.taken
            for index, known in ipairs(self.listeners) do
                if known ~= fn and self.filters[index] then active = active + 1 end
            end
            if display and active >= 8 then return false end
            for index, known in ipairs(self.listeners) do
                if known == fn then self.filters[index] = display or false return true end
            end
            self.listeners[#self.listeners + 1] = fn
            self.filters[#self.listeners] = display or false
            return true
        end
        function fake:UnregisterRecommendationListener(fn)
            for index, known in ipairs(self.listeners) do
                if known == fn then
                    table.remove(self.listeners, index)
                    table.remove(self.filters, index)
                    return
                end
            end
        end
        function fake:SetSpecChoice(key)
            self.chosen[#self.chosen + 1] = key
            return key ~= "nothing" and { key = key } or nil
        end
        function fake:Publish(display, id)
            for index, fn in ipairs(self.listeners) do
                local filter = self.filters[index]
                if not filter or filter == display then fn(display, { { actionID = id } }) end
            end
        end
        function fake:Kept() -- the displays its listeners keep computed, sorted
            local out = {}
            for index in ipairs(self.listeners) do
                if self.filters[index] then out[#out + 1] = self.filters[index] end
            end
            table.sort(out)
            return table.concat(out, ",")
        end
        if not old then
            fake.ButtonProviderAPI = 1
            function fake:RegisterButtonProvider(name, impl)
                assert(type(impl) == "table" and impl.api == 1 and type(impl.Scan) == "function", "malformed provider")
                if self.providers[name] and self.providers[name] ~= impl then return false end
                self.providers[name] = impl
                self.changed = self.changed + 1
                return true
            end
            function fake:UnregisterButtonProvider(name)
                self.providers[name] = nil
                self.changed = self.changed + 1
            end
            function fake:ButtonsChanged()
                self.changed = self.changed + 1
            end
            function fake:Scan(name) -- what provider `name` adds, as "kind:id:binding:button" lines, sorted
                local out = {}
                self.providers[name].Scan(function(button, kind, id, binding, page)
                    out[#out + 1] = ("%s:%s:%s:%s:%s"):format(kind, tostring(id), tostring(binding), tostring(button),
                        tostring(page))
                end)
                table.sort(out)
                return out
            end
        end
        return fake
    end
    local function Shown(display)
        for i = 1, 60 do
            local name, value = debug.getupvalue(ns.ShowRecommendation, i)
            if not name then break end
            if name == "hintNames" then return value[display] end
        end
    end
    local savedShown, savedChat, savedPrint, savedRequest = TiboRoleBindCharDB.hud.shown, TiboRoleBindDB.chat, print, ns.RequestApply
    local said, requested = nil, 0
    print = function(text) said = text end
    TiboRoleBindDB.chat = true
    ns.RequestApply = function() requested = requested + 1 end

    -- Listening from login, with the overlay hidden: nothing waits for its
    -- first refresh, and the recording gets every row.
    TiboRoleBindCharDB.hud.shown = false
    ns.UpdateHUD(ns.Plan())
    Check(not ns.HUDStatus():find("shown=true", 1, true), "the overlay is not hidden for the helper test")
    local fake = FakeHelper()
    Hekili = fake
    ns.ToggleRecord()
    Fire("PLAYER_LOGIN")
    Check(#fake.listeners == 3 and fake:Kept() == "Defensives,Interrupts,Primary",
        "not listening to each of the helper's three displays after login with the overlay hidden: " .. fake:Kept())
    fake:Publish("Primary", 1234)
    fake:Publish("AOE", 999) -- a display TiboRoleBind does not use
    fake:Publish("Interrupts", 0) -- 0: nothing recommended
    local log = TiboRoleBindCharDB.record or {}
    Check(#log == 2 and log[1]:find("|R|Primary|Spell 1234$") and log[2]:find("|R|Interrupts|$"),
        "the recording missed the helper's rows: " .. table.concat(log, " / "))
    Check(Shown("Primary") == "Spell 1234" and Shown("AOE") == nil, "the overlay did not get the recommendation")

    -- Our keys go to the helper: each spell (every clause) and item a key
    -- casts, with no button; every apply has it read them again.
    local savedFollow = TiboRoleBindDB.keysFollowHUD
    TiboRoleBindDB.keysFollowHUD = nil
    local changed = fake.changed
    ns.ApplyBindings()
    Check(fake.changed == changed + 1, "an apply did not tell the helper the keys changed")
    local want = {}
    for _, row in ipairs(ns.Plan()) do
        local action = row.action
        if row.key and action and not action.command and action.kind ~= "macro" then
            for _, clause in ipairs(action.kind == "spell" and (action.clauses or { action }) or { action }) do
                want[#want + 1] = ("%s:%s:%s:nil:nil"):format(action.kind, tostring(clause.id), row.key)
            end
        end
    end
    table.sort(want)
    local given = fake.providers.TiboRoleBind and fake:Scan("TiboRoleBind") or {}
    Check(#given > 0 and table.concat(given, " ") == table.concat(want, " "),
        "the helper did not get the keys: " .. table.concat(given, " ") .. " | expected " .. table.concat(want, " "))
    TiboRoleBindCharDB.enabled = false
    ns.ApplyBindings()
    Check(#fake:Scan("TiboRoleBind") == 0, "the helper still has the keys of a switched off TiboRoleBind")
    TiboRoleBindCharDB.enabled = true
    ns.ApplyBindings()
    TiboRoleBindDB.keysFollowHUD = savedFollow

    -- Switched off: no listening, no tree, no recommendation left; on again.
    ns.ToggleHelper()
    Check(TiboRoleBindDB.noHekili == true and ns.HelperState() == "off" and #fake.listeners == 0,
        "switching the helper off did not stop listening")
    Check(fake.providers.TiboRoleBind == nil, "switching the helper off left it our keys")
    Check(Shown("Primary") == nil, "a recommendation stayed after switching the helper off")
    fake.State.spec.key = ns.SpecKey(1)
    Check(ns.DetectSpec() == nil, "the switched off helper's tree was taken")
    ns.TellHelperSpec(1)
    Check(#fake.chosen == 0, "a tree was passed to the helper switched off")
    ns.ToggleHelper()
    Check(TiboRoleBindDB.noHekili == nil and ns.HelperState() == "on" and #fake.listeners == 3,
        "switching the helper on did not listen again")
    Check(fake.providers.TiboRoleBind ~= nil, "switching the helper on did not give it our keys again")

    -- The switch on this character's own addon settings: the account's
    -- stays on, and going back to it listens again.
    local before = requested
    ns.SetSettingsScope("addon", true)
    ns.ToggleHelper()
    Check(ns.opt.noHekili == true and TiboRoleBindDB.noHekili == nil and ns.HelperState() == "off"
        and #fake.listeners == 0, "switching the helper off on this character alone did not stop listening")
    ns.SetSettingsScope("addon", false)
    Check(ns.HelperState() == "on" and #fake.listeners == 3, "back to the account's helper setting, not listening")
    ns.SetSettingsScope("addon", true)
    Check(ns.HelperState() == "off" and #fake.listeners == 0, "this character's kept helper setting was not used again")
    ns.SetSettingsScope("addon", false)
    TiboRoleBindCharDB.ownSettings.copies.addon = nil
    requested = before

    -- Its 8 kept displays taken by other addons: each display is heard as it
    -- is shown, and still once. (The recording writes a display's change
    -- only: new spells each time.)
    local spell = 2000
    local function Once(helper, what)
        ns.ToggleHelper()
        Hekili = helper
        ns.ToggleHelper()
        local before = #(TiboRoleBindCharDB.record or {})
        helper:Publish("Primary", spell + 1)
        helper:Publish("Defensives", spell + 2)
        helper:Publish("AOE", 999)
        spell = spell + 2
        local rows = #(TiboRoleBindCharDB.record or {}) - before
        Check(#helper.listeners == 3 and rows == 2, what .. ": " .. #helper.listeners .. " listeners, " .. rows .. " rows")
    end
    local full = FakeHelper(false, 8)
    Once(full, "a helper with no display left to keep")
    Check(full:Kept() == "" and ns.Recommender.Describe():find("displays kept 0/3", 1, true),
        "a refused display is not heard as shown: " .. full:Kept())
    -- An older helper: no display argument, no button providers.
    local older = FakeHelper(true)
    Once(older, "an older helper")
    Check(older:Kept() == "" and older.RegisterButtonProvider == nil, "the older stand-in is not older")
    Check(pcall(ns.ApplyBindings), "an apply failed with an older helper")
    ns.ToggleHelper()
    Hekili = fake
    ns.ToggleHelper()

    -- Loaded after login: picked up when it loads, not at the next refresh.
    ns.ToggleHelper()
    Hekili = nil
    ns.ToggleHelper()
    Check(ns.HelperState() == "missing", "a missing helper is not reported missing")
    local late = FakeHelper()
    Hekili = late
    Fire("ADDON_LOADED", "Hekili")
    Check(#late.listeners == 3 and #fake.listeners == 0 and late.providers.TiboRoleBind ~= nil,
        "a helper loaded after login is not listened to")

    -- Tree keys: each tree maps both ways; the druid's bear is Feral.
    for index, name in ipairs(data.specs) do
        local key = name:lower():gsub(" ", "_")
        Check(ns.SpecKey(index) == key, "tree " .. index .. " has the key " .. tostring(ns.SpecKey(index)))
        late.State.spec.key = key
        Check(ns.DetectSpec() == index, "the helper's " .. key .. " is not tree " .. index)
        said = nil
        ns.TellHelperSpec(index)
        Check(late.chosen[#late.chosen] == key and said and said:find(ns.SpecName(index), 1, true),
            "tree " .. index .. " was not passed to the helper as " .. key)
    end
    Check(CLASS ~= "HUNTER" or ns.SpecKey(1) == "beast_mastery", "a tree name with a space has the wrong key")
    if CLASS == "DRUID" then
        late.State.spec.key = "guardian"
        Check(ns.DetectSpec() == 2, "the helper's guardian is not Feral")
    end
    late.State.spec.key = "nonsense"
    Check(ns.DetectSpec() == nil, "an unknown tree key was taken")
    late.State = nil
    Check(ns.DetectSpec() == nil, "a helper without a tree broke the detection")
    -- A tree the helper has nothing for says so; one without SetSpecChoice says nothing.
    local savedSpecs = data.specs[1]
    data.specs[1] = "Nothing"
    said = nil
    ns.TellHelperSpec(1)
    Check(late.chosen[#late.chosen] == "nothing" and said and said:find(ns.SpecName(1), 1, true),
        "a tree the helper has nothing for was not reported")
    data.specs[1] = savedSpecs
    late.SetSpecChoice, said = nil, nil
    Check(pcall(ns.TellHelperSpec, 1) and said == nil, "a helper without SetSpecChoice was told a tree")

    -- A new tree from the helper asks for an apply, once.
    late.State = { spec = { key = ns.SpecKey(2) } }
    requested = 0
    late:Publish("Primary", 1)
    late:Publish("Primary", 2)
    Check(requested == 1, "a new tree from the helper asked for " .. requested .. " applies")

    -- /trb check reports the helper as before.
    InCombatLockdown = function() return false end
    ns.ShowCheck()
    local report = TiboRoleBindCheckFrame and TiboRoleBindCheckFrame.edit:GetText() or ""
    Check(report:find("\nHekili tree: " .. ns.SpecKey(2) .. "\n", 1, true) and report:find("\nHekili: on | SetSpecChoice false | displays kept 3/3 | buttons 1\n", 1, true),
        "the check report lost the helper's lines")

    ns.ToggleHelper() -- unsubscribes
    TiboRoleBindDB.noHekili, Hekili = nil, nil
    ns.ToggleRecord()
    print, TiboRoleBindDB.chat, ns.RequestApply = savedPrint, savedChat, savedRequest
    TiboRoleBindCharDB.hud.shown = savedShown
    ns.UpdateHUD(ns.Plan())
end

-- The tree from the game when the helper gives none (Apply.lua's TabPoints):
-- the class's one C_Traits tree, a group per tab, the tab with the most
-- points. The stand-ins exist only here; the mock has no C_Traits.
do
    local savedTraits, savedClassTalents, savedSecret = C_Traits, C_ClassTalents, issecretvalue
    local savedState, savedKey, savedPrint = ns.HelperState, ns.SpecProvider.CurrentSpecKey, print
    local info
    -- One node per tab with `points[tab]` ranks; the groups come in reverse,
    -- so only their orderIndex puts the tabs in order.
    local function Game(points)
        ns.ForgetTalentTabs()
        local groups, nodes = {}, {}
        info = {}
        for tab = #points, 1, -1 do
            groups[#groups + 1] = { groupID = 100 + tab, orderIndex = tab - 1, displayName = "Tab " .. tab }
            nodes[#nodes + 1] = tab
            info[tab] = { activeRank = points[tab], groupIDs = { 999, 100 + tab } } -- 999: not a tab
        end
        C_ClassTalents = { GetActiveConfigID = function() return 7 end }
        C_Traits = {
            GetConfigInfo = function(config) return config == 7 and { treeIDs = { 1111 } } or nil end,
            GetGroupDisplayInfoByTreeID = function() return groups end,
            GetTreeNodes = function() return nodes end,
            GetNodeInfo = function(_, id) return info[id] end,
        }
    end
    local key
    ns.HelperState = function() return "missing" end
    ns.SpecProvider.CurrentSpecKey = function() return key end
    print = function() end

    Game({ 0, 5, 2 })
    Check(ns.DetectSpec() == 2, "the tab with the most points is not the tree: " .. tostring(ns.DetectSpec()))
    Game({ 4, 4, 1 })
    Check(ns.DetectSpec() == nil, "a tie for the most points gave a tree")
    Game({ 0, 0, 0 })
    Check(ns.DetectSpec() == nil, "no points spent gave a tree")
    Game({ 0, 5 })
    Check(ns.DetectSpec() == nil, "two tabs for three trees gave a tree")
    Game({ 0, 5, 0 })
    C_Traits.GetNodeInfo = function() error("no node") end
    Check(ns.DetectSpec() == nil, "a node that raised gave a tree")
    Game({ 9, 0, 0 })
    issecretvalue = function(value) return value == 9 end
    Check(ns.DetectSpec() == nil, "a secret rank was counted")
    issecretvalue = savedSecret
    Game({ 0, 5, 0 })
    C_Traits, C_ClassTalents = nil, nil
    Check(ns.DetectSpec() == nil, "a tree without C_Traits")

    -- The helper's tree wins; without one, or switched off, the game's.
    Game({ 0, 0, 7 })
    key = ns.SpecKey(1)
    ns.HelperState = function() return "on" end
    Check(ns.DetectSpec() == 1, "the game's tree won over the helper's")
    key = nil
    Check(ns.DetectSpec() == 3, "a helper without a tree hid the game's")
    key = ns.SpecKey(1)
    ns.HelperState = function() return "off" end
    Check(ns.DetectSpec() == 3, "the switched off helper's tree hid the game's")
    ns.HelperState = function() return "missing" end

    -- Kept until a spell or talent event, then read again.
    Game({ 0, 5, 0 })
    Check(ns.DetectSpec() == 2, "the cache test did not start on tree 2")
    info[1].activeRank, info[2].activeRank = 9, 0
    Check(ns.DetectSpec() == 2, "the tree was read again without an event")
    for _, w in ipairs(all) do
        local handler = w._frame and w._scripts.OnEvent
        for i = 1, handler and 40 or 0 do
            local name = debug.getupvalue(handler, i)
            if not name then break end
            if name == "ApplyNow" then handler(w, "TRAIT_CONFIG_UPDATED") break end
        end
    end
    Check(ns.DetectSpec() == 1, "a talent event did not have the tree read again")

    -- /trb check gives the points per tab.
    ns.ShowCheck()
    local report = TiboRoleBindCheckFrame and TiboRoleBindCheckFrame.edit:GetText() or ""
    Check(report:find("\ntalent tabs: Tab 1 9, Tab 2 0, Tab 3 0 | specs ", 1, true),
        "the check report lacks the points per tab")

    C_Traits, C_ClassTalents, print = savedTraits, savedClassTalents, savedPrint
    ns.HelperState, ns.SpecProvider.CurrentSpecKey = savedState, savedKey
    ns.ForgetTalentTabs()
end

-- /trb record times a loss of control on its own clock: the game's
-- startTime and duration are secret in combat and never read. /trb check
-- says which fields are secret without showing them.
do
    local recorder -- Record.lua's frame, found by its handler's upvalue
    for _, w in ipairs(all) do
        local handler = w._frame and w._scripts.OnEvent
        for i = 1, handler and 30 or 0 do
            local name = debug.getupvalue(handler, i)
            if not name then break end
            if name == "OnLossOfControl" then recorder = w end
        end
    end
    local function Refuse() error("a secret value was used") end
    local secret = setmetatable({}, { __add = Refuse, __sub = Refuse, __concat = Refuse, __lt = Refuse,
        __le = Refuse, __tostring = Refuse })
    local secrets = { [secret] = true, SECRET_TYPE = true, [999] = true }
    local savedLoss, savedSecret, savedTime = C_LossOfControl, issecretvalue, GetTime
    local now, losses, count = 100, {}, nil
    GetTime = function() return now end
    issecretvalue = function(value) return secrets[value] == true end
    C_LossOfControl = {
        GetActiveLossOfControlDataCount = function() return count or #losses end,
        GetActiveLossOfControlData = function(index) return losses[index] end,
    }
    local function Fire(event) recorder._scripts.OnEvent(recorder, event) end
    local function Rows()
        local rows = {}
        for _, row in ipairs(TiboRoleBindCharDB.record or {}) do
            if row:find("|L|", 1, true) then rows[#rows + 1] = row end
        end
        return rows
    end
    local function Ends(text, suffix) return text and text:sub(-#suffix) == suffix end

    Check(recorder ~= nil, "Record.lua's frame was not found")
    Check(ns.ToggleRecord() == true, "the recording did not start")
    if recorder then
        losses[1] = { startTime = secret, duration = secret, locType = "STUN", spellID = 118 }
        local ok, message = pcall(Fire, "LOSS_OF_CONTROL_ADDED")
        Check(ok and #Rows() == 0, "a loss of control was written before it ended: " .. tostring(message))
        InCombatLockdown = function() return false end
        ns.ShowCheck()
        local report = TiboRoleBindCheckFrame and TiboRoleBindCheckFrame.edit:GetText() or ""
        Check(report:find("\nloss of control: count 1 | first: startTime secret, duration secret, "
            .. "locType plain string, spellID plain number\n", 1, true),
            "the check report lost the loss of control line")
        now = 102.5
        losses[1] = nil
        ok, message = pcall(Fire, "LOSS_OF_CONTROL_UPDATE")
        local rows = Rows()
        Check(ok and #rows == 1 and Ends(rows[1], "|L|STUN|Spell 118|2.5"),
            "the loss of control was not timed by the addon: " .. tostring(message)
            .. " / " .. table.concat(rows, " / "))

        -- A secret type is written "?", a secret spell as none.
        losses[1] = { startTime = secret, duration = secret, locType = "SECRET_TYPE", spellID = 999 }
        Fire("LOSS_OF_CONTROL_ADDED")
        now = 104
        losses[1] = nil
        ok, message = pcall(Fire, "LOSS_OF_CONTROL_UPDATE")
        rows = Rows()
        Check(ok and #rows == 2 and Ends(rows[2], "|L|?||1.5") and not table.concat(rows):find("SECRET_TYPE", 1, true),
            "a secret type or spell was written: " .. tostring(message) .. " / " .. table.concat(rows, " / "))

        -- A secret count is not read.
        count, losses[1] = secret, { startTime = secret, duration = secret }
        ok, message = pcall(Fire, "LOSS_OF_CONTROL_ADDED")
        count, losses[1] = 0, nil
        Fire("LOSS_OF_CONTROL_UPDATE")
        Check(ok and #Rows() == 2, "a secret count was read: " .. tostring(message))
    end
    ns.ToggleRecord()
    C_LossOfControl, issecretvalue, GetTime = savedLoss, savedSecret, savedTime
end

-- /trb check builds its report.
do
    InCombatLockdown = function() return false end
    Check(pcall(ns.ShowCheck) and TiboRoleBindCheckFrame, "the check window failed")
    local report = TiboRoleBindCheckFrame and TiboRoleBindCheckFrame.edit:GetText() or ""
    Check(report:find("class: " .. CLASS, 1, true) and not report:find("check failed", 1, true), "the check report failed")
    Check(report:find("| locale " .. LOCALE .. " | texts " .. LOCALE .. " (chosen: automatic) |", 1, true),
        "the check report names the client's language and the texts'")
end

-- The window, the welcome panel and the check box are kit windows: fitted
-- to the screen, closed by Esc once, and where the player left them is kept.
do
    InCombatLockdown = function() return false end
    ns.ShowWelcome()
    ns.ShowCheck()
    for _, name in ipairs({ "TiboRoleBindFrame", "TiboRoleBindWelcomeFrame", "TiboRoleBindCheckFrame" }) do
        local frame = _G[name]
        Check(frame and type(rawget(frame, "Fit")) == "function", name .. " is not a kit window")
        local listed = 0
        for _, special in ipairs(UISpecialFrames) do
            listed = listed + (special == name and 1 or 0)
        end
        Check(listed == 1, name .. " is listed " .. listed .. " times for Esc")
        if frame then
            frame:StopMovingOrSizing()
        end
        Check(TiboKitDB and TiboKitDB.windows and type(TiboKitDB.windows[name]) == "table",
            name .. " did not keep its place")
    end
end

-- /trb check shows its report in the kit's text window, with its title,
-- help and close button; a report taller than the window scrolls to its
-- end; in a fight it is refused. /trb debug still prints the state.
do
    local L, frame, savedPrint = ns.L, TiboRoleBindCheckFrame, print
    InCombatLockdown = function() return false end
    frame:Hide()
    SlashCmdList.TIBOROLEBIND("check")
    local text = frame.edit:GetText()
    Check(frame:IsShown() and frame.edit._multiLine and frame.copyText == text and text:find("class: " .. CLASS, 1, true)
        and frame.title._text == L["TiboRoleBind check"]
        and frame.help._text == L["All of the text is selected: press Ctrl+C (Cmd+C on macOS) to copy it."],
        "/trb check does not show its report, title and help in the text window")
    -- (the game measures the text: here 14 a line, in a view 300 tall)
    function frame.measure:GetStringHeight()
        local lines = 1
        for _ in self._text:gmatch("\n") do
            lines = lines + 1
        end
        return lines * 14
    end
    function frame.scroll:GetHeight() return 300 end
    ns.ShowCheck()
    local bar
    for _, w in ipairs(all) do
        if w._kind == "Slider" and w._points[1] and w._points[1].rel == frame.scroll then
            bar = w
        end
    end
    Check(frame.edit._h > 300 and bar and bar._shown and select(2, bar:GetMinMaxValues()) == frame.edit._h - 300,
        "a report taller than the check box does not scroll to its end")
    frame.close._scripts.OnClick(frame.close)
    Check(not frame:IsShown(), "the check box's X does not close it")

    local said = {}
    print = function(line) said[#said + 1] = tostring(line) end
    InCombatLockdown = function() return true end
    SlashCmdList.TIBOROLEBIND("check")
    Check(not frame:IsShown() and said[1] == L["TiboRoleBind: run the check out of combat."], "/trb check ran in a fight")
    InCombatLockdown = function() return false end
    said = {}
    SlashCmdList.TIBOROLEBIND("debug")
    Check(said[1] and said[1]:find("enabled=", 1, true), "/trb debug does not print the state")
    print = savedPrint
end

-- /trb with a word it does not know lists every command under a heading,
-- each line "/trb <command> - <help>" with the help in the player's
-- language, as /tibo lists its own.
do
    local said, savedPrint = {}, print
    print = function(line) said[#said + 1] = tostring(line) end
    SlashCmdList.TIBOROLEBIND("help")
    print = savedPrint
    Check(said[1] == ns.L["|cff66ccffTiboRoleBind|r commands:"], "the command list has no heading")
    local translated, listed = {}, {}
    for _, text in pairs(ns.LOCALES[LOCALE] or {}) do
        translated[text] = true
    end
    for index = 2, #said do
        local typed, help = said[index]:match("^  /trb ?(.-) %- (.+)$")
        listed[#listed + 1] = typed
        Check(help and (LOCALE == "enUS" or translated[help]), "a command without its help in this language: " .. said[index])
    end
    local commands = { "", "list", "welcome", "apply", "on", "off", "set", "mouse", "setup", "hud", "hud swap",
        "minimap", "check", "debug", "record" }
    Check(#listed == #commands, "the command list has " .. #listed .. " commands")
    for _, command in ipairs(commands) do
        local found = false
        for _, typed in ipairs(listed) do
            found = found or typed == command or typed:find("^" .. command .. " <") ~= nil
        end
        Check(found, "the command list leaves out /trb " .. command)
    end
end

-- The page in the game's options is the kit's (Kit.OptionsPage): its text,
-- and a button that opens the window and leaves it open. Nothing is made
-- from the game's button template.
do
    local page
    for _, w in ipairs(all) do
        if w._frame and rawget(w, "name") == "TiboRoleBind" and rawget(w, "button") then
            page = w
        end
    end
    Check(page and page.text._text == ns.L["TiboRoleBind has its own window. Type /trb or use the button below."]
        and page.button.text._text == ns.L["Open settings"], "no options page with its text and button")
    if page then
        TiboRoleBindFrame:Hide()
        page.button._scripts.OnClick(page.button)
        Check(TiboRoleBindFrame:IsShown(), "the options page's button does not open the window")
        page.button._scripts.OnClick(page.button)
        Check(TiboRoleBindFrame:IsShown(), "the options page's button closed the open window")
    end
    for _, w in ipairs(all) do
        Check(w._template ~= "UIPanelButtonTemplate", "a widget is made from the game's button template")
    end
end

-- Every tab says what it is for in the status bar. The header's "Off" is
-- grey, as the same setting's in the General tab; a missing Hekili is said
-- in the colour of what is missing.
do
    local UI = ns.UI
    for _, button in ipairs(UI.tabButtons) do
        button._scripts.OnClick(button, "LeftButton")
        Check(UI.hintText._text ~= "" and UI.statusDot._shown, "the " .. button.tabId .. " tab's status bar is empty")
    end
    local saved = TiboRoleBindCharDB.enabled
    TiboRoleBindCharDB.enabled = false
    UI.Refresh()
    local off, missing
    for _, w in ipairs(all) do
        if w._kind == "FontString" and w._parent == TiboRoleBindFrame and w._text == ns.L["Off"] then
            off = w
        end
        missing = missing or (w._kind == "FontString" and w._text == UI.Hex(UI.C_EMPTY) .. ns.L["Not installed"] .. "|r")
    end
    Check(off and off._tc and off._tc[1] == UI.C_MUTED[1] and off._tc[2] == UI.C_MUTED[2], "the header's Off is not grey")
    Check(ns.HelperState() ~= "missing" or missing, "a missing Hekili is not said in red")
    TiboRoleBindCharDB.enabled = saved
    UI.Refresh()
end

-- The General tab ends with the kit's look card (every Tibo window's size
-- and theme), redrawn with the window.
do
    local general, title, size = ns.UI.pages.General, nil, nil
    local function Inside(w)
        while w do
            if w == general then
                return true
            end
            w = w._parent
        end
    end
    local percent = tostring(math.floor(TiboKit.WindowScale() * 100 + 0.5))
    for _, w in ipairs(all) do
        if w._kind == "FontString" and w._text == kitNs.L["Look"] and Inside(w) then
            title = w
        elseif w._kind == "EditBox" and w._text == percent and Inside(w) then
            size = w
        end
    end
    Check(title and size, "the General tab has no look card showing the window size")
    -- A size set elsewhere (/tibo scale) shows when the tab is opened again.
    local before = TiboKit.WindowScale() * 100
    if size and TiboKit.SetWindowScale(120) then
        for _, button in ipairs(ns.UI.tabButtons) do
            if button.tabId == "General" then
                button._scripts.OnClick(button, "LeftButton")
            end
        end
        Check(size._text == "120", "the look card shows " .. tostring(size._text) .. " after /tibo scale 120")
        TiboKit.SetWindowScale(before)
    end
end

-- The Roles tab's drop slot: a mount from the collection, in either form the
-- cursor may give it, becomes the role's macro "/cast <name>"; a spell and an
-- item stay overrides; anything else stores nothing, stays on the cursor and
-- is named in the chat; a click with an empty cursor says nothing.
do
    local UI, db = ns.UI, TiboRoleBindCharDB
    local drop = UI.detail.drop
    local saved = { GetCursorInfo, ClearCursor, C_MountJournal, GetCompanionInfo, print, ns.RequestApply,
        db.overrides, db.macros, UI.detailRole }
    local cursor, said = nil, {}
    GetCursorInfo = function() if cursor then return unpack(cursor, 1, cursor.n) end end
    ClearCursor = function() cursor = nil end
    C_MountJournal = { GetMountInfoByID = function(id) return id == 7 and "Dire Wolf" or nil, id == 7 and 6654 or nil end }
    GetCompanionInfo = function(kind, index) return 101, kind == "MOUNT" and index == 3 and "Wolf" or nil, nil end
    print = function(line) said[#said + 1] = tostring(line) end
    ns.RequestApply = function() end
    db.overrides, db.macros, UI.detailRole = {}, {}, "mount"
    local function Drop(...)
        cursor, said = { n = select("#", ...), ... }, {}
        drop._scripts.OnReceiveDrag(drop)
    end

    Drop("mount", 7)
    Check(db.macros.mount == "/cast " .. ns.SpellName(6654) and db.overrides.mount == nil and cursor == nil,
        "a journal mount ends as " .. tostring(db.macros.mount))
    db.macros.mount = nil
    Drop("companion", 3, "MOUNT")
    Check(db.macros.mount == "/cast Wolf" and cursor == nil, "a companion mount ends as " .. tostring(db.macros.mount))
    db.macros.mount = nil
    Drop("companion", 3, "CRITTER")
    Check(db.macros.mount == nil and cursor ~= nil and #said == 1, "a critter is taken as a mount")
    Drop("battlepet", "x", nil, 9)
    Check(db.macros.mount == nil and db.overrides.mount == nil and cursor ~= nil
        and #said == 1 and said[1]:find("battlepet, x, nil, 9", 1, true), "an unknown cursor kind: " .. tostring(said[1]))
    Drop("item", 5)
    Check(db.overrides.mount == "item:5" and db.macros.mount == nil and #said == 0, "an item drop is not an override")
    Drop("spell", 1, "spell", 6654)
    Check(db.overrides.mount == "spell:6654" and #said == 0, "a spell drop is not an override")
    cursor, said = nil, {}
    drop._scripts.OnClick(drop)
    Check(#said == 0, "a click with an empty cursor printed " .. tostring(said[1]))

    GetCursorInfo, ClearCursor, C_MountJournal, GetCompanionInfo, print, ns.RequestApply,
        db.overrides, db.macros, UI.detailRole = unpack(saved, 1, 9)
    UI.Refresh()
end

-- The window and the welcome panel are resizable with the kit's grip, on
-- both axes, from their base size up: what follows the size follows a drag
-- (the Visuals and General tabs' cards and help panels its width too),
-- every tab redraws at the smallest size and at a larger one, the size is
-- saved, and the window made again (the UI files loaded afresh) opens at it,
-- laid out for it; a double click goes back to the base size. Opened as the
-- game does: the mock's Show runs no OnShow, where the kit first lays a
-- window out.
do
    local saved = { InCombatLockdown, ns.ReportError, TiboRoleBindFrame, TiboRoleBindWelcomeFrame }
    local errors = {}
    InCombatLockdown = function() return false end
    ns.ReportError = function(where, message) errors[#errors + 1] = where .. ": " .. tostring(message) end
    UIParent._w, UIParent._h = 2838, 1200 -- (room to grow)
    local function Open(frame)
        frame:Show()
        frame._scripts.OnShow(frame)
    end
    -- A drag of `frame`'s grip to `width` by `height`, let go; true unless
    -- its layout failed.
    local function Drag(frame, width, height)
        frame.GetLeft, frame.GetTop = function() return 100 end, function() return 1100 end -- (the mock places nothing)
        local grip = frame.grip
        local ok, message = pcall(function()
            grip._scripts.OnMouseDown(grip, "LeftButton")
            frame:SetSize(width, height) -- (the game sizing it, and its OnSizeChanged)
            frame._scripts.OnSizeChanged(frame, width, height)
            grip._scripts.OnUpdate(grip, 0.016)
            grip._scripts.OnMouseUp(grip, "LeftButton")
        end)
        frame.GetLeft, frame.GetTop = nil, nil
        Check(ok, "a drag of " .. frame:GetName() .. "'s grip failed: " .. tostring(message))
    end
    local function Size(name)
        local size = TiboKitDB.sizes and TiboKitDB.sizes[name]
        return size and size[1], size and size[2]
    end
    -- Whether the cards of the Visuals and General tabs of `UI` share the
    -- page's width at window width `width`: each ends at the left column's
    -- right edge or the page's, the right column's start after the left's.
    local function Columns(UI, width)
        local page, column = width - 40, (width - 40 - 12) / 2
        for _, name in ipairs({ "Visuals", "General" }) do
            local cards, right = 0, 0
            for _, w in ipairs(all) do
                local at = w._parent == UI.pages[name] and w._w and w._points[1]
                if at then
                    local edge = at.x + w._w
                    if not (at.x == 0 and (edge == column or edge == page)
                        or at.x == column + 12 and edge == page) then
                        return false
                    end
                    cards, right = cards + 1, right + (at.x == column + 12 and 1 or 0)
                end
            end
            if cards < 4 or right < 2 then
                return false
            end
        end
        return true
    end
    -- Whether the main window of `UI` is `width` by `height` and laid out for it.
    local function Fits(UI, width, height)
        local frame, side, pageHeight = UI.frame, width - 40 - UI.AREA_W - 12, height - UI.HEADER - UI.FOOTER - 28
        local roles, general = UI.pages.Roles, UI.helpCards.General
        return frame:GetWidth() == width and frame:GetHeight() == height
            and UI.bindBar._w == width - 40 and UI.palette._w == width - 40 and UI.legend._w == width - 40
            and UI.inspector._w == side and UI.inspector.body._w == side - 24 and UI.inspector.choose._w == side - 24
            and UI.keyboardButton._w == side and UI.mouseButton._w == side and UI.setupText._w == width - 44
            and UI.pages.Keyboard._w == UI.AREA_W and roles._w == width - 40 and roles._h == pageHeight
            and UI.detail.card._w == width - 40 - 332 and UI.detail.card._h == pageHeight
            and UI.detail.macro._w == width - 40 - 364 and UI.shareBox._w == width - 68
            and general._w == width - 40 and general.body._w == width - 72
            and general._points[1].y - general._h == -pageHeight -- (down to the page's foot)
            and UI.helpCards.Visuals._w == width - 40 and UI.helpCards.Visuals._h == pageHeight - 412
            and Columns(UI, width) and UI.hintText._w == width - 64
    end
    -- Every tab of `UI`'s window shown, without an error.
    local function EveryTab(UI, what)
        local before = #errors
        for _, button in ipairs(UI.tabButtons) do
            button._scripts.OnClick(button, "LeftButton")
        end
        Check(#errors == before, "a tab failed " .. what .. ": " .. tostring(errors[before + 1]))
    end

    local UI, frame = ns.UI, TiboRoleBindFrame
    TiboKitDB.sizes = TiboKitDB.sizes or {}
    TiboKitDB.sizes.TiboRoleBindFrame, TiboKitDB.sizes.TiboRoleBindWelcomeFrame = nil, nil
    Open(frame)
    Check(Fits(UI, 960, 680) and frame.grip, "the window does not open at its base size, 960 by 680, with a grip")
    EveryTab(UI, "at 960 by 680")
    Drag(frame, 1300, 900)
    local width, height = Size("TiboRoleBindFrame")
    Check(Fits(UI, 1300, 900) and width == 1300 and height == 900,
        ("dragged to 1300 by 900: not laid out for it, or not saved (%s by %s)"):format(tostring(width), tostring(height)))
    EveryTab(UI, "at 1300 by 900")
    Drag(frame, 700, 500)
    width, height = Size("TiboRoleBindFrame")
    Check(Fits(UI, 960, 680) and width == 960 and height == 680, "dragged under the base size: not kept at 960 by 680")
    Drag(frame, 1300, 900)

    -- The welcome panel: its texts follow the width; its base height has the
    -- wheel block or not, and is its smallest.
    ns.ShowWelcome()
    local welcome = TiboRoleBindWelcomeFrame
    Open(welcome)
    local base = welcome.wheel._shown and 535 or 400
    local function Welcomes(w, h)
        return welcome:GetWidth() == w and welcome:GetHeight() == h and welcome.notes._w == w - 40
            and welcome.notes._h == 146 and welcome.wheelText._w == w - 40 and welcome.wheel._w == w - 40
    end
    Check(Welcomes(540, base) and welcome.grip, "the welcome panel does not open at its base size, 540 by " .. base)
    Drag(welcome, 800, 700)
    width, height = Size("TiboRoleBindWelcomeFrame")
    Check(Welcomes(800, 700) and width == 800 and height == 700, "the welcome panel dragged to 800 by 700: not laid out or saved")
    Drag(welcome, 300, 300)
    Check(Welcomes(540, base), "the welcome panel dragged under its base size: not kept at it")
    Drag(welcome, 800, 700)
    -- Its base height follows the wheel block (frame:SetBaseSize), under a
    -- saved size that still wins.
    welcome.SetBaseSize(welcome, 540, 400)
    Check(Welcomes(800, 700), "the welcome panel's base changed under a saved size: the size changed")
    ns.ShowWelcome()
    welcome:Hide()
    frame:Hide()

    -- Made again, as after a reload: at the saved sizes, laid out for them.
    local again = setmetatable({}, { __index = ns })
    for line in io.lines("TiboRoleBind.toc") do
        if line:match("^UI/.+%.lua$") then assert(loadfile(line))("TiboRoleBind", again) end
    end
    again.ToggleUI()
    Check(TiboRoleBindFrame ~= frame and Fits(again.UI, 1300, 900), "made again, the window does not open at 1300 by 900")
    frame = TiboRoleBindFrame
    Open(frame)
    EveryTab(again.UI, "made again at 1300 by 900")
    again.ShowWelcome()
    welcome = TiboRoleBindWelcomeFrame
    Open(welcome)
    Check(welcome ~= saved[4] and Welcomes(800, 700), "made again, the welcome panel does not open at 800 by 700")
    -- A double click on the grip forgets the size: the base again.
    frame.grip._scripts.OnDoubleClick(frame.grip, "LeftButton")
    welcome.grip._scripts.OnDoubleClick(welcome.grip, "LeftButton")
    Check(Fits(again.UI, 960, 680) and Welcomes(540, base) and not Size("TiboRoleBindFrame")
        and not Size("TiboRoleBindWelcomeFrame"), "a double click on the grips: not back to the base sizes")
    EveryTab(again.UI, "back at 960 by 680")
    -- No wheel keys: no wheel block, and its base 135 less.
    local template = ns.Template
    ns.Template = function() return {} end
    again.ShowWelcome()
    Open(welcome) -- (the kit sizes it again as it shows: from its base)
    Check(Welcomes(540, 400) and not welcome.wheel._shown, "without wheel keys, the welcome panel is not 540 by 400")
    ns.Template = template
    again.ShowWelcome()
    Check(Welcomes(540, base), "with the wheel keys back, the welcome panel is not 540 by " .. base)
    frame:Hide()
    welcome:Hide()

    UIParent._w, UIParent._h = 1366, 768
    InCombatLockdown, ns.ReportError, TiboRoleBindFrame, TiboRoleBindWelcomeFrame = unpack(saved, 1, 4)
end

-- The language chosen on TiboKit's Look card over the client's: the kit
-- loaded afresh on a `client` with `chosen` saved in TiboKitDB, and its
-- ADDON_LOADED, then this addon's texts (Locales/ and Locale.lua) as they
-- load after it. Returns their ns.L; the kit of the run is put back.
local function TextsShown(client, chosen)
    local kit, db, clientLocale = TiboKit, TiboKitDB, GetLocale
    GetLocale = function() return client end
    TiboKitDB = { language = chosen }
    local from, kitNs = #PREVIEW_MOCK.all + 1, {}
    for line in io.lines("../TiboKit/TiboKit.toc") do
        if line:match("%.lua$") then assert(loadfile("../TiboKit/" .. line))("TiboKit", kitNs) end
    end
    for index = from, #PREVIEW_MOCK.all do
        local w = PREVIEW_MOCK.all[index]
        if w._frame and w._scripts.OnEvent and not w._name then w._scripts.OnEvent(w, "ADDON_LOADED", "TiboKit") end
    end
    local texts = {}
    for line in io.lines("TiboRoleBind.toc") do
        if line:match("^Locales/.+%.lua$") or line == "Locale.lua" then assert(loadfile(line))("TiboRoleBind", texts) end
    end
    TiboKit, TiboKitDB, GetLocale = kit, db, clientLocale
    return texts.L
end
-- Whether `L` holds `code`'s text for every key the Spanish has (English:
-- enUS's, else the key).
local function In(L, code)
    for key in pairs(ns.LOCALES.esES) do
        if L[key] ~= (ns.LOCALES[code] and ns.LOCALES[code][key] or ns.LOCALES.enUS[key] or key) then return false end
    end
    return true
end
if LOCALE == "enUS" then
    Check(In(TextsShown("enUS", "esES"), "esES"), "an enUS client with Español chosen is not in Spanish")
elseif LOCALE == "esES" then
    Check(In(TextsShown("esES", "enUS"), "enUS"), "an esES client with English chosen is not in English")
elseif LOCALE == "frFR" then
    Check(In(TextsShown("frFR", "enUS"), "enUS"), "a frFR client with English chosen is not in English")
    Check(In(TextsShown("frFR", nil), "frFR"), "a frFR client with nothing chosen is not in French")
end

return failures

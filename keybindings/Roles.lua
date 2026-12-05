-- RoleBind - role-based keybinds. License: GPL-3.0-or-later.
local _, ns = ...

-- Fixed, ordered list of roles. The template maps each role to a key once,
-- and every class fills the role with its own spell.
ns.ROLES = {
    "interrupt",
    "stun_main",
    "cc_quick",
    "defensive_major",
    "panic",
    "mobility",
    "cc_long",
    "defensive_minor",
    "potion",
    "builder",
    "finisher",
    "maintain_buff",
    "dot",
    "opener",
    "aoe",
    "cd_offensive",
    "utility",
    "self_heal_ooc",
    "mount",
    -- Free slots: no function of their own. Each class table gives them a
    -- default and each character can put anything there.
    "extra_1",
    "extra_2",
    "extra_3",
    "extra_4",
    "extra_5",
    "extra_6",
    -- Free slots 7 to 15 sit on the Shift layer in the default layout: the
    -- other version of the key under them, cooldowns and preparation.
    "extra_7",
    "extra_8",
    "extra_9",
    "extra_10",
    "extra_11",
    "extra_12",
    "extra_13",
    "extra_14",
    "extra_15",
    "zoom_in",
    "zoom_out",
}

-- Game keybind commands, as roles: a key that RoleBind takes does only what
-- the overlay shows for it, so the camera zoom is a role the player can see
-- and move like any other. CAMERAZOOMIN / CAMERAZOOMOUT are the game's
-- binding names (seen in game, /rolebind check).
-- TODO: the icon paths are from memory of the classic icon set; a missing
-- one draws blank.
ns.KEY_COMMANDS = {
    zoom_in  = { command = "CAMERAZOOMIN",  name = "Zoom in",  icon = "Interface\\Icons\\INV_Misc_Spyglass_03" },
    zoom_out = { command = "CAMERAZOOMOUT", name = "Zoom out", icon = "Interface\\Icons\\INV_Misc_Spyglass_02" },
}

-- Pet commands, as roles of their own for the classes with a pet (hunter and
-- warlock, see below); no default key. `icon` names the global that
-- holds the texture the game's pet bar uses.
-- Blizzard's UI source for 1.60.1 defines both texture globals in
-- PetActionBar.lua and registers PET_ATTACK and PET_FOLLOW as secure slash
-- commands (docs/research-phase8.md, part 7).
-- TODO: the "/petattack" and "/petfollow" spellings come from the wiki's
-- Macro commands page, which is not tagged by client (the command texts are
-- not in Blizzard's source).
ns.PET_COMMANDS = {
    pet_attack = { text = "/petattack", name = "Pet: attack", icon = "PET_ATTACK_TEXTURE" },
    pet_back   = { text = "/petfollow", name = "Pet: follow", icon = "PET_FOLLOW_TEXTURE" },
}

ns.ROLE_SET = {}
for _, role in ipairs(ns.ROLES) do
    ns.ROLE_SET[role] = true
end
-- A layout shared by a hunter must import on any class, so the pet roles are
-- always valid; only the classes with a pet list them.
-- Seen in game (/rolebind check, 2026-11-26): UnitClass answers while
-- the addon files load.
do
    local _, class = UnitClass("player")
    for _, role in ipairs({ "pet_attack", "pet_back" }) do
        ns.ROLE_SET[role] = true
        if class == "HUNTER" or class == "WARLOCK" then
            ns.ROLES[#ns.ROLES + 1] = role
        end
    end
end

-- Racial abilities, by the role they serve (spell IDs). A racial is the last
-- candidate of its role: it is used when the class has nothing known for it.
-- When the class does fill that role, the racial moves to an empty role
-- (see MovedRacials in Apply.lua).
-- Which role each one serves is a design choice, not something measured.
-- IDs checked against wowhead.com/forever on 2026-11-24, except the ones
-- marked below (docs/research-phase7.md, part B.1).
-- Cannibalize 20577 (warcraft.wiki.gg and warcrafttavern.com): in Forever it
-- restores health and mana, so it serves self_heal_ooc. Skyborne races
-- (method.gg only; the wiki gives the names but no IDs): Walk On Air 1259416
-- (both factions, a 10 s glide) goes to utility and Skysight 1259686 (Horde,
-- a movement speed boost) to mobility.
-- TODO: Read Ley Line 1259705 (Alliance, active) is not bound: what it
-- regenerates is not clear from the sources. Passives need no key: Touch of
-- the Grave 1260189 (Tavern), Wind Blessed 1259710 and Elemental Insight
-- 1259707 (method.gg). The Skyborne IDs have a single source.
ns.RACIALS = {
    cd_offensive    = { 20572, 20554 }, -- Blood Fury, Berserking
    stun_main       = { 20549 },        -- War Stomp
    panic           = { 7744 },         -- Will of the Forsaken
    defensive_minor = { 20594 },        -- Stoneform
    mobility        = { 20589, 1259686 }, -- Escape Artist, Skysight
    utility         = { 20580, 20600, 1259416 }, -- Shadowmeld, Perception, Walk On Air
    self_heal_ooc   = { 20577 },        -- Cannibalize
}

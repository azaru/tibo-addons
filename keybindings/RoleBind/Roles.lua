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
}

ns.ROLE_SET = {}
for _, role in ipairs(ns.ROLES) do
    ns.ROLE_SET[role] = true
end

-- Racial abilities, by the role they serve (spell IDs). A racial is the last
-- candidate of its role: it is used when the class has nothing known for it.
-- When the class does fill that role, the racial moves to an empty role
-- (see MovedRacials in Apply.lua).
-- Which role each one serves is a design choice, not something measured.
-- IDs checked against wowhead.com/forever on 2026-11-24.
-- TODO: Cannibalize and the two Skyborne races are unverified.
ns.RACIALS = {
    cd_offensive    = { 20572, 20554 }, -- Blood Fury, Berserking
    stun_main       = { 20549 },        -- War Stomp
    panic           = { 7744 },         -- Will of the Forsaken
    defensive_minor = { 20594 },        -- Stoneform
    mobility        = { 20589 },        -- Escape Artist
    utility         = { 20580, 20600 }, -- Shadowmeld, Perception
}

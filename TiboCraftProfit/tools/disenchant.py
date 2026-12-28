"""Classic disenchant results, which are server loot tables and not in the client data.

The client's ItemDisenchantLoot table gives the brackets (item class, quality, item level range);
this gives what each bracket yields. Keyed by (quality, item class, bracket MinLevel) as in
ItemDisenchantLoot; each result is (chance %, min count, max count, item name).
Source: warcraft.wiki.gg/wiki/Disenchanting_tables (Classic rows), and Wowhead Forever's observed results
(the "Disenchanted from" lists of each material) where Forever differs. Of the low rare brackets, armor 5-15,
armor 16-20 and weapons 16-20 were observed there, but for the dust of weapons 16-20, a guess.
SPLITS gives some items of a client bracket results of their own, which the client's brackets can't tell apart.
"""

UNCOMMON, RARE, EPIC = 2, 3, 4
WEAPON, ARMOR = 2, 4

# Uncommon brackets: (min level, dust, dust counts, essence, essence counts, shard)
_UNCOMMON = [
    (5, "Strange Dust", (1, 2), "Lesser Magic Essence", (1, 2), None),
    (16, "Strange Dust", (2, 3), "Greater Magic Essence", (1, 2), "Small Glimmering Shard"),
    (21, "Strange Dust", (4, 6), "Lesser Astral Essence", (1, 2), "Small Glimmering Shard"),
    (26, "Soul Dust", (1, 2), "Greater Astral Essence", (1, 2), "Large Glimmering Shard"),
    (31, "Soul Dust", (2, 5), "Lesser Mystic Essence", (1, 2), "Small Glowing Shard"),
    (36, "Vision Dust", (1, 2), "Greater Mystic Essence", (1, 2), "Large Glowing Shard"),
    (41, "Vision Dust", (2, 5), "Lesser Nether Essence", (1, 2), "Small Radiant Shard"),
    (46, "Dream Dust", (1, 2), "Greater Nether Essence", (1, 2), "Large Radiant Shard"),
    (51, "Dream Dust", (2, 5), "Lesser Eternal Essence", (1, 2), "Small Brilliant Shard"),
    (56, "Illusion Dust", (1, 2), "Greater Eternal Essence", (1, 2), "Large Brilliant Shard"),
    (61, "Illusion Dust", (2, 5), "Greater Eternal Essence", (2, 3), "Large Brilliant Shard"),
]
# Forever: weapons of these brackets give this essence, not the Classic one armor still does
# (Wowhead Forever: 70 to 80% of each weapon's disenchants, over 5,000 in all, and never an Astral Essence).
_WEAPON_ESSENCE = {21: "Greater Magic Essence", 26: "Greater Magic Essence"}


def _uncommon_chances(cls, level):
    """(dust %, essence %, shard %). Armor is mostly dust, weapons mostly essence."""
    if level == 5:
        dust, essence, shard = 80, 20, 0
    elif level == 21:
        dust, essence, shard = 75, 15, 10
    elif level >= 51 and cls == WEAPON:
        return 22, 75, 3
    else:
        dust, essence, shard = 75, 20, 5
    return (dust, essence, shard) if cls == ARMOR else (essence, dust, shard)


TABLE = {}
for cls in (WEAPON, ARMOR):
    for level, dust, dust_n, essence, essence_n, shard in _UNCOMMON:
        d, e, s = _uncommon_chances(cls, level)
        if cls == WEAPON:
            essence = _WEAPON_ESSENCE.get(level, essence)
        results = [(d, *dust_n, dust), (e, *essence_n, essence)]
        if shard:
            results.append((s, 1, 1, shard))
        TABLE[(UNCOMMON, cls, level)] = results

    for level, shard in [(5, "Small Glimmering Shard"), (16, "Small Glimmering Shard"),
                         (21, "Small Glimmering Shard"), (26, "Large Glimmering Shard"),
                         (31, "Small Glowing Shard"), (36, "Large Glowing Shard"), (41, "Small Radiant Shard"),
                         (46, "Large Radiant Shard"), (51, "Small Brilliant Shard")]:
        TABLE[(RARE, cls, level)] = [(100, 1, 1, shard)]
    # Forever: no Nexus Crystal, not Classic's 0.5% (Wowhead Forever: none in 10,857 armor disenchants of 199 items,
    # where 0.5% would give about 54; weapons barely recorded, taken as the same).
    for level in (56, 61):
        TABLE[(RARE, cls, level)] = [(100, 1, 1, "Large Brilliant Shard")]

    TABLE[(EPIC, cls, 40)] = [(100, 2, 4, "Small Radiant Shard")]
    TABLE[(EPIC, cls, 46)] = [(100, 2, 4, "Large Radiant Shard")]
    TABLE[(EPIC, cls, 51)] = [(100, 2, 4, "Small Brilliant Shard")]
    TABLE[(EPIC, cls, 56)] = [(100, 1, 1, "Nexus Crystal")]
    # Forever: 1 crystal, not Classic's 1-2 (Wowhead Forever: 1 in all 265 disenchants of 28 epics of item level
    # 61 to 70; Classic Era's rows are half 1 and half 2). Not seen in game.
    TABLE[(EPIC, cls, 61)] = [(100, 1, 1, "Nexus Crystal")]

# Forever's own bracket, for its new low rares: no shard (Wowhead Forever: 78% and 22% of 768 disenchants).
TABLE[(RARE, ARMOR, 5)] = [(80, 2, 3, "Strange Dust"), (20, 2, 3, "Lesser Magic Essence")]
# Forever: no shard here either, and each count one more than an uncommon's of the same level. Armor: Cavedweller
# Bracers (14147), 61 disenchants (Wowhead Forever): dust in 46, 3 or 4 half and half; essence in 14, 2 or 3; and one
# Small Glimmering Shard, left out: no other rare of this level that is new in Forever is in that shard's list. Seen in
# game: 4 dust, once.
TABLE[(RARE, ARMOR, 16)] = [(75, 3, 4, "Strange Dust"), (25, 2, 3, "Greater Magic Essence")]
# Weapons: Greater Magic Essence in 75.4% of 1,771 disenchants of 19 items, 2 or 3 half and half (Wowhead Forever); the
# other quarter wasn't listed, so Strange Dust 3-4 is a guess by armor's.
TABLE[(RARE, WEAPON, 16)] = [(75, 2, 3, "Greater Magic Essence"), (25, 3, 4, "Strange Dust")]

# Splits: (quality, item class, min item level, min item ID, results). The items of the client bracket of at least
# that item level and that item ID disenchant this way instead, but not crafts (build_recipes.py keeps any item a
# recipe makes on its client bracket).
# Forever's own epic armor drops of item level 65 and up give both a crystal and an essence, each always 1 (Wowhead
# Forever: each in 176 of 200 disenchants of 24 items, all drops, IDs 278203-278992 and 279511-279515, item levels
# 65-70; some gave only one). The essence's description says it comes from disenchanting items from Hyjal Summit or
# Barrow Deeps, and no crafted epic of 65 was recorded, so crafts keep the plain crystal. The client data lists none
# of those drops, so the split's item list is empty: it acts in game, on items matched by level and ID.
# The chances are each material's own, so they sum over 100: the addon counts each chance times its count. Older
# epics (item level 61-62, Classic's and Forever's) gave the crystal in 89 of 89 and never the essence; none of 63-64
# or an old Classic epic of 65+ was recorded, so those keep the plain bracket's crystal. Not seen in game.
SPLITS = [(EPIC, ARMOR, 65, 200001, [(88, 1, 1, "Nexus Crystal"), (88, 1, 1, "Malleable Essence of Nature")])]

local _, addon = ...

-- Aura IDs verified at https://nether.wowhead.com/forever/tooltip/spell/{ID}
-- (each listed rank checked; verification details in AGENTS.md).
-- English names remain for spellbook/casting and aura APIs without spell IDs.
-- Ranked lists start with castable ranks in ascending order, then equivalent group auras.
-- Group auras can satisfy the requirement; buttons cast single-target spells.
-- Entries without a class are shared; activated spells still have to be learned.
addon.reminders = {
    -- Only the umbrella has a reminder. Individual benefits can veto conflicts.
    -- https://nether.wowhead.com/forever/tooltip/spell/1229741
    { key = "camp", name = "Camp Benefits", auraIDs = { 1229741 }, reminderOnly = true,
        icon = "Interface\\Icons\\inv_camelot_camping_campbenefits" },
    { key = "dragonslayer", name = "Rallying Cry of the Dragonslayer", auraIDs = { 22888 },
        worldBuff = true, reminderOnly = true, icon = "Interface\\Icons\\inv_misc_head_dragon_01" },
    { key = "warchief", name = "Warchief's Blessing", auraIDs = { 16609 },
        worldBuff = true, reminderOnly = true, icon = "Interface\\Icons\\spell_arcane_teleportorgrimmar" },
    { key = "mark", ranked = true, partyCast = true, class = "DRUID", name = "Mark of the Wild", alternate = "Gift of the Wild",
        -- Mark IDs in ascending rank order, followed by equivalent Gift auras.
        auraIDs = { 1126, 5232, 6756, 5234, 8907, 9884, 9885, 21849, 21850 },
        equivalentRanks = { [21849] = 6, [21850] = 7 } },
    -- Fire Shield base damage by aura ID, verified at the same Forever endpoint.
    { key = "thorns", ranked = true, class = "DRUID", name = "Thorns", auraIDs = { 467, 782, 1075, 8914, 9756, 9910 },
        fireShieldDamage = { [2947] = 5, [8316] = 7, [8317] = 9, [11770] = 11, [11771] = 13 } },
    { key = "demonskin", ranked = true, class = "WARLOCK", name = "Demon Skin", auraIDs = { 687, 696 } },
    -- Each spell creates the item at the same rank, not an aura.
    { key = "conjurewater", ranked = true, class = "MAGE", name = "Conjure Water",
        spellIDs = { 5504, 5505, 5506, 6127, 10138, 10139, 10140 },
        waterIDs = { 5350, 2288, 2136, 3772, 8077, 8078, 8079 } },
    { key = "frostarmor", ranked = true, class = "MAGE", name = "Frost Armor", auraIDs = { 168, 7300, 7301 } },
    { key = "arcaneintellect", ranked = true, partyCast = true, class = "MAGE", name = "Arcane Intellect", alternate = "Arcane Brilliance",
        auraIDs = { 1459, 1460, 1461, 10156, 10157, 23028 }, equivalentRanks = { [23028] = 5 } },
    -- https://nether.wowhead.com/forever/tooltip/spell/1259686
    -- Racial availability is gated by the learned spell, not a race token.
    -- No resulting aura ID is exposed; this reminder checks cooldown only.
    { key = "skysight", name = "Skysight", cooldown = true, racial = true,
        auraIDs = {}, icon = "Interface\\Icons\\ability_skyreach_lens_flare" },
    { key = "poison", class = "ROGUE", name = "Weapon Poison", poison = true, item = true,
        icon = "Interface\\Icons\\ability_rogue_dualweild" },
    { key = "fortitude", ranked = true, partyCast = true, class = "PRIEST", name = "Power Word: Fortitude", alternate = "Prayer of Fortitude",
        auraIDs = { 1243, 1244, 1245, 2791, 10937, 10938, 21562, 21564 }, equivalentRanks = { [21562] = 5, [21564] = 6 } },
    { key = "spirit", ranked = true, partyCast = true, class = "PRIEST", name = "Divine Spirit", alternate = "Prayer of Spirit",
        auraIDs = { 14752, 14818, 14819, 27841, 27681 }, equivalentRanks = { [27681] = 4 } },
    { key = "fire", ranked = true, class = "PRIEST", name = "Inner Fire", auraIDs = { 588, 7128, 602, 1006, 10951, 10952 } },
    { key = "shadowguard", ranked = true, class = "PRIEST", name = "Shadowguard", auraIDs = { 18137, 19308, 19309, 19310, 19311, 19312 } },
    { key = "shadowprotection", ranked = true, partyCast = true, class = "PRIEST", name = "Shadow Protection", alternate = "Prayer of Shadow Protection",
        auraIDs = { 976, 10957, 10958, 27683 }, equivalentRanks = { [27683] = 3 } },
    -- Each Well Fed ID's Forever buffspells explicitly includes +5% kill XP.
    -- Sources: https://nether.wowhead.com/forever/tooltip/spell/{ID}
    -- Full supported-food audit and mapping limitations: AGENTS.md.
    { key = "food", name = "Well Fed XP Boost",
        auraIDs = { 1243969, 1248406, 1248420, 1248421, 1248422, 1248688,
            1249519, 1249520, 1249521, 1249523, 1249907, 1249926, 1249927 },
        item = true, icon = "Interface\\Icons\\INV_Misc_Food_18" },
    -- Client-observed; verified: https://nether.wowhead.com/forever/tooltip/spell/429959
    { key = "sleepingbag", name = "Well-Rested", auraIDs = { 429959 },
        item = true, icon = "Interface\\Icons\\INV_Misc_Bag_BigBagofEnchantments" },
    -- Informational only: no automatic equipment changes or click action.
    -- https://nether.wowhead.com/forever/tooltip/item/9452
    { key = "hydrocane", name = "Hydrocane", gear = true, reminderOnly = true,
        icon = "Interface\\Icons\\INV_Staff_15" },
    -- Click only opens a chat draft; no secure cast or automatic whisper.
    -- https://nether.wowhead.com/forever/tooltip/spell/131
    -- https://nether.wowhead.com/forever/tooltip/spell/5697
    { key = "waterbreathing", name = "Water Breathing", alternate = "Unending Breath",
        auraIDs = { 131, 5697 }, reminderOnly = true, icon = "Interface\\Icons\\spell_shadow_demonbreath",
        whisper = { class = "WARLOCK", level = 16, spell = "Unending Breath", breath = true,
            fallback = { class = "SHAMAN", level = 22 } } },
    { key = "imbue", class = "MAGE", name = "Weapon imbue scroll", coating = "imbue", item = true, reminderOnly = true,
        icon = "Interface\\Icons\\INV_10_Inscription2_RepContracts_Scroll_02_UpRez_Color2" },
    { key = "sharpening", name = "Sharpening Stone", item = true, reminderOnly = true, coating = "sharp",
        icon = "Interface\\Icons\\INV_Stone_SharpeningStone_01" },
    { key = "elemental", name = "Elemental Sharpening Stone", item = true, reminderOnly = true, coating = "melee",
        icon = "Interface\\Icons\\INV_Stone_02" },
    { key = "weightstone", name = "Weightstone", item = true, reminderOnly = true, coating = "blunt",
        icon = "Interface\\Icons\\INV_Stone_Weightstone_04" },
    { key = "manaoil", name = "Mana Oil", item = true, reminderOnly = true, coating = "oil",
        icon = "Interface\\Icons\\INV_Potion_99" },
    { key = "wizardoil", name = "Wizard Oil", item = true, reminderOnly = true, coating = "oil",
        icon = "Interface\\Icons\\INV_Potion_104" },
    { key = "fishing", name = "Fishing lure", supplies = true, reminderOnly = true,
        icon = "Interface\\Icons\\INV_Misc_Gem_Variety_02" },
    { key = "spiritScroll", item = true,
        name = "Spirit", alternate = "Divine Spirit", other = "Prayer of Spirit",
        auraIDs = { 8112, 8113, 8114, 12177, 14752, 14818, 14819, 27841, 27681 },
        icon = "Interface\\Icons\\INV_Scroll_01" },
    { key = "intellect", name = "Intellect", item = true, alternate = "Arcane Intellect", other = "Arcane Brilliance",
        auraIDs = { 8096, 8097, 8098, 12176, 1459, 1460, 1461, 10156, 10157, 23028 } },
    { key = "strength", name = "Strength", item = true, auraIDs = { 8118, 8119, 8120, 12179 },
        icon = "Interface\\Icons\\INV_Scroll_02" },
    { key = "agility", name = "Agility", item = true,
        auraIDs = { 8115, 8116, 8117, 12174 }, icon = "Interface\\Icons\\INV_Scroll_02" },
    { key = "stamina", name = "Stamina", item = true,
        auraIDs = { 8099, 8100, 8101, 12178 }, icon = "Interface\\Icons\\INV_Scroll_07" },
    { key = "protection", name = "Armor", item = true,
        auraIDs = { 8091, 8094, 8095, 12175 }, icon = "Interface\\Icons\\INV_Scroll_07" },
    -- https://nether.wowhead.com/forever/tooltip/spell/20217 and /spell/25898
    { key = "askkings", name = "Blessing of Kings", alternate = "Greater Blessing of Kings",
        auraIDs = { 20217, 25898 }, reminderOnly = true,
        icon = "Interface\\Icons\\spell_magic_magearmor",
        whisper = { class = "PALADIN", level = 4, kingsLevel = 20,
            wisdom = { level = 14, name = "Blessing of Wisdom", alternate = "Greater Blessing of Wisdom",
                auraIDs = { 19742, 19850, 19852, 19853, 19854, 25290, 25894, 25918 },
                icon = "Interface\\Icons\\spell_holy_sealofwisdom" },
            might = { name = "Blessing of Might", alternate = "Greater Blessing of Might",
                auraIDs = { 19740, 19834, 19835, 19836, 19837, 19838, 25291, 25782, 25916 },
                icon = "Interface\\Icons\\spell_holy_fistofjustice" } } },
}

-- Share aura IDs (including group variants) with the matching self-cast reminders.
local groupIcons = {
    mark = "spell_nature_regeneration",
    arcaneintellect = "spell_holy_magicalsentry",
    fortitude = "spell_holy_wordfortitude",
}
for i = 1, #addon.reminders do
    local buff = addon.reminders[i]
    if groupIcons[buff.key] then
        addon.reminders[#addon.reminders + 1] = {
            key = "ask" .. buff.key, name = buff.name, alternate = buff.alternate, auraIDs = buff.auraIDs,
            reminderOnly = true, whisper = { class = buff.class, level = 1, selfCastKey = buff.key },
            icon = "Interface\\Icons\\" .. groupIcons[buff.key],
        }
    end
end

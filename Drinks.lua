local _, addon = ...

-- Verified Forever item -> spell (including buff text), see Consumables.md.
-- The first group owns the button; hybrids reserve every listed group.
local function Drink(id, level, name, aura, effect, stats, groups, school)
    return { id = id, level = level, name = name, aura = aura, effect = effect,
        stats = stats, groups = groups, school = school }
end

local families = {
    { name = "Strength elixir", items = {
        Drink(2454, 1, "Elixir of Minor Strength", 2367, "Lesser Strength", { str = 4 }, { "str" }),
        Drink(3391, 20, "Elixir of Ogre Strength", 3164, "Strength", { str = 8 }, { "str" }),
        Drink(13453, 45, "Elixir of Brute Force", 17537, "Elixir of Brute Force", { str = 18, sta = 18 }, { "str", "sta" }),
        Drink(250349, 45, "Elixir of Strength", 1250984, "Elixir of Strength", { str = 10 }, { "str" }),
        Drink(9206, 48, "Elixir of Greater Strength", 11405, "Greater Strength", { str = 25 }, { "str" }),
        Drink(250350, 55, "Elixir of Ferocity", 1250985, "Elixir of Ferocity", { str = 18, agi = 18 }, { "str", "agi" }),
        Drink(250351, 55, "Elixir of the Grizzly", 1250986, "Elixir of the Grizzly", { str = 25, crit = 2 }, { "str", "crit" }),
    } },
    { name = "Agility elixir", items = {
        Drink(2457, 2, "Elixir of Minor Agility", 2374, "Lesser Agility", { agi = 4 }, { "agi" }),
        Drink(3390, 18, "Elixir of Lesser Agility", 3160, "Agility", { agi = 8 }, { "agi" }),
        Drink(8949, 27, "Elixir of Agility", 11328, "Agility", { agi = 15 }, { "agi" }),
        Drink(9187, 38, "Elixir of Greater Agility", 11334, "Greater Agility", { agi = 25 }, { "agi" }),
        Drink(13452, 46, "Elixir of the Mongoose", 17538, "Elixir of the Mongoose", { agi = 25, crit = 2 }, { "agi", "crit" }),
        Drink(250328, 55, "Elixir of Cunning", 1250918, "Elixir of Cunning", { agi = 25, int = 25 }, { "agi", "int" }),
    } },
    { name = "Intellect elixir", items = {
        Drink(3383, 10, "Elixir of Wisdom", 3166, "Lesser Intellect", { int = 3 }, { "int" }),
        Drink(250353, 25, "Elixir of Lesser Intellect", 1250988, "Elixir of Lesser Intellect", { int = 6 }, { "int" }),
        Drink(9179, 37, "Elixir of Greater Intellect", 11396, "Greater Intellect", { int = 25 }, { "int" }),
        Drink(13447, 38, "Elixir of the Sages", 17535, "Elixir of the Sages", { spi = 18, int = 18 }, { "int", "spi" }),
        Drink(250354, 45, "Elixir of Intellect", 1250989, "Elixir of Intellect", { int = 10 }, { "int" }),
        Drink(250337, 55, "Elixir of the Owl", 1250940, "Elixir of the Owl", { int = 25, crit = 2 }, { "int", "crit" }),
    } },
    { name = "Spirit elixir", items = {
        Drink(250344, 5, "Elixir of Minor Spirit", 1250974, "Elixir of Minor Spirit", { spi = 3 }, { "spi" }),
        Drink(250345, 25, "Elixir of Lesser Spirit", 1250976, "Elixir of Lesser Spirit", { spi = 6 }, { "spi" }),
        Drink(250346, 45, "Elixir of Spirit", 1250978, "Elixir of Spirit", { spi = 10 }, { "spi" }),
        Drink(250338, 55, "Elixir of Sages", 1250941, "Elixir of Sages", { spi = 25, crit = 2 }, { "spi", "crit" }),
        Drink(250347, 55, "Elixir of Greater Spirit", 1250979, "Elixir of Greater Spirit", { spi = 18 }, { "spi" }),
        Drink(250348, 55, "Elixir of the Whale", 1250981, "Elixir of the Whale", { spi = 25, crit = 2 }, { "spi", "crit" }),
    } },
    { name = "Armor elixir", items = {
        Drink(5997, 1, "Elixir of Minor Defense", 673, "Elixir of Minor Defense", { armor = 50 }, { "armor" }),
        Drink(3389, 16, "Elixir of Lesser Defense", 3220, "Armor", { armor = 150 }, { "armor" }),
        Drink(8951, 29, "Elixir of Defense", 11349, "Armor", { armor = 250 }, { "armor" }),
        Drink(13445, 43, "Elixir of Greater Defense", 11348, "Greater Armor", { armor = 450 }, { "armor" }),
    } },
    { name = "Health elixir", items = {
        Drink(2458, 2, "Elixir of Minor Fortitude", 2378, "Health", { health = 27 }, { "health" }),
        Drink(3825, 25, "Elixir of Lesser Fortitude", 3593, "Health II", { health = 120 }, { "health" }),
        Drink(250334, 45, "Elixir of Fortitude", 1250928, "Elixir of Fortitude", { health = 200 }, { "health" }),
        Drink(250329, 55, "Elixir of the Phalanx", 1250920, "Elixir of the Phalanx", { armor = 500, health = 400 }, { "health", "armor" }),
        Drink(250335, 55, "Elixir of Greater Fortitude", 1250931, "Elixir of Greater Fortitude", { health = 400 }, { "health" }),
    } },
    { name = "Health regeneration elixir", items = {
        Drink(3382, 1, "Minor Troll's Blood Elixir", 3219, "Minor Troll's Blood Elixir", { hp5 = 2 }, { "hp5" }),
        Drink(3388, 15, "Lesser Troll's Blood Elixir", 3222, "Lesser Troll's Blood Elixir", { hp5 = 6 }, { "hp5" }),
        Drink(3826, 26, "Troll's Blood Elixir", 3223, "Troll's Blood Elixir", { hp5 = 12 }, { "hp5" }),
        Drink(20004, 53, "Major Troll's Blood Elixir", 24361, "Major Troll's Blood Elixir", { hp5 = 20 }, { "hp5" }),
    } },
    { name = "Mana regeneration elixir", items = {
        Drink(250339, 5, "Minor Mageblood Elixir", 1250942, "Minor Mageblood Elixir", { mp5 = 3 }, { "mp5" }),
        Drink(250340, 25, "Lesser Mageblood Elixir", 1250944, "Lesser Mageblood Elixir", { mp5 = 6 }, { "mp5" }),
        Drink(20007, 40, "Mageblood Elixir", 24363, "Mana Regeneration", { mp5 = 12 }, { "mp5" }),
        Drink(250336, 55, "Elixir of Wicked Regeneration", 1250932, "Elixir of Wicked Regeneration", { mp5 = 10, hp5 = 9 }, { "mp5", "hp5" }),
        Drink(250341, 55, "Greater Mageblood Elixir", 1250948, "Greater Mageblood Elixir", { mp5 = 20 }, { "mp5" }),
    } },
    { name = "Healing elixir", items = {
        Drink(250330, 5, "Minor Cleric's Elixir", 1250922, "Minor Cleric's Elixir", { heal = 10 }, { "heal" }),
        Drink(250331, 25, "Lesser Cleric's Elixir", 1250924, "Lesser Cleric's Elixir", { heal = 20 }, { "heal" }),
        Drink(250332, 45, "Cleric's Elixir", 1250925, "Cleric's Elixir", { heal = 30 }, { "heal" }),
        Drink(250333, 55, "Greater Cleric's Elixir", 1250926, "Greater Cleric's Elixir", { heal = 40 }, { "heal" }),
    } },
    { name = "Spell damage elixir", items = {
        Drink(247754, 1, "Minor Arcane Elixir", 1245244, "Minor Arcane Elixir", { sp = 5 }, { "sp" }),
        Drink(250342, 25, "Lesser Arcane Elixir", 1250971, "Lesser Arcane Elixir", { sp = 15 }, { "sp" }),
        Drink(217398, 28, "Lesser Arcane Elixir", 439959, "Lesser Arcane Elixir", { sp = 14 }, { "sp" }),
        Drink(9155, 37, "Arcane Elixir", 11390, "Arcane Elixir", { sp = 20 }, { "sp" }),
        Drink(13454, 47, "Greater Arcane Elixir", 17539, "Greater Arcane Elixir", { sp = 35 }, { "sp" }),
    } },
    { name = "School damage elixir", items = {
        Drink(6373, 18, "Elixir of Fire Power", 7844, "Fire Power", { school = 10 }, { "school" }, "fire"),
        Drink(17708, 28, "Elixir of Frost Power", 21920, "Frost Power", { school = 15 }, { "school" }, "frost"),
        Drink(9264, 40, "Elixir of Shadow Power", 11474, "Shadow Power", { school = 40 }, { "school" }, "shadow"),
        Drink(21546, 40, "Elixir of Holy Power", 1310077, "Holy Power", { school = 40 }, { "school" }, "holy"),
        Drink(250343, 55, "Elixir of Nature Power", 1250972, "Elixir of Nature Power", { school = 40 }, { "school" }, "nature"),
    } },
    { name = "Melee attack power elixir", items = {
        Drink(12820, 45, "Winterfall Firewater", 17038, "Winterfall Firewater", { map = 35 }, { "ap" }),
        Drink(246948, 45, "Distilled Firewater", 17038, "Winterfall Firewater", { map = 35 }, { "ap" }),
    } },
    { name = "Melee damage elixir", items = {
        Drink(247755, 1, "Elixir of Minor Force", 1245249, "Elixir of Minor Force", { pdmg = 1 }, { "pdmg" }),
    } },
    { name = "Flask", items = {
        Drink(13510, 50, "Flask of the Titans", 17626, "Flask of the Titans", { health = 1200 }, { "flask" }),
        Drink(13511, 50, "Flask of Distilled Wisdom", 17627, "Distilled Wisdom", { mana = 2000 }, { "flask" }),
        Drink(13512, 50, "Flask of Supreme Power", 17628, "Supreme Power", { sp = 150 }, { "flask" }),
        Drink(274273, 55, "Flask of Natural Accuracy", 1293740, "Flask of Natural Accuracy", { sta = 30 }, { "flask" }),
        Drink(274274, 55, "Flask of Natural Aggression", 1293741, "Flask of Natural Aggression", { sta = 30 }, { "flask" }),
        Drink(274275, 55, "Flask of Natural Precision", 1293742, "Flask of Natural Precision", { sta = 30 }, { "flask" }),
        Drink(274276, 55, "Flask of Natural Swiftness", 1293743, "Flask of Natural Accuracy", { sta = 30 }, { "flask" }),
    } },
}

for _, family in ipairs(families) do
    local group = family.items[1].groups[1]
    local key = "drink_" .. group
    addon.consumables[key] = family.items
    local buff = { key = key, name = family.name, item = true, drink = true, auraIDs = {} }
    for _, item in ipairs(family.items) do
        buff.auraIDs[#buff.auraIDs + 1] = item.aura
    end
    -- Resistance is situational: recognize it without recommending it.
    if group == "flask" then
        buff.auraIDs[#buff.auraIDs + 1] = 17629
        buff.alternate = "Chromatic Resistance"
    end
    addon.reminders[#addon.reminders + 1] = buff
end

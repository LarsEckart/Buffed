local _, addon = ...

-- Relevant subset of https://nohitjerome.com/wow-forever/tools/consumes/
-- Relative preferences, not gameplay constants. See Consumables.md.
local weights = {
    str = { sta = 0.5, armor = 0.03, str = 2, agi = 1, ap = 1, wdmg = 4, crit = 25 },
    agi = { sta = 0.5, armor = 0.03, str = 1, agi = 2, ap = 1, wdmg = 5, crit = 25 },
    hunter = { sta = 0.5, armor = 0.03, agi = 2, ap = 1, crit = 25 },
    enh = { sta = 0.5, armor = 0.03, str = 2, agi = 1.5, ap = 1, wdmg = 4, crit = 25, sp = 0.6 },
    feral = { sta = 0.5, armor = 0.03, str = 2, agi = 2, ap = 1, wdmg = 3, crit = 25 },
    tank = { sta = 2, armor = 0.08, str = 1.5, agi = 1, ap = 0.7, wdmg = 3, crit = 15 },
    caster = { sta = 0.5, armor = 0.03, sp = 1, int = 0.4, spi = 0.2, mp5 = 0.8, scrit = 12 },
    healer = { sta = 0.5, armor = 0.03, heal = 1, int = 0.6, spi = 0.5, mp5 = 2, scrit = 6 },
}

for role, w in pairs(weights) do
    w.health = role == "tank" and 0.2 or 0.05
    w.hp5 = role == "tank" and 1 or 0.6
    if w.wdmg then w.pdmg, w.map = w.wdmg, w.ap end
    w.school = w.sp
end
weights.caster.mana, weights.healer.mana = 0.03, 0.04

local schools = {
    MAGE = { Fire = "fire", Frost = "frost" },
    WARLOCK = { Affliction = "shadow", Demonology = "shadow", Destruction = "shadow" },
    PRIEST = { Shadow = "shadow", Discipline = "holy" },
    SHAMAN = { Enhancement = "nature", Elemental = "nature" },
    DRUID = { Balance = "nature" },
    PALADIN = { Retribution = "holy", Protection = "holy" },
}

local defaults = {
    WARRIOR = "str", PALADIN = "str", ROGUE = "agi", HUNTER = "hunter",
    DRUID = "feral", SHAMAN = "enh", PRIEST = "caster", MAGE = "caster", WARLOCK = "caster",
}
-- Only trees that change the class profile need an override.
local roles = {
    WARRIOR = { Protection = "tank" },
    PALADIN = { Protection = "tank", Holy = "healer" },
    DRUID = { Balance = "caster", Restoration = "healer" },
    SHAMAN = { Elemental = "caster", Restoration = "healer" },
    PRIEST = { Holy = "healer" },
}

-- Mirror Forever's Camelot talent headers (sources in AGENTS.md). A single
-- trait tree can contain multiple named groups. Never infer names from order.
-- Abort the whole candidate on protected or malformed data, not just one row.
local function Plain(value)
    if issecretvalue and issecretvalue(value) then error("restricted talent data") end
    return value
end

local function ValidID(value)
    return not (issecretvalue and issecretvalue(value)) and type(value) == "number" and value > 0
end

local function ReadGroups(configID)
    local config = Plain(C_Traits.GetConfigInfo(configID))
    local names, ids, points = {}, {}, {}
    for _, treeID in ipairs(Plain(config.treeIDs)) do
        if not ValidID(treeID) then return end
        for _, row in ipairs(Plain(C_Traits.GetGroupDisplayInfoByTreeID(treeID))) do
            Plain(row)
            local id, name = row.groupID, Plain(row.displayName)
            if not ValidID(id) or type(name) ~= "string" or name == "" then return end
            if not names[id] then ids[#ids + 1] = id end
            if names[id] and names[id] ~= name then return end
            names[id] = name
        end
    end
    if #ids == 0 then return end
    local groups = Plain(C_Traits.GetGroupCurrencyInfo(configID, ids))
    for _, row in ipairs(groups) do
        Plain(row)
        local id = row.traitNodeGroupID
        if not ValidID(id) or not names[id] or points[id] then return end
        local currencies = Plain(row.currencyInfos)
        local currency = Plain(currencies[1])
        local spent = Plain(currency.spent)
        if type(spent) ~= "number" or spent < 0 then return end
        points[id] = spent
    end
    -- Like the UI, absent currency rows mean zero. A positive tie is
    -- authoritative; don't let a different config break it.
    local best, highest = nil, 0
    for id, spent in pairs(points) do
        if spent > highest then
            best, highest = names[id], spent
        elseif spent == highest then
            best = nil
        end
    end
    return best, highest > 0
end

local function CombatConfig()
    local spec = C_SpecializationInfo
    if not spec or not spec.GetCombatConfigIDForSpecGroup then return end
    local getGroup = spec.GetActiveSpecGroup or GetActiveSpecGroup
    local group = getGroup and getGroup()
    if ValidID(group) then return spec.GetCombatConfigIDForSpecGroup(group) end
end

local function TraitTree()
    if not C_Traits or not C_Traits.GetGroupDisplayInfoByTreeID or not C_Traits.GetGroupCurrencyInfo then return end
    local seen = {}
    -- Prefer the active spec group's UI config. Try the alternate for an
    -- empty/unavailable snapshot, but never combine separate loadouts.
    for _, getID in ipairs({ CombatConfig, C_ClassTalents and C_ClassTalents.GetActiveConfigID }) do
        local ok, id = pcall(getID)
        if ok and ValidID(id) and not seen[id] then
            seen[id] = true
            local readable, tree, allocated = pcall(ReadGroups, id)
            if readable and allocated then return tree, true end
        end
    end
end

local function LegacyTree()
    if not GetNumTalentTabs or not GetTalentTabInfo then return end
    local count = GetNumTalentTabs()
    if (issecretvalue and issecretvalue(count)) or type(count) ~= "number" then return end
    local best, highest = nil, 0
    for i = 1, count do
        local first, second, third, _, fifth = GetTalentTabInfo(i)
        if issecretvalue and (issecretvalue(first) or issecretvalue(second)
            or issecretvalue(third) or issecretvalue(fifth)) then return end
        local name, points = first, third
        if type(first) == "number" then name, points = second, fifth end
        if type(name) ~= "string" or type(points) ~= "number" then return end
        if points > highest then
            best, highest = name, points
        elseif points == highest then
            best = nil
        end
    end
    return best
end

function addon.Profile(class)
    local ok, tree, allocated = pcall(TraitTree)
    if not ok or not allocated then ok, tree = pcall(LegacyTree) end
    if not ok then tree = nil end
    local role = roles[class] and roles[class][tree] or defaults[class] or "caster"
    return role, tree or "class fallback", schools[class] and schools[class][tree], allocated == true
end

local kinds = {
    staves = "blunt", ["one-handed maces"] = "blunt", ["two-handed maces"] = "blunt",
    daggers = "sharp", ["one-handed swords"] = "sharp", ["two-handed swords"] = "sharp",
    ["one-handed axes"] = "sharp", ["two-handed axes"] = "sharp",
}

local function Score(item, role, key, level)
    if not item.stats then
        -- Gathering/zone foods still grant the same XP bonus.
        if key == "food" then return 0 end
        return item.level
    end
    local total = 0
    for stat, amount in pairs(item.stats) do
        local weight = weights[role][stat] or 0
        if stat == "crit" or stat == "scrit" then weight = weight * level / 60 end
        total = total + amount * weight
    end
    return total
end

local function Compatible(category, kind, role)
    if not category then return true end
    if not kind or role == "hunter" then return false end
    if category == "imbue" then return true end -- per-item subtype checked below
    if role == "caster" or role == "healer" then return category == "oil" end
    return category == kind or category == "melee"
end

local function BestItem(key, items, carried, level, role, weapon)
    local best, score
    for _, item in ipairs(items) do
        if carried[item.id] and level >= item.level and (not item.weapon or item.weapon == weapon) then
            local value = Score(item, role, key, level)
            if (value > 0 or (key == "food" and level < 60)) and (not best or value > score
                or (value == score and item.level > best.level)) then
                best, score = item, value
            end
        end
    end
    return best, score
end

-- Reserve active effects before ranking, including hybrids no longer in bags.
-- Only scrolls/elixirs compete for stat lines. A flask has its own single slot.
local scrollGroups = {
    strength = "str", agility = "agi", intellect = "int", spiritScroll = "spi",
    protection = "armor", stamina = "sta",
}
local function Free(groups, taken)
    for _, group in ipairs(groups) do
        if taken[group] then return false end
    end
    return true
end

local function Reserve(groups, taken)
    for _, group in ipairs(groups) do taken[group] = true end
end

local function Prefer(a, b)
    if a.score ~= b.score then return a.score > b.score end
    if #a.groups ~= #b.groups then return #a.groups < #b.groups end
    return a.item.id < b.item.id
end

local function SelectDrinks(buffs, selected, carried, level, role, school, active, taken)
    local candidates = {}
    if active[17629] or active["Chromatic Resistance"] then taken.flask = true end
    for _, buff in ipairs(buffs) do
        local key = buff.key
        local group = scrollGroups[key]
        if group then
            local item = selected[key]
            if item then
                candidates[#candidates + 1] = { key = key, item = item, groups = { group },
                    score = Score(item, role, key, level) }
                selected[key] = nil
            end
        elseif buff.drink then
            for _, item in ipairs(addon.consumables[key]) do
                if active[item.aura] or active[item.effect] then
                    Reserve(item.groups, taken)
                elseif carried[item.id] and item.level <= level and (not item.school or item.school == school) then
                    local score = Score(item, role, key, level)
                    if school == "holy" and item.school and not weights[role].school then
                        score = item.stats.school * 0.8 -- Protection/Retribution
                    end
                    -- Don't spend a hybrid just for incidental Stamina or crit.
                    local stats, w = item.stats, weights[role]
                    local relevant = not (stats.str or stats.agi or stats.int or stats.spi)
                        or stats.str and w.str or stats.agi and w.agi
                        or stats.int and w.int or stats.spi and w.spi
                    if score > 0 and relevant then
                        candidates[#candidates + 1] = { key = key, item = item, groups = item.groups, score = score }
                    end
                end
            end
        end
    end
    table.sort(candidates, Prefer)
    for _, candidate in ipairs(candidates) do
        if Free(candidate.groups, taken) then
            selected[candidate.key] = candidate.item
            Reserve(candidate.groups, taken)
        end
    end
end

addon.scrollGroups = scrollGroups

local function Rank(buffs, role, weapon, poisonSlot, school, active, taken, carried)
    local selected = {}
    local level, kind = UnitLevel("player"), kinds[weapon]
    local coating, coatingItem, coatingScore
    for _, buff in ipairs(buffs) do
        local key, category = buff.key, buff.coating
        local items = addon.consumables[key]
        if items and not buff.drink and Compatible(category, kind, role) then
            local best, score = BestItem(key, items, carried, level, role, weapon)
            if not category or category == "imbue" then
                selected[key] = best
            elseif best and (not coating or score > coatingScore) then
                coating, coatingItem, coatingScore = key, best, score
            end
        end
    end
    -- Preserve the dedicated Mage and Rogue workflows ahead of generic coatings.
    if coating and not selected.imbue and not (selected.poison and poisonSlot == 16) then
        selected[coating] = coatingItem
    end
    SelectDrinks(buffs, selected, carried, level, role, school, active, taken)
    return selected
end

-- One bag snapshot per out-of-combat evaluation, never reused across events.
function addon.SelectItems(buffs, role, weapon, poisonSlot, school, active, taken)
    local carried = {}
    local slots = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
    local itemID = C_Container and C_Container.GetContainerItemID or GetContainerItemID
    if not slots or not itemID then return {} end
    for bag = 0, (NUM_BAG_SLOTS or 4) do
        for slot = 1, slots(bag) do
            local id = itemID(bag, slot)
            if id then carried[id] = true end
        end
    end
    return Rank(buffs, role, weapon, poisonSlot, school, active, taken, carried), carried
end

local defenses = { armor = true, sta = true, health = true, hp5 = true }
local essentials = { str = true, agi = true, sp = true, heal = true, armor = true }

local function ShoppingTier(buff, item, profile, role)
    -- https://nether.wowhead.com/forever/tooltip/item/287979 binds to account.
    if item.id == 287979 then return false end
    local group = scrollGroups[buff.key] or (buff.drink and item.groups[1])
    if profile == "Budget" then
        if buff.drink then
            return essentials[group] and item.level <= 25 and (group ~= "armor" or role == "tank")
        end
        if group and defenses[group] and role ~= "tank" then return false end
        return item.level <= (buff.key == "food" and 25 or 30)
    end
    return profile == "Luxury" or (group ~= "flask" and (role == "tank" or not defenses[group]))
end

-- Rank against the slots left free by active effects AND the owned plan.
-- Only this second pass sees unowned items. Never feed it back to secure buttons.
function addon.ShoppingList(buffs, role, weapon, poisonSlot, school, active, taken, owned, carried, profile, fed)
    local candidates, categories = {}, {}
    local coated = owned.poison and poisonSlot == 16
    for _, buff in ipairs(buffs) do
        if buff.coating and owned[buff.key] then coated = true end
    end
    for _, buff in ipairs(buffs) do
        local key, category = buff.key
        if key == "food" and not fed then category = "Food"
        elseif buff.poison and poisonSlot and (poisonSlot == 17 or not coated) then category = "Weapon"
        elseif buff.coating and not coated and key ~= "imbue" then category = "Weapon"
        elseif scrollGroups[key] then category = "Scrolls"
        elseif buff.drink then category = key == "drink_flask" and "Flasks" or "Elixirs" end
        if category and not owned[key] then
            categories[key] = category
            for _, item in ipairs(addon.consumables[key]) do
                if not carried[item.id] and ShoppingTier(buff, item, profile, role) then
                    candidates[item.id] = true
                end
            end
        end
    end
    local plan = Rank(buffs, role, weapon, poisonSlot, school, active, taken, candidates)
    local groups = {}
    for _, buff in ipairs(buffs) do
        local item, category = plan[buff.key], categories[buff.key]
        if item then
            groups[category] = groups[category] or {}
            table.insert(groups[category], item)
        end
    end
    return groups
end

local _, addon = ...

local fishingPoles = {
    [6256] = { id = 6256, name = "Fishing Pole" },
    -- https://nether.wowhead.com/forever/tooltip/item/6365
    [6365] = { id = 6365, name = "Strong Fishing Pole" },
}

-- Buffed.lua only calls these checks out of combat.
function addon.FishingNeeded()
    -- User verified false without a lure, true with one (enchant ID 265).
    -- Any temporary main-hand enchant suppresses this reminder.
    if not GetInventoryItemID or not GetWeaponEnchantInfo then return nil end
    local pole = fishingPoles[GetInventoryItemID("player", 16)]
    if not pole then return false end
    local enchanted = GetWeaponEnchantInfo()
    if enchanted == nil then return nil end
    return enchanted == false, pole
end

function addon.WeaponSubtype()
    local itemInfo = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    if not itemInfo or not GetInventoryItemID then return nil end
    local id = GetInventoryItemID("player", 16)
    if not id then return false end
    local _, itemType, subtype = itemInfo(id)
    if not itemType or not subtype then return nil end
    if itemType:lower() ~= "weapon" then return false end
    return subtype:lower()
end

function addon.UnenchantedWeapon()
    if not GetWeaponEnchantInfo then return nil end
    local weapon = addon.WeaponSubtype()
    if not weapon then return weapon end
    local enchanted = GetWeaponEnchantInfo()
    if enchanted == nil then return nil end
    return enchanted == false and weapon or false
end

-- Any existing temporary enchant is left untouched, regardless of its ID.
function addon.PoisonNeeded()
    if not GetWeaponEnchantInfo or not GetInventoryItemID then
        return nil, "weapon enchant API unavailable"
    end
    local mh, _, _, mid, oh, _, _, oid = GetWeaponEnchantInfo()
    local needed, states = nil, {}
    for _, hand in ipairs({ {16, mh, mid}, {17, oh, oid} }) do
        local slot, enchanted, id = hand[1], hand[2], hand[3]
        local state
        if not GetInventoryItemID("player", slot) then
            state = "empty"
        elseif enchanted == false then
            needed = needed or slot
            state = "missing"
        elseif enchanted == true then
            state = "enchanted" .. (id and " (ID " .. id .. ")" or "")
        else
            state = "enchant state unknown"
        end
        states[#states + 1] = slot .. " " .. state
    end
    return needed, table.concat(states, "; ")
end

function addon.BreathTimerActive()
    -- User verified BREATH while underwater, UNKNOWN after the bar disappears.
    -- IsSubmerged/IsSwimming both stayed true at the surface in this client.
    if not GetMirrorTimerInfo then return false end
    for index = 1, 3 do
        local timer = GetMirrorTimerInfo(index)
        if timer == "BREATH" then return true end
    end
    return false
end

function addon.HydrocaneNeeded(breathActive)
    if breathActive == nil then breathActive = addon.BreathTimerActive() end
    return breathActive and GetInventoryItemID ~= nil and GetInventoryItemID("player", 16) ~= 9452
end

function addon.GroupRoster()
    if not (IsInRaid and GetNumGroupMembers and UnitFullName) then return end
    local raid = IsInRaid()
    local count = GetNumGroupMembers()
    if issecretvalue and (issecretvalue(raid) or issecretvalue(count)) then return end
    if type(count) ~= "number" then return end
    if raid then return "raid", count end
    return "party", math.max(0, count - 1)
end

function addon.GroupBuffRecipients(prefix, slots, minimumLevels)
    local recipients, paladinLevel = {}, 0
    local raid = prefix == "raid"
    for i = 1, slots do
        local unit = prefix .. i
        local _, class = UnitClass(unit)
        if not (issecretvalue and issecretvalue(class)) and minimumLevels[class]
            and (not recipients[class] or class == "PALADIN") then
            local isPlayer = raid and UnitIsUnit and UnitIsUnit(unit, "player")
            local level = UnitLevel(unit)
            if not (issecretvalue and (issecretvalue(isPlayer) or issecretvalue(level)))
                and (not raid or isPlayer == false)
                and type(level) == "number" and level >= minimumLevels[class]
                and (class ~= "PALADIN" or level > paladinLevel) then
                local name, realm = UnitFullName(unit)
                if not (issecretvalue and (issecretvalue(name) or issecretvalue(realm))) and name and name ~= "" then
                    if class == "PALADIN" then paladinLevel = level end
                    recipients[class] = realm and realm ~= "" and (name .. "-" .. realm) or name
                end
            end
        end
    end
    return recipients, paladinLevel
end

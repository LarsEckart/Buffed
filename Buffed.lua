local _, addon = ...
local _, class = UnitClass("player")
local consumables = addon.consumables
local FishingNeeded, HydrocaneNeeded = addon.FishingNeeded, addon.HydrocaneNeeded

local buffs = {}
local hasPartyCasts
for _, buff in ipairs(addon.reminders) do
    if (not buff.class or buff.class == class) and (not buff.classes or buff.classes[class]) then
        buffs[#buffs + 1] = buff
        hasPartyCasts = hasPartyCasts or buff.partyCast
    end
end

local events = CreateFrame("Frame")
local anchor, initialized
local enteredWorld = false
local combatEventActive = false
local function CombatLocked()
    -- Combat entry can precede the lockdown flag; block scans and secure
    -- changes from the entry event until combat ends.
    return combatEventActive or InCombatLockdown()
end
local moving = false
local buttons = {}
local availability = {}
local cachedActive, cachedDetails = {}, {}
local hasAuraSnapshot = false
local cachedCooldownReady = {}
local cachedFishingNeeded
local cachedHydrocaneNeeded
local cachedWeapon
local role, tree, school, hasTraitPoints
local selected = {}
local profileDirty = true
local whisperRecipients = {}
local openedDrafts = {}
local menu, Command
local sleepingBagTimer
local sleepingBagWarning = 15 * 60

local function Print(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cffaad8ffBuffed:|r " .. message)
end

local lastRuntimeError, pendingRuntimeError
local function RunSafely(context, callback, ...)
    local ok, err = pcall(callback, ...)
    if not ok then
        if not pendingRuntimeError then
            lastRuntimeError = context .. ": " .. tostring(err)
        end
        pendingRuntimeError = true
    end
    if pendingRuntimeError and not CombatLocked() then
        Print("Runtime error (please share): " .. lastRuntimeError)
        pendingRuntimeError = false
    end
end

local function SpellTexture(name)
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(name)
        return info and info.iconID
    end
    if GetSpellInfo then return select(3, GetSpellInfo(name)) end
end

local function Known(name)
    -- Scan names where possible: a name lookup can resolve to a different
    -- rank's ID than the one currently displayed in the player's spellbook.
    if GetNumSpellTabs and GetSpellTabInfo and GetSpellBookItemName then
        for tab = 1, GetNumSpellTabs() do
            local _, _, offset, count = GetSpellTabInfo(tab)
            for slot = offset + 1, offset + count do
                if GetSpellBookItemName(slot, BOOKTYPE_SPELL or "spell") == name then
                    return true
                end
            end
        end
        return false
    end
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    if bank and C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines
        and C_SpellBook.GetSpellBookSkillLineInfo and C_SpellBook.GetSpellBookItemName then
        for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
            local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
            if info then
                for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                    if C_SpellBook.GetSpellBookItemName(slot, bank) == name then return true end
                end
            end
        end
        return false
    end
    local id
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(name)
        id = info and info.spellID
    elseif GetSpellInfo then
        id = select(7, GetSpellInfo(name))
    end
    if not id then return false end
    -- This API requires an ID and an explicit player spell bank, not a name.
    if bank and C_SpellBook and C_SpellBook.IsSpellInSpellBook then
        return C_SpellBook.IsSpellInSpellBook(id, bank, true)
    end
    return IsSpellKnown and IsSpellKnown(id) or false
end

-- Match only positive English feature labels in the umbrella tooltip.
-- Missing/unreadable lines never imply a feature can be placed.
local campFeatures = {
    ["Incense Candle"] = "int", ["First Aid Kit"] = "sta", ["Faction Banner"] = "spi",
    ["Mana Well"] = "mp5", Lodestone = "ap", ["Sharpening Wheel"] = "str",
    ["Fish Bowl"] = "kings", ["Enchanted Lute"] = "mark", ["Camp Chair"] = "crit",
}
local function ReadCamp(index)
    local get = C_TooltipInfo and C_TooltipInfo.GetUnitBuff
    if not get then return end
    local tooltip = get("player", index)
    if (issecretvalue and issecretvalue(tooltip)) or not tooltip then return end
    local lines = tooltip.lines
    if (issecretvalue and issecretvalue(lines)) or type(lines) ~= "table" then return end
    local features = {}
    for _, line in ipairs(lines) do
        if issecretvalue and issecretvalue(line) then return end
        local value = line.leftText
        if not (issecretvalue and issecretvalue(value)) and type(value) == "string" then
            for name, group in pairs(campFeatures) do
                if value:find(name .. ":", 1, true) then features[group] = name end
            end
        end
    end
    return features
end

local function ActiveBuffs()
    -- Forever rejects aura access while secret in combat. Never call either
    -- aura API then; diagnostics may only use the last out-of-combat snapshot.
    if CombatLocked() then return cachedActive, cachedDetails end
    local active, details = {}, {}
    local wellRestedExpiration
    for i = 1, 255 do
        local name, spellID
        if C_UnitAuras and C_UnitAuras.GetBuffDataByIndex then
            local aura = C_UnitAuras.GetBuffDataByIndex("player", i)
            name = aura and aura.name
            spellID = aura and aura.spellId
            if spellID == 429959 or (not spellID and name == "Well-Rested") then
                local expiration = aura.expirationTime
                if not (issecretvalue and issecretvalue(expiration))
                    and type(expiration) == "number" and expiration > 0 then
                    wellRestedExpiration = expiration
                end
            end
        elseif UnitBuff then
            local aura = { UnitBuff("player", i) }
            name, spellID = aura[1], aura[10]
        end
        if not name then break end
        -- Prefer verified IDs. Only fall back to names if the API omits the ID;
        -- an unknown ID with a familiar name must not silently count as verified.
        -- Keep the index for looking up a known aura's live tooltip during refresh.
        if spellID then active[spellID] = i
        else active[name] = true end
        if spellID == 1229741 or (not spellID and name == "Camp Benefits") then
            local ok, features = pcall(ReadCamp, i)
            if ok then active.camp = features end
        end
        details[#details + 1] = name .. " (spell ID: " .. tostring(spellID or "unavailable") .. ")"
    end
    cachedActive, cachedDetails = active, details
    hasAuraSnapshot = true
    return active, details, wellRestedExpiration
end

local function ItemTexture(id, fallback)
    local icon = C_Item and C_Item.GetItemIconByID or GetItemIcon
    return (icon and icon(id)) or fallback or "Interface\\Icons\\INV_Scroll_01"
end

local function CooldownReady(buff, available)
    if not CombatLocked() then
        local info = available and C_Spell and C_Spell.GetSpellCooldown
            and C_Spell.GetSpellCooldown(buff.name)
        -- Only the out-of-combat API/fields confirmed in Forever are used.
        cachedCooldownReady[buff.key] = not not (info and info.isEnabled
            and (info.duration == 0 or info.startTime + info.duration <= GetTime()))
    end
    return cachedCooldownReady[buff.key]
end

local poisonSlot, poisonState
local function RefreshPoison()
    if class == "ROGUE" then poisonSlot, poisonState = addon.PoisonNeeded() end
end

local waterCount
local knownRanks = {}
local function HighestKnownRank(buff)
    local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local hasSpell = C_SpellBook and C_SpellBook.IsSpellInSpellBook
    if not (buff.ranked and bank and hasSpell) then return end
    local ids = buff.spellIDs or buff.auraIDs
    for rank = #ids, 1, -1 do
        local id = ids[rank]
        if not (buff.equivalentRanks and buff.equivalentRanks[id]) and hasSpell(id, bank, true) then
            return rank
        end
    end
end

local function HasBuff(active, buff, requiredRank)
    if buff.poison then return poisonSlot == nil end
    for rank, id in ipairs(buff.auraIDs) do
        local auraRank = buff.equivalentRanks and buff.equivalentRanks[id] or rank
        if active[id] and (not requiredRank or auraRank >= requiredRank) then
            return true
        end
    end
    if buff.drink then
        for _, item in ipairs(consumables[buff.key]) do
            if active[item.effect] then return true end
        end
        return buff.alternate and active[buff.alternate]
    end
    -- A name-only aura has no known rank; keep treating it as sufficient.
    return active[buff.name] or active[buff.alternate] or active[buff.other]
end

local campConflicts = {
    mark = "mark", askmark = "mark", arcaneintellect = "int", askarcaneintellect = "int",
    spirit = "spi", fortitude = "sta", askfortitude = "sta", askkings = "kings",
}
local function CampCovers(active, key)
    return active.camp and active.camp[campConflicts[key]]
end

local spellGroups = { arcaneintellect = "int", spirit = "spi", fortitude = "sta" }
local function RefreshProfile()
    if profileDirty then
        role, tree, school, hasTraitPoints = addon.Profile(class)
        profileDirty = false
    end
end

local function RefreshItems(active)
    RefreshProfile()
    local taken = {}
    if active.camp then
        for group in pairs(active.camp) do taken[group] = true end
    end
    for _, buff in ipairs(buffs) do
        local key = buff.key
        local group = addon.scrollGroups[key]
        if group and HasBuff(active, buff) then taken[group] = true end
        if buff.key == "askfortitude" and HasBuff(active, buff) then taken.sta = true end
        if not (buff.item or buff.gear or buff.supplies or buff.reminderOnly) then
            local rank = HighestKnownRank(buff)
            knownRanks[key] = rank
            if buff.waterIDs then
                local count = C_Item and C_Item.GetItemCount or GetItemCount
                waterCount = rank and count and count(buff.waterIDs[rank], false)
                availability[key] = rank ~= nil
            else
                availability[key] = rank ~= nil or not not Known(buff.name)
            end
            if spellGroups[key] and availability[key] then taken[spellGroups[key]] = true end
        end
    end
    cachedWeapon = addon.UnenchantedWeapon()
    RefreshPoison()
    selected = addon.SelectItems(buffs, role, cachedWeapon, poisonSlot, school, active, taken)
    for _, buff in ipairs(buffs) do
        if buff.item or buff.gear or buff.supplies then availability[buff.key] = selected[buff.key] ~= nil
        elseif buff.reminderOnly then availability[buff.key] = true end
    end
end

local function RefreshShopping()
    if not menu or not menu.Visible() then return end
    if CombatLocked() then
        menu.Render("Consumables list paused during combat.")
        return
    end
    local itemCount = C_Item and C_Item.GetItemCount or GetItemCount
    if not itemCount then
        menu.Render("Bag contents unavailable.")
        return
    end
    RefreshProfile()
    local taken = {}
    for _, buff in ipairs(buffs) do
        local group = spellGroups[buff.key]
        if group and (HighestKnownRank(buff) or Known(buff.name)) then taken[group] = true end
    end
    local weapon = addon.WeaponSubtype()
    local poison
    if class == "ROGUE" and GetInventoryItemID then
        poison = weapon and 16 or (GetInventoryItemID("player", 17) and 17)
    end
    local groups = addon.ShoppingList(buffs, role, weapon, poison, school, taken, BuffedDB.shoppingProfile)
    menu.Render(("Level %d  ·  %s  ·  %s"):format(UnitLevel("player"), tree, role), groups, itemCount)
end

local function ReadPartyBuffs(getBuff, unit)
    local active = {}
    for i = 1, 255 do
        local aura = getBuff(unit, i)
        if issecretvalue and issecretvalue(aura) then return end
        if not aura then return active end
        local id = aura.spellId
        if issecretvalue and issecretvalue(id) then return end
        if id then
            active[id] = true
        else
            local name = aura.name
            if (issecretvalue and issecretvalue(name)) or not name then return end
            active[name] = true
        end
    end
end

local function MissingPartyBuff(buff, slots, partyMembers)
    -- Refresh calls this only out of combat, after satisfying the self-buff.
    local getBuff = C_UnitAuras and C_UnitAuras.GetBuffDataByIndex
    if not getBuff then return end
    local checkRange = C_Spell and C_Spell.IsSpellInRange
    local unknown, distant
    for i = 1, math.min(slots, 4) do
        local member = partyMembers[i]
        if member == nil then
            local unit = "party" .. i
            local connected = UnitIsConnected(unit)
            local name = not (issecretvalue and issecretvalue(connected)) and connected and UnitFullName(unit)
            member = false
            if not (issecretvalue and issecretvalue(name)) and name and name ~= "" then
                -- Unknown is not evidence that the buff is missing.
                local ok, active = pcall(ReadPartyBuffs, getBuff, unit)
                if ok and active then member = { unit = unit, name = name, active = active } end
            end
            partyMembers[i] = member -- Reuse the scan for other spells in this refresh.
        end
        if member and not HasBuff(member.active, buff) then
            if not checkRange then return member.unit, member.name end
            local inRange = checkRange(buff.name, member.unit)
            if (issecretvalue and issecretvalue(inRange)) or inRange == nil then
                unknown = unknown or member
            elseif inRange then
                return member.unit, member.name
            else
                distant = distant or member
            end
        end
    end
    -- Keep a reminder even when nobody is confirmed in range.
    local fallback = unknown or distant
    if fallback then return fallback.unit, fallback.name end
end

local function FireShieldTooltipDamage(index)
    local getTooltip = C_TooltipInfo and C_TooltipInfo.GetUnitBuff
    if not getTooltip then return end
    local tooltip = getTooltip("player", index)
    if issecretvalue and issecretvalue(tooltip) then return end
    for _, line in ipairs(tooltip and tooltip.lines or {}) do
        local text = line.leftText
        if not (issecretvalue and issecretvalue(text)) and type(text) == "string" then
            local damage = tonumber(text:match("(%d+) Fire damage to attacker"))
            if damage then return damage end
        end
    end
end

local function FireShieldCoversThorns(active, buff)
    -- Only called during out-of-combat refresh, with fresh aura indices.
    local shieldDamage
    for id, baseDamage in pairs(buff.fireShieldDamage) do
        if active[id] then
            local damage = FireShieldTooltipDamage(active[id]) or baseDamage
            if not shieldDamage or damage > shieldDamage then shieldDamage = damage end
        end
    end
    if not shieldDamage or not (C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellDescription) then
        return false
    end
    local info = C_Spell.GetSpellInfo(buff.name)
    local description = info and info.spellID and C_Spell.GetSpellDescription(info.spellID)
    if (issecretvalue and issecretvalue(description)) or type(description) ~= "string" then return false end
    local thornsDamage = tonumber(description:match("(%d+) Nature damage"))
    return thornsDamage ~= nil and shieldDamage >= thornsDamage
end

local function RestorePosition()
    anchor:ClearAllPoints()
    local position = BuffedDB.position
    if position then
        anchor:SetPoint(position.point, UIParent, position.relativePoint, position.x, position.y)
    else
        anchor:SetPoint("CENTER", UIParent, "CENTER", 0, -160)
    end
end

local function OpenChatForDraft()
    -- Opening chat from addon code can taint focus in the gamepad UI.
    if InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() then return end
    return (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
end

-- Kings already suppresses the reminder. Keep other useful blessings too,
-- even when we'd ask for a different one from scratch.
local usesMana = class ~= "WARRIOR" and class ~= "ROGUE"
local prefersWisdom = class == "MAGE" or class == "PRIEST"

local function BlessingNeeded(active, request)
    local wisdom = HasBuff(active, request.wisdom)
    local might = HasBuff(active, request.might)
    if usesMana and wisdom then return false end
    if might then return prefersWisdom or class == "WARLOCK", "Might" end
    return true, wisdom and "Wisdom" or nil
end

local function MissingBlessing(active, buff, level, instead)
    local request = buff.whisper
    if not prefersWisdom and level >= request.kingsLevel then return buff end
    if usesMana then
        if active.camp and active.camp.mp5 then return end
        if level >= request.wisdom.level then return request.wisdom end
    end
    if not prefersWisdom and instead ~= "Might" and not (active.camp and active.camp.ap) then return request.might end
end

local function RefreshWhisperRecipients(active, breathActive, prefix, slots)
    if not breathActive then openedDrafts.waterbreathing = nil end
    if slots == 0 then
        -- Leaving the group resets class requests, but not the current dive.
        local waterBreathingOpened = openedDrafts.waterbreathing
        openedDrafts = { waterbreathing = waterBreathingOpened }
    end
    if not slots or slots == 0 or not OpenChatForDraft() then return end
    local levels, eligible = {}, {}
    for _, buff in ipairs(buffs) do
        local request = buff.whisper
        if request and not availability[request.selfCastKey]
            and (not request.breath or breathActive) and not HasBuff(active, buff)
            and not CampCovers(active, buff.key) then
            local needed, instead = true, nil
            if request.kingsLevel then needed, instead = BlessingNeeded(active, request) end
            local limit = instead and "blessingCorrection" or buff.key
            if needed and not openedDrafts[limit] then
                levels[request.class] = request.level
                if request.fallback then levels[request.fallback.class] = request.fallback.level end
                eligible[#eligible + 1] = { buff = buff, limit = limit, instead = instead }
            end
        end
    end
    if not next(levels) then return end
    local recipients, paladinLevel = addon.GroupBuffRecipients(prefix, slots, levels)
    for _, candidate in ipairs(eligible) do
        local buff = candidate.buff
        local request = buff.whisper
        if not recipients[request.class] then request = request.fallback end
        local recipient = request and recipients[request.class]
        if recipient then
            local choice = buff
            if request.kingsLevel then
                choice = MissingBlessing(active, buff, paladinLevel, candidate.instead)
            end
            if choice then
                whisperRecipients[buff.key] = { name = recipient, spell = request.spell or choice.name,
                    icon = choice.icon, limit = candidate.limit, instead = candidate.instead }
            end
        end
    end
end

local function Refresh(updateShopping)
    -- Never mutate secure buttons in combat. Their parent is hidden by a
    -- secure state driver, then we rebuild once combat ends.
    if not initialized or CombatLocked() then return end
    if sleepingBagTimer then
        sleepingBagTimer:Cancel()
        sleepingBagTimer = nil
    end
    whisperRecipients = {}
    if UnitIsDeadOrGhost("player") or IsMounted() then
        for _, button in ipairs(buttons) do button:Hide() end
        anchor.label:SetShown(BuffedDB.unlocked)
        anchor:EnableMouse(BuffedDB.unlocked)
        if updateShopping then RefreshShopping() end
        return
    end
    local active, _, wellRestedExpiration = ActiveBuffs()
    local breathActive = addon.BreathTimerActive()
    cachedHydrocaneNeeded = HydrocaneNeeded(breathActive)
    local groupPrefix, groupSlots = addon.GroupRoster()
    local partyMembers = hasPartyCasts and groupPrefix == "party" and groupSlots > 0 and {}
    local fishingPole
    cachedFishingNeeded, fishingPole = FishingNeeded()
    RefreshItems(active)
    -- RefreshItems updates learned spells before we decide which buffs to request.
    RefreshWhisperRecipients(active, breathActive, groupPrefix, groupSlots)
    -- User verified IsInInstance() returns true, "party" inside a Forever dungeon.
    local inInstance, instanceType = IsInInstance()
    local inDungeon = inInstance and instanceType == "party"
    local inRaidInstance = inInstance and instanceType == "raid"
    local visible = 0
    for i, buff in ipairs(buffs) do
        local button = buttons[i]
        local item = selected[buff.key]
        local rank, available = knownRanks[buff.key], availability[buff.key]
        local itemChanged = buff.item and not buff.reminderOnly and not buff.poison and button.selectedItem ~= item
        if buff.poison then
            button:SetAttribute("macrotext", item and poisonSlot
                and ("/use item:" .. item.id .. "\n/use " .. poisonSlot) or nil)
            button.displayName = item and poisonSlot and (item.name .. " (" .. (poisonSlot == 17 and "off hand" or "main hand") .. ")") or buff.name
        elseif itemChanged then
            button.selectedItem = item
            button:SetAttribute("item", item and ("item:" .. item.id) or nil)
            button.displayName = item and item.name or buff.name
        end
        local needed
        if buff.drink then needed = item ~= nil -- selection already excludes active effects
        elseif buff.coating then
            button.displayName = item and item.name or buff.name
            needed = item ~= nil
        elseif buff.whisper then needed = whisperRecipients[buff.key] ~= nil
        elseif buff.waterIDs then needed = waterCount == 0
        elseif buff.supplies then needed = cachedFishingNeeded
        elseif buff.gear then needed = cachedHydrocaneNeeded
        elseif buff.racial then needed = true -- cooldown-ready reminder, no aura mapping assumed
        else needed = not CampCovers(active, buff.key) and not HasBuff(active, buff, rank) end
        local recipientChanged
        local draft = whisperRecipients[buff.key]
        if buff.whisper then
            local name, spell = draft and draft.name, draft and draft.spell
            local instead = draft and draft.instead
            recipientChanged = button.draftName ~= name or button.draftSpell ~= spell or button.instead ~= instead
            button.instead = instead
            button.draftName, button.draftSpell = name, spell
        elseif buff.partyCast then
            local unit, name
            if partyMembers and available and not needed then
                unit, name = MissingPartyBuff(buff, groupSlots, partyMembers)
                needed = unit ~= nil
            end
            unit = unit or "player"
            recipientChanged = button.partyUnit ~= unit or button.partyRecipient ~= name
            if recipientChanged then button:SetAttribute("unit", unit) end
            button.partyUnit, button.partyRecipient = unit, name
        end
        if needed and available and buff.fireShieldDamage and FireShieldCoversThorns(active, buff) then
            needed = false
        end
        local ready = not buff.cooldown or CooldownReady(buff, available)
        local dungeonSuppressed = inDungeon and (buff.key == "camp" or buff.key == "sleepingbag")
        if buff.key == "sleepingbag" and available and not dungeonSuppressed and wellRestedExpiration then
            local untilWarning = wellRestedExpiration - GetTime() - sleepingBagWarning
            if untilWarning < 0 then
                needed = true
            elseif C_Timer and C_Timer.NewTimer then
                -- Refresh once just past the strict threshold, even when idle.
                sleepingBagTimer = C_Timer.NewTimer(untilWarning + 0.01, function()
                    sleepingBagTimer = nil
                    RunSafely("Well-Rested warning", Refresh)
                end)
            end
        end
        local missing = (available or buff.supplies) and needed and ready
        if missing and not dungeonSuppressed and not (buff.worldBuff and inRaidInstance)
            and not (buff.key == "food" and moving) then
            button:ClearAllPoints()
            button:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", visible * 42, -4)
            button.noLure = buff.supplies and not item
            button.displayName = buff.supplies and (item or fishingPole).name or button.displayName
            button.icon:SetTexture(button.noLure and ItemTexture(fishingPole.id, "Interface\\Icons\\INV_Fishingpole_02")
                or draft and draft.icon or item and ItemTexture(item.id, buff.icon) or buff.icon or SpellTexture(buff.name) or 136243)
            button:Show()
            visible = visible + 1
        else
            button:Hide()
        end
        if (recipientChanged or itemChanged) and GameTooltip and GameTooltip:IsOwned(button) then
            if button:IsShown() then button:GetScript("OnEnter")(button)
            else GameTooltip:Hide() end
        end
    end
    anchor.label:SetText(BuffedDB.unlocked and "Buffed (drag here)" or "Buffed")
    anchor.label:SetShown(visible > 0 or BuffedDB.unlocked)
    anchor:EnableMouse(BuffedDB.unlocked)
    if updateShopping then RefreshShopping() end
end

local function Initialize()
    if initialized then return end
    if CombatLocked() then return end
    if type(BuffedDB) ~= "table" then BuffedDB = {} end
    BuffedDB.enabled = nil -- Retire legacy reminder toggles; keep bar settings.

    anchor = CreateFrame("Frame", "BuffedAnchor", UIParent, "SecureHandlerStateTemplate")
    -- Adding drink families must not widen the clamped drag area.
    local slots = 0
    for _, buff in ipairs(buffs) do
        if not buff.drink then slots = slots + 1 end
    end
    anchor:SetSize(slots * 42 - 4, 20)
    anchor:SetMovable(true)
    anchor:SetClampedToScreen(true)
    anchor:RegisterForDrag("LeftButton")
    anchor:SetScript("OnDragStart", function(self)
        if BuffedDB.unlocked and not CombatLocked() then self:StartMoving() end
    end)
    anchor:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relativePoint, x, y = self:GetPoint()
        BuffedDB.position = { point = point, relativePoint = relativePoint, x = x, y = y }
        RestorePosition()
    end)
    anchor.label = anchor:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    anchor.label:SetPoint("LEFT", 0, 0)
    RestorePosition()

    for i, buff in ipairs(buffs) do
        local template = not buff.whisper and "SecureActionButtonTemplate" or nil
        local button = CreateFrame("Button", "BuffedButton" .. i, anchor, template)
        button:SetSize(36, 36)
        if buff.whisper then
            button:RegisterForClicks("LeftButtonUp")
            button:SetScript("OnClick", function(self)
                if CombatLocked() or not self:IsShown() then return end
                RunSafely(buff.name .. " whisper draft", function()
                    local draft = whisperRecipients[buff.key]
                    Refresh() -- Revalidate the aura, roster and any breath requirement.
                    local current = whisperRecipients[buff.key]
                    local open = OpenChatForDraft()
                    if not draft or not current or draft.name ~= current.name or draft.spell ~= current.spell
                        or draft.instead ~= current.instead or not open then return end
                    local message = draft.instead
                        and ("Could I get " .. draft.spell .. " instead of " .. draft.instead .. ", please?")
                        or ("Please buff me with " .. draft.spell)
                    if open("/w " .. draft.name .. " " .. message) == false then return end
                    openedDrafts[draft.limit] = true
                    Refresh()
                end)
            end)
        else
            button:RegisterForClicks("AnyUp", "AnyDown")
        end
        if buff.reminderOnly then
            -- Informational reminders and chat drafts have no secure action.
        elseif buff.poison then
            button:SetAttribute("type", "macro")
        elseif buff.item then
            button:SetAttribute("type", "item")
            button:SetAttribute("unit", "player")
        else
            button:SetAttribute("type", "spell")
            button:SetAttribute("spell", buff.name)
            button:SetAttribute("unit", "player")
        end
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetAllPoints()
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local draft = whisperRecipients[buff.key]
            local replacement = draft and draft.instead and (" instead of " .. draft.instead) or ""
            GameTooltip:SetText(buff.whisper and ("Ask for " .. (draft and draft.spell or buff.name) .. replacement)
                or (self.displayName or buff.name))
            if buff.whisper then
                GameTooltip:AddLine("Click to draft a whisper to " .. (draft and draft.name or "a group member")
                    .. ". Press Enter to send it.", 1, 1, 1)
            elseif buff.supplies then
                GameTooltip:AddLine(self.noLure
                    and "Fishing pole equipped without a temporary enchant; no supported lure in bags. Remember your staff! This icon is not clickable."
                    or "Fishing pole equipped without a temporary enchant; lure in bags. Check its Fishing skill requirement. Remember your staff! This icon is not clickable.", 1, 1, 1)
            elseif buff.gear then
                GameTooltip:AddLine("Breath timer active. Equip Hydrocane for 50% longer underwater breath. This icon is not clickable.", 1, 1, 1)
            elseif buff.coating then
                GameTooltip:AddLine("Your main hand has no temporary enchant. Apply this item from your bags. This icon is not clickable.", 1, 1, 1)
            elseif buff.worldBuff then
                GameTooltip:AddLine("World buff missing. Consider heading to town if it's being handed out. This icon is not clickable.", 1, 1, 1)
            elseif buff.reminderOnly then
                GameTooltip:AddLine("Camp Benefits missing. Visit a camp to refresh it. This icon is not clickable.", 1, 1, 1)
            elseif buff.poison then
                GameTooltip:AddLine("Click to poison the missing hand. If both are missing, click again after application. Existing temporary enchants are left unchanged.", 1, 1, 1)
            elseif buff.key == "food" then
                GameTooltip:AddLine("Click to eat. Remain seated for at least 10 seconds for +5% kill XP.", 1, 1, 1)
            elseif buff.key == "sleepingbag" then
                GameTooltip:AddLine("Well-Rested is missing or has less than 15 minutes left. Click to unroll, then rest inside for at least one minute.", 1, 1, 1)
            elseif buff.drink then
                GameTooltip:AddLine("Click to drink this item.", 1, 1, 1)
            elseif buff.item then
                GameTooltip:AddLine("Missing " .. buff.name .. ". Click to use this scroll on yourself.", 1, 1, 1)
            elseif self.partyRecipient then
                GameTooltip:AddLine("Click to cast on " .. self.partyRecipient .. ".", 1, 1, 1)
            else
                GameTooltip:AddLine("Missing self-buff. Click to cast on yourself.", 1, 1, 1)
            end
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", function() GameTooltip:Hide() end)
        button:Hide()
        buttons[i] = button
    end
    RegisterStateDriver(anchor, "visibility", "[combat] hide; show")
    initialized = true
    RunSafely("Settings", function()
        menu = addon.CreateSettings(Command, function()
            RunSafely("Shopping list", RefreshShopping)
        end, CombatLocked, ItemTexture)
    end)
    Refresh()
end

SLASH_BUFFED1 = "/buffed"
local function HandleCommand(message)
    if not initialized then
        Print("Not ready yet. Leave combat and try again.")
        return
    end
    local command = message:lower():match("^%s*(.-)%s*$")
    if command == "" then
        menu.Show()
        return
    end
    if command == "help" then
        Print("/buffed unlock | lock | reset | status")
        return
    end
    if command == "status" then
        local active, details = ActiveBuffs()
        local lines = {}
        local function AddLine(line)
            lines[#lines + 1] = line
            Print(line)
        end
        if lastRuntimeError then AddLine("Last runtime error: " .. lastRuntimeError) end
        AddLine("Combat: " .. tostring(CombatLocked()) .. ", mounted: " .. tostring(IsMounted())
            .. ", dead/ghost: " .. tostring(UnitIsDeadOrGhost("player")) .. ", moving: " .. tostring(moving))
        if CombatLocked() then
            AddLine("Combat aura access blocked by client; conditional combat reminders disabled.")
            AddLine("Aura states, item availability and learned spells below are cached, not live.")
            AddLine("Breath/equipment/enchant state below is also cached, not live.")
            if not hasAuraSnapshot then AddLine("No out-of-combat aura snapshot available.") end
        end
        if not CombatLocked() then
            cachedHydrocaneNeeded = HydrocaneNeeded()
            cachedFishingNeeded = FishingNeeded()
            RefreshItems(active)
        end
        if active[1229741] or active["Camp Benefits"] then
            local labels = {}
            for _, name in pairs(active.camp or {}) do labels[#labels + 1] = name end
            table.sort(labels)
            AddLine("Camp features" .. (CombatLocked() and " (cached)" or "") .. ": "
                .. (#labels > 0 and table.concat(labels, ", ") or "unknown"))
        end
        if role then
            AddLine("Consumables: " .. role .. " (" .. tree .. ")" .. (CombatLocked() and " (cached, not live)" or ""))
        end
        if class == "ROGUE" then
            AddLine("Weapon enchants" .. (CombatLocked() and " (cached, not live)" or "") .. ": " .. (poisonState or "unknown"))
        end
        for _, buff in ipairs(buffs) do
            local available = availability[buff.key]
            local rank = knownRanks[buff.key]
            local cooldownState
            if buff.cooldown then
                local ready = CooldownReady(buff, available)
                cooldownState = ready == nil and ", cooldown unknown"
                    or ready and ", cooldown ready" or ", cooldown not ready"
                if CombatLocked() then cooldownState = cooldownState .. " (cached, not live)" end
            end
            local draft = whisperRecipients[buff.key]
            AddLine((draft and draft.spell or buff.name) .. (buff.whisper and " (request): " or ": ")
                .. (available == nil and "availability/learned state unknown"
                    or (buff.supplies and (available and "lure in bags (skill not checked)" or "no supported lure in bags")
                        or (buff.item or buff.gear) and (available and ("usable item in bags: " .. selected[buff.key].name) or "no eligible selection")
                        or buff.reminderOnly and "reminder only"
                        or (available and "learned" or "not learned")))
                .. (buff.supplies and (cachedFishingNeeded == nil and ", pole/enchant state unknown"
                        or cachedFishingNeeded and ", pole equipped without temporary enchant" or ", not needed")
                    or buff.whisper and ((whisperRecipients[buff.key] and ", whisper draft ready" or ", no draft available")
                        .. (CombatLocked() and " (cached, not live)" or ""))
                    or buff.gear and (cachedHydrocaneNeeded == nil and ", breath/equipment state unknown"
                        or cachedHydrocaneNeeded and ", breath timer active, unequipped" or ", not needed")
                    or buff.coating and (cachedWeapon == nil and ", weapon/enchant state unknown"
                        or cachedWeapon and (", unenchanted: " .. cachedWeapon) or ", not needed")
                    or buff.waterIDs and (not rank and "" or waterCount and (", rank " .. rank .. ": " .. waterCount .. " in bags") or ", bag count unknown")
                    or not hasAuraSnapshot and ", aura unknown"
                    or (CampCovers(active, buff.key) and ", covered by camp")
                    or (HasBuff(active, buff, rank) and ", active")
                    or (rank and HasBuff(active, buff) and ", lower rank active")
                    or ", missing")
                .. (cooldownState or ""))
        end
        AddLine((CombatLocked() and "Cached player buffs via " or "Player buffs via ")
            .. (C_UnitAuras and C_UnitAuras.GetBuffDataByIndex
            and "C_UnitAuras.GetBuffDataByIndex" or "UnitBuff") .. ":")
        if #details == 0 then
            AddLine(CombatLocked() and "(none in cached snapshot)" or "(none returned)")
        end
        for _, detail in ipairs(details) do AddLine(detail) end
        menu.Show(lines)
        return
    end
    if command ~= "unlock" and command ~= "lock" and command ~= "reset" then
        Print("Unknown command. Use /buffed help.")
        return
    end
    if CombatLocked() then
        Print("Settings cannot be changed during combat.")
        return
    end
    if command == "reset" then
        BuffedDB.position = nil
        RestorePosition()
    else
        BuffedDB.unlocked = command == "unlock"
    end
    if menu then menu.Sync() end
    Refresh()
end

Command = function(message)
    RunSafely("/buffed " .. message, HandleCommand, message)
end
SlashCmdList.BUFFED = Command

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("UNIT_AURA")
events:RegisterEvent("SPELLS_CHANGED")
-- Cache the profile between talent changes. No per-node event fanout.
local talentEvents = {
    PLAYER_TALENT_UPDATE = true, CHARACTER_POINTS_CHANGED = true,
    TRAIT_CONFIG_UPDATED = true, TRAIT_CONFIG_LIST_UPDATED = true,
    ACTIVE_TALENT_GROUP_CHANGED = true, ACTIVE_COMBAT_CONFIG_CHANGED = true,
    TRAIT_TREE_CURRENCY_INFO_UPDATED = true,
}
for event in pairs(talentEvents) do pcall(events.RegisterEvent, events, event) end
events:RegisterEvent("SPELL_UPDATE_COOLDOWN")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:RegisterEvent("PLAYER_ALIVE")
events:RegisterEvent("PLAYER_DEAD")
events:RegisterEvent("PLAYER_UNGHOST")
events:RegisterEvent("PLAYER_MOUNT_DISPLAY_CHANGED")
events:RegisterEvent("PLAYER_STARTED_MOVING")
events:RegisterEvent("PLAYER_STOPPED_MOVING")
events:RegisterEvent("MIRROR_TIMER_START")
events:RegisterEvent("MIRROR_TIMER_STOP")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("UNIT_INVENTORY_CHANGED")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("UNIT_CONNECTION")
local shoppingEvents = {
    BAG_UPDATE_DELAYED = true, PLAYER_LEVEL_UP = true, PLAYER_EQUIPMENT_CHANGED = true,
    PLAYER_REGEN_ENABLED = true, PLAYER_ENTERING_WORLD = true, SPELLS_CHANGED = true,
    PLAYER_ALIVE = true, PLAYER_UNGHOST = true,
}
local function HandleEvent(_, event, unit)
    if talentEvents[event] or event == "PLAYER_ENTERING_WORLD"
        or (event == "SPELLS_CHANGED" and not hasTraitPoints) then
        profileDirty = true
    end
    if event == "PLAYER_REGEN_DISABLED" then combatEventActive = true
    elseif event == "PLAYER_REGEN_ENABLED" then combatEventActive = false end
    if event == "PLAYER_ENTERING_WORLD" then
        enteredWorld = true
        moving = GetUnitSpeed("player") > 0
    end
    -- Spell/bag/aura events can arrive before the player enters the world.
    -- If world entry occurs in combat, initialization waits until combat ends.
    if not enteredWorld then return end
    if menu and (event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED") then
        menu.Sync()
        if CombatLocked() then RefreshShopping() end
    end
    if event == "UNIT_AURA" or event == "UNIT_CONNECTION" then
        -- Avoid inspecting restricted event payloads as well as the aura APIs.
        if CombatLocked() or (issecretvalue and issecretvalue(unit)) then return end
        if unit ~= "player" and not (hasPartyCasts and type(unit) == "string" and unit:match("^party[1-4]$")) then
            return
        end
    end
    if (event == "MIRROR_TIMER_START" or event == "MIRROR_TIMER_STOP"
        or (event == "UNIT_INVENTORY_CHANGED" and unit == "player")) and not CombatLocked() then
        -- Timer and inventory events can precede the updated API state. Recheck
        -- once next frame, then remove the handler (no continuous polling).
        events:SetScript("OnUpdate", function(self)
            self:SetScript("OnUpdate", nil)
            RunSafely("Deferred inventory/timer refresh", Refresh, event == "UNIT_INVENTORY_CHANGED")
        end)
    end
    -- Track transitions even in combat, without touching secure frames there.
    if event == "PLAYER_STARTED_MOVING" then moving = true
    elseif event == "PLAYER_STOPPED_MOVING" then moving = false end
    if not initialized then
        Initialize()
    else
        Refresh(shoppingEvents[event] or talentEvents[event]
            or (event == "UNIT_INVENTORY_CHANGED" and unit == "player"))
    end
end

events:SetScript("OnEvent", function(self, event, unit)
    RunSafely(event, HandleEvent, self, event, unit)
end)

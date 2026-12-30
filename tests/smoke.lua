-- Standalone mock smoke test; not loaded by the addon.
local frames, active, learned = {}, {}, {}
local combat, dead, mounted = false, false, false
local bags, level = {}, 22
local speed = 0
local inInstance, instanceType = false, "none"
function IsInInstance() return inInstance, instanceType end
function GetUnitSpeed(unit) assert(unit == "player"); return speed end
local mutations, scans = 0, 0
local function recordScan()
    assert(not combat and not dead and not mounted, "unnecessary or restricted scan while suppressed")
    scans = scans + 1
end
local mirrorTimers, mainHand, offHand = {}, nil, nil
local enchanted = false
local enchants
function GetWeaponEnchantInfo()
    recordScan()
    if enchants then return (unpack or table.unpack)(enchants) end
    return enchanted, enchanted and 598657 or nil, enchanted and 0 or nil, enchanted and 265 or nil
end
function GetMirrorTimerInfo(index)
    recordScan()
    return mirrorTimers[index] or "UNKNOWN", 0, 0, 0, 0, "", 0
end
function GetInventoryItemID(unit, slot)
    recordScan()
    assert(unit == "player" and (slot == 16 or slot == 17))
    if slot == 16 then return mainHand end
    return offHand
end
-- Conservative protection model: reject mutations through secure parents or
-- relative anchors too.
local function protected(frame)
    if not frame or type(frame) ~= "table" then return false end
    return frame.secure or protected(frame.parent)
        or (frame.point and protected(frame.point[2])) or false
end
local function protectedMutation(frame)
    if not protected(frame) then return end
    assert(not combat, "secure frame/dependent mutated in combat")
    mutations = mutations + 1
end
local methods = {}
for _, name in ipairs({ "SetSize", "SetMovable", "SetUserPlaced", "SetClampedToScreen", "RegisterForDrag",
    "RegisterEvent", "SetTexture", "SetAllPoints", "SetHighlightTexture",
    "RegisterForClicks", "StartMoving", "StopMovingOrSizing", "SetText", "SetShown",
    "SetFrameStrata", "SetColorTexture", "SetMultiLine", "SetFontObject", "SetAutoFocus",
    "SetChecked", "SetEnabled", "SetHitRectInsets", "SetVerticalScroll",
    "SetScrollChild", "SetFocus", "ClearFocus", "HighlightText" }) do
    methods[name] = function(self, ...)
        protectedMutation(self)
        self[name .. "Args"] = { ... }
    end
end
function methods:GetChecked() return self.SetCheckedArgs[1] end
function methods:SetupMenu(generator)
    local choices = {}
    self.choices = choices
    generator(self, { CreateRadio = function(_, label, checked, select)
        choices[label] = { checked = checked, select = select }
    end })
end
function methods:SetScript(name, fn) self[name] = fn end
function methods:GetScript(name) return self[name] end
function methods:RegisterEvent(name)
    self.events = self.events or {}
    self.events[name] = true
end
function methods:Show()
    protectedMutation(self)
    self.shown = true
end
function methods:Hide()
    protectedMutation(self)
    self.shown = false
end
function methods:SetShown(shown)
    self.SetShownArgs = { shown }
    if shown then self:Show() else self:Hide() end
end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown end
function methods:GetCenter() return 400, 300 end
function methods:SetAttribute(key, value) protectedMutation(self); self[key] = value end
function methods:SetPoint(...) protectedMutation(self); self.point = { ... } end
function methods:GetPoint() return (unpack or table.unpack)(self.point) end
function methods:ClearAllPoints() protectedMutation(self); self.point = nil end
function methods:EnableMouse() protectedMutation(self) end
function methods:CreateTexture() return setmetatable({ parent = self }, { __index = methods }) end
methods.CreateFontString = methods.CreateTexture
function PanelTemplates_SelectTab(tab) tab.selected = true end
function PanelTemplates_DeselectTab(tab) tab.selected = false end
function CreateFrame(_, name, parent, template)
    assert(not combat, "UI frames must be pre-created before combat")
    local frame = setmetatable({ parent = parent, template = template,
        secure = template and template:find("Secure", 1, true) ~= nil }, { __index = methods })
    if template == "BasicFrameTemplateWithInset" then frame.TitleText = frame:CreateFontString() end
    frames[#frames + 1] = frame
    if name then _G[name] = frame end
    return frame
end
UIParent = {}
local messages = {}
DEFAULT_CHAT_FRAME = { AddMessage = function(_, message) messages[#messages + 1] = message end }
SlashCmdList = {}
function UnitClass() return "Priest", "PRIEST" end
function UnitLevel() return level end
function UnitIsDeadOrGhost() return dead end
local offline = {}
function UnitIsConnected(unit) return not offline[unit] end
function IsMounted() return mounted end
function InCombatLockdown() return combat end
function RegisterStateDriver(_, state, condition)
    assert(state == "visibility" and condition == "[combat] hide; show")
end
C_Container = {
    GetContainerNumSlots = function(bag) recordScan(); return #(bags[bag] or {}) end,
    GetContainerItemID = function(bag, slot) return bags[bag][slot] end,
}
C_Item = { GetItemIconByID = function(id) return id + 100000 end }
local spellIDs = {
    ["Power Word: Fortitude"] = 1243, ["Inner Fire"] = 588, ["Shadowguard"] = 18137,
    ["Divine Spirit"] = 14752, ["Shadow Protection"] = 976, ["Frost Armor"] = 168, ["Demon Skin"] = 687,
    ["Arcane Intellect"] = 1459,
}
Enum = { SpellBookSpellBank = { Player = 0 } }
local cooldownInfo = { startTime = 0, duration = 0, isEnabled = true }
local now = 2000
function GetTime() return now end
C_Spell = {
    GetSpellInfo = function(name) return { iconID = 123, spellID = spellIDs[name] } end,
    GetSpellCooldown = function(name)
        recordScan()
        assert(name == "Skysight")
        return cooldownInfo
    end,
}
C_SpellBook = { IsSpellInSpellBook = function(id, bank, overrides)
    recordScan()
    assert(type(id) == "number", "spellbook lookup requires an ID, not a name")
    assert(bank == 0 and overrides == true, "player spell bank must be explicit")
    for name, spellID in pairs(spellIDs) do
        if spellID == id then return learned[name] end
    end
end }
C_UnitAuras = { GetBuffDataByIndex = function(_, index)
    recordScan()
    local aura = active[index]
    return type(aura) == "table" and aura or (aura and { name = aura })
end }

local runtimeFiles = {}
if io.lines then
    for line in io.lines("Buffed.toc") do
        local path = line:match("^%s*(.-)%s*$")
        if path ~= "" and path:sub(1, 1) ~= "#" then
            runtimeFiles[#runtimeFiles + 1] = path
        end
    end
else
    -- Fengari lacks file IO; pass the TOC's file entries as arguments.
    runtimeFiles = arg
end
assert(#runtimeFiles > 0, "Expected runtime filenames from Buffed.toc")

local function loadAddon()
    -- WoW passes the same private table to every file in TOC order.
    local addon = {}
    for _, path in ipairs(runtimeFiles) do
        assert(loadfile(path))("Buffed", addon)
    end
end

loadAddon()
local function event(name, unit) frames[1].OnEvent(frames[1], name, unit) end
learned["Power Word: Fortitude"], learned["Inner Fire"] = true, true
assert(not frames[1].events.PLAYER_LOGIN, "login event should not be registered")
for _, name in ipairs({ "SPELLS_CHANGED", "BAG_UPDATE_DELAYED", "UNIT_AURA", "PLAYER_REGEN_ENABLED" }) do
    event(name, "player")
end
assert(#frames == 1 and mutations == 0 and scans == 0 and BuffedDB == nil,
    "events before world entry must not initialize or scan")
BuffedDB = {
    enabled = { fortitude = false, food = false },
    position = { point = "CENTER", relativePoint = "CENTER", x = 32, y = -56 },
    unlocked = false,
}
combat = true
event("PLAYER_ENTERING_WORLD")
assert(#frames == 1 and scans == 0, "world entry in combat must defer initialization")
combat = false
event("PLAYER_REGEN_ENABLED")
assert(scans > 0, "deferred initialization should run after combat")
assert(BuffedDB.enabled == nil and BuffedDB.unlocked == false, "retire only the legacy toggle settings")
assert(BuffedAnchor.point[4] == 32 and BuffedAnchor.point[5] == -56, "preserve the saved bar position")
assert(not BuffedCombatShadowguard, "do not create a combat reminder dependent on secret auras")
BuffedAnchor:SetPoint("CENTER", UIParent, "CENTER", 80, -90)
BuffedAnchor.OnDragStop(BuffedAnchor)
assert(BuffedDB.position.x == 80 and BuffedDB.position.y == -90)
SlashCmdList.BUFFED("reset")
assert(BuffedAnchor.point[4] == 0 and BuffedAnchor.point[5] == -160)
-- Use semantic aliases so test assertions do not depend on the button order.
local fortitude, spirit, fire, guard, shadowProtection, food, intellect
for _, frame in ipairs(frames) do
    if frame.spell == "Power Word: Fortitude" then fortitude = frame
    elseif frame.spell == "Divine Spirit" then spirit = frame
    elseif frame.spell == "Inner Fire" then fire = frame
    elseif frame.spell == "Shadowguard" then guard = frame
    elseif frame.spell == "Shadow Protection" then shadowProtection = frame end
end
-- Item buttons have no selected item until an eligible consumable is carried.
bags[0] = { 2681, 2290 }
event("BAG_UPDATE_DELAYED")
for _, frame in ipairs(frames) do
    if frame.item == "item:2681" then food = frame
    elseif frame.item == "item:2290" then intellect = frame end
end
assert(fortitude and spirit and fire and guard and shadowProtection and food and intellect)
bags[0] = {}
event("BAG_UPDATE_DELAYED")
assert(fortitude.shown and fire.shown, "missing buffs should appear")
assert(fortitude.unit == "player" and not guard.shown, "unlearned Shadowguard should hide")
assert(not spirit.shown, "unlearned Divine Spirit should hide")
assert(not shadowProtection.shown, "unlearned Shadow Protection should hide")
learned["Shadow Protection"] = true
event("SPELLS_CHANGED")
assert(shadowProtection.shown and shadowProtection.unit == "player" and shadowProtection.type == "spell",
    "learning Shadow Protection should enable a self-cast reminder")
for _, name in ipairs({ "Shadow Protection", "Prayer of Shadow Protection" }) do
    active = { name }
    event("UNIT_AURA", "player")
    assert(not shadowProtection.shown, "Shadow Protection name fallback must count")
end
active = { { name = "Shadow Protection", spellId = 1 } }
event("UNIT_AURA", "player")
assert(shadowProtection.shown, "an unknown Shadow Protection ID must not match by name")
learned["Divine Spirit"] = true
event("SPELLS_CHANGED")
assert(spirit.shown and spirit.unit == "player" and spirit.type == "spell",
    "learning Divine Spirit should enable a self-cast reminder")
for _, name in ipairs({ "Divine Spirit", "Prayer of Spirit" }) do
    active = { name }
    event("UNIT_AURA", "player")
    assert(not spirit.shown, "Spirit name fallback should hide the reminder")
end
active = { { name = "Divine Spirit", spellId = 1 } }
event("UNIT_AURA", "player")
assert(spirit.shown, "an unknown Spirit ID must not match by name")
SlashCmdList.BUFFED("spirit")
assert(messages[#messages]:find("Unknown command", 1, true) and spirit.shown,
    "removed toggle must not change reminder visibility")
SlashCmdList.BUFFED("help")
assert(messages[#messages]:find("unlock | lock | reset | status", 1, true))
for _, command in ipairs({ "shadow", "form" }) do
    SlashCmdList.BUFFED(command)
    assert(messages[#messages]:find("Unknown command", 1, true), "removed reminder must not be configurable")
end
active = { "Prayer of Fortitude", "Inner Fire" }
event("UNIT_AURA", "player")
assert(not fortitude.shown and not fire.shown, "active buffs should hide")
-- IDs, not English names, identify every verified priest rank and prayer.
learned["Shadowguard"] = true
for _, group in ipairs({
    { button = fortitude, ids = { 1243, 1244, 1245, 2791, 10937, 10938, 21562, 21564 } },
    { button = spirit, ids = { 14752, 14818, 14819, 27841, 27681 } },
    { button = fire, ids = { 588, 7128, 602, 1006, 10951, 10952 } },
    { button = guard, ids = { 18137, 19308, 19309, 19310, 19311, 19312 } },
    { button = shadowProtection, ids = { 976, 10957, 10958, 27683 } },
}) do
    for _, id in ipairs(group.ids) do
        active = { { name = "Not an English spell name", spellId = id } }
        event("UNIT_AURA", "player")
        assert(not group.button.shown, "verified priest aura ID must count: " .. id)
    end
end
active = { { name = "Power Word: Fortitude", spellId = 1 }, { name = "Inner Fire", spellId = 2 } }
event("UNIT_AURA", "player")
assert(fortitude.shown and fire.shown, "unknown IDs must not match by English name")
learned["Shadow Protection"] = nil
learned["Shadowguard"] = nil
active = { "Prayer of Fortitude", "Inner Fire" }
event("UNIT_AURA", "player")
active = {}
event("UNIT_AURA", "target")
assert(not fortitude.shown, "other units should not refresh")
event("UNIT_AURA", "player")
assert(fortitude.shown)
combat = true
local before = mutations
event("UNIT_AURA", "player")
SlashCmdList.BUFFED("unlock")
assert(mutations == before and not BuffedDB.unlocked, "combat must not mutate settings or buttons")
combat = false
event("PLAYER_REGEN_ENABLED")
mounted = true
event("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(not fortitude.shown)
local previousScans = scans
for _, name in ipairs({ "BAG_UPDATE_DELAYED", "SPELLS_CHANGED", "UNIT_AURA" }) do event(name, "player") end
assert(scans == previousScans, "mounted events should skip data scans")
mounted, dead = false, true
event("PLAYER_DEAD")
assert(not fortitude.shown)
previousScans = scans
for _, name in ipairs({ "BAG_UPDATE_DELAYED", "SPELLS_CHANGED", "UNIT_AURA" }) do event(name, "player") end
assert(scans == previousScans, "dead events should skip data scans")
dead = false
event("PLAYER_UNGHOST")
assert(fortitude.shown)
learned["Shadowguard"] = true
event("SPELLS_CHANGED")
assert(guard.shown and guard.unit == "player")
active = { "Shadowguard" }
event("UNIT_AURA", "player")
assert(not guard.shown)
-- Reproduce combat entry arriving before InCombatLockdown becomes true.
combat = false
before = mutations
local scansBeforeCombat = scans
local readBuffBeforeCombat = C_UnitAuras.GetBuffDataByIndex
C_UnitAuras.GetBuffDataByIndex = function() error("secret aura access forbidden in combat") end
UnitBuff = function() error("legacy aura access forbidden in combat") end
active = {}
for _, name in ipairs({ "PLAYER_REGEN_DISABLED", "UNIT_AURA", "PLAYER_STARTED_MOVING",
    "PLAYER_STOPPED_MOVING", "BAG_UPDATE_DELAYED", "SPELLS_CHANGED" }) do event(name, "player") end
local frameCountInCombat = #frames
SlashCmdList.BUFFED("status")
assert(#frames == frameCountInCombat, "first status use in combat must not create UI frames")
local combatStatusBox, combatStatusPanel
for _, frame in ipairs(frames) do
    if frame.HighlightTextArgs then combatStatusBox = frame end
    if frame.SetFrameStrataArgs then combatStatusPanel = frame end
end
assert(combatStatusPanel.shown and combatStatusBox.SetFocusArgs)
assert(combatStatusBox.SetTextArgs[1]:find("Combat: true", 1, true))
assert(combatStatusBox.SetTextArgs[1]:find("cached, not live", 1, true))
assert(combatStatusBox.SetTextArgs[1]:find("Cached player buffs", 1, true))
assert(combatStatusBox.SetTextArgs[1]:find("Shadowguard: learned, active", 1, true),
    "combat status must preserve pre-combat auras, not infer current state")
combatStatusBox.OnEscapePressed()
assert(not combatStatusPanel.shown)
assert(scans == scansBeforeCombat, "combat events and status must perform no live scans")
assert(mutations == before, "combat status must not mutate secure frames")
C_UnitAuras.GetBuffDataByIndex = readBuffBeforeCombat
UnitBuff = nil
combat = false
event("PLAYER_REGEN_ENABLED")
assert(guard.shown, "normal clickable reminder resumes with fresh auras after combat")
SlashCmdList.BUFFED("status")
assert(combatStatusBox.SetTextArgs[1]:find("Shadowguard: learned, missing", 1, true))
assert(not combatStatusBox.SetTextArgs[1]:find("cached, not live", 1, true))
combatStatusBox.OnEscapePressed()
active = {}
event("UNIT_AURA", "player")
assert(guard.shown, "depleted Shadowguard should reappear")
learned.Shadowguard = nil
event("SPELLS_CHANGED")
assert(not guard.shown)

-- Hydrocane is an informational bag/equipment/breath-timer reminder, not an aura.
assert(frames[1].events.MIRROR_TIMER_START and frames[1].events.MIRROR_TIMER_STOP
    and frames[1].events.PLAYER_EQUIPMENT_CHANGED)
level, bags[0], mirrorTimers[2] = 27, { 9452 }, "BREATH"
event("MIRROR_TIMER_START", "BREATH")
local hydrocane
for _, frame in ipairs(frames) do
    if frame.icon and frame.icon.SetTextureArgs and frame.icon.SetTextureArgs[1] == 109452 then
        hydrocane = frame
    end
end
assert(hydrocane and hydrocane.shown)
assert(hydrocane.type == nil and hydrocane.item == nil and hydrocane.spell == nil,
    "Hydrocane must have no equip/cast/click action")
level = 26
event("PLAYER_LEVEL_UP")
assert(not hydrocane.shown, "Hydrocane requires level 27")
level = 27
event("PLAYER_LEVEL_UP")
assert(hydrocane.shown)
mainHand = 9452
event("PLAYER_EQUIPMENT_CHANGED", 16)
assert(not hydrocane.shown, "equipped Hydrocane must hide the reminder")
mainHand = 123
for index = 1, 3 do
    mirrorTimers = { [index] = "BREATH" }
    event("MIRROR_TIMER_START", "BREATH")
    assert(hydrocane.shown, "BREATH need not occupy slot 2")
end
mirrorTimers = { "FATIGUE", "FEIGNDEATH" }
event("MIRROR_TIMER_STOP", "BREATH")
assert(not hydrocane.shown, "surface/other timers must not trigger Hydrocane")
mirrorTimers[2] = "BREATH"
event("MIRROR_TIMER_START", "BREATH")
assert(hydrocane.shown, "the active breath timer should restore the reminder")
bags[0] = {}
event("BAG_UPDATE_DELAYED")
assert(not hydrocane.shown, "no carried Hydrocane means no reminder")
bags[0] = { 9452 }
event("BAG_UPDATE_DELAYED")
assert(hydrocane.shown)
mounted = true
event("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(not hydrocane.shown)
mounted, dead = false, true
event("PLAYER_DEAD")
assert(not hydrocane.shown)
dead = false
event("PLAYER_UNGHOST")
assert(hydrocane.shown)
before, previousScans = mutations, scans
event("PLAYER_REGEN_DISABLED")
combat = true
mirrorTimers = {}
event("MIRROR_TIMER_STOP", "BREATH")
event("PLAYER_EQUIPMENT_CHANGED", 16)
SlashCmdList.BUFFED("status")
assert(scans == previousScans and mutations == before,
    "combat timer/equipment events and diagnostics must not read live data or mutate secure UI")
assert(combatStatusBox.SetTextArgs[1]:find("Breath/equipment/enchant state below is also cached, not live.", 1, true))
combat = false
event("PLAYER_REGEN_ENABLED")
assert(not hydrocane.shown, "post-combat refresh must re-read the breath timer")
-- Reproduce the timer API updating only AFTER the event: no movement needed.
local function nextFrame()
    local update = frames[1].OnUpdate
    assert(update, "timer event should schedule a one-shot refresh")
    update(frames[1], 0.016)
    assert(not frames[1].OnUpdate, "one-shot handler must remove itself")
end
mirrorTimers[2] = "BREATH"
event("MIRROR_TIMER_START", "BREATH")
nextFrame()
assert(hydrocane.shown)
event("MIRROR_TIMER_STOP", "BREATH")
assert(hydrocane.shown, "mock timer API is deliberately stale during stop event")
mirrorTimers = {}
nextFrame()
assert(not hydrocane.shown, "must hide without a movement/other event after timer API updates")
event("MIRROR_TIMER_START", "BREATH")
mirrorTimers[2] = "BREATH"
nextFrame()
assert(hydrocane.shown, "deferred refresh also handles stale start events")
-- If combat starts between event and callback, the callback must not scan/mutate.
event("MIRROR_TIMER_STOP", "BREATH")
event("PLAYER_REGEN_DISABLED")
combat = true
before, previousScans = mutations, scans
mirrorTimers = {}
nextFrame()
assert(scans == previousScans and mutations == before)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(not hydrocane.shown)
level, mainHand, bags[0] = 22, nil, {}

-- Water Breathing opens one draft per observed breath episode, never on refresh.
do
    local playerClass, playerLevel = UnitClass, UnitLevel
    local roster = {
        party1 = { "WarlockHelper", "OtherRealm", "WARLOCK", 15 },
        party2 = { "TooLow", "", "SHAMAN", 21 },
        party3 = { "Helper", "OtherRealm", "SHAMAN", 36 },
    }
    local raid, count, draft, drafts = false, 1, nil, 0
    function IsInRaid() recordScan(); return raid end
    function GetNumGroupMembers() recordScan(); return count end
    function UnitIsUnit(unit, other) recordScan(); return unit == "raid1" and other == "player" end
    function UnitClass(unit)
        if unit == "player" then return playerClass() end
        recordScan()
        return nil, roster[unit] and roster[unit][3]
    end
    function UnitLevel(unit)
        if unit == "player" then return playerLevel() end
        recordScan()
        return roster[unit] and roster[unit][4]
    end
    function UnitFullName(unit)
        recordScan()
        local member = roster[unit]
        if member then return member[1], member[2] end
    end
    ChatFrameUtil = { OpenChat = function(text)
        assert(not combat)
        draft, drafts = text, drafts + 1
    end }
    SendChatMessage = function() error("Buffed must not send chat") end
    assert(frames[1].events.GROUP_ROSTER_UPDATE)
    mirrorTimers[2] = "BREATH"
    event("MIRROR_TIMER_START", "BREATH")
    nextFrame()
    count = 4
    event("GROUP_ROSTER_UPDATE")
    local button
    for _, frame in ipairs(frames) do
        if frame.icon and frame.icon.SetTextureArgs
            and frame.icon.SetTextureArgs[1] == "Interface\\Icons\\spell_shadow_demonbreath" then
            button = frame
        end
    end
    assert(button and button.shown and button.OnClick and button.type == nil and drafts == 0)
    count = 3
    button.OnClick(button) -- The selected Shaman left before the roster event.
    assert(not button.shown and drafts == 0)
    count = 4
    event("GROUP_ROSTER_UPDATE")
    event("PLAYER_REGEN_DISABLED")
    before, previousScans = mutations, scans
    button.OnClick(button)
    event("GROUP_ROSTER_UPDATE")
    assert(drafts == 0 and mutations == before and scans == previousScans)
    event("PLAYER_REGEN_ENABLED")
    button.OnClick(button)
    assert(draft == "/w Helper-OtherRealm Please buff me with Water Breathing")
    assert(not button.shown and drafts == 1)
    roster.party1[4] = 16
    event("GROUP_ROSTER_UPDATE")
    event("PLAYER_STOPPED_MOVING")
    button.OnClick(button)
    assert(not button.shown and drafts == 1, "no repeat draft within the same breath episode")
    event("MIRROR_TIMER_STOP", "BREATH")
    mirrorTimers = {}
    nextFrame()
    assert(not button.shown)
    active = { { name = "Water Breathing", spellId = 131 } }
    mirrorTimers[1] = "BREATH"
    event("MIRROR_TIMER_START", "BREATH")
    nextFrame()
    assert(not button.shown)
    active = {}
    raid, count = true, 2
    roster.raid1 = { "Player", "", "SHAMAN", 60 }
    event("UNIT_AURA", "player")
    assert(not button.shown, "the player must not be a whisper recipient")
    roster.raid2 = { "RaidHelper", "", "SHAMAN", 22 }
    roster.raid3 = { "LockHelper", "OtherRealm", "WARLOCK", 16 }
    count = 3
    active = { { name = "Unending Breath", spellId = 5697 } }
    event("UNIT_AURA", "player")
    assert(not button.shown, "Unending Breath satisfies either request")
    active = {}
    InputUtil = { IsGamepadUIEnabled = function() return true end }
    event("GROUP_ROSTER_UPDATE")
    assert(not button.shown, "drafts must not open chat in gamepad UI")
    InputUtil = nil
    event("GROUP_ROSTER_UPDATE")
    assert(button.shown)
    roster.raid3 = nil
    button.OnClick(button) -- Preferred Warlock left; do not silently draft to the Shaman.
    assert(button.shown and drafts == 1)
    roster.raid3 = { "LockHelper", "OtherRealm", "WARLOCK", 16 }
    event("GROUP_ROSTER_UPDATE")
    button.OnClick(button)
    assert(draft == "/w LockHelper-OtherRealm Please buff me with Unending Breath" and drafts == 2)
    assert(not button.shown, "the Warlock draft also consumes the shared dive limit")
    mirrorTimers = {}
    event("MIRROR_TIMER_STOP", "BREATH")
    nextFrame()
    -- Ordinary class buffs don't require a breath timer and use separate drafts.
    raid, count = false, 5
    roster.party1 = { "Druid", "", "DRUID", 40 }
    roster.party2 = { "Mage", "", "MAGE", 55 }
    roster.party3 = { "Priest", "", "PRIEST", 48 }
    roster.party4 = { "Paladin", "", "PALADIN", 19 }
    local function draftButton(icon)
        for _, frame in ipairs(frames) do
            if frame.OnClick and frame.icon and frame.icon.SetTextureArgs
                and frame.icon.SetTextureArgs[1] == "Interface\\Icons\\" .. icon then return frame end
        end
    end
    event("GROUP_ROSTER_UPDATE")
    local mark = assert(draftButton("spell_nature_regeneration"))
    local intellect = assert(draftButton("spell_holy_magicalsentry"))
    local askFortitude = draftButton("spell_holy_wordfortitude")
    assert(fortitude.shown and fortitude.unit == "player" and not (askFortitude and askFortitude.shown),
        "a learned self buff must not also offer a whisper")
    learned["Power Word: Fortitude"] = false
    event("SPELLS_CHANGED")
    local fortitude = assert(draftButton("spell_holy_wordfortitude"))
    assert(mark.shown and intellect.shown and fortitude.shown and not button.shown)
    assert(not draftButton("spell_magic_magearmor"), "level 19 cannot offer Kings")
    local blessing = assert(draftButton("spell_holy_sealofwisdom"))
    assert(blessing.shown)
    -- Only read positive labels on the verified umbrella, never infer from its name alone.
    active = { { name = "Camp Benefits", spellId = 1229741 } }
    C_TooltipInfo = { GetUnitBuff = function()
        return { lines = { { leftText = "Enchanted Lute: Armor increased." },
            { leftText = "First Aid Kit: Stamina increased." }, { leftText = "Mana Well: Restores mana." } } }
    end }
    event("UNIT_AURA", "player")
    assert(not mark.shown and intellect.shown and not fortitude.shown and not blessing.shown)
    active, C_TooltipInfo = {}, nil
    event("UNIT_AURA", "player")
    assert(mark.shown and intellect.shown and fortitude.shown and blessing.shown)
    for _, paladinLevel in ipairs({ 14, 20 }) do
        roster.party4[4] = paladinLevel
        event("GROUP_ROSTER_UPDATE")
        assert(draftButton("spell_holy_sealofwisdom") == blessing and blessing.shown)
        for _, id in ipairs({ 19742, 25918 }) do
            active = { { name = "Blessing", spellId = id } }
            event("UNIT_AURA", "player")
            assert(not blessing.shown)
        end
        active = {}
        event("UNIT_AURA", "player")
        blessing.OnClick(blessing)
        assert(draft == "/w Paladin Please buff me with Blessing of Wisdom" and not blessing.shown)
        roster.party4[4] = 20
        event("GROUP_ROSTER_UPDATE")
        assert(not blessing.shown, "all blessings share one draft per group")
        count = 0
        event("GROUP_ROSTER_UPDATE")
        count = 5
    end
    roster.party4[4] = 13
    event("GROUP_ROSTER_UPDATE")
    assert(not blessing.shown)
    roster.party4[4] = 14
    event("GROUP_ROSTER_UPDATE")
    local druidMember = roster.party1
    roster.party1 = { "Higher", "", "PALADIN", 20 }
    blessing.OnClick(blessing)
    assert(drafts == 4 and draftButton("spell_holy_sealofwisdom") == blessing,
        "changing blessing or recipient must not open a stale draft")
    roster.party1, roster.party4 = roster.party4, roster.party1
    event("GROUP_ROSTER_UPDATE")
    assert(blessing.draftName == "Higher", "prefer the highest-level Paladin")
    roster.party1, roster.party4 = druidMember, { "Paladin", "", "PALADIN", 20 }
    event("GROUP_ROSTER_UPDATE")
    assert(blessing.shown and drafts == 4, "refresh must not open a draft")

    active = {
        { name = "Gift of the Wild", spellId = 21849 },
        { name = "Arcane Brilliance", spellId = 23028 },
        { name = "Prayer of Fortitude", spellId = 21562 },
        { name = "Greater Blessing of Kings", spellId = 25898 },
    }
    event("UNIT_AURA", "player")
    assert(not mark.shown and not intellect.shown and not fortitude.shown and not blessing.shown)
    active = {}
    event("UNIT_AURA", "player")
    for _, request in ipairs({
        { mark, "/w Druid Please buff me with Mark of the Wild" },
        { intellect, "/w Mage Please buff me with Arcane Intellect" },
        { fortitude, "/w Priest Please buff me with Power Word: Fortitude" },
        { blessing, "/w Paladin Please buff me with Blessing of Wisdom" },
    }) do
        assert(request[1].shown)
        request[1].OnClick(request[1])
        assert(draft == request[2] and not request[1].shown)
    end
    event("GROUP_ROSTER_UPDATE")
    assert(drafts == 8 and not mark.shown and not intellect.shown and not fortitude.shown and not blessing.shown)
    count = 0
    event("GROUP_ROSTER_UPDATE")
    count = 5
    event("GROUP_ROSTER_UPDATE")
    assert(mark.shown and intellect.shown and fortitude.shown and blessing.shown,
        "being solo resets the class requests for the next group")
    count = 0
    event("GROUP_ROSTER_UPDATE")
    learned["Power Word: Fortitude"] = true
    event("SPELLS_CHANGED")
    UnitClass, UnitLevel = playerClass, playerLevel
    IsInRaid, GetNumGroupMembers, UnitFullName, UnitIsUnit = nil, nil, nil, nil
    ChatFrameUtil, SendChatMessage = nil, nil
end

-- Fishing is informational, ownership-only, and any pole enchant suppresses it.
mainHand, bags[0] = 6256, { 6532 }
event("PLAYER_EQUIPMENT_CHANGED")
local fishing
for _, frame in ipairs(frames) do
    if frame.icon and frame.icon.SetTextureArgs and frame.icon.SetTextureArgs[1] == 106532 then fishing = frame end
end
assert(fishing and fishing.shown)
assert(not fishing.type and not fishing.item and not fishing.spell)
for _, id in ipairs({ 6529, 6530, 6532, 6533, 6811, 7307 }) do
    bags[0] = { id }
    event("BAG_UPDATE_DELAYED")
    assert(fishing.shown)
end
for _, state in ipairs({ true, false }) do
    enchanted = state
    event("UNIT_INVENTORY_CHANGED", "player")
    assert(fishing.shown == not state)
end
mainHand = 9452
event("PLAYER_EQUIPMENT_CHANGED")
assert(not fishing.shown)
mainHand, bags[0] = 6256, {}
event("BAG_UPDATE_DELAYED")
assert(fishing.shown and fishing.noLure and fishing.displayName == "Fishing Pole")
assert(fishing.icon.SetTextureArgs[1] == 106256, "no lure uses the pole icon")
enchanted = true
event("UNIT_INVENTORY_CHANGED", "player")
assert(not fishing.shown, "enchanted pole hides even without carried lures")
enchanted = false
bags[0] = { 6532 }
event("BAG_UPDATE_DELAYED")
assert(fishing.shown and not fishing.noLure and fishing.icon.SetTextureArgs[1] == 106532)
mainHand, bags[0] = 6365, { 6529 }
event("PLAYER_EQUIPMENT_CHANGED")
assert(fishing.shown and not fishing.noLure and fishing.icon.SetTextureArgs[1] == 106529)
enchanted = true
event("UNIT_INVENTORY_CHANGED", "player")
assert(not fishing.shown, "enchanted Strong Fishing Pole hides the reminder")
enchanted, bags[0] = false, {}
event("UNIT_INVENTORY_CHANGED", "player")
assert(fishing.shown and fishing.noLure and fishing.displayName == "Strong Fishing Pole")
assert(fishing.icon.SetTextureArgs[1] == 106365, "no lure uses the equipped pole icon")
combat = true
event("PLAYER_REGEN_DISABLED")
before, previousScans = mutations, scans
event("UNIT_INVENTORY_CHANGED", "player")
SlashCmdList.BUFFED("status")
assert(scans == previousScans and mutations == before)
combat = false
event("PLAYER_REGEN_ENABLED")
mainHand, bags[0] = nil, {}
event("PLAYER_EQUIPMENT_CHANGED")
assert(not fishing.shown)

-- Weightstone selects the strongest eligible carried rank for an unenchanted main-hand staff.
do
    local priestFrames, priestClass, priestCommand, priestAnchor = frames, UnitClass, SlashCmdList.BUFFED, BuffedAnchor
    frames = {}
    function UnitClass() return "Warrior", "WARRIOR" end
    loadAddon()
    event("PLAYER_ENTERING_WORLD")
    local itemTypes = { [7710] = "Staves", [6256] = "Fishing Poles" }
    function GetItemInfoInstant(id)
        recordScan()
        if itemTypes[id] then return id, "Weapon", itemTypes[id] end
    end
    level, mainHand, bags[0] = 25, 7710, { 7965 }
    event("BAG_UPDATE_DELAYED")
    local weightstone
    for _, frame in ipairs(frames) do
        if frame.icon and frame.icon.SetTextureArgs and frame.icon.SetTextureArgs[1] == 107965 then
            weightstone = frame
        end
    end
    assert(weightstone and weightstone.shown)
    assert(not weightstone.type and not weightstone.item and not weightstone.spell)
    for _, state in ipairs({ true, false }) do
        enchanted = state
        event("UNIT_INVENTORY_CHANGED", "player")
        assert(weightstone.shown == not state)
    end
    enchants = {} -- Unknown enchant state must fail closed.
    event("UNIT_INVENTORY_CHANGED", "player")
    assert(not weightstone.shown)
    enchants = nil
    for _, id in ipairs({ 6256, 1 }) do
        mainHand = id
        event("PLAYER_EQUIPMENT_CHANGED")
        assert(not weightstone.shown)
    end
    mainHand = nil
    event("PLAYER_EQUIPMENT_CHANGED")
    assert(not weightstone.shown)
    mainHand = 7710
    bags[0] = { 3239, 3240, 3241, 7965, 12643 }
    for _, rank in ipairs({
        { 1, 3239, "Rough" }, { 4, 3239, "Rough" },
        { 5, 3240, "Coarse" }, { 14, 3240, "Coarse" },
        { 15, 3241, "Heavy" }, { 24, 3241, "Heavy" },
        { 25, 7965, "Solid" }, { 34, 7965, "Solid" },
        { 35, 12643, "Dense" },
    }) do
        level = rank[1]
        event("PLAYER_LEVEL_UP")
        assert(weightstone.shown and weightstone.icon.SetTextureArgs[1] == 100000 + rank[2])
        assert(weightstone.displayName == rank[3] .. " Weightstone")
    end
    bags[0] = { 3239, 3241 }
    event("BAG_UPDATE_DELAYED")
    assert(weightstone.shown and weightstone.displayName == "Heavy Weightstone")
    level, bags[0] = 34, { 12643 }
    event("BAG_UPDATE_DELAYED")
    assert(not weightstone.shown)
    level = 35
    event("PLAYER_LEVEL_UP")
    assert(weightstone.shown and weightstone.displayName == "Dense Weightstone")
    combat = true
    event("PLAYER_REGEN_DISABLED")
    local beforeScans, beforeMutations = scans, mutations
    event("UNIT_INVENTORY_CHANGED", "player")
    SlashCmdList.BUFFED("status")
    assert(scans == beforeScans and mutations == beforeMutations)
    combat = false
    event("PLAYER_REGEN_ENABLED")
    bags[0] = {}
    event("BAG_UPDATE_DELAYED")
    assert(not weightstone.shown)
    itemTypes[7710] = "One-Handed Swords"
    bags[0] = { 12643, 2862, 2863, 2871, 7964, 12404, 18262 }
    for _, rank in ipairs({ {1, 2862}, {5, 2863}, {15, 2871}, {25, 7964}, {35, 12404}, {50, 18262} }) do
        level = rank[1]
        event("PLAYER_LEVEL_UP")
        local found
        for _, frame in ipairs(frames) do
            if frame.shown and frame.icon and frame.icon.SetTextureArgs[1] == 100000 + rank[2] then found = frame end
        end
        assert(found and not found.type and not weightstone.shown)
    end
    frames, UnitClass, SlashCmdList.BUFFED, BuffedAnchor = priestFrames, priestClass, priestCommand, priestAnchor
    itemTypes[7710], bags[0] = "Staves", {}
    event("PLAYER_EQUIPMENT_CHANGED")
    local mana, wizard
    for _, frame in ipairs(frames) do
        if frame.displayName == "Mana Oil" then mana = frame end
        if frame.displayName == "Wizard Oil" then wizard = frame end
    end
    assert(mana and wizard)
    for _, frame in ipairs({ mana, wizard }) do
        assert(not frame.type and not frame.item and not frame.spell)
    end
    bags[0] = { 12643, 20744, 20745, 20746, 20747, 20750, 20749 }
    for _, ranks in ipairs({
        { 4 }, { 5, nil, 20744 }, { 19, nil, 20744 },
        { 20, nil, 20744 }, { 29, nil, 20744 }, { 30, nil, 20746 },
        { 39, nil, 20746 }, { 40, nil, 20750 }, { 44, nil, 20750 }, { 45, nil, 20749 },
    }) do
        level = ranks[1]
        event("PLAYER_LEVEL_UP")
        local function check(frame, id)
            assert(frame.shown == (id ~= nil))
            if id then assert(frame.icon.SetTextureArgs[1] == 100000 + id) end
        end
        check(mana, ranks[2])
        check(wizard, ranks[3])
    end
    assert(wizard.displayName == "Brilliant Wizard Oil")
    bags[0] = { 20745, 20747, 20748 }
    for _, rank in ipairs({ {20, 20745}, {40, 20747}, {45, 20748} }) do
        level = rank[1]
        event("PLAYER_LEVEL_UP")
        assert(mana.shown and mana.icon.SetTextureArgs[1] == 100000 + rank[2] and not wizard.shown)
    end
    bags[0] = { 20748, 20749 }
    for _, state in ipairs({ true, false }) do
        enchanted = state
        event("UNIT_INVENTORY_CHANGED", "player")
        assert(not mana.shown and wizard.shown == not state)
    end
    enchants = {}
    event("UNIT_INVENTORY_CHANGED", "player")
    assert(not mana.shown and not wizard.shown and not weightstone.shown)
    enchants = nil
    bags[0] = { 20744, 287979 }
    event("BAG_UPDATE_DELAYED")
    assert(wizard.shown and wizard.icon.SetTextureArgs[1] == 387979)
    bags[0] = { 20745, 20746 }
    event("BAG_UPDATE_DELAYED")
    assert(not mana.shown and wizard.shown and wizard.displayName == "Lesser Wizard Oil")
    level, mainHand, bags[0], GetItemInfoInstant = 22, nil, {}, nil
    event("PLAYER_EQUIPMENT_CHANGED")
    assert(not mana.shown and not wizard.shown)
end

-- Sleeping bag ownership and the Well-Rested renewal window use the normal item path.
local bagTimer
C_Timer = { NewTimer = function(delay, callback)
    assert(not bagTimer or bagTimer.cancelled or bagTimer.fired, "only one warning timer at a time")
    bagTimer = { deadline = now + delay, callback = callback,
        Cancel = function(self) self.cancelled = true end }
    return bagTimer
end }
local function fireBagTimer()
    assert(not bagTimer.cancelled and not bagTimer.fired)
    now, bagTimer.fired = bagTimer.deadline, true
    bagTimer.callback()
end
bags[0] = { 211527 }
event("BAG_UPDATE_DELAYED")
local sleepingbag
for _, frame in ipairs(frames) do
    if frame.item == "item:211527" then sleepingbag = frame end
end
assert(sleepingbag and sleepingbag.shown and sleepingbag.type == "item")
assert(sleepingbag.icon.SetTextureArgs[1] == 311527)
for _, stacks in ipairs({ 1, 2, 3 }) do
    active = { { name = "Well-Rested", spellId = 429959, applications = stacks } }
    event("UNIT_AURA", "player")
    assert(not sleepingbag.shown and not bagTimer, "a recognized buff with no expiration hides the bag")
end
local timeBeforeBagTest = now
active = { { name = "Well-Rested", spellId = 429959, expirationTime = now + 901 } }
event("UNIT_AURA", "player")
assert(not sleepingbag.shown and bagTimer.deadline > now + 1)
now = now + 1
event("UNIT_AURA", "player")
assert(not sleepingbag.shown, "exactly 15 minutes is not yet in the warning window")
fireBagTimer()
assert(sleepingbag.shown, "the timer should show the icon without another event")
active[1].expirationTime = now + 1000
event("UNIT_AURA", "player")
local oldBagTimer = bagTimer
active[1].expirationTime = now + 2000
event("UNIT_AURA", "player")
assert(not sleepingbag.shown and oldBagTimer.cancelled and bagTimer.deadline > now + 1100)
event("PLAYER_REGEN_DISABLED")
local scansBeforeBagTimer, mutationsBeforeBagTimer = scans, mutations
fireBagTimer()
assert(scans == scansBeforeBagTimer and mutations == mutationsBeforeBagTimer,
    "the warning must not scan or mutate secure frames in combat")
event("PLAYER_REGEN_ENABLED")
assert(sleepingbag.shown, "refresh the warning after combat")
now = timeBeforeBagTest
active = { { name = "Well-Rested", spellId = 1, expirationTime = now + 899 } }
event("UNIT_AURA", "player")
assert(sleepingbag.shown, "unknown Well-Rested IDs must not match by name")
active = { "Well-Rested" }
event("UNIT_AURA", "player")
assert(not sleepingbag.shown, "name fallback applies only without an ID")
active = {}
event("UNIT_AURA", "player")
assert(sleepingbag.shown)
combat = true
before = mutations
active = { { name = "Well-Rested", spellId = 429959 } }
event("UNIT_AURA", "player")
assert(mutations == before)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(not sleepingbag.shown)
active, bags[0] = {}, {}
event("BAG_UPDATE_DELAYED")
assert(not sleepingbag.shown and sleepingbag.item == nil, "no bag means no reminder")

-- Camp Benefits is an unconditional informational reminder, not a cast/item.
local camp
for _, frame in ipairs(frames) do
    if frame.icon and frame.icon.SetTextureArgs
        and frame.icon.SetTextureArgs[1] == "Interface\\Icons\\inv_camelot_camping_campbenefits" then
        camp = frame
    end
end
assert(camp and camp.shown)
assert(camp.type == nil and camp.spell == nil and camp.item == nil)
active = { { name = "Camp Benefits", spellId = 1229741 } }
event("UNIT_AURA", "player")
assert(not camp.shown)
active = { { name = "Camp Benefits", spellId = 1 } }
event("UNIT_AURA", "player")
assert(camp.shown, "unverified IDs must not satisfy camp reminder")
active = { "Camp Benefits" }
event("UNIT_AURA", "player")
assert(not camp.shown)
active = {}
event("UNIT_AURA", "player")
assert(camp.shown)
SlashCmdList.BUFFED("status")
assert(combatStatusBox.SetTextArgs[1]:find("Camp Benefits: reminder only, missing", 1, true))
combatStatusBox.OnEscapePressed()

-- Missing world buffs show independently and hide only in raid instances.
do
    local dragonslayer, warchief
    for _, frame in ipairs(frames) do
        local texture = frame.icon and frame.icon.SetTextureArgs and frame.icon.SetTextureArgs[1]
        if texture == "Interface\\Icons\\inv_misc_head_dragon_01" then dragonslayer = frame end
        if texture == "Interface\\Icons\\spell_arcane_teleportorgrimmar" then warchief = frame end
    end
    assert(dragonslayer and dragonslayer.shown and not dragonslayer.type and not dragonslayer.OnClick)
    assert(warchief and warchief.shown and not warchief.type and not warchief.OnClick)
    active = { { name = "Rallying Cry of the Dragonslayer", spellId = 22888 } }
    event("UNIT_AURA", "player")
    assert(not dragonslayer.shown and warchief.shown)
    active = { { name = "Warchief's Blessing", spellId = 16609 } }
    event("UNIT_AURA", "player")
    assert(dragonslayer.shown and not warchief.shown)
    active = {}
    inInstance, instanceType = true, "raid"
    event("PLAYER_ENTERING_WORLD")
    assert(not dragonslayer.shown and not warchief.shown and camp.shown)
    inInstance, instanceType = true, "party"
    event("PLAYER_ENTERING_WORLD")
    assert(dragonslayer.shown and warchief.shown, "dungeons do not suppress world buff reminders")
    inInstance, instanceType = false, "none"
    event("PLAYER_ENTERING_WORLD")
end

-- World entry updates dungeon suppression; other reminders remain available.
bags[0] = { 211527, 2681, 2290 }
event("BAG_UPDATE_DELAYED")
assert(camp.shown and sleepingbag.shown)
inInstance, instanceType = true, "party"
event("PLAYER_ENTERING_WORLD")
assert(not camp.shown and not sleepingbag.shown, "camp and bag must hide in dungeons")
assert(fortitude.shown and food.shown and intellect.shown, "other reminders must remain unchanged")
event("UNIT_AURA", "player")
assert(not camp.shown and not sleepingbag.shown, "normal refreshes must preserve suppression")
inInstance, instanceType = false, "none"
event("PLAYER_ENTERING_WORLD")
assert(camp.shown and sleepingbag.shown, "missing reminders return outside dungeons")
-- Dungeon transitions in combat defer all scans and secure mutations.
combat = true
local beforeDungeonMutations, beforeDungeonScans = mutations, scans
inInstance, instanceType = true, "party"
event("PLAYER_ENTERING_WORLD")
assert(mutations == beforeDungeonMutations and scans == beforeDungeonScans)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(not camp.shown and not sleepingbag.shown)
combat = true
beforeDungeonMutations, beforeDungeonScans = mutations, scans
inInstance, instanceType = false, "none"
event("PLAYER_ENTERING_WORLD")
assert(mutations == beforeDungeonMutations and scans == beforeDungeonScans)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(camp.shown and sleepingbag.shown)
bags[0] = {}
event("BAG_UPDATE_DELAYED")

assert(not food.shown)
bags[0] = { 2681 }
event("BAG_UPDATE_DELAYED")
assert(food.shown and food.item == "item:2681" and food.type == "item" and food.unit == "player")
assert(food.icon.SetTextureArgs[1] == 102681)
bags[0] = { 2681, 2290 }
event("BAG_UPDATE_DELAYED")
event("PLAYER_STARTED_MOVING")
assert(not food.shown and fortitude.shown and intellect.shown, "only food hides while moving")
event("BAG_UPDATE_DELAYED")
assert(not food.shown, "other refreshes must preserve movement suppression")
event("PLAYER_STOPPED_MOVING")
assert(food.shown, "food should return immediately when stopping")
speed = 7
event("PLAYER_ENTERING_WORLD")
assert(not food.shown, "reload/world entry while moving should hide food")
speed = 0
event("PLAYER_ENTERING_WORLD")
assert(food.shown)
combat = true
before = mutations
event("PLAYER_STARTED_MOVING")
assert(mutations == before, "movement must not mutate secure buttons in combat")
combat = false
event("PLAYER_REGEN_ENABLED")
assert(not food.shown, "movement begun during combat should persist after combat")
combat = true
before = mutations
event("PLAYER_STOPPED_MOVING")
assert(mutations == before, "stopping in combat must not mutate secure buttons")
combat = false
event("PLAYER_REGEN_ENABLED")
assert(food.shown, "stopping during combat should allow food after combat")
active = { "Well Fed" }
event("UNIT_AURA", "player")
assert(food.shown, "non-XP Well Fed must not hide the XP reminder")
active = { "Well Fed XP Boost" }
event("UNIT_AURA", "player")
assert(not food.shown)
active = { { name = "Well Fed", spellId = 1243969 } }
event("UNIT_AURA", "player")
assert(not food.shown, "XP aura ID must satisfy food even when the client name differs")
active = { { name = "Well Fed", spellId = 1248422 } }
event("UNIT_AURA", "player")
assert(not food.shown, "client-observed Well Fed includes the verified XP effect")
for _, id in ipairs({ 1248406, 1248420, 1248421, 1248422, 1248688,
    1249519, 1249520, 1249521, 1249523, 1249907, 1249926, 1249927 }) do
    active = { { name = "Well Fed", spellId = id } }
    event("UNIT_AURA", "player")
    assert(not food.shown, "verified XP-bearing Well Fed must hide food: " .. id)
end
event("PLAYER_STARTED_MOVING")
event("PLAYER_STOPPED_MOVING")
assert(not food.shown, "standing still again must not restore food with the XP-bearing aura")
active = { { name = "Well Fed", spellId = 1 } }
event("UNIT_AURA", "player")
assert(food.shown, "unverified Well Fed IDs must not satisfy the XP reminder")
active = { { name = "Well Fed", spellId = 1248422 } }
local modernAuras = C_UnitAuras
C_UnitAuras = nil
UnitBuff = function(_, index)
    local aura = active[index]
    if aura then return aura.name, nil, nil, nil, nil, nil, nil, nil, nil, aura.spellId end
end
event("UNIT_AURA", "player")
assert(not food.shown, "legacy aura ID must also satisfy food")
C_UnitAuras, UnitBuff = modernAuras, nil
active = { "Food" }
event("UNIT_AURA", "player")
assert(food.shown, "eating without the XP buff does not satisfy the reminder")
active = {}
combat = true
bags[0] = {}
before = mutations
event("BAG_UPDATE_DELAYED")
assert(mutations == before)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(not food.shown and food.item == nil)
bags[0] = { 250077 }
level = 4
event("BAG_UPDATE_DELAYED")
assert(not food.shown, "Twice-Spiced Raptor Slice requires level 5")
level = 5
event("BAG_UPDATE_DELAYED")
assert(food.shown and food.item == "item:250077", "select Twice-Spiced Raptor Slice at level 5")
for _, entry in ipairs({ { 6290, 1 }, { 787, 1 }, { 4592, 5 },
    { 8364, 25 }, { 13927, 35 }, { 13932, 35 }, { 13934, 45 },
    { 5095, 5 }, { 21072, 10 }, { 21217, 30 }, { 274971, 25 },
    { 13931, 35 }, { 13935, 45 }, { 249869, 35 }, { 249865, 1 },
    { 249866, 5 }, { 249867, 15 }, { 249868, 25 }, { 13933, 45 },
    { 249870, 45 }, { 4593, 15 }, { 5527, 15 },
    { 2888, 1 }, { 5525, 1 }, { 12224, 1 }, { 249871, 1 }, { 250079, 1 },
    { 724, 5 }, { 1082, 5 }, { 5479, 5 }, { 5526, 5 }, { 249872, 5 },
    { 250080, 5 },
    { 5480, 15 }, { 249873, 15 },
    { 4594, 25 }, { 6038, 25 }, { 10841, 25 }, { 13851, 25 }, { 20074, 25 },
    { 249874, 25 }, { 250073, 25 }, { 250074, 25 }, { 250078, 25 }, { 274976, 25 },
    { 16766, 35 }, { 17222, 35 }, { 18254, 35 }, { 249875, 35 }, { 250065, 35 },
    { 250076, 35 },
    { 20452, 45 }, { 249876, 45 }, { 250066, 45 }, { 250067, 45 }, { 250068, 45 },
    { 250069, 45 }, { 250070, 45 }, { 250071, 45 }, { 250072, 45 }, { 250075, 45 },
    { 250081, 45 }, { 263509, 5 }, { 263512, 5 }, { 286152, 35 }, { 8957, 45 }, { 267341, 55 } }) do
    local id, requiredLevel = entry[1], entry[2]
    bags[0] = { id }
    if requiredLevel > 1 then
        level = requiredLevel - 1
        event("BAG_UPDATE_DELAYED")
        assert(not food.shown, "food must hide below required level: " .. id)
    end
    level = requiredLevel
    event("BAG_UPDATE_DELAYED")
    assert(food.shown and food.item == "item:" .. id, "food must be selectable: " .. id)
end
level = 22
for _, id in ipairs({ 2682, 5477, 2683, 21072, 12210, 3665, 250077 }) do
    bags[0] = { id }
    event("BAG_UPDATE_DELAYED")
    assert(food.shown and food.item == "item:" .. id)
end
for _, id in ipairs({ 2679, 17197, 17198, 6657, 12217, 13933 }) do
    bags[0] = { id }
    event("BAG_UPDATE_DELAYED")
    assert(not food.shown, "non-XP or unusable food must not be selected")
end
bags[0] = { 12210, 2681, 2683, 8364 }
event("BAG_UPDATE_DELAYED")
assert(food.item == "item:12210", "prefer highest usable level, excluding level-25 food at level 22")
level = 25
event("BAG_UPDATE_DELAYED")
assert(food.item == "item:12210", "prefer Intellect over higher-level Attack Power on a priest")
bags[0] = { 2683, 2681 }
event("BAG_UPDATE_DELAYED")
assert(food.item == "item:2683", "fall back to the highest remaining usable food")
bags[0] = { 787, 6290 }
event("BAG_UPDATE_DELAYED")
assert(food.item == "item:6290", "equal-level ties use list order, not bag order")
level = 22
bags[0] = {}
event("BAG_UPDATE_DELAYED")

assert(not intellect.shown)
bags[0] = { 955, 2290, 4419 }
event("BAG_UPDATE_DELAYED")
assert(intellect.shown and intellect.item == "item:2290", "prefer highest usable rank at level 22")
assert(intellect.type == "item" and intellect.unit == "player" and intellect.icon.SetTextureArgs[1] == 102290)
for _, name in ipairs({ "Intellect", "Arcane Intellect", "Arcane Brilliance" }) do
    active = { name }
    event("UNIT_AURA", "player")
    assert(not intellect.shown)
end
for _, id in ipairs({ 8096, 8097, 8098, 12176, 1459, 1460, 1461, 10156, 10157, 23028 }) do
    active = { { name = "Not an English spell name", spellId = id } }
    event("UNIT_AURA", "player")
    assert(not intellect.shown, "verified Intellect aura ID must count: " .. id)
end
active = { { name = "Arcane Intellect", spellId = 1 } }
event("UNIT_AURA", "player")
assert(intellect.shown, "unknown Intellect IDs must not match by name")
active = {}
event("UNIT_AURA", "player")
assert(intellect.shown)
combat = true
bags[0] = {}
before = mutations
event("BAG_UPDATE_DELAYED")
assert(mutations == before)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(not intellect.shown and intellect.item == nil)
for _, rank in ipairs({ { id = 955, level = 5 }, { id = 2290, level = 20 },
    { id = 4419, level = 35 }, { id = 10308, level = 50 } }) do
    bags[0] = { rank.id }
    level = rank.level - 1
    event("BAG_UPDATE_DELAYED")
    assert(not intellect.shown, "scroll must hide below required level " .. rank.level)
    level = rank.level
    event("PLAYER_LEVEL_UP")
    assert(intellect.shown and intellect.item == "item:" .. rank.id)
end
local function checkScrollRanks(auraName, ranks)
    local previousLevel = level
    level = ranks[1].level
    bags[0] = { ranks[1].id }
    event("BAG_UPDATE_DELAYED")
    local scroll
    for _, frame in ipairs(frames) do
        if frame.item == "item:" .. ranks[1].id then scroll = frame end
    end
    assert(scroll and scroll.shown and scroll.type == "item" and scroll.unit == "player", auraName)
    local allRanks = {}
    for _, rank in ipairs(ranks) do allRanks[#allRanks + 1] = rank.id end
    bags[0] = allRanks
    for i, rank in ipairs(ranks) do
        if rank.level > 1 then
            level = rank.level - 1
            event("PLAYER_LEVEL_UP")
            if i == 1 then
                assert(not scroll.shown and scroll.item == nil, auraName)
            else
                assert(scroll.shown and scroll.item == "item:" .. ranks[i - 1].id, auraName)
            end
        end
        level = rank.level
        event("PLAYER_LEVEL_UP")
        assert(scroll.shown and scroll.item == "item:" .. rank.id, auraName)
    end
    for _, rank in ipairs(ranks) do
        active = { { name = "Not an English spell name", spellId = rank.aura } }
        event("UNIT_AURA", "player")
        assert(not scroll.shown, "verified scroll aura ID must hide the reminder: " .. rank.aura)
    end
    active = { auraName }
    event("UNIT_AURA", "player")
    assert(not scroll.shown, auraName .. " must match by name when the aura ID is unavailable")
    active = { { name = auraName, spellId = 1 } }
    event("UNIT_AURA", "player")
    assert(scroll.shown, "unknown " .. auraName .. " IDs must not match by name")
    active, bags[0], level = {}, {}, previousLevel
    event("BAG_UPDATE_DELAYED")
    assert(not scroll.shown and scroll.item == nil, auraName)
end

bags[0] = { 1180 }
event("BAG_UPDATE_DELAYED")
for _, frame in ipairs(frames) do
    assert(not (frame.shown and frame.item == "item:1180"), "prefer learned Fortitude")
end
learned["Power Word: Fortitude"] = false
checkScrollRanks("Stamina", { { id = 1180, level = 5, aura = 8099 }, { id = 1711, level = 20, aura = 8100 },
    { id = 4422, level = 35, aura = 8101 }, { id = 10307, level = 50, aura = 12178 } })
learned["Power Word: Fortitude"] = true
checkScrollRanks("Armor", { { id = 3013, level = 1, aura = 8091 }, { id = 1478, level = 15, aura = 8094 },
    { id = 4421, level = 30, aura = 8095 }, { id = 10305, level = 45, aura = 12175 } })
GetContainerNumSlots = C_Container.GetContainerNumSlots
GetContainerItemID = C_Container.GetContainerItemID
C_Container = nil
bags[0] = { 955, 2681 }
event("BAG_UPDATE_DELAYED")
assert(intellect.shown and intellect.item == "item:955" and food.shown and food.item == "item:2681")
bags[0] = {}
event("BAG_UPDATE_DELAYED")

-- A name lookup can resolve to a different rank ID than the learned rank.
GetNumSpellTabs = function() return 1 end
GetSpellTabInfo = function() return "Discipline", nil, 0, 1 end
GetSpellBookItemName = function(slot, book)
    assert(slot == 1 and book == "spell")
    return "Power Word: Fortitude", "Rank 2"
end
learned["Power Word: Fortitude"] = false
event("SPELLS_CHANGED")
assert(fortitude.shown and not guard.shown, "legacy book scan must recognize only learned names")
GetNumSpellTabs, GetSpellTabInfo, GetSpellBookItemName = nil, nil, nil
C_SpellBook.GetNumSpellBookSkillLines = function() return 1 end
C_SpellBook.GetSpellBookSkillLineInfo = function() return { itemIndexOffset = 0, numSpellBookItems = 1 } end
C_SpellBook.GetSpellBookItemName = function(slot, bank)
    assert(slot == 1 and bank == 0)
    return "Power Word: Fortitude"
end
event("SPELLS_CHANGED")
assert(fortitude.shown and not guard.shown, "modern book scan must recognize only learned names")
-- Status remains in chat and is also selected for manual clipboard copying.
active = { { name = "Well Fed", spellId = 1243969 }, "Inner Fire" }
SlashCmdList.BUFFED("status")
local statusBox, statusPanel
for _, frame in ipairs(frames) do
    if frame.HighlightTextArgs then statusBox = frame end
    if frame.SetFrameStrataArgs then statusPanel = frame end
end
assert(statusBox and statusPanel.shown)
assert(statusBox.SetTextArgs[1]:find("Well Fed XP Boost", 1, true))
assert(statusBox.SetTextArgs[1]:find("Well Fed (spell ID: 1243969)", 1, true))
assert(statusBox.SetTextArgs[1]:find("Inner Fire (spell ID: unavailable)", 1, true))
assert(statusBox.SetTextArgs[1]:find("Player buffs via C_UnitAuras.GetBuffDataByIndex:", 1, true))
assert(statusBox.SetFocusArgs and statusBox.HighlightTextArgs)
statusPanel:Hide()
statusPanel.OnHide()
assert(statusBox.ClearFocusArgs)
local frameCount = #frames
SlashCmdList.BUFFED("status")
assert(#frames == frameCount and statusPanel.shown, "status window should be reused")
statusBox.OnEscapePressed()
assert(not statusPanel.shown)
for _, message in ipairs(messages) do
    assert(not message:find("Runtime error", 1, true), message)
end
-- A real client failure must not abort chat submission or require diagnostics
-- to work in combat. Retain the first failure and report it once combat ends.
C_SpellBook.GetNumSpellBookSkillLines = nil
C_SpellBook.GetSpellBookSkillLineInfo = nil
C_SpellBook.GetSpellBookItemName = nil
learned.Shadowguard = true
active = {}
event("SPELLS_CHANGED")
statusBox.SetText = function() error("simulated status display failure") end
combat = true
event("PLAYER_REGEN_DISABLED")
assert(pcall(SlashCmdList.BUFFED, "status"), "failed status must not escape the slash handler")
assert(not messages[#messages]:find("Runtime error", 1, true), "combat error report must be deferred")
statusBox.SetText = nil
combat = false
event("PLAYER_REGEN_ENABLED")
assert(messages[#messages]:find("/buffed status", 1, true))
assert(messages[#messages]:find("simulated status display failure", 1, true))
local reportCount = #messages
event("PLAYER_REGEN_ENABLED")
assert(#messages == reportCount, "deferred error must only print once")
SlashCmdList.BUFFED("status")
assert(statusBox.SetTextArgs[1]:find("Last runtime error:", 1, true))
assert(statusBox.SetTextArgs[1]:find("simulated status display failure", 1, true))
-- Reload while mounted, then enter combat before any aura scan: do not
-- manufacture 'missing' or 'unlearned' results from an absent snapshot.
local newEventsIndex = #frames + 1
mounted = true
loadAddon()
local newEvents = frames[newEventsIndex]
newEvents.OnEvent(newEvents, "PLAYER_ENTERING_WORLD")
mounted, combat = false, true
SlashCmdList.BUFFED("status")
local emptySnapshotBox
for i = newEventsIndex, #frames do
    if frames[i].HighlightTextArgs then emptySnapshotBox = frames[i] end
end
assert(emptySnapshotBox)
assert(emptySnapshotBox.SetTextArgs[1]:find("No out-of-combat aura snapshot available.", 1, true))
assert(emptySnapshotBox.SetTextArgs[1]:find("aura unknown", 1, true))
assert(emptySnapshotBox.SetTextArgs[1]:find("availability/learned state unknown", 1, true))
combat = false
-- Fresh druid session: shared reminders plus druid spells, never priest spells.
frames, active, learned, bags = {}, {}, {}, {}
BuffedDB = nil
function UnitClass() return "Druid", "DRUID" end
spellIDs["Mark of the Wild"] = 1126
spellIDs.Thorns = 467
spellIDs["Nature's Grasp"] = 16689
learned["Nature's Grasp"] = true -- Learning it must not create a reminder.
loadAddon()
event("PLAYER_ENTERING_WORLD")
local mark, thorns, druidFood, druidCamp
local secureButtons = 0
for _, frame in ipairs(frames) do
    if frame.type == "spell" then
        if frame.spell == "Mark of the Wild" then mark = frame
        elseif frame.spell == "Thorns" then thorns = frame
        elseif frame.spell ~= "Skysight" then error("unexpected druid spell reminder: " .. frame.spell) end
    elseif frame.type == "item" then druidFood = druidFood or frame
    elseif frame.icon and frame.icon.SetTextureArgs
        and frame.icon.SetTextureArgs[1] == "Interface\\Icons\\inv_camelot_camping_campbenefits" then
        druidCamp = frame
    end
    if frame.type then secureButtons = secureButtons + 1 end
end
assert(secureButtons == 11 + 14 and mark and thorns and druidFood and druidCamp,
    "druid scope includes Mark, Thorns, and all shared reminders")
assert(frames[1].events.SPELL_UPDATE_COOLDOWN) -- Still needed for Skysight.
assert(druidCamp.shown)
assert(druidCamp.type == nil and druidCamp.spell == nil and druidCamp.item == nil)
active = { { name = "Camp Benefits", spellId = 1229741 } }
event("UNIT_AURA", "player")
assert(not druidCamp.shown)
active = {}
event("UNIT_AURA", "player")
assert(druidCamp.shown)
inInstance, instanceType = true, "party"
event("PLAYER_ENTERING_WORLD")
assert(not druidCamp.shown, "druid camp reminder must hide in dungeons")
inInstance, instanceType = false, "none"
event("PLAYER_ENTERING_WORLD")
assert(druidCamp.shown)
assert(not thorns.shown, "unlearned Thorns must hide")
learned.Thorns = true
event("SPELLS_CHANGED")
assert(thorns.shown and thorns.unit == "player" and thorns.type == "spell")
for _, id in ipairs({ 467, 782, 1075, 8914, 9756, 9910 }) do
    active = { { name = "client aura", spellId = id } }
    event("UNIT_AURA", "player")
    assert(not thorns.shown, "verified Thorns ID must count: " .. id)
end
active = { "Thorns" }
event("UNIT_AURA", "player")
assert(not thorns.shown, "Thorns name fallback must count")
active = { { name = "Thorns", spellId = 999999 } }
event("UNIT_AURA", "player")
assert(thorns.shown, "unknown Thorns IDs must not match by name")
do
    spellIDs.Thorns = 1075
    local description = "Thorns sprout from the friendly target causing 9 Nature damage to attackers when hit. Lasts 10 min."
    C_Spell.GetSpellDescription = function(id)
        assert(id == 1075 and not combat, "read the resolved Thorns description only outside combat")
        return description
    end
    for _, shield in ipairs({
        { 2947, true }, { 8316, true }, { 8317, false }, { 11770, false }, { 11771, false },
        { 999999, true },
    }) do
        active = { { name = "Fire Shield", spellId = shield[1] } }
        event("UNIT_AURA", "player")
        assert(thorns.shown == shield[2], "Fire Shield comparison for aura " .. shield[1])
    end
    active = { { name = "Fire Shield", spellId = 8317 } }
    description = "Unavailable damage"
    event("UNIT_AURA", "player")
    assert(thorns.shown, "unknown Thorns damage must not suppress the reminder")
    description = "Causes 9 Nature damage to attackers when hit."
    event("UNIT_AURA", "player")
    assert(not thorns.shown, "equal Fire Shield base damage hides the reminder")
    description = "Causes 12 Nature damage to attackers when hit."
    active = { { name = "Blood Pact", spellId = 11766 }, { name = "Fire Shield", spellId = 8317 } }
    local shieldText = "Does 17 Fire damage to attacker when struck."
    C_TooltipInfo = { GetUnitBuff = function(unit, index)
        assert(not combat and unit == "player" and index == 2, "read only the known Fire Shield aura")
        return { lines = { { leftText = "Fire Shield" }, { leftText = shieldText } } }
    end }
    event("UNIT_AURA", "player")
    assert(not thorns.shown, "live Fire Shield damage must take priority over base damage")
    combat = true
    event("PLAYER_REGEN_DISABLED")
    event("UNIT_AURA", "player")
    combat = false
    event("PLAYER_REGEN_ENABLED")
    shieldText = "Tooltip unavailable"
    event("UNIT_AURA", "player")
    assert(thorns.shown, "unreadable Fire Shield tooltip falls back to base damage")
    active = {}
    event("UNIT_AURA", "player")
    assert(thorns.shown, "Fire Shield expiry restores the reminder")
    C_TooltipInfo = nil
    C_Spell.GetSpellDescription = nil
    spellIDs.Thorns = 467
end
active = {}
assert(not mark.shown and not druidFood.shown, "unlearned Mark and absent food should hide")
learned["Mark of the Wild"] = true
event("SPELLS_CHANGED")
assert(mark.shown and mark.unit == "player")
for _, id in ipairs({ 1126, 5232, 6756, 5234, 8907, 9884, 9885, 21849, 21850 }) do
    active = { { name = "client aura", spellId = id } }
    event("UNIT_AURA", "player")
    assert(not mark.shown, "verified Mark/Gift ID must count: " .. id)
end
for _, name in ipairs({ "Mark of the Wild", "Gift of the Wild" }) do
    active = { name }
    event("UNIT_AURA", "player")
    assert(not mark.shown, "Mark/Gift name fallback should count")
end
active = { { name = "Mark of the Wild", spellId = 999999 } }
event("UNIT_AURA", "player")
assert(mark.shown, "unknown Mark IDs must not match by name")
do
    local hasSpell = C_SpellBook.IsSpellInSpellBook
    local highest = 4
    local ranks = { [1126] = 1, [5232] = 2, [6756] = 3, [5234] = 4, [8907] = 5, [9884] = 6, [9885] = 7 }
    C_SpellBook.IsSpellInSpellBook = function(id, bank, overrides)
        local rank = ranks[id]
        if not rank then
            assert(id ~= 21849 and id ~= 21850, "Gift does not determine the learned Mark rank")
            return hasSpell(id, bank, overrides)
        end
        recordScan()
        assert(not combat and bank == 0 and overrides == true)
        return rank <= highest
    end
    active = { { name = "Mark of the Wild", spellId = 5234 } }
    event("UNIT_AURA", "player")
    assert(not mark.shown, "matching rank satisfies Mark")
    highest = 5
    event("SPELLS_CHANGED")
    assert(mark.shown and mark.spell == "Mark of the Wild" and mark.unit == "player",
        "learning rank 5 shows the self-cast reminder even while rank 4 remains active")
    for _, id in ipairs({ 8907, 9884, 9885, 21849, 21850 }) do
        active = { { name = "client aura", spellId = id } }
        event("UNIT_AURA", "player")
        assert(not mark.shown, "equal or stronger aura satisfies Mark: " .. id)
    end
    highest = 7
    active = { { name = "Gift of the Wild", spellId = 21849 } }
    event("SPELLS_CHANGED")
    assert(mark.shown, "Gift equivalent to rank 6 does not satisfy learned rank 7")
    active = { "Mark of the Wild" }
    event("UNIT_AURA", "player")
    assert(not mark.shown, "name-only aura still counts when its rank is unknown")
    C_SpellBook.IsSpellInSpellBook = hasSpell
    active = {}
end
do
    local getPlayerBuff = C_UnitAuras.GetBuffDataByIndex
    local names = { party1 = "Shaman", party2 = "Mage" }
    local partyBuffs = { party1 = {}, party2 = {} }
    local raid, count, partyReads = false, 3, 0
    local hidden = {}
    function IsInRaid() return raid end
    function GetNumGroupMembers() return count end
    function UnitFullName(unit) return names[unit] end
    function issecretvalue(value) return value == hidden end
    C_UnitAuras.GetBuffDataByIndex = function(unit, index)
        if unit == "player" then return getPlayerBuff(unit, index) end
        partyReads = partyReads + 1
        recordScan()
        if partyBuffs[unit] == false then error("party auras inaccessible") end
        return partyBuffs[unit][index]
    end
    local owner, tooltip
    GameTooltip = {
        SetOwner = function(_, frame) owner = frame end,
        IsOwned = function(_, frame) return owner == frame end,
        SetText = function() end,
        AddLine = function(_, line) tooltip = line end,
        Show = function() end,
        Hide = function() owner = nil end,
    }
    event("GROUP_ROSTER_UPDATE")
    assert(mark.shown and mark.unit == "player" and partyReads == 0, "missing self Mark takes priority")
    active = { { name = "Mark of the Wild", spellId = 1126 } }
    learned["Mark of the Wild"] = false
    event("SPELLS_CHANGED")
    assert(not mark.shown and partyReads == 0, "unlearned party Mark must not scan")
    offline.party1, offline.party2 = true, true
    learned["Mark of the Wild"] = true
    event("SPELLS_CHANGED")
    assert(not mark.shown and partyReads == 0, "offline teammates must not trigger Mark or aura scans")
    offline.party2 = nil
    event("UNIT_CONNECTION", "party2")
    assert(mark.shown and mark.unit == "party2")
    offline.party1 = nil
    event("UNIT_CONNECTION", "party1")
    assert(mark.shown and mark.unit == "party1" and mark.spell == "Mark of the Wild")
    mark:OnEnter()
    assert(tooltip == "Click to cast on Shaman.")
    partyBuffs.party1 = { { name = "Mark of the Wild", spellId = 1126 } }
    event("UNIT_AURA", "party1")
    assert(mark.shown and mark.unit == "party2" and tooltip == "Click to cast on Mage.")
    partyBuffs.party2 = { { name = "Gift of the Wild", spellId = 21849 } }
    event("UNIT_AURA", "party2")
    assert(not mark.shown and mark.unit == "player" and owner == nil)
    partyBuffs.party2 = {}
    partyBuffs.party1 = { { name = "Mark of the Wild" } }
    event("UNIT_AURA", "party2")
    assert(mark.shown and mark.unit == "party2", "name-only Mark also satisfies a teammate")
    for _, unavailable in ipairs({ false, { hidden }, { { spellId = hidden } } }) do
        partyBuffs.party1 = unavailable
        event("UNIT_AURA", "party1")
        assert(mark.shown and mark.unit == "party2", "unreadable party auras must not count as missing")
    end
    local beforeReads, beforeMutations = partyReads, mutations
    event("PLAYER_REGEN_DISABLED") -- Block immediately, even before lockdown is reported.
    partyBuffs.party1, partyBuffs.party2 = {}, { { spellId = 21850 } }
    event("UNIT_AURA", "party1")
    event("GROUP_ROSTER_UPDATE")
    assert(partyReads == beforeReads and mutations == beforeMutations)
    event("PLAYER_REGEN_ENABLED")
    assert(mark.shown and mark.unit == "party1")
    raid = true
    beforeReads = partyReads
    event("GROUP_ROSTER_UPDATE")
    assert(not mark.shown and mark.unit == "player" and partyReads == beforeReads, "do not scan raid members")
    raid, count = false, 1
    event("GROUP_ROSTER_UPDATE")
    assert(not mark.shown and mark.unit == "player")
    C_UnitAuras.GetBuffDataByIndex = getPlayerBuff
    IsInRaid, GetNumGroupMembers, UnitFullName, issecretvalue, GameTooltip = nil, nil, nil, nil, nil
    active = {}
end
bags[0] = { 2681 }
event("BAG_UPDATE_DELAYED")
assert(druidFood.shown and druidFood.item == "item:2681" and druidFood.unit == "player")
active = { { name = "Well Fed", spellId = 1249519 } }
event("UNIT_AURA", "player")
assert(not druidFood.shown and mark.shown)
active, bags = {}, {}
event("BAG_UPDATE_DELAYED")
assert(not druidFood.shown, "removing food must hide the druid reminder")
local beforeCombat = scans
combat = true
event("PLAYER_REGEN_DISABLED")
event("UNIT_AURA", "player")
event("SPELL_UPDATE_COOLDOWN")
SlashCmdList.BUFFED("status")
assert(scans == beforeCombat, "druid combat diagnostics must use cached data")
combat = false
event("PLAYER_REGEN_ENABLED")
mounted = true
event("PLAYER_MOUNT_DISPLAY_CHANGED", "player")
assert(not mark.shown and not thorns.shown)
mounted = false
event("PLAYER_MOUNT_DISPLAY_CHANGED", "player")
assert(mark.shown and thorns.shown)
dead = true
event("PLAYER_DEAD")
assert(not mark.shown and not thorns.shown)
dead = false
event("PLAYER_ALIVE")
assert(mark.shown and thorns.shown)
-- Shared reminders work for every class, independent of learned class spells.
for _, classToken in ipairs({ "PRIEST", "DRUID", "WARRIOR", "MAGE", "ROGUE",
    "HUNTER", "WARLOCK", "PALADIN", "SHAMAN" }) do
    frames, active, learned, bags = {}, {}, {}, {}
    BuffedDB = nil
    level = 60
    function UnitClass() return classToken, classToken end
    loadAddon()
    event("PLAYER_ENTERING_WORLD")
    do
        local getClass, getLevel = UnitClass, UnitLevel
        function UnitClass(unit)
            if unit == "party1" then return "Paladin", "PALADIN" end
            return getClass()
        end
        local paladinLevel = 24
        function UnitLevel(unit) return unit == "party1" and paladinLevel or getLevel() end
        function GetNumGroupMembers() return 2 end
        function IsInRaid() return false end
        function UnitFullName() return "Helper", "" end
        local message
        ChatFrameUtil = { OpenChat = function(text) message = text end }
        local caster = classToken == "MAGE" or classToken == "PRIEST"
        local melee = classToken == "WARRIOR" or classToken == "ROGUE"
        local function reminder(id)
            active = id and { { name = "Blessing", spellId = id } } or {}
            event("GROUP_ROSTER_UPDATE")
            for _, frame in ipairs(frames) do
                if frame.OnClick and frame.shown and frame.draftName == "Helper" then return frame end
            end
        end
        assert(not reminder(25898), classToken)
        assert((reminder(19742) ~= nil) == melee, classToken)
        assert((reminder(25918) ~= nil) == melee, classToken)
        assert((reminder(19740) ~= nil) == (caster or classToken == "WARLOCK"), classToken)
        local button = assert(reminder(), classToken)
        local expected = caster and "Wisdom" or "Kings"
        assert(button.draftSpell == "Blessing of " .. expected, classToken)
        paladinLevel = 4
        assert((reminder() == nil) == caster, classToken)
        assert(not reminder(25782))
        paladinLevel = 15
        button = assert(reminder())
        expected = melee and "Might" or "Wisdom"
        button.OnClick(button)
        assert(message == "/w Helper Please buff me with Blessing of " .. expected, classToken)
        if classToken == "MAGE" then
            message = nil
            active = { { name = "Blessing of Might", spellId = 19740 } }
            event("UNIT_AURA", "player")
            local correction
            for _, frame in ipairs(frames) do
                if frame.draftName == "Helper" then correction = frame end
            end
            assert(correction and correction.shown and correction.instead == "Might" and not message)
            active = { { name = "Blessing of Wisdom", spellId = 19742 } }
            correction.OnClick(correction)
            assert(not message and not correction.shown, "recheck the blessing before drafting")
            active = { { name = "Blessing of Might", spellId = 19740 } }
            event("UNIT_AURA", "player")
            correction.OnClick(correction)
            assert(message == "/w Helper Could I get Blessing of Wisdom instead of Might, please?")
            event("UNIT_AURA", "player")
            assert(not correction.shown, "only one correction per group")
            active = {}
            event("UNIT_AURA", "player")
            assert(not correction.shown, "normal request remains capped")
        end
        UnitClass, UnitLevel = getClass, getLevel
        GetNumGroupMembers, IsInRaid, UnitFullName, ChatFrameUtil = nil, nil, nil, nil
    end
    do
        local subtype = "Staves"
        function GetItemInfoInstant(id) recordScan(); return id, "Weapon", subtype end
        mainHand, level, bags[0] = 7710, 5, { 274947, 275067, 277489, 277497 }
        event("BAG_UPDATE_DELAYED")
        local imbue
        for _, frame in ipairs(frames) do
            if frame.displayName == "Scroll of Imbue Lesser Flame" then imbue = frame end
        end
        assert((imbue ~= nil) == (classToken == "MAGE"))
        if imbue then
            assert(imbue.shown and not imbue.type and not imbue.item)
            bags[0][5] = 20744
            event("BAG_UPDATE_DELAYED")
            assert(imbue.shown)
            for _, frame in ipairs(frames) do
                assert(not (frame.shown and frame.displayName == "Minor Wizard Oil"))
            end
            bags[0][5] = nil
            level = 4
            event("BAG_UPDATE_DELAYED")
            assert(not imbue.shown)
            level = 25
            event("BAG_UPDATE_DELAYED")
            assert(imbue.shown and imbue.displayName == "Scroll of Imbue Flame")
            subtype = "Daggers"
            event("PLAYER_EQUIPMENT_CHANGED")
            assert(imbue.shown and imbue.displayName == "Scroll of Imbue Chillknife")
            subtype = "One-Handed Swords"
            event("PLAYER_EQUIPMENT_CHANGED")
            assert(imbue.shown and imbue.displayName == "Scroll of Imbue Spark")
            enchanted = true
            event("UNIT_INVENTORY_CHANGED", "player")
            assert(not imbue.shown)
            enchants = {}
            event("UNIT_INVENTORY_CHANGED", "player")
            assert(not imbue.shown)
            enchanted, enchants = false, nil
            event("UNIT_INVENTORY_CHANGED", "player")
            assert(imbue.shown)
            bags[0] = { 274947 }
            event("BAG_UPDATE_DELAYED")
            assert(not imbue.shown)
        end
        subtype, level, bags[0] = "Staves", 5, { 20744 }
        event("BAG_UPDATE_DELAYED")
        local oil
        for _, frame in ipairs(frames) do
            if frame.displayName == "Minor Wizard Oil" or frame.displayName == "Wizard Oil" then oil = frame end
        end
        local caster = classToken == "MAGE" or classToken == "WARLOCK" or classToken == "PRIEST"
        assert(oil and oil.shown == caster and not oil.type)
        for _, weapon in ipairs({ "Daggers", "One-Handed Swords", "One-Handed Maces" }) do
            subtype = weapon
            event("PLAYER_EQUIPMENT_CHANGED")
            assert(oil.shown == caster)
        end
        enchanted = true
        event("UNIT_INVENTORY_CHANGED", "player")
        assert(not oil.shown)
        enchanted, subtype = false, "Fishing Poles"
        event("PLAYER_EQUIPMENT_CHANGED")
        assert(not oil.shown)
        mainHand, level, bags[0], GetItemInfoInstant = nil, 60, {}, nil
        event("PLAYER_EQUIPMENT_CHANGED")
    end
    local itemButtons, spellButtons, sharedCamp = {}, {}, nil
    local frostArmor, arcaneIntellect, water
    for _, frame in ipairs(frames) do
        if frame.type == "item" then
            itemButtons[#itemButtons + 1] = frame
            assert(not frame.shown, "absent items must hide: " .. classToken)
        elseif frame.type == "spell" then
            spellButtons[#spellButtons + 1] = frame
            local druidSpell = frame.spell == "Mark of the Wild" or frame.spell == "Thorns"
            local mageSpell = frame.spell == "Frost Armor" or frame.spell == "Arcane Intellect"
                or frame.spell == "Conjure Water"
            if frame.spell == "Conjure Water" then water = frame end
            if frame.spell == "Frost Armor" then frostArmor = frame end
            if frame.spell == "Arcane Intellect" then arcaneIntellect = frame end
            assert(frame.spell == "Skysight" or (classToken == "DRUID" and druidSpell)
                or (classToken == "WARLOCK" and frame.spell == "Demon Skin")
                or (classToken == "MAGE" and mageSpell)
                or (classToken == "PRIEST" and not druidSpell and not mageSpell), "class spell leaked")
        elseif frame.icon and frame.icon.SetTextureArgs
            and frame.icon.SetTextureArgs[1] == "Interface\\Icons\\inv_camelot_camping_campbenefits" then
            sharedCamp = frame
        end
    end
    local usesWisdom = classToken == "MAGE" or classToken == "WARLOCK"
    local usesSpirit = usesWisdom or classToken == "PRIEST"
    assert(#itemButtons == 8 + 14, "shared item buttons plus drink families")
    if classToken == "WARRIOR" then
        checkScrollRanks("Agility", { { id = 3012, level = 10, aura = 8115 }, { id = 1477, level = 25, aura = 8116 },
            { id = 4425, level = 40, aura = 8117 }, { id = 10309, level = 55, aura = 12174 } })
        checkScrollRanks("Strength", { { id = 954, level = 10, aura = 8118 }, { id = 2289, level = 25, aura = 8119 },
            { id = 4426, level = 40, aura = 8120 }, { id = 10310, level = 55, aura = 12179 } })
    end
    assert(sharedCamp and sharedCamp.shown)
    if usesSpirit then
        checkScrollRanks("Arcane Elixir", {
            { id = 247754, level = 1, aura = 1245244 }, { id = 250342, level = 25, aura = 1250971 },
            { id = 9155, level = 37, aura = 11390 }, { id = 13454, level = 47, aura = 17539 },
        })
        checkScrollRanks("Lesser Arcane Elixir", { { id = 217398, level = 28, aura = 439959 } })
        bags[0] = { 217398, 250342 }
        event("BAG_UPDATE_DELAYED")
        local lesser
        for _, button in ipairs(itemButtons) do
            if button.item == "item:250342" then lesser = button end
        end
        assert(lesser and lesser.shown)
        bags[0] = {}
        event("BAG_UPDATE_DELAYED")
        checkScrollRanks("Spirit", {
            { id = 1181, level = 1, aura = 8112 }, { id = 1712, level = 15, aura = 8113 },
            { id = 4424, level = 30, aura = 8114 }, { id = 10306, level = 45, aura = 12177 },
        })
        bags[0] = { 1181 }
        event("BAG_UPDATE_DELAYED")
        for _, id in ipairs({ 14752, 14818, 14819, 27841, 27681 }) do
            active = { { spellId = id, name = "Test" } }
            event("UNIT_AURA", "player")
            for _, button in ipairs(itemButtons) do assert(not button.shown) end
        end
        active, bags[0] = {}, {}
        event("BAG_UPDATE_DELAYED")
    end
    if usesWisdom then
        level, bags[0] = 9, { 3383 }
        event("BAG_UPDATE_DELAYED")
        for _, button in ipairs(itemButtons) do assert(not button.shown) end
        level = 10
        event("BAG_UPDATE_DELAYED")
        local elixir
        for _, button in ipairs(itemButtons) do
            if button.item == "item:3383" then elixir = button end
        end
        assert(elixir and elixir.shown and elixir.displayName == "Elixir of Wisdom")
        for _, id in ipairs({ 3166, 1459, 1460, 1461, 10156, 10157, 23028, 8096, 8097, 8098, 12176 }) do
            active = { { spellId = id, name = "Test" } }
            event("UNIT_AURA", "player")
            assert(not elixir.shown)
        end
        active, level, bags[0] = {}, 60, {}
        event("BAG_UPDATE_DELAYED")
        assert(not elixir.shown)
    end
    assert(#spellButtons == (classToken == "PRIEST" and 6 or classToken == "DRUID" and 3
        or classToken == "MAGE" and 4 or classToken == "WARLOCK" and 2 or 1))
    if classToken == "MAGE" then
        level = 1
        assert(water and not water.shown)
        local oldSpell, oldCount = C_SpellBook.IsSpellInSpellBook, C_Item.GetItemCount
        local known, stock = {}, {}
        C_SpellBook.IsSpellInSpellBook = function(id) return known[id] end
        C_Item.GetItemCount = function(id, bank)
            assert(bank == false)
            return stock[id] or 0
        end
        local spells = { 5504, 5505, 5506, 6127, 10138, 10139, 10140 }
        for rank, item in ipairs({ 5350, 2288, 2136, 3772, 8077, 8078, 8079 }) do
            known[spells[rank]] = true
            event("SPELLS_CHANGED")
            assert(water.shown, "lower water cannot cover rank " .. rank)
            stock[item] = 1
            event("BAG_UPDATE_DELAYED")
            assert(not water.shown, "one bottle covers rank " .. rank)
        end
        stock[8079] = 0
        event("BAG_UPDATE_DELAYED")
        assert(water.shown, "last bottle used")
        C_SpellBook.IsSpellInSpellBook, C_Item.GetItemCount = oldSpell, oldCount
        assert(frostArmor and not frostArmor.shown, "unlearned Frost Armor must hide")
        learned["Frost Armor"] = true
        event("SPELLS_CHANGED")
        assert(frostArmor.shown and frostArmor.unit == "player")
        for _, id in ipairs({ 168, 7300, 7301 }) do
            active = { { name = "Frost Armor", spellId = id } }
            event("UNIT_AURA", "player")
            assert(not frostArmor.shown, "verified Frost Armor ID must count: " .. id)
        end
        active = { { name = "Frost Armor" } }
        event("UNIT_AURA", "player")
        assert(not frostArmor.shown, "Frost Armor name fallback must count")
        active[1].spellId = 99999
        event("UNIT_AURA", "player")
        assert(frostArmor.shown, "unknown Frost Armor IDs must not match by name")
        active = {}
        event("UNIT_AURA", "player")
        assert(frostArmor.shown)
        level = 60
    end
    level = 59 -- even food with no relevant stat can still earn XP
    bags[0] = { 2681, 955, 211527, 3012, 3013, 1180, 3383, 1181, 247754 }
    event("BAG_UPDATE_DELAYED")
    local selected = {}
    for _, button in ipairs(itemButtons) do
        assert(button.unit == "player")
        if button.shown then selected[button.item] = true end
    end
    assert(not not selected["item:1181"] == usesSpirit)
    assert(not not selected["item:247754"] == (usesSpirit or classToken == "SHAMAN"))
    assert(not selected["item:3383"], "prefer a carried Intellect scroll to Lesser Intellect")
    assert(not not selected["item:955"] == usesSpirit)
    assert(not not selected["item:3012"] == not usesSpirit)
    assert(selected["item:2681"] and selected["item:211527"] and selected["item:3013"] and selected["item:1180"])
    active = { { name = "Well Fed XP Boost", spellId = 1243969 },
        { name = "Spirit", spellId = 8112 },
        { name = "Test", spellId = 1245244 },
        { name = "Lesser Intellect", spellId = 3166 },
        { name = "Intellect", spellId = 8096 },
        { name = "Agility", spellId = 8115 },
        { name = "Stamina", spellId = 8099 },
        { name = "Armor", spellId = 8091 },
        { name = "Well-Rested", spellId = 429959 },
        { name = "Camp Benefits", spellId = 1229741 } }
    event("UNIT_AURA", "player")
    for _, button in ipairs(itemButtons) do assert(not button.shown) end
    assert(not sharedCamp.shown)
    active, bags = {}, {}
    event("BAG_UPDATE_DELAYED")
    for _, button in ipairs(itemButtons) do assert(not button.shown) end
    assert(sharedCamp.shown)
    if classToken == "MAGE" then
        level = 1
        assert(arcaneIntellect and not arcaneIntellect.shown, "unlearned Arcane Intellect must hide")
        learned["Arcane Intellect"] = true
        event("SPELLS_CHANGED")
        assert(arcaneIntellect.shown and arcaneIntellect.unit == "player")
        for _, id in ipairs({ 1459, 1460, 1461, 10156, 10157, 23028 }) do
            active = { { name = id == 23028 and "Arcane Brilliance" or "Arcane Intellect", spellId = id } }
            event("UNIT_AURA", "player")
            assert(not arcaneIntellect.shown, "verified Arcane Intellect/Brilliance ID must count: " .. id)
        end
        for _, name in ipairs({ "Arcane Intellect", "Arcane Brilliance" }) do
            active = { { name = name } }
            event("UNIT_AURA", "player")
            assert(not arcaneIntellect.shown, "name fallback must count: " .. name)
        end
        active[1].spellId = 99999
        event("UNIT_AURA", "player")
        assert(arcaneIntellect.shown, "unknown Arcane Brilliance IDs must not match by name")
        active, level, bags[0] = {}, 5, { 955 }
        event("BAG_UPDATE_DELAYED")
        assert(arcaneIntellect.shown)
        for _, button in ipairs(itemButtons) do
            assert(not button.shown, "a learned Arcane Intellect replaces the scroll reminder")
        end
        active = { { name = "Intellect", spellId = 8096 } }
        event("UNIT_AURA", "player")
        assert(arcaneIntellect.shown, "a scroll aura is not Arcane Intellect")
    end
end
-- Learned racial reminders are available independently of class/race tokens.
spellIDs.Skysight = 1259686
local skysight
for _, frame in ipairs(frames) do
    if frame.spell == "Skysight" then skysight = frame end
end
assert(skysight and not skysight.shown)
assert(frames[1].events.SPELL_UPDATE_COOLDOWN)
learned.Skysight = true
cooldownInfo = { startTime = 0, duration = 0, isEnabled = true }
event("SPELLS_CHANGED")
assert(skysight.shown and skysight.type == "spell" and skysight.unit == "player")
cooldownInfo = { startTime = now, duration = 120, isEnabled = true }
event("SPELL_UPDATE_COOLDOWN")
assert(not skysight.shown)
now = now + 120
event("SPELL_UPDATE_COOLDOWN")
assert(skysight.shown, "Skysight must return when its cooldown expires")
cooldownInfo = nil
event("SPELL_UPDATE_COOLDOWN")
assert(not skysight.shown)
cooldownInfo = { startTime = 0, duration = 0, isEnabled = false }
event("SPELL_UPDATE_COOLDOWN")
assert(not skysight.shown)
cooldownInfo.isEnabled = true
event("SPELL_UPDATE_COOLDOWN")
assert(skysight.shown)
mounted = true
event("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(not skysight.shown)
mounted = false
event("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(skysight.shown)
dead = true
event("PLAYER_DEAD")
assert(not skysight.shown)
dead = false
event("PLAYER_ALIVE")
assert(skysight.shown)
combat = true
event("PLAYER_REGEN_DISABLED")
local racialScans, racialMutations = scans, mutations
event("SPELL_UPDATE_COOLDOWN")
SlashCmdList.BUFFED("status")
assert(scans == racialScans and mutations == racialMutations)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(skysight.shown, "ready Skysight should return after combat")
learned.Skysight = false
event("SPELLS_CHANGED")
assert(not skysight.shown)
-- Ranked self-casts upgrade a weaker aura without changing the secure action.
do
    local hasSpell = C_SpellBook.IsSpellInSpellBook
    cooldownInfo.startTime, cooldownInfo.duration, cooldownInfo.isEnabled = 0, 0, true
    for _, entry in ipairs({
        { "MAGE", "Arcane Intellect", 10156, 10157, 23028 },
        { "WARLOCK", "Demon Skin", 687, 696 },
        { "MAGE", "Frost Armor", 7300, 7301 },
        { "PRIEST", "Power Word: Fortitude", 10937, 10938, 21564, 21562 },
        { "PRIEST", "Divine Spirit", 14819, 27841, 27681 },
        { "PRIEST", "Shadow Protection", 10957, 10958, 27683 },
        { "PRIEST", "Inner Fire", 10951, 10952 },
        { "PRIEST", "Shadowguard", 19311, 19312 },
        { "DRUID", "Thorns", 9756, 9910 },
    }) do
        local token, spell, lower, higher, group, lowerGroup = (table.unpack or unpack)(entry)
        local upgraded = false
        C_SpellBook.IsSpellInSpellBook = function(id, bank, overrides)
            recordScan()
            assert(bank == 0 and overrides == true)
            assert(id ~= group and id ~= lowerGroup, "group auras are not self-cast ranks")
            return id == lower or (upgraded and id == higher)
        end
        function UnitClass() return token, token end
        frames, active, learned, bags = {}, { { name = spell, spellId = lower } }, {}, {}
        BuffedDB = nil
        loadAddon()
        event("PLAYER_ENTERING_WORLD")
        local button
        for _, frame in ipairs(frames) do
            if frame.spell == spell then button = frame end
        end
        assert(button and not button.shown, spell .. ": equal rank satisfies reminder")
        upgraded = true
        event("SPELLS_CHANGED")
        assert(button.shown and button.unit == "player", spell .. ": newly learned rank upgrades weaker aura")
        if lowerGroup then
            active = { { name = "group aura", spellId = lowerGroup } }
            event("UNIT_AURA", "player")
            assert(button.shown, spell .. ": weaker group aura does not satisfy reminder")
        end
        active = { { name = spell, spellId = higher } }
        event("UNIT_AURA", "player")
        assert(not button.shown, spell .. ": upgraded rank satisfies reminder")
        if group then
            active = { { name = "group aura", spellId = group } }
            event("UNIT_AURA", "player")
            assert(not button.shown, spell .. ": equivalent group aura satisfies reminder")
        end
    end
    C_SpellBook.IsSpellInSpellBook = hasSpell
end
-- Mage and Priest party casts share the Druid path but keep separate targets per spell.
do
    local getPlayerBuff = C_UnitAuras.GetBuffDataByIndex
    for _, spec in ipairs({
        { "MAGE", { { "Arcane Intellect", 1459, 23028 } }, { "Frost Armor" } },
        { "PRIEST", { { "Power Word: Fortitude", 1243, 21562 }, { "Divine Spirit", 14752, 27681 },
            { "Shadow Protection", 976, 27683 } }, { "Inner Fire", "Shadowguard" } },
    }) do
        local token, spellSpecs, selfOnly = spec[1], spec[2], spec[3]
        local partyReads = 0
        local partyBuffs = { party1 = {}, party2 = {} }
        function UnitClass() return token, token end
        function IsInRaid() return false end
        function GetNumGroupMembers() return 3 end
        function UnitFullName(unit) return unit end
        C_UnitAuras.GetBuffDataByIndex = function(unit, index)
            if unit == "player" then return getPlayerBuff(unit, index) end
            partyReads = partyReads + 1
            recordScan()
            return partyBuffs[unit][index]
        end
        frames, active, learned, bags = {}, {}, {}, {}
        BuffedDB = nil
        for _, spell in ipairs(spellSpecs) do learned[spell[1]] = true end
        for _, spell in ipairs(selfOnly) do learned[spell] = true end
        loadAddon()
        event("PLAYER_ENTERING_WORLD")
        local spellButtons = {}
        for _, frame in ipairs(frames) do
            if frame.spell then spellButtons[frame.spell] = frame end
        end
        for _, spell in ipairs(spellSpecs) do
            local button = assert(spellButtons[spell[1]])
            assert(button.shown and button.unit == "player" and partyReads == 0)
            active[#active + 1] = { spellId = spell[2], name = spell[1] }
        end
        event("UNIT_AURA", "player")
        assert(partyReads == 1, "share the first teammate's empty aura scan across spells")
        for _, spell in ipairs(spellSpecs) do
            local button = spellButtons[spell[1]]
            assert(button.shown and button.unit == "party1")
        end
        for _, spell in ipairs(selfOnly) do
            assert(spellButtons[spell].shown and spellButtons[spell].unit == "player")
        end
        local ranges = { party1 = false, party2 = true }
        C_Spell.IsSpellInRange = function(name, unit)
            assert(learned[name])
            return ranges[unit]
        end
        local function checkTargets(expected)
            event("UNIT_AURA", "party2")
            for _, spell in ipairs(spellSpecs) do
                local button = spellButtons[spell[1]]
                assert(button.shown and button.unit == expected, spell[1] .. ": expected " .. expected)
            end
        end
        checkTargets("party2")
        ranges.party1 = nil
        checkTargets("party2")
        ranges.party1, ranges.party2 = false, nil
        checkTargets("party2")
        ranges.party2 = false
        checkTargets("party1")
        ranges.party1, ranges.party2 = true, true
        checkTargets("party1")
        C_Spell.IsSpellInRange = nil
        for i, spell in ipairs(spellSpecs) do
            local button = spellButtons[spell[1]]
            partyBuffs.party1[i] = { spellId = spell[3], name = "group equivalent" }
            event("UNIT_AURA", "party1")
            assert(button.shown and button.unit == "party2")
            if spellSpecs[i + 1] then
                local nextButton = spellButtons[spellSpecs[i + 1][1]]
                assert(nextButton.shown and nextButton.unit == "party1")
            end
            partyBuffs.party2[i] = { spellId = spell[2], name = spell[1] }
            event("UNIT_AURA", "party2")
            assert(not button.shown and button.unit == "player")
        end
        event("PLAYER_REGEN_DISABLED")
        local beforeReads, beforeMutations = partyReads, mutations
        partyBuffs.party1 = {}
        event("UNIT_AURA", "party1")
        assert(partyReads == beforeReads and mutations == beforeMutations)
        event("PLAYER_REGEN_ENABLED")
        assert(spellButtons[spellSpecs[1][1]].unit == "party1")
    end
    C_UnitAuras.GetBuffDataByIndex = getPlayerBuff
    IsInRaid, GetNumGroupMembers, UnitFullName = nil, nil, nil
end
-- Rogue poison uses one secure macro, one hand per hardware click.
frames, active, learned, bags = {}, {}, {}, { [0] = { 6947 } }
BuffedDB = nil
level, mainHand, offHand = 25, 100, 101
function UnitClass() return "Rogue", "ROGUE" end
loadAddon()
event("PLAYER_ENTERING_WORLD")
local poison
for _, frame in ipairs(frames) do if frame.type == "macro" then poison = frame end end
assert(poison and poison.shown and poison.macrotext == "/use item:6947\n/use 16")
assert(frames[1].events.UNIT_INVENTORY_CHANGED)
enchants = { true, 1000, 60, 323, false, 0, 0, 0 }
event("UNIT_INVENTORY_CHANGED", "player")
assert(poison.shown and poison.macrotext == "/use item:6947\n/use 17")
enchants[5], enchants[8] = true, 323
event("UNIT_INVENTORY_CHANGED", "player")
assert(not poison.shown and poison.macrotext == nil)
enchants[5], enchants[8] = false, 0
offHand = nil
event("PLAYER_EQUIPMENT_CHANGED", 17)
assert(not poison.shown)
offHand = 101
enchants[5], enchants[8] = true, 99999
event("UNIT_INVENTORY_CHANGED", "player")
assert(not poison.shown, "unknown enchants must not be overwritten")
enchants[5] = false
event("UNIT_INVENTORY_CHANGED", "player")
assert(poison.shown)
level = 19
event("PLAYER_LEVEL_UP")
assert(not poison.shown and poison.macrotext == nil)
level, bags = 25, {}
event("BAG_UPDATE_DELAYED")
assert(not poison.shown)
bags = { [0] = { 6947 } }
event("BAG_UPDATE_DELAYED")
assert(poison.shown)
mounted = true
event("PLAYER_MOUNT_DISPLAY_CHANGED")
assert(not poison.shown)
mounted = false
event("PLAYER_MOUNT_DISPLAY_CHANGED")
dead = true
event("PLAYER_DEAD")
assert(not poison.shown)
dead = false
event("PLAYER_ALIVE")
combat = true
event("PLAYER_REGEN_DISABLED")
local poisonScans, poisonMutations = scans, mutations
event("UNIT_INVENTORY_CHANGED", "player")
SlashCmdList.BUFFED("status")
assert(scans == poisonScans and mutations == poisonMutations)
combat = false
event("PLAYER_REGEN_ENABLED")
assert(poison.shown)
for _, entry in ipairs({ {6947,20}, {6949,28}, {6950,36}, {8926,44},
    {8927,52}, {8928,60}, {2892,30}, {2893,38}, {8984,46}, {8985,54},
    {20844,60}, {3775,20}, {3776,50}, {5237,24}, {6951,38}, {9186,52},
    {10918,32}, {10920,40}, {10921,48}, {10922,56} }) do
    bags, level = { [0] = { entry[1] } }, entry[2]
    event("BAG_UPDATE_DELAYED")
    assert(poison.shown and poison.macrotext == "/use item:" .. entry[1] .. "\n/use 17")
    level = entry[2] - 1
    event("PLAYER_LEVEL_UP")
    assert(not poison.shown and poison.macrotext == nil)
end
bags, level = { [0] = { 6947, 6949, 2892 } }, 30
event("BAG_UPDATE_DELAYED")
assert(poison.macrotext == "/use item:2892\n/use 17")
level = 29
event("PLAYER_LEVEL_UP")
assert(poison.macrotext == "/use item:6949\n/use 17")
-- Main-hand poison has priority; there is never a second suggestion for the slot.
do
    function GetItemInfoInstant(id) recordScan(); return id, "Weapon", "Daggers" end
    enchants, enchanted, bags[0] = nil, false, { 6947, 7964 }
    event("BAG_UPDATE_DELAYED")
    assert(poison.shown)
    local stone
    for _, frame in ipairs(frames) do
        if frame.displayName == "Sharpening Stone" then stone = frame end
    end
    assert(stone and not stone.shown)
    bags[0] = { 7964 }
    event("BAG_UPDATE_DELAYED")
    assert(not poison.shown and stone.shown)
end

-- Forever headers: shuffled currency rows, multiple groups per tree, and
-- multiple configs. Never derive spec from tree ID, position or loadout name.
do
    frames, active, learned, BuffedDB, bags = {}, {}, {}, nil, {}
    local class, reads, alternate = "MAGE", 0, 100
    local names = { "Arcane", "Fire", "Frost" }
    local points, split, broken = { 2, 0, 3 }, false, false
    function UnitClass() return class, class end
    C_SpecializationInfo = {
        GetActiveSpecGroup = function() recordScan(); return 2 end,
        GetCombatConfigIDForSpecGroup = function(group) assert(group == 2); return 100 end,
    }
    C_ClassTalents = { GetActiveConfigID = function() return alternate end }
    C_Traits = {
        GetConfigInfo = function(id)
            recordScan(); reads = reads + 1
            if broken and id == 100 then error("config unavailable") end
            return { treeIDs = split and { 33, 42 } or { 42 } }
        end,
        GetGroupDisplayInfoByTreeID = function(id)
            local frost = { groupID = 77, displayName = names[3] }
            if id == 33 then return { frost } end
            return { { groupID = 13, displayName = names[2] }, { groupID = 92, displayName = names[1] },
                not split and frost or nil }
        end,
        GetGroupCurrencyInfo = function(id, ids)
            assert(#ids == 3)
            local function row(group, n)
                return { traitNodeGroupID = group, currencyInfos = { { spent = n } } }
            end
            if id == 200 then return { row(13, 5) } end
            return { row(77, points[3]), row(92, points[1]), row(13, points[2]) }
        end,
    }
    local function expect(profile)
        SlashCmdList.BUFFED("status")
        for _, frame in ipairs(frames) do
            if frame.HighlightTextArgs then
                assert(frame.SetTextArgs[1]:find("Consumables: " .. profile, 1, true), profile)
                return
            end
        end
        error("missing status")
    end
    loadAddon()
    event("PLAYER_ENTERING_WORLD")
    expect("caster (Frost)")
    event("UNIT_AURA", "player"); event("BAG_UPDATE_DELAYED"); event("PLAYER_STOPPED_MOVING")
    event("SPELLS_CHANGED")
    assert(reads == 1)
    alternate, points = 200, { 3, 0, 3 }
    event("TRAIT_CONFIG_UPDATED")
    expect("caster (class fallback)")
    points = { 0, 0, 0 }
    event("ACTIVE_COMBAT_CONFIG_CHANGED")
    expect("caster (Fire)")
    broken = true
    event("ACTIVE_TALENT_GROUP_CHANGED")
    expect("caster (Fire)")
    alternate, broken = 100, false
    local hidden = {}
    function issecretvalue(v) return v == hidden end
    points = { hidden, 1, 3 }
    local before = reads
    event("TRAIT_TREE_CURRENCY_INFO_UPDATED")
    expect("caster (class fallback)")
    assert(reads == before + 1)
    issecretvalue = nil
    class, names, split = "DRUID", { "Balance", "Feral Combat", "Restoration" }, true
    frames, BuffedDB, points = {}, nil, { 2, 0, 3 }
    loadAddon()
    event("PLAYER_ENTERING_WORLD")
    expect("healer (Restoration)")
    before, combat = reads, true
    event("PLAYER_REGEN_DISABLED")
    points = { 5, 0, 3 }
    event("TRAIT_CONFIG_UPDATED")
    expect("healer (Restoration) (cached, not live)")
    assert(reads == before)
    combat = false
    event("PLAYER_REGEN_ENABLED")
    expect("caster (Balance)")
    C_Traits, C_ClassTalents, C_SpecializationInfo = nil, nil, nil
end

-- Dominant-tree changes rescore the same bags. Ties, empty and unreadable
-- talent data must all preserve the class fallback. Never query in combat.
do
    frames, active, learned, BuffedDB = {}, {}, {}, nil
    function UnitClass() return "Druid", "DRUID" end
    function GetItemInfoInstant(id) recordScan(); return id, "Weapon", "Staves" end
    local points, reads = { 0, 0, 0 }, 0
    function GetNumTalentTabs() recordScan(); reads = reads + 1; return 3 end
    function GetTalentTabInfo(i)
        local names = { "Balance", "Feral Combat", "Restoration" }
        return names[i], 100, points[i]
    end
    level, bags[0] = 60, { 20452, 13933, 249870, 20748, 20749, 12643, 954, 1181 }
    loadAddon()
    event("PLAYER_ENTERING_WORLD")
    local function expect(foodID, weaponName, scrollID)
        local foodOK, weaponOK, scrollOK
        for _, frame in ipairs(frames) do
            if frame.shown then
                if frame.item == "item:" .. foodID then foodOK = true end
                if frame.item == "item:954" or frame.item == "item:1181" then
                    assert(frame.item == "item:" .. scrollID)
                    scrollOK = true
                end
                if frame.displayName == "Dense Weightstone" or frame.displayName == "Brilliant Wizard Oil"
                    or frame.displayName == "Brilliant Mana Oil" then
                    assert(frame.displayName == weaponName)
                    weaponOK = true
                end
            end
        end
        assert(foodOK and weaponOK and scrollOK, weaponName)
    end
    expect(20452, "Dense Weightstone", 954)
    points = { 20, 1, 4 }
    event("PLAYER_TALENT_UPDATE")
    expect(13933, "Brilliant Wizard Oil", 1181)
    local previous = reads
    combat = true
    event("PLAYER_REGEN_DISABLED")
    points = { 1, 0, 35 }
    event("CHARACTER_POINTS_CHANGED")
    SlashCmdList.BUFFED("status")
    assert(reads == previous)
    combat = false
    event("PLAYER_REGEN_ENABLED")
    expect(249870, "Brilliant Mana Oil", 1181)
    points = { 20, 0, 20 }
    event("SPELLS_CHANGED")
    expect(20452, "Dense Weightstone", 954)
    function GetTalentTabInfo() error("unavailable") end
    event("PLAYER_TALENT_UPDATE")
    expect(20452, "Dense Weightstone", 954)
    bags[0] = { 249870 }
    event("BAG_UPDATE_DELAYED")
    for _, frame in ipairs(frames) do assert(frame.item ~= "item:249870", "no XP-only pick at 60") end
end
-- Phase 2: conflicts must survive consumption of the last copy, and a
-- blocked hybrid must not crowd out an independent lower-scoring choice.
do
    local class, tree = "WARRIOR", "Arms"
    function UnitClass() return class, class end
    function GetNumTalentTabs() recordScan(); return 1 end
    function GetTalentTabInfo() recordScan(); return tree, 0, 20 end
    local function start(token, spec)
        class, tree = token, spec
        frames, active, learned, BuffedDB, bags, level = {}, {}, {}, nil, {}, 60
        loadAddon()
        event("PLAYER_ENTERING_WORLD")
    end
    local function expect(items, effects, ...)
        bags[0], active = items, {}
        for _, id in ipairs(effects) do
            active[#active + 1] = type(id) == "string" and id or { name = "Test", spellId = id }
        end
        event("BAG_UPDATE_DELAYED")
        local wanted = {}
        for _, id in ipairs({ ... }) do wanted["item:" .. id] = true end
        for _, frame in ipairs(frames) do
            if frame.shown and frame.type == "item" then
                assert(frame.unit == "player" and wanted[frame.item], "unexpected " .. tostring(frame.item))
                wanted[frame.item] = nil
            end
        end
        assert(not next(wanted), "missing " .. tostring(next(wanted)))
    end
    start("WARRIOR", "Arms")
    expect({ 2454, 954, 3391, 2457, 3383, 13511 }, {}, 3391, 2457)
    expect({ 2454, 954, 3391 }, { 8118 })
    expect({ 954, 3391 }, { 2367 })
    expect({ 954, 3391 }, { "Lesser Strength" })
    expect({ 954, 3391 }, { 999999 }, 3391)
    expect({ 250351, 13452, 9187 }, {}, 250351, 9187)
    expect({ 250351, 9206, 3012 }, { 17538 }, 9206)
    expect({ 250350, 954, 3012 }, {}, 250350)
    expect({ 954, 3012 }, { 1250985 })
    expect({ 13453, 954, 1180 }, { 21564 }, 954)
    expect({ 2458, 3013, 250329 }, {}, 250329)
    expect({ 2458, 3013, 250329 }, { 3220 }, 2458)
    expect({ 12820, 246948, 247755, 20004 }, { 17038 }, 247755, 20004)
    expect({ 3383, 250337, 250338, 250348, 250333, 250341, 13512 }, {})
    level = 49
    expect({ 13510, 274273, 250351 }, {})
    level = 50
    expect({ 13510, 274273, 2458 }, {}, 13510, 2458)
    level = 55
    expect({ 274276 }, {}, 274276)
    for _, aura in ipairs({ 17626, 17627, 17628, 17629, 1293740, 1293741, 1293742, 1293743 }) do
        expect({ 13510, 274273, 2454 }, { aura }, 2454)
    end
    start("MAGE", "Fire")
    expect({ 13510, 13511, 13512, 13454, 6373, 17708, 9264 }, {}, 13512, 13454, 6373)
    expect({ 13512, 13454, 6373 }, { 17628, 7844 }, 13454)
    expect({ 250328, 250337, 955, 1181, 13447 }, {}, 13447)
    expect({ 13447, 955, 1181 }, { 1250989 }, 1181)
    expect({ 250336, 3382, 250339 }, {}, 250336)
    expect({ 250336, 3382, 250339 }, { 1250948 }, 3382)
    expect({ 250336, 3382, 250339 }, { 1250932 })
    learned["Arcane Intellect"] = true
    expect({ 250328, 250337, 955, 1181, 13447 }, {}, 1181)
    local calls = 0
    C_TooltipInfo = { GetUnitBuff = function(unit, index)
        recordScan()
        assert(unit == "player" and index == 2)
        calls = calls + 1
        return { lines = { { leftText = "Incense Candle: Intellect increased by 25.\nFaction Banner: Spirit increased by 32." },
            { leftText = "Mana Well: Restores 29 Mana every 5 seconds." } } }
    end }
    expect({ 1181, 250341, 250344, 13454 }, { 22888, 1229741 }, 13454)
    assert(calls == 1)
    for _, frame in ipairs(frames) do
        if frame.spell == "Arcane Intellect" then assert(not frame.shown) end
    end
    combat = true
    event("PLAYER_REGEN_DISABLED")
    SlashCmdList.BUFFED("status")
    assert(calls == 1)
    combat = false
    C_TooltipInfo = nil
    event("PLAYER_REGEN_ENABLED")
    expect({ 1181, 250341 }, { 1229741 }, 1181, 250341)
    local hidden = "Faction Banner: Spirit increased by 32."
    function issecretvalue(value) return value == hidden end
    C_TooltipInfo = { GetUnitBuff = function() return { lines = { { leftText = hidden } } } end }
    expect({ 1181 }, { 1229741 }, 1181)
    C_TooltipInfo, issecretvalue = nil, nil
    start("DRUID", "Restoration")
    expect({ 13512, 13511, 250330, 250333, 247754, 250343 }, {}, 13511, 250333)
    expect({ 250330, 250333 }, { 1250924 })
    start("PALADIN", "Retribution")
    expect({ 21546, 6373, 13454, 9206 }, {}, 21546, 9206)
    start("WARRIOR", "Arms")
    C_TooltipInfo = { GetUnitBuff = function() return { lines = {
        { leftText = "Sharpening Wheel: Strength increased." }, { leftText = "Camp Chair: Critical strike chance increased." },
        { leftText = "Lodestone: Melee Attack Power increased." }, { leftText = "First Aid Kit: Stamina increased." },
    } } end }
    expect({ 954, 9206, 3012, 13452, 1180, 12820 }, { 1229741 }, 3012)
    C_TooltipInfo = nil

    -- Menu-only plan: all interactions go through the actual frame scripts.
    local function controls()
        local ui = {}
        for _, frame in ipairs(frames) do
            if frame.template == "PanelTopTabButtonTemplate" then ui[frame.SetTextArgs[1]] = frame
            elseif frame.template == "UICheckButtonTemplate" then ui[#ui + 1] = frame
            elseif frame.parent == BuffedSettings and frame.OnDragStart then ui.titleBar = frame
            elseif frame.choices then ui.dropdown = frame end
        end
        return ui
    end
    local stock = 0
    function GetItemCount(id, bank)
        assert(not bank and not combat)
        if id == 13454 then return stock end
        for _, item in ipairs(bags[0] or {}) do
            if item == id then return 1 end
        end
        return 0
    end
    local function rows()
        local result = {}
        for _, row in ipairs(frames) do
            if row.heading and row.shown then
                if row.itemID then
                    assert(row.icon.SetTextureArgs[1] == row.itemID + 100000)
                    result[row.itemID] = row
                else
                    result[row.heading.SetTextArgs[1]] = true
                end
            end
        end
        return result
    end
    local function click(check, checked)
        check:SetChecked(checked)
        check.OnClick(check)
    end
    mainHand, enchanted = 7710, false
    function GetItemInfoInstant(id) recordScan(); return id, "Weapon", "Staves" end
    start("MAGE", "Frost")
    local ui = controls()
    assert(not BuffedSettings.shown and not BuffedDB.showMissing and BuffedDB.shoppingProfile == "Max")
    SlashCmdList.BUFFED("")
    assert(BuffedSettings.shown and ui.Settings.selected and not ui.Debug.selected)
    assert(BuffedSettings.SetMovableArgs[1] and BuffedSettings.SetClampedToScreenArgs[1])
    assert(ui.titleBar.RegisterForDragArgs[1] == "LeftButton")
    ui.titleBar:OnDragStart()
    assert(BuffedSettings.StartMovingArgs)
    ui.titleBar:OnDragStop()
    assert(BuffedSettings.StopMovingOrSizingArgs and BuffedSettings.SetUserPlacedArgs[1] == false)
    assert(ui[1]:GetChecked() and not ui[2]:GetChecked() and not ui.dropdown.parent.shown)
    click(ui[1], false)
    assert(BuffedDB.unlocked)
    SlashCmdList.BUFFED("lock")
    assert(ui[1]:GetChecked() and not BuffedDB.unlocked)
    click(ui[2], true)
    assert(BuffedDB.showMissing and ui.dropdown.parent.shown)
    local choices = ui.dropdown.choices
    local max = rows()
    assert(choices.Max.checked() and max.Food and max.Weapon and max.Elixirs and not max.Flasks)
    assert(max[13454] and max[17708] and max[20749] and not max[6373] and not max[13445])
    assert(max[13454].stock.SetTextArgs[1] == "|cffff40400|r")
    bags[0] = { 13454 }
    for _, quantity in ipairs({ 1, 2, 5, 6 }) do
        stock = quantity
        event("BAG_UPDATE_DELAYED")
        local color = quantity <= 5 and "ffffff00" or "ff40ff40"
        assert(rows()[13454].stock.SetTextArgs[1] == "|c" .. color .. quantity .. "|r")
    end
    stock, bags[0] = 0, {}
    event("BAG_UPDATE_DELAYED")
    local link
    GameTooltip = {
        SetOwner = function(self, owner) self.owner = owner end,
        IsOwned = function(self, owner) return self.owner == owner end,
        SetHyperlink = function(_, value) link = value end,
        AddLine = function(_, text) assert(text == "Shift+Click: link in chat or search professions or the Auction House") end,
        Show = function() end, Hide = function(self) self.owner = nil end,
    }
    max[13454]:OnEnter()
    assert(link == "item:13454")
    max[13454]:OnLeave()
    do
        local shift, chat, inserted, search
        local oldChat, oldItem = ChatFrameUtil, C_Item
        IsShiftKeyDown = function() return shift end
        ChatFrameUtil = { GetActiveWindow = function() return chat end,
            InsertLink = function(value) inserted = value end }
        C_Item = { GetItemInfo = function(id) return "item", "link:" .. id end }
        AuctionHouseFrame = { IsShown = function() return true end,
            SetSearchText = function(_, value) search = value end }
        local focused, visible, recipe = true, true
        local box = {
            IsVisible = function() return visible end,
            HasFocus = function() return focused end,
            SetText = function(_, value) recipe = value end,
        }
        local page = { RecipeList = { SearchBox = box } }
        ProfessionsFrame = { CraftingPage = page }
        local row = max[13454]
        row:OnClick("LeftButton")
        shift = true
        row:OnClick("RightButton")
        assert(not search and not inserted and not recipe)
        chat = true
        row:OnClick("LeftButton")
        assert(inserted == "link:13454" and not search and not recipe)
        chat = false
        row:OnClick("LeftButton")
        assert(recipe == "Greater Arcane Elixir" and not search)
        focused, recipe = false, nil
        row:OnClick("LeftButton")
        assert(search == "Greater Arcane Elixir" and not recipe)
        AuctionHouseFrame = nil
        row:OnClick("LeftButton")
        assert(recipe == "Greater Arcane Elixir")
        visible, focused, recipe = false, true, nil
        row:OnClick("LeftButton")
        assert(not recipe)
        page.RecipeList, page.MinimizedSearchBox, visible = nil, box, true
        row:OnClick("LeftButton")
        assert(recipe == "Greater Arcane Elixir")
        ProfessionsFrame = nil
        AuctionHouseFrame, IsShiftKeyDown, ChatFrameUtil, C_Item = nil, nil, oldChat, oldItem
    end
    GameTooltip = nil
    choices.Budget.select()
    local budget = rows()
    assert(budget[250342] and not budget[13454] and not budget[17708] and not budget.Flasks)
    choices.Luxury.select()
    local luxury = rows()
    assert(luxury.Flasks and luxury[13512] and luxury[13454] and luxury[17708] and luxury[250329])
    for id in pairs(max) do assert(luxury[id], "Luxury should retain Max: " .. id) end
    expect({ 247754, 250075 }, { 17627, 17535 }, 247754, 250075)
    local covered = rows()
    for id in pairs(luxury) do assert(covered[id], "Missing stock row: " .. id) end
    enchanted = true
    event("PLAYER_EQUIPMENT_CHANGED")
    assert(rows()[20749])
    bags[0], active, level = {}, { { name = "Well Fed", spellId = 1243969 } }, 12
    event("PLAYER_LEVEL_UP")
    assert(rows().Food and rows()[247754] and not rows()[17708] and not rows().Flasks)
    local saved = BuffedDB
    frames, level, active = {}, 60, {}
    loadAddon()
    event("PLAYER_ENTERING_WORLD")
    SlashCmdList.BUFFED("")
    ui = controls()
    assert(BuffedDB == saved and ui[2]:GetChecked() and ui.dropdown.choices.Luxury.checked())
    assert(rows()[13454])
    ui.Debug.OnClick()
    assert(ui.Debug.selected and not ui.Settings.selected)
    bags[0], stock = { 13454 }, 2
    event("BAG_UPDATE_DELAYED")
    assert(rows()[13454].stock.SetTextArgs[1] == "|cffff40400|r", "hidden list should not be rebuilt")
    ui.Settings.OnClick()
    assert(rows()[13454].stock.SetTextArgs[1] == "|cffffff002|r")
    stock = 0
    local beforeScans, beforeMutations = scans, mutations
    combat = true
    event("PLAYER_REGEN_DISABLED")
    SlashCmdList.BUFFED("")
    assert(not ui[1].SetEnabledArgs[1])
    ui.dropdown.choices.Max.select()
    event("BAG_UPDATE_DELAYED")
    assert(scans == beforeScans and mutations == beforeMutations)
    combat = false
    bags[0] = {}
    event("PLAYER_REGEN_ENABLED")
    assert(ui[1].SetEnabledArgs[1] and rows()[13454] and not rows().Flasks)
    click(ui[2], false)
    bags[0] = { 13454 }
    event("BAG_UPDATE_DELAYED")
    assert(rows()[13454] and not BuffedDB.showMissing and not ui.dropdown.parent.shown)
    enchanted = false
    start("DRUID", "Restoration")
    SlashCmdList.BUFFED("")
    ui = controls()
    click(ui[2], true)
    assert(rows()[250333] and rows()[20748] and not rows()[13454])
    tree = "Balance"
    event("PLAYER_TALENT_UPDATE")
    assert(rows()[13454] and rows()[250343] and rows()[20749] and not rows()[250333])
    BuffedSettings:Hide()
    bags[0] = { 20749 }
    event("BAG_UPDATE_DELAYED")
    assert(rows()[20749], "closed window should not rebuild")
    SlashCmdList.BUFFED("")
    assert(rows()[20749].stock.SetTextArgs[1] == "|cffffff001|r")
    start("HUNTER", "Marksmanship")
    SlashCmdList.BUFFED("")
    ui = controls()
    click(ui[2], true)
    assert(not rows().Weapon and not rows()[9206] and rows()[13452])
    start("WARRIOR", "Protection")
    SlashCmdList.BUFFED("")
    ui = controls()
    click(ui[2], true)
    assert(rows()[250329] and not rows().Flasks)
    ui.dropdown.choices.Luxury.select()
    assert(rows()[13510])
    expect({ 13510 }, {}, 13510)
    assert(rows()[13510].stock.SetTextArgs[1] == "|cffffff001|r")
    ui.dropdown.choices.Budget.select()
    expect({ 13510 }, {}, 13510) -- Budget does not suppress owned flask reminders.
end
print("Buffed mock smoke tests passed")

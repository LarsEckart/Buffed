local _, addon = ...

local profiles = { Budget = "Lower tiers and essential elixirs", Max = "Best performance for your build",
    Luxury = "Max plus flasks and defenses" }

local function Label(parent, x, y, value, font)
    local label = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
    label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    label:SetText(value)
    return label
end

local function Tab(parent, x, name, click)
    local tab = CreateFrame("Button", nil, parent, "PanelTopTabButtonTemplate")
    tab:SetSize(112, 32)
    tab:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -30)
    tab:SetText(name)
    tab:SetScript("OnClick", click)
    return tab
end

local function Check(parent, y, name, click)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetSize(28, 28)
    check:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, y)
    Label(check, 32, -7, name, "GameFontHighlight")
    check:SetHitRectInsets(0, -190, 0, 0)
    check:SetScript("OnClick", click)
    return check
end

local function Scroll(parent, top)
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", 24, top)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -44, 26)
    return scroll
end

local function HideTooltip(row)
    if GameTooltip and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
end

local function ProfessionSearchBox()
    local page = ProfessionsFrame and ProfessionsFrame.CraftingPage
    if not page then return end
    local box = page.RecipeList and page.RecipeList.SearchBox
    if box and box:IsVisible() then return box end
    box = page.MinimizedSearchBox
    if box and box:IsVisible() then return box end
end

local function LinkOrSearch(row, button)
    if not row.itemID or button ~= "LeftButton" or not IsShiftKeyDown() then return end
    local active = (ChatFrameUtil and ChatFrameUtil.GetActiveWindow) or ChatEdit_GetActiveWindow
    if active and active() then
        local insert = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
        local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
        if insert and info then
            local _, link = info(row.itemID)
            insert(link or ("|Hitem:" .. row.itemID .. "|h[" .. row.itemName .. "]|h"))
        end
        return
    end
    local box = ProfessionSearchBox()
    if box and box:HasFocus() then
        box:SetText(row.itemName)
    elseif AuctionHouseFrame and AuctionHouseFrame.SetSearchText and AuctionHouseFrame:IsShown() then
        AuctionHouseFrame:SetSearchText(row.itemName)
    elseif box then
        box:SetText(row.itemName)
    end
end

local function Row(parent, index)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(524, 30)
    row:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -(index - 1) * 32)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(26, 26)
    row.icon:SetPoint("LEFT", row, "LEFT", 2, 0)
    row.heading = Label(row, 0, -9, "")
    row.nameLabel = Label(row, 38, -9, "", "GameFontHighlight")
    row.stock = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    row.stock:SetPoint("RIGHT", row, "RIGHT", -12, 0)
    row:SetScript("OnClick", LinkOrSearch)
    row:SetScript("OnEnter", function(self)
        if not self.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. self.itemID)
        GameTooltip:AddLine("Shift+Click: link in chat or search professions or the Auction House", 1, 0.82, 0)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", HideTooltip)
    row:SetScript("OnHide", HideTooltip)
    return row
end

function addon.CreateSettings(command, refreshList, combatLocked, texture)
    local db = BuffedDB
    db.showMissing = db.showMissing == true
    if not profiles[db.shoppingProfile] then db.shoppingProfile = "Max" end
    local window = CreateFrame("Frame", "BuffedSettings", UIParent, "BasicFrameTemplateWithInset")
    window:Hide()
    window:SetSize(600, 510)
    window:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:SetMovable(true)
    local titleBar = CreateFrame("Frame", nil, window)
    titleBar:SetSize(566, 22) -- Leave the close button clear.
    titleBar:SetPoint("TOPLEFT", window, "TOPLEFT", 4, -2)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function() window:StartMoving() end)
    local function StopDrag()
        window:StopMovingOrSizing()
        window:SetUserPlaced(false) -- Don't save the position across reloads.
    end
    titleBar:SetScript("OnDragStop", StopDrag)
    titleBar:SetScript("OnHide", StopDrag)
    window.TitleText:SetText("Buffed")
    window.minTabWidth, window.maxTabWidth = 108, 108
    if UISpecialFrames then table.insert(UISpecialFrames, "BuffedSettings") end

    local settings = CreateFrame("Frame", nil, window)
    settings:SetAllPoints()
    local debug = CreateFrame("Frame", nil, window)
    debug:SetAllPoints()
    local settingsTab = Tab(window, 20, "Settings", function() command("") end)
    local debugTab = Tab(window, 136, "Debug", function() command("status") end)
    local lock = Check(settings, -72, "Lock reminder icons", function(self)
        command(self:GetChecked() and "lock" or "unlock")
    end)
    local shopping = CreateFrame("Frame", nil, settings)
    shopping:SetAllPoints()
    local missing = Check(settings, -104, "Show consumables list", function(self)
        db.showMissing = not not self:GetChecked()
        shopping:SetShown(db.showMissing)
        if db.showMissing then refreshList() end
    end)
    Label(shopping, 26, -151, "Profile")
    local dropdown = CreateFrame("DropdownButton", nil, shopping, "WowStyle1DropdownTemplate")
    dropdown:SetSize(136, 26)
    dropdown:SetPoint("TOPLEFT", shopping, "TOPLEFT", 86, -144)
    local hint = Label(shopping, 236, -151, profiles[db.shoppingProfile], "GameFontHighlightSmall")
    dropdown:SetupMenu(function(_, root)
        for _, name in ipairs({ "Budget", "Max", "Luxury" }) do
            root:CreateRadio(name, function() return db.shoppingProfile == name end, function()
                db.shoppingProfile = name
                hint:SetText(profiles[name])
                refreshList()
            end)
        end
    end)
    local summary = Label(shopping, 26, -184, "")
    local list = Scroll(shopping, -210)
    local content = CreateFrame("Frame", nil, list)
    content:SetSize(524, 1)
    list:SetScrollChild(content)
    local rows = {}

    Label(debug, 24, -77, "Ctrl+C to copy diagnostics. Escape to close.")
    local scroll = Scroll(debug, -104)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetSize(524, 376)
    box:SetMultiLine(true)
    box:SetFontObject("ChatFontNormal")
    box:SetAutoFocus(false)
    box:SetScript("OnEscapePressed", function() window:Hide() end)
    scroll:SetScrollChild(box)
    window:SetScript("OnHide", function() box:ClearFocus() end)

    local ui = {}
    function ui.Visible()
        return window:IsVisible() and settings:IsShown() and db.showMissing
    end
    function ui.Sync()
        lock:SetChecked(not db.unlocked)
        lock:SetEnabled(not combatLocked())
    end
    function ui.Show(lines)
        local isDebug = lines ~= nil
        settings:SetShown(not isDebug)
        debug:SetShown(isDebug)
        PanelTemplates_SelectTab(isDebug and debugTab or settingsTab)
        PanelTemplates_DeselectTab(isDebug and settingsTab or debugTab)
        window:Show()
        if isDebug then
            box:SetText(table.concat(lines, "\n"))
            box:SetFocus()
            box:HighlightText()
            scroll:SetVerticalScroll(0)
        else
            box:ClearFocus()
            ui.Sync()
            missing:SetChecked(db.showMissing)
            shopping:SetShown(db.showMissing)
            if db.showMissing then refreshList() end
        end
    end
    function ui.Render(title, groups, itemCount)
        summary:SetText(title)
        list:SetShown(groups ~= nil)
        if not groups then return end
        local count = 0
        local function Add(heading, item)
            count = count + 1
            local row = rows[count] or Row(content, count)
            rows[count] = row
            local id = item and item.id
            if row.itemID ~= id then HideTooltip(row) end
            row.itemID, row.itemName = id, item and item.name
            row.heading:SetText(heading or "")
            row.nameLabel:SetText(item and item.name or "")
            if id then
                local quantity = itemCount(id, false)
                local color = quantity == 0 and "ffff4040" or quantity <= 5 and "ffffff00" or "ff40ff40"
                row.stock:SetText(("|c%s%d|r"):format(color, quantity))
            else
                row.stock:SetText("")
            end
            row.icon:SetTexture(id and texture(id, 134400))
            row:Show()
        end
        for _, category in ipairs({ "Food", "Weapon", "Scrolls", "Elixirs", "Flasks" }) do
            if groups[category] then
                Add(category)
                for _, item in ipairs(groups[category]) do Add(nil, item) end
            end
        end
        if count == 0 then Add("No recommended consumables for this profile.") end
        for i = count + 1, #rows do rows[i]:Hide() end
        content:SetSize(524, count * 32)
    end
    return ui
end

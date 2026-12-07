local _, GL = ...

local Style = GL.Style
local C = Style.COLOR
local UI = {}
GL.UI = UI

UI.SCROLL_BAR_W = 22

function UI.CreateWindow(name, width, height, title)
    local frame = CreateFrame("Frame", name, UIParent)
    frame:SetSize(width, height)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:HookScript("OnShow", function(self) self:Raise() end)
    frame:Hide()
    tinsert(UISpecialFrames, name)
    Style.Window(frame, title)
    return frame
end

function UI.Tip(owner, title, ...)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title)
    for i = 1, select("#", ...) do
        GameTooltip:AddLine((select(i, ...)), 1, 1, 1, true)
    end
    GameTooltip:Show()
end

function UI.Button(parent, text, width, onClick)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(width or 100, 24)
    Style.Button(btn)
    btn:SetText(text:upper())
    btn:SetScript("OnClick", function(...) GL.Safe(onClick, ...) end)
    btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return btn
end

function UI.Text(parent, kind, size, color, wrap)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    Style.Font(fs, kind, size, color)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(wrap and true or false)
    return fs
end

function UI.RowButton(parent, width, height, onClick)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, height)
    row.back = row:CreateTexture(nil, "BACKGROUND")
    row.back:SetAllPoints()
    row.back:SetColorTexture(C.primary[1], C.primary[2], C.primary[3], 0.35)
    row.back:Hide()
    local lit = row:CreateTexture(nil, "HIGHLIGHT")
    lit:SetAllPoints()
    lit:SetColorTexture(C.text[1], C.text[2], C.text[3], 0.08)
    row:SetScript("OnClick", function(self) GL.Safe(onClick, self) end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return row
end

function UI.List(parent, x, top, width, bottom, kinds)
    local inner = width - UI.SCROLL_BAR_W
    local scroll = CreateFrame("ScrollFrame", nil, parent, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", parent, "TOPLEFT", x, top)
    scroll:SetPoint("BOTTOMRIGHT", parent, "BOTTOMLEFT", x + inner, bottom)
    Style.ScrollBar(scroll)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(inner, 1)
    scroll:SetScrollChild(child)
    return { scroll = scroll, child = child, width = inner, kinds = kinds, pools = {} }
end

function UI.FillList(list, items)
    local used, y = {}, 0
    for _, item in ipairs(items) do
        local spec = list.kinds[item.kind]
        local pool = list.pools[item.kind] or {}
        list.pools[item.kind] = pool
        local n = (used[item.kind] or 0) + 1
        used[item.kind] = n
        local row = pool[n] or spec.make(list.child, list.width)
        pool[n] = row
        row:SetPoint("TOPLEFT", 0, -y)
        spec.fill(row, item)
        row:Show()
        y = y + spec.height
    end
    for kind, pool in pairs(list.pools) do
        for i = (used[kind] or 0) + 1, #pool do pool[i]:Hide() end
    end
    list.child:SetHeight(math.max(y, 1))
    list.scroll:SetVerticalScroll(0)
end

function UI.Rows(list, kind)
    local shown = {}
    for _, row in ipairs(list.pools[kind] or {}) do
        if row:IsShown() then shown[#shown + 1] = row end
    end
    return shown
end

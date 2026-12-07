local _, GL = ...

local Style, UI, Spawns, Skill, Hotspots, MapMarks = GL.Style, GL.UI, GL.Spawns, GL.Skill, GL.Hotspots, GL.MapMarks
local C = Style.COLOR
local Window = {}
GL.Window = Window

local WIDTH, HEIGHT = 960, 620
local PAD = 16
local LIST_W = 280
local CARD_X = PAD + LIST_W + 16
local CARD_W = WIDTH - CARD_X - PAD
local INSET = 14
local COLUMN_W = math.floor((CARD_W - 3 * INSET) / 2)
local CARD_HEAD, CARD_FOOT = 96, 30
local HEADER_H, NODE_H, ZONE_H, SPOT_H = 24, 28, 22, 40

Window.INTRO = ("Pick an ore or herb to see where it spawns: how many spawn points each zone has, and its hotspots, " ..
    "where %d or more spawn points sit close together, each within %d yards of the next (%d for herbs, which grow " ..
    "further apart), like the nodes in a cave or a mine. Each hotspot comes with a loop: a short way round all of its " ..
    "spawn points and back.\n\nClick a zone or a hotspot to see it on your map. A hotspot shows its loop.")
    :format(Hotspots.MIN, GL.KINDS[1].link, GL.KINDS[2].link)

Window.NOT_LOADED = {
    MISSING = "GatherMate2_Data isn't installed. Install it beside GatherMate2: it holds where every ore and herb spawns.",
    DISABLED = "GatherMate2_Data is turned off. Turn it on in the AddOns list at character select, then come back.",
    [Spawns.NO_DATA] = "GatherMate2_Data loaded, but it has no ore or herb spawns for this version of the game.",
}

local frame
local kind = GL.KINDS[1]
local picked, rank

local function TierLabel(skill)
    for _, tier in ipairs(GL.TIERS) do
        if skill and skill <= tier.to then return ("%s  %d-%d"):format(tier.name, tier.from, tier.to) end
    end
    return "Other"
end

local function Tens(yards)
    return math.max(10, math.floor(yards / 10 + 0.5) * 10)
end

local function MakeHeader(parent, width)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, HEADER_H)
    row.text = UI.Text(row, "bold", 11, C.gold)
    row.text:SetPoint("BOTTOMLEFT", 4, 5)
    row.count = UI.Text(row, "bold", 11, C.gold)
    row.count:SetPoint("BOTTOMRIGHT", -6, 5)
    return row
end

local function FillHeader(row, item)
    row.text:SetText(item.text:upper())
    row.count:SetText(item.count and tostring(item.count) or "")
end

local function MakeNodeRow(parent, width)
    local row = UI.RowButton(parent, width, NODE_H, function(self) Window.Pick(self.node) end)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(20, 20)
    row.icon:SetPoint("LEFT", 4, 0)
    row.name = UI.Text(row, "bold", 13)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
    row.name:SetWidth(width - 80)
    row.skill = UI.Text(row, "bold", 12, C.soft)
    row.skill:SetPoint("RIGHT", -8, 0)
    row.skill:SetJustifyH("RIGHT")
    return row
end

local function FillNodeRow(row, item)
    local node = item.node
    row.node = node
    row.icon:SetTexture(node.icon)
    row.name:SetText(node.name)
    row.skill:SetText(node.skill and tostring(node.skill) or "")
    local tooHigh = node.skill ~= nil and rank ~= nil and node.skill > rank
    local color = tooHigh and C.muted or C.text
    row.name:SetTextColor(color[1], color[2], color[3])
    row.icon:SetDesaturated(tooHigh)
    row.back:SetShown(node == picked)
end

local function ZoneTip(row)
    local entry = row.entry
    local spots = #entry.hotspots
    UI.Tip(row, entry.name, ("%d spawn points, %d hotspot%s."):format(entry.total, spots, spots == 1 and "" or "s"),
        "Click to see them on your map.")
end

local function MakeZoneRow(parent, width)
    local row = UI.RowButton(parent, width, ZONE_H, function(self) MapMarks.Show(self.entry) end)
    row.fullWidth = width
    row.bar = row:CreateTexture(nil, "BORDER")
    row.bar:SetPoint("TOPLEFT", 0, -3)
    row.bar:SetPoint("BOTTOMLEFT", 0, 3)
    row.bar:SetColorTexture(C.iron[1], C.iron[2], C.iron[3], 0.35)
    row.name = UI.Text(row, "body", 13)
    row.name:SetPoint("LEFT", 6, 0)
    row.name:SetWidth(width - 60)
    row.count = UI.Text(row, "bold", 12, C.gold)
    row.count:SetPoint("RIGHT", -6, 0)
    row:SetScript("OnEnter", ZoneTip)
    return row
end

local function FillZoneRow(row, item)
    row.entry = item.entry
    row.name:SetText(item.entry.name)
    row.count:SetText(tostring(item.entry.total))
    row.bar:SetWidth(math.max(1, row.fullWidth * item.entry.total / item.most))
end

local function SpotTip(row)
    local hotspot = row.hotspot
    UI.Tip(row, hotspot.entry.name, ("%d spawn points, %d yards across."):format(#hotspot.points, Tens(2 * hotspot.radius)),
        "Click to see it on your map, with its loop.")
end

local function MakeSpotRow(parent, width)
    local row = UI.RowButton(parent, width, SPOT_H, function(self) MapMarks.Show(self.hotspot.entry, self.hotspot) end)
    row.zone = UI.Text(row, "bold", 13, C.gold)
    row.zone:SetPoint("TOPLEFT", 6, -5)
    row.zone:SetWidth(width - 70)
    row.place = UI.Text(row, "body", 11, C.muted)
    row.place:SetPoint("TOPRIGHT", -6, -6)
    row.place:SetJustifyH("RIGHT")
    row.about = UI.Text(row, "body", 11, C.soft)
    row.about:SetPoint("TOPLEFT", 6, -22)
    row.about:SetWidth(width - 12)
    row:SetScript("OnEnter", SpotTip)
    return row
end

local function FillSpotRow(row, item)
    local hotspot = item.hotspot
    row.hotspot = hotspot
    row.zone:SetText(hotspot.entry.name)
    row.place:SetText(("%.0f, %.0f"):format(hotspot.x * 100, hotspot.y * 100))
    row.about:SetText(("%d spawn points, a %d-yard loop"):format(#hotspot.points, Tens(hotspot.loop)))
end

local HEADER = { height = HEADER_H, make = MakeHeader, fill = FillHeader }

local function ColumnTitle(parent, x, text)
    local title = UI.Text(parent, "bold", 11, C.gold)
    title:SetPoint("TOPLEFT", x, -74)
    title:SetText(text)
    return title
end

local function MakeCard()
    local card = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    Style.Panel(card)
    card:SetPoint("TOPLEFT", CARD_X, Style.TOP)
    card:SetPoint("BOTTOMRIGHT", -PAD, PAD)
    card.message = UI.Text(card, "body", 13, C.soft, true)
    card.message:SetPoint("TOPLEFT", INSET, -INSET)
    card.message:SetWidth(CARD_W - 2 * INSET)

    local node = CreateFrame("Frame", nil, card)
    node:SetAllPoints()
    card.node = node
    node.icon = node:CreateTexture(nil, "ARTWORK")
    node.icon:SetSize(36, 36)
    node.icon:SetPoint("TOPLEFT", INSET, -INSET)
    node.name = UI.Text(node, "title", 22, C.gold)
    node.name:SetPoint("TOPLEFT", node.icon, "TOPRIGHT", 10, 2)
    node.summary = UI.Text(node, "body", 13, C.soft)
    node.summary:SetPoint("TOPLEFT", node.name, "BOTTOMLEFT", 0, -2)
    local divider = Style.Divider(node)
    divider:SetPoint("TOPLEFT", INSET, -60)
    divider:SetPoint("TOPRIGHT", -INSET, -60)

    local spotsX = INSET * 2 + COLUMN_W
    ColumnTitle(node, INSET, "WHERE IT SPAWNS")
    ColumnTitle(node, spotsX, "HOTSPOTS")
    node.zones = UI.List(node, INSET, -CARD_HEAD, COLUMN_W, CARD_FOOT,
        { header = HEADER, zone = { height = ZONE_H, make = MakeZoneRow, fill = FillZoneRow } })
    node.spots = UI.List(node, spotsX, -CARD_HEAD, COLUMN_W, CARD_FOOT,
        { spot = { height = SPOT_H, make = MakeSpotRow, fill = FillSpotRow } })
    node.noSpots = UI.Text(node, "body", 12, C.muted, true)
    node.noSpots:SetPoint("TOPLEFT", spotsX + 4, -CARD_HEAD - 4)
    node.noSpots:SetWidth(COLUMN_W - 8)
    node.noSpots:SetText(("No %d or more spawn points close together."):format(Hotspots.MIN))
    node.hint = UI.Text(node, "body", 11, C.muted)
    node.hint:SetPoint("BOTTOMLEFT", INSET, 10)
    node.hint:SetText("Click a zone or a hotspot to see it on your map.")
    return card
end

local function ZoneItems(details)
    local most = 1
    for _, region in ipairs(details.regions) do
        for _, entry in ipairs(region.zones) do most = math.max(most, entry.total) end
    end
    local items = {}
    for _, region in ipairs(details.regions) do
        items[#items + 1] = { kind = "header", text = region.name, count = region.total }
        for _, entry in ipairs(region.zones) do
            items[#items + 1] = { kind = "zone", entry = entry, most = most }
        end
    end
    return items
end

local function ShowCard(message)
    local card = frame.card
    local showNode = picked ~= nil and message == nil
    card.node:SetShown(showNode)
    card.message:SetShown(not showNode)
    if not showNode then
        card.message:SetText(message or Window.INTRO)
        return
    end
    local node, details = card.node, Spawns.Details(picked)
    node.icon:SetTexture(picked.icon)
    node.name:SetText(picked.name)
    local skill = picked.skill and ("Skill %d"):format(picked.skill) or "Skill not known"
    node.summary:SetText(("%s.  %d spawn points in %d zone%s."):format(skill, details.total, details.zoneCount,
        details.zoneCount == 1 and "" or "s"))
    UI.FillList(node.zones, ZoneItems(details))
    local spots = {}
    for i, hotspot in ipairs(details.hotspots) do spots[i] = { kind = "spot", hotspot = hotspot } end
    UI.FillList(node.spots, spots)
    node.noSpots:SetShown(#spots == 0)
end

local function NodeItems()
    local items, last = {}, nil
    for _, node in ipairs(Spawns.Nodes(kind)) do
        local tier = TierLabel(node.skill)
        if tier ~= last then
            items[#items + 1] = { kind = "header", text = tier }
            last = tier
        end
        items[#items + 1] = { kind = "node", node = node }
    end
    return items
end

local function Build()
    frame = UI.CreateWindow("KorkronGatheringLogWindow", WIDTH, HEIGHT, GL.TITLE)
    frame.tabs = {}
    local tabW = (LIST_W - 8) / 2
    for i, k in ipairs(GL.KINDS) do
        local tab = UI.Button(frame, k.name, tabW, function()
            kind, picked = k, nil
            Window.Refresh()
        end)
        tab.kind = k
        tab:SetPoint("TOPLEFT", PAD + (i - 1) * (tabW + 8), Style.TOP)
        frame.tabs[i] = tab
    end
    frame.skill = UI.Text(frame, "body", 12, C.soft)
    frame.skill:SetPoint("TOPLEFT", PAD + 2, Style.TOP - 34)
    frame.list = UI.List(frame, PAD, Style.TOP - 54, LIST_W, PAD,
        { header = HEADER, node = { height = NODE_H, make = MakeNodeRow, fill = FillNodeRow } })
    frame.card = MakeCard()
end

function Window.Refresh()
    if not (frame and frame:IsShown()) then return end
    local ready, reason = Spawns.Ready()
    rank = Skill.Rank(kind)
    for _, tab in ipairs(frame.tabs) do Style.SetButtonKind(tab, tab.kind == kind) end
    frame.skill:SetText(rank and ("Your %s skill: %d"):format(kind.name, rank)
        or ("You haven't learned %s."):format(kind.name))
    UI.FillList(frame.list, ready and NodeItems() or {})
    local message
    if not ready then
        message = Window.NOT_LOADED[reason] or ("GatherMate2_Data couldn't load (%s)."):format(tostring(reason))
    end
    ShowCard(message)
end

function Window.Pick(node)
    picked = node
    for _, row in ipairs(UI.Rows(frame.list, "node")) do row.back:SetShown(row.node == node) end
    ShowCard()
end

function Window.Open()
    if not frame then Build() end
    frame:Show()
    Window.Refresh()
end

function Window.Toggle()
    if frame and frame:IsShown() then
        frame:Hide()
    else
        Window.Open()
    end
end

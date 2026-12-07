local _, GL = ...

local Style = GL.Style
local C = Style.COLOR

local MapMarks = {}
GL.MapMarks = MapMarks

MapMarks.FRAME_LEVEL = 2015
MapMarks.DOT = 0.008
MapMarks.LINE = 0.003
MapMarks.RING_MARGIN = 20
MapMarks.LABEL_SIZE = 16

local overlay, marks, drawn

local function Clear()
    for _, pool in pairs(overlay.pools) do
        for _, piece in ipairs(pool) do piece:Hide() end
        pool.used = 0
    end
    drawn = nil
end

local function Take(pool, make)
    pool.used = pool.used + 1
    local piece = pool[pool.used] or make()
    pool[pool.used] = piece
    piece:ClearAllPoints()
    piece:Show()
    return piece
end

local function Art(pool, layer, name, color, alpha)
    local tex = Take(pool, function() return Style.Tex(overlay, layer, name) end)
    tex:SetVertexColor(color[1], color[2], color[3], alpha)
    return tex
end

local function Label()
    local fs = overlay:CreateFontString(nil, "OVERLAY")
    Style.Font(fs, "bold", MapMarks.LABEL_SIZE, C.pale)
    return fs
end

local function Line()
    local line = overlay:CreateLine(nil, "BORDER")
    line:SetColorTexture(C.red[1], C.red[2], C.red[3], 0.9)
    return line
end

local function Place(piece, point, width, height)
    piece:SetPoint("CENTER", overlay, "TOPLEFT", point.x * width, -point.y * height)
end

local function DrawLoop(points, width, height)
    for i, a in ipairs(points) do
        local b = points[i % #points + 1]
        local line = Take(overlay.pools.lines, Line)
        line:SetThickness(MapMarks.LINE * width)
        line:SetStartPoint("TOPLEFT", overlay, a.x * width, -a.y * height)
        line:SetEndPoint("TOPLEFT", overlay, b.x * width, -b.y * height)
    end
end

local function DrawHotspot(hotspot, zone, width, height)
    local pools = overlay.pools
    local size = (2 * hotspot.radius + MapMarks.RING_MARGIN) / zone.width * width
    local picked = hotspot == marks.hotspot
    if picked then
        local glow = Art(pools.glows, "BACKGROUND", "glow", C.red, 0.6)
        glow:SetSize(size * 1.6, size * 1.6)
        Place(glow, hotspot, width, height)
        DrawLoop(hotspot.points, width, height)
    end
    local ring = Art(pools.rings, "ARTWORK", "ring", picked and C.red or C.gold, 1)
    ring:SetSize(size, size)
    Place(ring, hotspot, width, height)
    local label = Take(pools.labels, Label)
    label:SetText(tostring(#hotspot.points))
    label:SetPoint("BOTTOM", ring, "TOP", 0, 2)
end

local function Draw(width, height)
    Clear()
    local entry = marks.entry
    for _, hotspot in ipairs(entry.hotspots) do
        DrawHotspot(hotspot, entry.zone, width, height)
    end
    local dot = MapMarks.DOT * width
    for _, spawn in ipairs(entry.spawns) do
        local tex = Art(overlay.pools.dots, "OVERLAY", "disc", C.gold, 1)
        tex:SetSize(dot, dot)
        Place(tex, spawn, width, height)
    end
    drawn = { width = width, height = height }
end

local function Update()
    if not (marks and WorldMapFrame:GetMapID() == marks.entry.zone.id) then
        if drawn then Clear() end
        return
    end
    local canvas = WorldMapFrame:GetCanvas()
    local width, height = canvas:GetWidth(), canvas:GetHeight()
    if not drawn or drawn.width ~= width or drawn.height ~= height then Draw(width, height) end
end

local function MakeOverlay()
    local canvas = WorldMapFrame:GetCanvas()
    overlay = CreateFrame("Frame", nil, canvas)
    overlay:SetAllPoints(canvas)
    overlay:SetFrameLevel(MapMarks.FRAME_LEVEL)
    overlay.pools = {
        dots = { used = 0 }, rings = { used = 0 }, glows = { used = 0 }, lines = { used = 0 }, labels = { used = 0 },
    }
    overlay:SetScript("OnUpdate", function() GL.Safe(Update) end)
    overlay:SetScript("OnHide", function()
        marks = nil
        Clear()
    end)
end

function MapMarks.Show(entry, hotspot)
    if InCombatLockdown() then
        GL:Print("the map can't be opened during a fight. Try again after it.")
        return
    end
    C_Map.OpenWorldMap(entry.zone.id)
    if not overlay then MakeOverlay() end
    Clear()
    marks = { entry = entry, hotspot = hotspot }
end

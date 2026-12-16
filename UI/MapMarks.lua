local _, GL = ...

local Style = GL.Style
local C = Style.COLOR

local MapMarks = {}
GL.MapMarks = MapMarks

MapMarks.FRAME_LEVEL = 2015
MapMarks.OVER_OPENMAP = 2
MapMarks.DOT = 0.008
MapMarks.LINE = 0.003
MapMarks.RING_MARGIN = 20
MapMarks.RING_SHARE = 0.8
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

local function Stitched()
    return OpenMapAPI ~= nil and OpenMapAPI.IsStitched()
end

local function Projection(zoneID, hostID, stitched)
    if hostID == zoneID then return function(x, y) return x, y end end
    if not (stitched and OpenMapAPI.WorldFromMap(zoneID, 0, 0) and OpenMapAPI.WorldFromMap(hostID, 0, 0)) then return nil end
    return function(x, y) return OpenMapAPI.MapFromWorld(hostID, OpenMapAPI.WorldFromMap(zoneID, x, y)) end
end

local function GlideTo(hotspot)
    local zone = hotspot.entry.zone
    local u, v = OpenMapAPI.WorldFromMap(zone.id, hotspot.x, hotspot.y)
    if not u then return end
    local left, top = OpenMapAPI.WorldFromMap(zone.id, 0, 0)
    local right, bottom = OpenMapAPI.WorldFromMap(zone.id, 1, 1)
    local across = 2 * hotspot.radius + MapMarks.RING_MARGIN
    local share = math.max(across / zone.width * (right - left), across / zone.height * (bottom - top))
    OpenMapAPI.ShowWorld(u, v, MapMarks.RING_SHARE / share)
end

local function Raise()
    local top = OpenMapAPI and OpenMapAPI.ArtTopLevel and OpenMapAPI.ArtTopLevel()
    local level = top and math.max(MapMarks.FRAME_LEVEL, top + MapMarks.OVER_OPENMAP) or MapMarks.FRAME_LEVEL
    if overlay:GetFrameLevel() ~= level and not InCombatLockdown() then overlay:SetFrameLevel(level) end
end

local function Place(piece, at, point)
    piece:SetPoint("CENTER", overlay, "TOPLEFT", at(point.x, point.y))
end

local function DrawLoop(points, at, width)
    for i, a in ipairs(points) do
        local b = points[i % #points + 1]
        local line = Take(overlay.pools.lines, Line)
        line:SetThickness(MapMarks.LINE * width)
        line:SetStartPoint("TOPLEFT", overlay, at(a.x, a.y))
        line:SetEndPoint("TOPLEFT", overlay, at(b.x, b.y))
    end
end

local function DrawHotspot(hotspot, zone, at, width)
    local pools = overlay.pools
    local zoneWidth = at(1, 0) - at(0, 0)
    local size = (2 * hotspot.radius + MapMarks.RING_MARGIN) / zone.width * zoneWidth
    local picked = hotspot == marks.hotspot
    if picked then
        local glow = Art(pools.glows, "BACKGROUND", "glow", C.red, 0.6)
        glow:SetSize(size * 1.6, size * 1.6)
        Place(glow, at, hotspot)
        DrawLoop(hotspot.points, at, width)
    end
    local ring = Art(pools.rings, "ARTWORK", "ring", picked and C.red or C.gold, 1)
    ring:SetSize(size, size)
    Place(ring, at, hotspot)
    local label = Take(pools.labels, Label)
    label:SetText(tostring(#hotspot.points))
    label:SetPoint("BOTTOM", ring, "TOP", 0, 2)
end

local function Draw(project, width, height)
    local function at(x, y)
        local cx, cy = project(x, y)
        return cx * width, -cy * height
    end
    local entry = marks.entry
    for _, hotspot in ipairs(entry.hotspots) do
        DrawHotspot(hotspot, entry.zone, at, width)
    end
    local dot = MapMarks.DOT * width
    for _, spawn in ipairs(entry.spawns) do
        local tex = Art(overlay.pools.dots, "OVERLAY", "disc", C.gold, 1)
        tex:SetSize(dot, dot)
        Place(tex, at, spawn)
    end
end

local function Update()
    if not marks then return end
    Raise()
    local host, stitched = WorldMapFrame:GetMapID(), Stitched()
    if marks.glide then
        marks.glide = nil
        if stitched then GlideTo(marks.hotspot) end
    end
    local canvas = WorldMapFrame:GetCanvas()
    local width, height = canvas:GetWidth(), canvas:GetHeight()
    if drawn and drawn.host == host and drawn.stitched == stitched and drawn.width == width and drawn.height == height then
        return
    end
    Clear()
    local project = Projection(marks.entry.zone.id, host, stitched)
    if project then Draw(project, width, height) end
    drawn = { host = host, stitched = stitched, width = width, height = height }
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
    marks = { entry = entry, hotspot = hotspot, glide = hotspot ~= nil }
end

local _, GL = ...

local Atlas, Hotspots = GL.Atlas, GL.Hotspots

local Spawns = {}
GL.Spawns = Spawns

Spawns.DATA_ADDON = "GatherMate2_Data"
Spawns.NO_DATA = "NO_DATA"

local ready = false
local nodesByKind = {}

function Spawns.Ready()
    if ready then return true end
    local loaded, reason = C_AddOns.LoadAddOn(Spawns.DATA_ADDON)
    if not loaded then return false, reason end
    for _, kind in ipairs(GL.KINDS) do
        if type(_G[kind.data]) ~= "table" then return false, Spawns.NO_DATA end
    end
    ready = true
    return true
end

local function SpotsByNode(kind)
    local byID = {}
    for mapID, coords in pairs(_G[kind.data]) do
        for coord, nodeID in pairs(coords) do
            local id = kind.variants[nodeID] or nodeID
            local maps = byID[id] or {}
            byID[id] = maps
            maps[mapID] = maps[mapID] or {}
            maps[mapID][math.floor(coord / 100)] = true
        end
    end
    return byID
end

local function BySkillThenName(a, b)
    local sa, sb = a.skill or math.huge, b.skill or math.huge
    if sa ~= sb then return sa < sb end
    return a.name < b.name
end

function Spawns.Nodes(kind)
    local nodes = nodesByKind[kind]
    if nodes then return nodes end
    nodes = {}
    for id, maps in pairs(SpotsByNode(kind)) do
        nodes[#nodes + 1] = {
            id = id,
            kind = kind,
            skill = kind.skills[id],
            name = GatherMate2:GetNameForNode(kind.gatherMate, id) or ("Node " .. id),
            icon = GatherMate2.nodeTextures[kind.gatherMate][id],
            maps = maps,
        }
    end
    table.sort(nodes, BySkillThenName)
    nodesByKind[kind] = nodes
    return nodes
end

local function ZoneEntry(mapID, spots, link)
    local zone = Atlas.Zone(mapID)
    local points = {}
    for key in pairs(spots) do
        points[#points + 1] = { x = math.floor(key / 10000) / 10000, y = key % 10000 / 10000 }
    end
    local entry = { zone = zone, spawns = points, hotspots = {} }
    if zone.width > 0 and zone.height > 0 then
        entry.spawns = Hotspots.MergeCopies(points, zone.width, zone.height)
        entry.hotspots = Hotspots.Find(entry.spawns, zone.width, zone.height, link)
    end
    for _, hotspot in ipairs(entry.hotspots) do hotspot.entry = entry end
    return entry
end

local function ByCount(a, b)
    if a.total ~= b.total then return a.total > b.total end
    return a.name < b.name
end

function Spawns.Details(node)
    if node.details then return node.details end
    local details = { total = 0, zoneCount = 0, regions = {}, hotspots = {} }
    local regions = {}
    for mapID, spots in pairs(node.maps) do
        local entry = ZoneEntry(mapID, spots, node.kind.link)
        entry.total, entry.name = #entry.spawns, entry.zone.name
        local region = regions[entry.zone.continent]
        if not region then
            region = { name = entry.zone.continent, total = 0, zones = {} }
            regions[region.name] = region
            details.regions[#details.regions + 1] = region
        end
        region.total = region.total + entry.total
        region.zones[#region.zones + 1] = entry
        details.total = details.total + entry.total
        details.zoneCount = details.zoneCount + 1
        for _, hotspot in ipairs(entry.hotspots) do details.hotspots[#details.hotspots + 1] = hotspot end
    end
    table.sort(details.regions, ByCount)
    for _, region in ipairs(details.regions) do table.sort(region.zones, ByCount) end
    table.sort(details.hotspots, Hotspots.Better)
    node.details = details
    return details
end

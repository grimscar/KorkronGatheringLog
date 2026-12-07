local _, GL = ...

local Atlas = {}
GL.Atlas = Atlas

Atlas.ELSEWHERE = "Elsewhere"

local zones = {}

local function Continent(info)
    local continent = Enum.UIMapType.Continent
    while info and info.mapType > continent and info.parentMapID and info.parentMapID ~= 0 do
        info = C_Map.GetMapInfo(info.parentMapID)
    end
    if info and info.mapType == continent then return info.name end
    return Atlas.ELSEWHERE
end

function Atlas.Zone(mapID)
    local zone = zones[mapID]
    if not zone then
        local info = C_Map.GetMapInfo(mapID)
        local width, height = LibStub("HereBeDragons-2.0"):GetZoneSize(mapID)
        zone = {
            id = mapID,
            name = info and info.name or ("Map " .. mapID),
            continent = Continent(info),
            width = width,
            height = height,
        }
        zones[mapID] = zone
    end
    return zone
end

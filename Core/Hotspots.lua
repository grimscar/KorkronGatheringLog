local _, GL = ...

local Hotspots = {}
GL.Hotspots = Hotspots

Hotspots.SAME_SPOT = 15
Hotspots.MIN = 5

local function Near(a, b, yards, width, height)
    local dx, dy = (a.x - b.x) * width, (a.y - b.y) * height
    return dx * dx + dy * dy <= yards * yards
end

local function Distance(a, b, width, height)
    local dx, dy = (a.x - b.x) * width, (a.y - b.y) * height
    return math.sqrt(dx * dx + dy * dy)
end

local function Middle(points)
    local x, y = 0, 0
    for _, p in ipairs(points) do
        x, y = x + p.x, y + p.y
    end
    return x / #points, y / #points
end

function Hotspots.MergeCopies(points, width, height)
    local merged, used = {}, {}
    for i, a in ipairs(points) do
        if not used[i] then
            local copies = {}
            for j = i, #points do
                if not used[j] and Near(a, points[j], Hotspots.SAME_SPOT, width, height) then
                    used[j] = true
                    copies[#copies + 1] = points[j]
                end
            end
            local x, y = Middle(copies)
            merged[#merged + 1] = { x = x, y = y }
        end
    end
    return merged
end

local function Chain(points, first, seen, width, height, link)
    local members, queue, head = {}, { first }, 1
    seen[first] = true
    while queue[head] do
        local a = points[queue[head]]
        head = head + 1
        members[#members + 1] = a
        for b = 1, #points do
            if not seen[b] and Near(a, points[b], link, width, height) then
                seen[b] = true
                queue[#queue + 1] = b
            end
        end
    end
    return members
end

local function NearestFirst(points, width, height)
    local route, left = { points[1] }, { unpack(points, 2) }
    while #left > 0 do
        local last, best = route[#route], 1
        for i = 2, #left do
            if Distance(last, left[i], width, height) < Distance(last, left[best], width, height) then best = i end
        end
        route[#route + 1] = table.remove(left, best)
    end
    return route
end

local function Reverse(route, from, to)
    while from < to do
        route[from], route[to] = route[to], route[from]
        from, to = from + 1, to - 1
    end
end

local function Untangle(route, width, height)
    local n = #route
    local function Leg(i, j) return Distance(route[i], route[j], width, height) end
    local shorter = true
    while shorter do
        shorter = false
        for i = 1, n - 2 do
            for j = i + 2, i == 1 and n - 1 or n do
                local after = j % n + 1
                if Leg(i, j) + Leg(i + 1, after) < Leg(i, i + 1) + Leg(j, after) - 0.01 then
                    Reverse(route, i + 1, j)
                    shorter = true
                end
            end
        end
    end
end

local function Length(route, width, height)
    local yards = 0
    for i, p in ipairs(route) do yards = yards + Distance(p, route[i % #route + 1], width, height) end
    return yards
end

local function Summary(members, width, height)
    local x, y = Middle(members)
    local radius = 0
    for _, p in ipairs(members) do radius = math.max(radius, Distance({ x = x, y = y }, p, width, height)) end
    local route = NearestFirst(members, width, height)
    Untangle(route, width, height)
    return { x = x, y = y, radius = radius, points = route, loop = Length(route, width, height) }
end

function Hotspots.Better(a, b)
    if #a.points ~= #b.points then return #a.points > #b.points end
    return a.radius < b.radius
end

function Hotspots.Find(points, width, height, link)
    local found, seen = {}, {}
    for i = 1, #points do
        if not seen[i] then
            local members = Chain(points, i, seen, width, height, link)
            if #members >= Hotspots.MIN then
                found[#found + 1] = Summary(members, width, height)
            end
        end
    end
    table.sort(found, Hotspots.Better)
    return found
end

local _, GL = ...

local Skill = {}
GL.Skill = Skill

local function FromProfessions(kind)
    if not (GetProfessions and GetProfessionInfo) then return nil end
    for _, index in pairs({ GetProfessions() }) do
        local _, _, rank, _, _, _, skillLine = GetProfessionInfo(index)
        if skillLine == kind.skillLine then return rank end
    end
    return nil
end

local function FromSkillLines(kind)
    if not (GetNumSkillLines and GetSkillLineInfo) then return nil end
    local collapsed = {}
    for i = GetNumSkillLines(), 1, -1 do
        local name, isHeader, isExpanded = GetSkillLineInfo(i)
        if isHeader and not isExpanded then
            collapsed[name] = true
            ExpandSkillHeader(i)
        end
    end
    local rank
    for i = 1, GetNumSkillLines() do
        local name, isHeader, _, skillRank = GetSkillLineInfo(i)
        if not isHeader and name == kind.name then rank = skillRank end
    end
    for i = GetNumSkillLines(), 1, -1 do
        local name, isHeader = GetSkillLineInfo(i)
        if isHeader and collapsed[name] then CollapseSkillHeader(i) end
    end
    return rank
end

function Skill.Rank(kind)
    return FromProfessions(kind) or FromSkillLines(kind)
end

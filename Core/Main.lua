local ADDON_NAME, GL = ...

local ICON = "Interface\\Icons\\Trade_Mining"

local function ShowErrors(word)
    if word == "clear" then
        wipe(GL.errors)
        return GL:Print("errors cleared.")
    end
    if #GL.errors == 0 then return GL:Print("no errors.") end
    for _, e in ipairs(GL.errors) do
        GL:Print(("%s (x%d) %s"):format(date("%H:%M", e.time), e.count, e.message))
    end
end

if KorkronHub then
    KorkronHub.Register(ADDON_NAME, {
        name = "Gathering Log", icon = ICON,
        about = "Every ore and herb, how many spawn points each zone has, and the tight clusters worth a loop.",
        buttons = { { text = "Open", onClick = function() GL.Window.Toggle() end } },
    })
end

SLASH_KORKRONGATHERINGLOG1 = "/kg"
SlashCmdList.KORKRONGATHERINGLOG = function(msg)
    local command, word = strtrim(msg or ""):lower():match("^(%S*)%s*(%S*)")
    if command == "errors" then
        GL.Safe(ShowErrors, word)
    else
        GL.Safe(GL.Window.Toggle)
    end
end

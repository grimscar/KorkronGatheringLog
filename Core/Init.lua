local ADDON_NAME, GL = ...

KorkronGatheringLog = GL
GL.name = ADDON_NAME
GL.TITLE = "Kor'kron Gathering Log"

local CHAT_TAG = "|cffc41f3bKor'kron Gathering Log:|r "

function GL:Print(text)
    DEFAULT_CHAT_FRAME:AddMessage(CHAT_TAG .. text)
end

GL.errors = {}

local function RecordError(err)
    err = tostring(err)
    for _, e in ipairs(GL.errors) do
        if e.message == err then
            e.count = e.count + 1
            return
        end
    end
    local first = #GL.errors == 0
    table.insert(GL.errors, { message = err, count = 1, time = time() })
    if #GL.errors > 20 then table.remove(GL.errors, 1) end
    if first then
        GL:Print("something went wrong. Type |cffffd100/kg errors|r to see what, and send it to the addon author.")
    end
end

local function Traceback(e)
    local stack = debugstack and debugstack(2, 4, 0)
    return tostring(e) .. (stack and ("\n" .. stack) or "")
end

function GL.Safe(fn, ...)
    local n = select("#", ...)
    local args = { ... }
    local ok, result = xpcall(function() return fn(unpack(args, 1, n)) end, Traceback)
    if not ok then
        RecordError(result)
        return nil
    end
    return result
end

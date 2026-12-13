---
--- 逻辑动作幂等 ID:在「玩家决策」时生成,重试/重连补发复用同一 id。
--- C# 传输层仅在上层未带 clientActionId 时兜底生成(防不了业务层重发)。
---
local M = {}

local seq = 0
local randomFun = math.random

--- 生成一个全局唯一的 clientActionId
function M.Gen()
    seq = seq + 1
    local uid = 0
    pcall(function()
        local ud = require "Common.UserData"
        uid = tonumber(ud.ID) or 0
    end)
    return string.format("a-%d-%d-%d-%04d", uid, os.time(), seq, randomFun(1000, 9999))
end

--- 写入 SFSObject(字段名与服务端约定一致: clientActionId)
function M.Put(sfsObj, actionId)
    if sfsObj and actionId and actionId ~= "" then
        sfsObj:PutUtfString("clientActionId", tostring(actionId))
    end
end

--- 逻辑动作槽:同 key+同 payload 复用 id;换 payload 则换新 id。
--- slots 为面板持有的 table,例如 pendingActions = {}
function M.Ensure(slots, key, payload)
    if not slots then
        return M.Gen()
    end
    local cur = slots[key]
    local payloadKey = tostring(payload == nil and "" or payload)
    if cur and cur.id and cur.payload == payloadKey then
        return cur.id
    end
    local id = M.Gen()
    slots[key] = { id = id, payload = payloadKey }
    return id
end

function M.Get(slots, key)
    if slots and slots[key] then
        return slots[key].id, slots[key].payload
    end
    return nil, nil
end

function M.Clear(slots, key)
    if slots then
        slots[key] = nil
    end
end

return M

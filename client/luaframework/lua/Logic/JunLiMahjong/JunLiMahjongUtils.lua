
local mahjongUtils = require "Util.MahjongUtils"
local gameData = require "Logic.JunLiMahjong.JunLiMahjongGameData"

local M = {}

--转换牌值
function M.ConversionValue(index)
    if index == 999 then 
        return 999      --牌背
    end
    local t = index % 100 
    if index < 100 then 
        t = index
    end
    local titleID = -1
    if t > 10 and t < 20 then
        titleID = t
    elseif t > 20 and t < 30 then
        titleID = t + 10
    elseif t > 30 and t < 40 then
        titleID = t - 10
    elseif t == 41 then
        titleID = 41
    elseif t == 43 then
        titleID = 42
    elseif t == 45 then
        titleID = 43
    elseif t == 47 then
        titleID = 44
    elseif t == 51 then
        titleID = 45
    elseif t == 53 then
        titleID = 46
    elseif t == 55 then
        titleID = 47
    elseif t == 61 then
        titleID = 51
    elseif t == 63 then
        titleID = 52
    elseif t == 65 then
        titleID = 53
    elseif t == 67 then
        titleID = 54
    elseif t == 71 then
        titleID = 55
    elseif t == 73 then
        titleID = 56
    elseif t == 75 then
        titleID = 57
    elseif t == 77 then
        titleID = 58
    else
        UnityEditorLog("是不是因为这个出现了一筒 t:"..tostring(t))
    end
    return titleID
end

--设置牌面
function M.SetMahjongValue(obj,value,isGui)
    local titleID = M.ConversionValue(value)
    mahjongUtils.SetMaJiangOffSet(obj,titleID)
    local gui = obj.transform:Find("gui")
    if nil ~= gui then
        local tmp = M.CheckIsGui(titleID)
        if nil ~= tmp and tmp == true then
            LuaHelper.SetActive(gui, true)
        else
            LuaHelper.SetActive(gui, false)
        end

        -- if nil ~= isGui and isGui == true then
        --     LuaHelper.SetActive(gui, true)
        -- else
        --     LuaHelper.SetActive(gui, false)
        -- end
    end 
end

--设置牌面  ---
function M.SetMahjongValueWithTitleID(obj,titleID,isGui)
    mahjongUtils.SetMaJiangOffSet(obj,titleID)
    local gui = obj.transform:Find("gui")
    if nil ~= gui then
        local tmp = M.CheckIsGui(titleID)
        if nil ~= tmp and tmp == true then
            LuaHelper.SetActive(gui, true)
        else
            LuaHelper.SetActive(gui, false)
        end

        -- if nil ~= isGui and isGui == true then
        --     LuaHelper.SetActive(gui, true)
        -- else
        --     LuaHelper.SetActive(gui, false)
        -- end
    end 
end

function M.CheckIsGui(titleID)
    if nil == gameData.laizi then 
        return false
    end
    for k,v in pairs(gameData.laizi) do
        if v == titleID then 
            return true
        end
    end
    return false
end

--摸牌坐标
function M.GetObtainPos()
    return Vector3.New(4.8, 0, 0)
end
--手牌坐标
function M.GetHandPos(index)
    --UnityEditorLog(tostring(index).." Vector3.New((3.9-(index-1)*0.65),0,0)"..getTableString(Vector3.New((3.9-(index-1)*0.65),0,0)))
    return Vector3.New((3.9-(index-1)*0.65),0,0)
    --return Vector3.New((-5.85 + (index - 1) * 0.65), 0, 0)
end
--打出的牌的坐标
function M.GetOutPos(index)
    local a = 11 --每行有多少个
    local b = -1.3 --第一张牌x坐标
    local c = -2.2 --第一张牌y坐标
    local t, _ = math.modf((index-1) / a)  
    return Vector3.New(((index-1)%a*0.65+b),(-t*0.9+c),0)

    -- if index < 36 then 
    --     local t, _ = math.modf((index-1) / 7)  
    --     return Vector3.New(((index-1)%7*0.65-2),(-t*0.9-3),0)
    -- elseif index > 35 and index < 41 then 
    --     return Vector3.New(2.6,(-(index-36)*0.9-3),0)
    -- else
    --     return Vector3.New(3.25,(-(index-41)*0.9-3),0)
    -- end
end

--牌墩坐标
function M.GetStackPos(index)
    local t, _ = math.modf((index-1)/2)  
    return Vector3.New((-t*0.66),0,(index%2*0.4))
end

----组牌坐标 -old 2020.12.14
--function M.GetGroupPos(index)
--    return Vector3.New(((index-1)*2.65),0,0)
--end

--组牌坐标
function M.GetGroupPos(index)
    return Vector3.New(((index-1)*2),0,0)
end


return M
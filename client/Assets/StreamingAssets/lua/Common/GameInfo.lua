---
--- Created by Administrator.
--- DateTime: 2018/3/26 10:37
---
local M = {}

local _dataTbl = {
    {id = 1, name = "XiaPai", des = "吓牌", files = "xiapaifiles",startNum = {}, },
    {id = 28, name = "BaoZi", des = "豹子", files = "baozifiles",startNum = {}, },
    {id = 29, name = "JunLiMahjong", des = "漳浦麻将", files = "junlimahjongfiles",startNum = {0,1,2,3,4} ,},
    {id = 31, name = "ShiSanShui", des = "十三水", files = "shisanshuifiles",startNum = {} ,},
    {id = 32, name = "ShengSiDu", des = "跑得快", files = "shengsidufiles",startNum = {} ,},
}

local _idTbl = {}
local _nameTbl = {}

for _, v in ipairs(_dataTbl) do
    _idTbl[v.id] = v
    _nameTbl[v.name] = v.id
end

function M.nameToId(name)
    return _nameTbl[name]
end

function M.idToName(id)
    return _idTbl[id].name
end

function M.idToFiles(id)
    --if (nil == _idTbl[id]) or (_idTbl[id].files) then
    --    return ""
    --end
    if (nil ~= _idTbl[id]) then
        return _idTbl[id].files
    end
end

function M.startNumToName(num)
    for k,v in pairs(_dataTbl) do
        for p,t in pairs(v.startNum) do
            if num == t then
                return v.name
            end
        end
    end
    return nil
end

function M.startNumToDes(num)
    for k,v in pairs(_dataTbl) do
        for p,t in pairs(v.startNum) do
            if num == t then
                return v.des
            end
        end
    end
    return nil
end

return M
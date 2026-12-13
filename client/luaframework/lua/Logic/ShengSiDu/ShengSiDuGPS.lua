local M = {}
-- 经纬度有效:非空且不为0(没授权定位/服务端没下发时是 nil 或 0,不能拿来算距离)
function M.hasGps(p)
    local lo = tonumber(p.longitude)
    local la = tonumber(p.latitude)
    return lo and la and (lo ~= 0 or la ~= 0)
end
function M.getGpsHint(argTable)
    print("M.getGpsHint=" .. getTableString(argTable))
    local hintString = ""
    for k, v in ipairs(argTable) do
        for i = k + 1, #argTable do
            -- 同网络判定:仅当双方 ip 都有值且相等才算。服务端【没有下发 ip】时全是 nil,
            -- 原来 nil==nil 恒为真→进桌必弹"同一个网络",属误判。加非空判断后:没ip就不弹。
            if v.ip and v.ip ~= "" and v.ip == argTable[i].ip then
                return "有两个或者以上玩家存在同一个网络中。。。"
            elseif M.hasGps(v) and M.hasGps(argTable[i]) then
                -- 仅当双方都有有效经纬度才算距离,否则坐标 0/nil 会误判"距离<50米"
                local num = M.SetDistance(k, i, v, argTable[i])
                if num <= 50 then
                    hintString = "有2个玩家的距离小于50米"
                end
            end
        end
    end
    return hintString
end

function M.SetDistance(a, b, playerA, playerB, num)
    local index = tonumber(tostring(a) .. tostring(b))
    local tblA = {}
    local tblB = {}
    tblA.longitude = tonumber(playerA.longitude)
    tblA.latitude = tonumber(playerA.latitude)
    tblB.longitude = tonumber(playerB.longitude)
    tblB.latitude = tonumber(playerB.latitude)
    local distance = num
    if not (distance) then
        distance = M.CalculationDistance(tblA, tblB)
    end
    local _a
    num, _a = math.modf(distance * 10 / 10)
    return num
end

function M.CalculationDistance(start, tail)
    local d1 = 0.01745329251994329
    local d2 = start.longitude
    local d3 = start.latitude
    local d4 = tail.longitude
    local d5 = tail.latitude
    d2 = d2 * d1
    d3 = d3 * d1
    d4 = d4 * d1
    d5 = d5 * d1
    local d6 = math.sin(d2)
    local d7 = math.sin(d3)
    local d8 = math.cos(d2)
    local d9 = math.cos(d3)
    local d10 = math.sin(d4)
    local d11 = math.sin(d5)
    local d12 = math.cos(d4)
    local d13 = math.cos(d5)
    local arrayOfDouble1 = {}
    local arrayOfDouble2 = {}
    arrayOfDouble1[0] = (d9 * d8)
    arrayOfDouble1[1] = (d9 * d6)
    arrayOfDouble1[2] = (d7)

    arrayOfDouble2[0] = (d13 * d12)
    arrayOfDouble2[1] = (d13 * d10)
    arrayOfDouble2[2] = (d11)
    local d14 =
        math.sqrt(
        (arrayOfDouble1[0] - arrayOfDouble2[0]) * (arrayOfDouble1[0] - arrayOfDouble2[0]) +
            (arrayOfDouble1[1] - arrayOfDouble2[1]) * (arrayOfDouble1[1] - arrayOfDouble2[1]) +
            (arrayOfDouble1[2] - arrayOfDouble2[2]) * (arrayOfDouble1[2] - arrayOfDouble2[2])
    )
    return (math.asin(d14 / 2.0) * 12742001.579854401)
end
return M

local M = {}
local sendPoker  --别人打出的牌：例如：{[1]={401},3={403}}
local myPoker  --自己拥有的牌：例如：{[1]={401},3={403}}
local rule  --规则：例如{1,2,3}，1-硬管,2-三带二,3-四带二三,4-三带零一，5-四带零一
---打出的牌的一些关键{isOnePoker,firstPutPoker,key,type}
---isOnePoker-是不是只剩一张牌
---firstPutPoker-首出的牌是什么，例：{403}
---key-关键牌点数，例：{12}
---type-类型：1-单张，2-对子，3-顺子，4-连对，5-三带二，6-四带二，7-四带三，8-飞机，9-炸弹，10-三条，11-三带一，12-四带一
local sendPokerkey
local tipPokers
local tipIndex
---@param send table or nil 已出的牌
---@param my table 自己的牌
---@param isOnePoker boolean or nil 是不是只剩下一张牌了
---@param firstPutPoker number or
---@param pokerRule any
function M.newTip(send, my, isOnePoker, firstPutPoker, pokerRule)
    -- print("send=" .. GetTableString(send))
    -- print("my=" .. GetTableString(my))
    -- print("isOnePoker=" .. GetTableString(isOnePoker))
    -- print("firstPutPoker=" .. GetTableString(firstPutPoker))
    -- print("pokerRule=" .. GetTableString(pokerRule))
    M.init(send, my, isOnePoker, firstPutPoker, pokerRule) --初始化
    sendPokerkey.key, sendPokerkey.type = M.clickSendType(sendPoker) --获取对方出牌的牌型
    M.setTipPoker() --设置提示牌型
end
function M.length()
    local length = 0
    if tipPokers then
        length = #tipPokers
    end
    return length
end
-- 获取下一次提示
function M.getNextPokers()
    if tipPokers and tipIndex then
        tipIndex = tipIndex + 1
        if not (tipPokers[tipIndex]) then
            tipIndex = 1
        end
        return tipIndex, tipPokers[tipIndex]
    end
end
---@param send table or nil
---@param my table
---@param isOnePoker boolean
---@param firstPutPoker number
---@param pokerRule table
function M.init(send, my, isOnePoker, firstPutPoker, pokerRule)
    sendPoker = nil
    myPoker = nil
    rule = nil
    sendPokerkey = {}
    tipPokers = {}
    tipIndex = nil
    sendPoker = send
    if sendPoker then
        sendPoker = M.sort32(sendPoker)
    end
    myPoker = my
    if myPoker then
        myPoker = M.sort32(myPoker)
    end
    if isOnePoker then
        sendPokerkey.isOnePoker = true
    end
    if firstPutPoker then
        sendPokerkey.firstPutPoker = true
    end
    rule = pokerRule
end
--设置出牌类型,不对不完整的牌类型做判断,例如3带1/4带1/4带2,这些属于出完牌,进行提示没有意义
---@param pokers table 排序好的牌
---@return number or nil 关键牌
---@return number or nil 牌的类型
function M.clickSendType(pokers)
    if not (pokers) then
        return nil, nil
    end
    local sptc = 0 --不同点数的总数量
    local spc = 0 --牌的总数量
    local kp  -- 关键牌
    local kpc = 0 --关键牌的数量
    for k, v in pairs(pokers) do
        sptc = sptc + 1
        local kpct = 0
        for k2, v2 in pairs(v) do
            spc = spc + 1
            kpct = kpct + 1
            if kpct > kpc then
                kpc = kpct
                kp = k
            elseif kpct == kpc and kp and M.Gt(k, kp) then
                kp = k
            end
        end
    end
    local ptype = 13
    if spc == 1 then
        ptype = 1
    elseif spc == 2 then
        ptype = 2
    elseif spc == 4 and kpc == 3 then
        ptype = 11
    elseif spc == 5 and kpc == 3 then
        ptype = 5
    elseif spc == 5 and kpc == 4 then
        ptype = 12
    elseif spc == 6 and kpc == 4 then
        ptype = 6
    elseif spc == 7 and kpc == 4 then
        ptype = 7
    elseif spc == 4 and kpc == 4 then
        ptype = 9
    elseif spc >= 5 and spc == sptc then
        ptype = 3
    elseif spc >= 4 and kpc == 2 and sptc * 2 == spc then
        ptype = 4
    elseif spc >= 10 and kpc == 3 then
        ptype = 8
    else
        print("<color=#66ccff>未知牌型：</color>" .. GetTableString(sendPoker))
    end
    return kp, ptype
end
--设置提示的牌
function M.setTipPoker()
    local tp = {}
    --出牌之后的提示
    if sendPoker and M.sizeofT(sendPoker) > 0 then
        tipPokers = {}
        tipIndex = 0
        local k = "getMyType" .. sendPokerkey.type
        if M[k] then
            tp[sendPokerkey.type] = M[k](myPoker)
        end
        local mpn = M.sizeofT(myPoker)
        if sendPokerkey.type == 5 then
            if mpn == 3 then
                tp[10] = M.getMyType10(myPoker)
            elseif mpn == 4 then
                tp[11] = M.getMyType11(myPoker)
            end
        elseif sendPokerkey.type == 6 then
            if mpn == 5 then
                tp[12] = M.getMyType12(myPoker)
            end
        elseif sendPokerkey.type == 7 then
            if mpn == 6 then
                tp[6] = M.getMyType6(myPoker)
            elseif mpn == 5 then
                tp[12] = M.getMyType12(myPoker)
            end
        end
        if sendPokerkey.type ~= 9 then
            tp[9] = M.getMyType9(myPoker)
        end
        local spc = M.sizeofT(sendPoker)
        local tipPokers2 = {}
        for k1, v1 in pairs(tp) do
            if k1 ~= 9 then
                for k2, v2 in pairs(v1) do
                    if sendPokerkey.type == 3 or sendPokerkey.type == 4 then
                        if k2 == spc then
                            for k3, v3 in pairs(v2) do
                                table.insert(tipPokers2, v3)
                            end
                        end
                    else
                        for k3, v3 in pairs(v2) do
                            table.insert(tipPokers2, v3)
                        end
                    end
                end
            end
        end
        for k1, v1 in pairs(tipPokers2) do
            local pk, _ = M.clickSendType(M.sort32(v1))
            if M.Gt(pk, sendPokerkey.key) then
                if sendPokerkey.type == 1 and sendPokerkey.isOnePoker then
                    local flag = true
                    for k2, v2 in pairs(myPoker) do
                        if M.Gt(k2, pk) then
                            flag = false
                        end
                    end
                    if flag then
                        table.insert(tipPokers, v1)
                    end
                else
                    table.insert(tipPokers, v1)
                end
            end
        end
        if tp[9] then
            for k1, v1 in pairs(tp[9]) do
                for k2, v2 in pairs(v1) do
                    if sendPokerkey.type ~= 9 or M.Gt(v2[1], sendPokerkey.key) then
                        table.insert(tipPokers, v2)
                    end
                end
            end
        end
    else
        -- 首出/自由出(没有上家牌要压):列出所有可出的组合,供"提示"循环。
        -- 顺序:单张→对子→顺子→连对→三带二→飞机→炸弹。
        tipPokers = {}
        tipIndex = 0
        local freeTypes = {1, 2, 3, 4, 5, 8, 9}
        for _, ty in ipairs(freeTypes) do
            local fn = M["getMyType" .. ty]
            if fn then
                local rr = fn(myPoker)
                if rr then
                    if ty == 1 and sendPokerkey.isOnePoker then
                        -- 报警(对家剩1张)时,首出单张只允许最大的那张(从大打到小)
                        local maxSingle, maxKey
                        for k2, v2 in pairs(rr) do
                            for k3, v3 in pairs(v2) do
                                local pk = M.clickSendType(M.sort32(v3))
                                if maxKey == nil or M.Gt(pk, maxKey) then
                                    maxKey, maxSingle = pk, v3
                                end
                            end
                        end
                        if maxSingle then
                            table.insert(tipPokers, maxSingle)
                        end
                    else
                        for k2, v2 in pairs(rr) do
                            for k3, v3 in pairs(v2) do
                                table.insert(tipPokers, v3)
                            end
                        end
                    end
                end
            end
        end
    end
end
---@param pokers table 牌，例如{401，211}
---@return table 牌，例如{[1]={401},3={403}}
function M.sort32(pokers)
    local pokers2 = {}
    for k, v in pairs(pokers) do
        local k2 = v % 100
        if pokers2[k2] then
            table.insert(pokers2[k2], v)
        else
            pokers2[k2] = {v}
        end
    end
    return pokers2
end
---牌的点数比较
---@param a number
---@param b number
---@return boolean a > b
function M.Gt(a, b)
    a = a % 100
    b = b % 100
    a = a - 2
    b = b - 2
    if a <= 0 then
        a = a + 13
    end
    if b <= 0 then
        b = b + 13
    end
    return a > b
end
---牌的点数比较
---@param a number
---@param b number
---@return boolean a >= b
function M.GtE(a, b)
    a = a % 100
    b = b % 100
    a = a - 2
    b = b - 2
    if a <= 0 then
        a = a + 13
    end
    if b <= 0 then
        b = b + 13
    end
    return a >= b
end
-- 迭代器
local function ppairs(t)
    local a = {}
    for n in pairs(t) do
        a[#a + 1] = n
    end
    table.sort(a)
    local i = 0
    return function()
        i = i + 1
        return a[i], t[a[i]]
    end
end
-- 排序
function M.sortMToL(pokers)
    local pokers2 = {}
    for k, v in pairs(pokers) do
        local key = v % 100
        if pokers2[key] == nil then
            pokers2[key] = {}
        end
        table.insert(pokers2[key], v)
    end
    return pokers2
end
-- 牌1比牌2大,是则返回true,反之返回false,一样大返回nil
function M.AGtB(a, b)
    local al = M.add(a % 100, 0)
    local bl = M.add(b % 100, 0)
    if al <= 2 and bl > 2 then
        return true
    end
    if al > 2 and bl <= 2 then
        return false
    end
    if al > bl then
        return true
    end
    if al < bl then
        return false
    end
    if al == bl then
        return nil
    end
end
-- 牌的数值加法,1-13的加减
function M.add(a, b)
    local c = (a + b) % 13
    if c == 0 then
        c = 13
    end
    return c
end
-- 表大小
function M.sizeof(tbl)
    local size = 0
    if type(tbl) == "table" then
        for k, v in pairs(tbl) do
            size = size + 1
        end
    end
    return size
end
-- 牌数
function M.sizeofT(tbl)
    local size = 0
    if type(tbl) == "table" then
        for k, v in pairs(tbl) do
            size = size + M.sizeofT(v)
        end
    else
        size = size + 1
    end
    return size
end
--表中存在该值
function M.have(tbl, num)
    for k, v in pairs(tbl) do
        if v == num then
            return true
        end
    end
    return false
end
function M.getPokerIndex()
    return {3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 1, 2}
end
-- 所有单张组合
function M.getMyType1(poker)
    local type = {[1] = {}}
    local indexs = M.getPokerIndex()
    for k, v in ppairs(indexs) do
        if poker[v] then
            table.insert(type[1], {poker[v][1]})
        end
    end
    return type
end
-- 所有对子的组合
function M.getMyType2(poker)
    local type = {[2] = {}}
    local indexs = M.getPokerIndex()
    for k, v in ppairs(indexs) do
        if poker[v] and #poker[v] >= 2 then
            table.insert(type[2], {poker[v][1], poker[v][2]})
        end
    end
    if #type[2] > 0 then
        return type
    else
        return {}
    end
end
-- 所有顺子的组合
function M.getMyType3(poker)
    local type = {}
    local lList = {}
    local fIndex = 0
    for k, v in ppairs(poker) do
        if k ~= 2 and k ~= 1 then
            if fIndex == 0 then
                fIndex = k
                lList[fIndex] = 1
            elseif lList[fIndex] + fIndex == k then
                lList[fIndex] = lList[fIndex] + 1
                if k == 13 and poker[1] then
                    lList[fIndex] = lList[fIndex] + 1
                end
            else
                fIndex = k
                lList[fIndex] = 1
            end
        end
    end
    for k, v in ppairs(lList) do
        for i = 5, v do
            if not (type[i]) then
                type[i] = {}
            end
            for j = k, v - i + k do
                local tbl = {}
                for l = j, j + i - 1 do
                    local m = M.add(l, 0)
                    table.insert(tbl, poker[m][1])
                end
                table.insert(type[i], tbl)
            end
        end
    end
    return type
end
-- 所有连对的组合
function M.getMyType4(poker)
    local type = {}
    local lList = {}
    local fIndex = 0
    for k, v in ppairs(poker) do
        if k ~= 2 and k ~= 1 then
            if #v >= 2 then
                if fIndex == 0 then
                    fIndex = k
                    lList[fIndex] = 1
                elseif lList[fIndex] + fIndex == k then
                    lList[fIndex] = lList[fIndex] + 1
                    if k == 13 and poker[1] then
                        lList[fIndex] = lList[fIndex] + 1
                    end
                else
                    fIndex = k
                    lList[fIndex] = 1
                end
            else
                fIndex = 0
            end
        end
    end
    for k, v in ppairs(lList) do
        for i = 2, v do
            local typeIndex = i * 2
            if not (type[typeIndex]) then
                type[typeIndex] = {}
            end
            for j = k, v - i + k do
                local tbl = {}
                for l = j, j + i - 1 do
                    local m = M.add(l, 0)
                    table.insert(tbl, poker[m][1])
                    table.insert(tbl, poker[m][2])
                end
                table.insert(type[typeIndex], tbl)
            end
        end
    end
    return type
end
-- 所有3带2的组合
function M.getMyType5(poker)
    local type = {[5] = {}}
    local p3 = {}
    for k, v in ppairs(poker) do
        if #v >= 3 and k > 2 then
            table.insert(p3, {[k] = {v[1], v[2], v[3]}})
        end
    end
    for k, v in ppairs(poker) do
        if #v >= 3 and k <= 2 then
            table.insert(p3, {[k] = {v[1], v[2], v[3]}})
        end
    end
    for k, v in ppairs(p3) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(poker) do
                if k3 ~= k2 and k3 > 2 then
                    for k4, v4 in ppairs(poker) do
                        if k4 > 2 and k4 ~= k2 and M.AGtB(k4, k3) then
                            table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v4[1]})
                        end
                    end
                    for k4, v4 in ppairs(poker) do
                        if k4 <= 2 and k4 ~= k2 then
                            table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v4[1]})
                        end
                    end
                    if #v3 >= 2 then
                        table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v3[2]})
                    end
                end
            end
            for k3, v3 in ppairs(poker) do
                if k3 ~= k2 and k3 < 2 then
                    for k4, v4 in ppairs(poker) do
                        if k4 ~= k2 and M.AGtB(k4, k3) then
                            table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v4[1]})
                        end
                    end
                    if #v3 >= 2 then
                        table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v3[2]})
                    end
                end
            end
        end
    end
    if #type[5] > 0 then
        return type
    else
        return {}
    end
end
--所有4带2的组合
function M.getMyType6(poker)
    local type = {[6] = {}}
    local p4 = {}
    for k, v in ppairs(poker) do
        if #v == 4 and k > 2 then
            table.insert(p4, {[k] = {v[1], v[2], v[3], v[4]}})
        end
    end
    for k, v in ppairs(poker) do
        if #v == 4 and k <= 2 then
            table.insert(p4, {[k] = {v[1], v[2], v[3], v[4]}})
        end
    end
    for k, v in ppairs(p4) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(poker) do
                if k3 ~= k2 and k3 > 2 then
                    for k4, v4 in ppairs(poker) do
                        if k4 > 2 and k4 ~= k2 and M.AGtB(k4, k3) then
                            table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v4[1]})
                        end
                    end
                    for k4, v4 in ppairs(poker) do
                        if k4 <= 2 and k4 ~= k2 then
                            table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v4[1]})
                        end
                    end
                    if #v3 >= 2 then
                        table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v3[2]})
                    end
                end
            end
            for k3, v3 in ppairs(poker) do
                if k3 ~= k2 and k3 < 2 then
                    for k4, v4 in ppairs(poker) do
                        if k4 ~= k2 and M.AGtB(k4, k3) then
                            table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v4[1]})
                        end
                    end
                    if #v3 >= 2 then
                        table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v3[2]})
                    end
                end
            end
        end
    end
end
--所有4带3的组合
function M.getMyType7(poker)
    local type = {[7] = {}}
    local p4 = {}
    for k, v in ppairs(poker) do
        if #v == 4 and k > 2 then
            table.insert(p4, {[k] = {v[1], v[2], v[3], v[4]}})
        end
    end
    for k, v in ppairs(poker) do
        if #v == 4 and k <= 2 then
            table.insert(p4, {[k] = {v[1], v[2], v[3], v[4]}})
        end
    end
    for k, v in ppairs(p4) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(poker) do
                if k3 ~= k2 and k3 > 2 then
                    for k4, v4 in ppairs(poker) do
                        if k4 ~= k2 and k4 > 2 then
                            if M.AGtB(k4, k3) then
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            elseif #v4 >= 2 and k4 == k3 then
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            end
                        end
                    end
                    for k4, v4 in ppairs(poker) do
                        if k4 ~= k2 and k4 <= 2 then
                            if M.AGtB(k4, k3) then
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            elseif #v4 >= 2 and k4 == k3 then
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
            for k3, v3 in ppairs(poker) do
                if k3 ~= k2 and k3 <= 2 then
                    for k4, v4 in ppairs(poker) do
                        if k4 ~= k2 and k4 > 2 then
                            if M.AGtB(k4, k3) then
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            elseif #v4 >= 2 and k4 == k3 then
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            end
                        end
                    end
                    for k4, v4 in ppairs(poker) do
                        if k4 ~= k2 and k4 <= 2 then
                            if M.AGtB(k4, k3) then
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            elseif #v4 >= 2 and k4 == k3 then
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if M.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if #type[7] > 0 then
        return type
    else
        return {}
    end
end
--所有3带2飞机的组合
function M.getMyType8(poker)
    local type = {[10] = {}}
    local linkTab = {}
    local linkNum = 0
    local lastIndex
    for k, v in ppairs(poker) do
        if #v >= 3 then
            if lastIndex == nil then
                lastIndex = k
                linkNum = 1
            elseif M.add(lastIndex, 1) == k then
                lastIndex = k
                linkTab[M.add(k, -1)] = 2
            else
                lastIndex = nil
            end
        end
    end
    if lastIndex == 13 and poker[1] ~= nil and #poker[1] >= 3 then
        linkTab[13] = 2
    end
    if linkNum >= 2 then
        linkTab[M.add(M.add(lastIndex, -linkNum), 1)] = linkNum
    end
    local typeT2 = {}
    for k, v in ppairs(linkTab) do
        local typeLT = {}
        local k1 = M.add(k, 1)
        for k2, v2 in ppairs(poker) do
            if k2 ~= k and k2 ~= M.add(k, 1) then
                for k3, v3 in ppairs(poker) do
                    if k3 ~= k and k3 ~= k1 and k3 >= k2 and (#v3 >= 2 or k3 > k2) then
                        for k4, v4 in ppairs(poker) do
                            if k4 ~= k and k4 ~= k1 and k4 >= k3 and (#v4 >= 2 and k4 > k2 or k4 > k3) then
                                for k5, v5 in ppairs(poker) do
                                    if k5 ~= k and k5 ~= k1 and k5 >= k4 and (#v5 >= 2 and k5 > k3 or k5 > k4) then
                                        local p1 = poker[k]
                                        local p2 = poker[k + 1]
                                        local typeL = {p1[1], p1[2], p1[3], p2[1], p2[2], p2[3], v2[1]}
                                        if k3 == k2 then
                                            typeL[8] = v2[2]
                                        else
                                            typeL[8] = v3[1]
                                        end
                                        if k4 == k3 then
                                            typeL[9] = v3[2]
                                        else
                                            typeL[9] = v4[1]
                                        end
                                        if k5 == k4 then
                                            typeL[10] = v4[2]
                                        else
                                            typeL[10] = v5[1]
                                        end
                                        local lk = k2
                                        if M.AGtB(k3, lk) then
                                            lk = k3
                                        end
                                        if M.AGtB(k4, lk) then
                                            lk = k4
                                        end
                                        if M.AGtB(k5, lk) then
                                            lk = k5
                                        end
                                        if lk == 1 then
                                            lk = 14
                                        elseif lk == 2 then
                                            lk = 15
                                        end
                                        typeLT[lk] = typeL
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        local i = k
        if k == 1 then
            i = 14
        end
        typeT2[i] = typeLT
    end
    for k, v in ppairs(typeT2) do
        for k2, v2 in ppairs(v) do
            table.insert(type[10], v2)
        end
    end
    if #type[10] > 0 then
        return type
    else
        return {}
    end
end
--所有炸弹的组合
function M.getMyType9(poker)
    local type = {[4] = {}}
    for k, v in ppairs(poker) do
        if #v >= 4 and k > 2 then
            table.insert(type[4], {v[1], v[2], v[3], v[4]})
        end
    end
    if poker[1] and #poker[1] >= 4 then
        table.insert(type[4], {poker[1][1], poker[1][2], poker[1][3], poker[1][4]})
    end
    if #type[4] > 0 then
        return type
    else
        return {}
    end
end
-- 所有3条的组合
function M.getMyType10(poker)
    local type = {[3] = {}}
    for k, v in ppairs(poker) do
        if #v >= 3 and k > 2 then
            table.insert(type[3], {v[1], v[2], v[3]})
        end
    end
    for k, v in ppairs(poker) do
        if #v >= 3 and k <= 2 then
            table.insert(type[3], {v[1], v[2], v[3]})
        end
    end
    if #type[3] > 0 then
        return type
    else
        return {}
    end
end
-- 所有3带1的组合
function M.getMyType11(poker)
    local type = {[4] = {}}
    local p3 = {}
    for k, v in ppairs(poker) do
        if #v >= 3 and k > 2 then
            table.insert(p3, {[k] = {v[1], v[2], v[3]}})
        end
    end
    for k, v in ppairs(poker) do
        if #v >= 3 and k <= 2 then
            table.insert(p3, {[k] = {v[1], v[2], v[3]}})
        end
    end
    for k, v in ppairs(p3) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(poker) do
                if k3 ~= k2 and k3 > 2 then
                    table.insert(type[4], {v2[1], v2[2], v2[3], v3[1]})
                end
            end
            for k3, v3 in ppairs(poker) do
                if k3 ~= k2 and k3 < 2 then
                    table.insert(type[4], {v2[1], v2[2], v2[3], v3[1]})
                end
            end
        end
    end
    if #type[4] > 0 then
        return type
    else
        return {}
    end
end
--所有4带1的组合
function M.getMyType12(poker)
    local type = {[5] = {}}
    local p4 = {}
    for k, v in ppairs(poker) do
        if #v == 4 and k > 2 then
            table.insert(p4, {[k] = {v[1], v[2], v[3], v[4]}})
        end
    end
    for k, v in ppairs(poker) do
        if #v == 4 and k <= 2 then
            table.insert(p4, {[k] = {v[1], v[2], v[3], v[4]}})
        end
    end
    for k, v in ppairs(p4) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(poker) do
                if k3 ~= k2 and k3 > 2 then
                    table.insert(type[5], {v2[1], v2[2], v2[3], v2[4], v3[1]})
                end
            end
            for k3, v3 in ppairs(poker) do
                if k3 ~= k2 and k3 < 2 then
                    table.insert(type[5], {v2[1], v2[2], v2[3], v2[4], v3[1]})
                end
            end
        end
    end
    if #type[5] > 0 then
        return type
    else
        return {}
    end
end
-- 测试
--table 输出日志
--table 转代码字符串
function GetTableString(table, tabCount)
    if nil == table then
        return "nil"
    end
    tabCount = tabCount or 0
    local tab = "    "
    local tabs = ""
    for i = 1, tabCount do
        tabs = tabs .. tab
    end
    local luaTableStr = ""
    if type(table) == "table" then
        luaTableStr = luaTableStr .. "\n" .. tabs .. "{\n"
        for k, v in pairs(table) do
            if type(k) == "number" then
                if type(v) == "boolean" then
                    if v then
                        luaTableStr = luaTableStr .. tabs .. tab .. "[" .. k .. "]" .. " = true,\n"
                    else
                        luaTableStr = luaTableStr .. tabs .. tab .. "[" .. k .. "]" .. " = false,\n"
                    end
                elseif type(v) == "number" then
                    luaTableStr = luaTableStr .. tabs .. tab .. "[" .. k .. "]" .. " = " .. v .. ",\n"
                elseif type(v) == "string" then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. "[%d] = '%s',\n", k, v)
                elseif type(v) == "table" then
                    luaTableStr =
                        luaTableStr .. string.format(tabs .. tab .. "[%d] = %s,\n", k, GetTableString(v, tabCount + 1))
                elseif type(v) == "userdata" then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. "[%d] = %s,\n", k, tostring(v))
                elseif type(v) == "function" then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. "[%d] = '[%s]',\n", k, type(v))
                end
            elseif type(k) == "string" then
                if type(v) == "boolean" then
                    if v then
                        luaTableStr = luaTableStr .. tabs .. tab .. '["' .. k .. '"]' .. " = true,\n"
                    else
                        luaTableStr = luaTableStr .. tabs .. tab .. '["' .. k .. '"]' .. " = false,\n"
                    end
                elseif type(v) == "number" then
                    luaTableStr = luaTableStr .. tabs .. tab .. '["' .. k .. '"]' .. " = " .. v .. ",\n"
                elseif type(v) == "string" then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '["%s"] = \'%s\',\n', k, v)
                elseif type(v) == "table" then
                    luaTableStr =
                        luaTableStr ..
                        string.format(tabs .. tab .. '["%s"] = %s,\n', k, GetTableString(v, tabCount + 1))
                elseif type(v) == "userdata" then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '["%s"] = %s,\n', k, tostring(v))
                elseif type(v) == "function" then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '["%s"] = \'[%s]\',\n', k, type(v))
                end
            end
        end
        luaTableStr = luaTableStr .. tabs .. "}"
    end
    return luaTableStr
end
-- 测试
function M.test()
    -- local p1 = {410, 402, 403, 404, 405, 406, 207, 208, 209, 211, 312, 301, 313}
    -- local p1 = {401, 301, 402, 302, 403, 303, 404, 304, 405, 305, 407, 313, 413}
    -- local p1 = {202, 203, 402, 302, 403, 102, 104, 304, 405, 209, 404, 303, 103}
    -- local p1 = {202, 203, 402, 302}
    -- local p1 = {101, 201, 301, 302, 402, 102, 204, 304, 404, 106, 208, 307, 412}
    -- local p1 = {201, 313, 110, 209, 309, 108, 408, 107, 106, 404, 103, 203, 303}
    local p1 = {209,309,409,103,203}
    local p2 = {
        208,201,405,301,408,106,210,213,407,403,313,102,205,212,305,105
    }
    M.newTip(p1, p2, true, nil, {1, 2, 3, 4, 5})
    print("pk = " .. GetTableString(tipPokers))
    for i = 0, 10 do
        local aa, bb = M.getNextPokers()
        print(aa, GetTableString(bb))
    end
end
-- M.test()
return M

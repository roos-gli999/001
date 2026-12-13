-- 生死堵牌的提示
-- 花色1-4表示黑桃-方片
-- 数值1-13表示A-K
-- 牌值 数值 + 花色 * 100
--[==[
3带对不能打3带2
有K和3的顺子或者连对不能有A2
3或4张牌时能打3带一对
--]==]
local M = {}
local this = M
local sendPoker  --已出的牌(没有则表示自己出)
local myPoker  --自己的牌
local nextTipPokerIndex  --下个提示牌的组合的下标
--已出的牌的类型
--[前生死堵]正常类型:1-单张,2-对子,3-顺子,4-连对,5-3条,6-3带2,7-3带对,8-炸弹,9-4带3,10-飞机(3条),11-飞机(3带2*2)
--正常类型：1-单张,2-对子,3-顺子,4-连对,5-三带二,6-飞机,7四带二,8-四带三,9-炸弹
--特殊牌型：10-三带一,11-四带1
--[前生死堵]特殊类型:12-3带1,13-4带1或2,14-不完整飞机3带2,15-不完整飞机4带3,16-最大的单张
local sendType
local sendKeyPoker  --已出的牌的关键牌的值
local sendLength  --已出牌的多少
local tipPoker  --提示牌的所有组合
local sendHaveOnePoker  --当局有人只有一张牌
local firstPut  --首出牌型

-- 新的提示
function M.newTip(send, my, isOnePoker, firstPutPoker)
    this.init()
    local co2 =
        coroutine.create(
        function()
            if send and #send > 0 then
                sendLength = #send
                sendPoker = this.sortMToL(send)
                this.setType(sendLength) --获取类型
                sendKeyPoker = this.getkey(sendPoker, sendType) --获取关键牌
            end
            firstPut = firstPutPoker
            myPoker = this.sortMToL(my)
            if nil ~= isOnePoker then
                sendHaveOnePoker = isOnePoker --只有一张牌
            end
            this.setTipPoker()
        end
    )
    coroutine.resume(co2)
end
--是否能出牌
function M.canPut()
    return #tipPoker > 0
end
--出的牌
function M.getNextPokers()
    if nextTipPokerIndex == nil then
        nextTipPokerIndex = 1
    else
        nextTipPokerIndex = nextTipPokerIndex + 1
        if #tipPoker < nextTipPokerIndex then
            nextTipPokerIndex = 1
        end
    end
    return nextTipPokerIndex, tipPoker[nextTipPokerIndex] or {}
end
-- 初始化
function M.init()
    sendPoker = nil
    myPoker = nil
    nextTipPokerIndex = nil
    sendType = nil
    sendKeyPoker = nil
    tipPoker = {}
    sendHaveOnePoker = nil
    sendLength = 0
    firstPut = nil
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
    local al = this.add(a % 100, 0)
    local bl = this.add(b % 100, 0)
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
function M.AGtOEB(a, b)
    return a == b or this.AGtB(a, b)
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
--设置出牌类型,不对不完整的牌类型做判断,例如3带1/4带1/4带2,这些属于出完牌,进行提示没有意义
function M.setType(sendPokerCount)
    local scount = this.sizeof(sendPoker)
    if sendPokerCount == 1 then
        sendType = 1
    elseif sendPokerCount == 2 then
        sendType = 2
    elseif sendPokerCount == 3 then
        if sendPoker == 1 then
            sendType = 5
        else
            sendType = 3
        end
    elseif sendPokerCount == 4 then
        if scount == 1 then
            sendType = 8
        elseif scount == 2 then
            sendType = 4
        else
            sendType = 3
        end
    elseif sendPokerCount == 5 then
        if scount == 2 then
            sendType = 7
        elseif scount == 3 then
            sendType = 6
        else
            sendType = 3
        end
    elseif sendPokerCount == 7 then
        if scount <= 4 then
            sendType = 9
        end
    elseif sendPokerCount == scount then
        sendType = 3
    elseif sendPokerCount / 2 == scount then
        sendType = 4
        for k, v in pairs(sendPoker) do
            if #v ~= 2 then
                sendType = 12
                break
            end
        end
    elseif sendPokerCount == 6 then
        sendType = 10
    elseif sendPokerCount == 9 then
        sendType = 10
    else
        sendType = 11
    end
end
-- 获取关键牌
function M.getkey(poker, type)
    if poker == nil then
        poker = sendPoker
    end
    local key = nil
    if type == 1 or type == 2 or type == 5 or type == 8 then
        for k, v in ppairs(poker) do
            key = k
        end
    elseif type == 3 or type == 4 then
        for k, v in ppairs(poker) do
            if key == nil then
                key = k
            elseif this.add(key, 1) == k then
                key = k
            else
                break
            end
        end
    elseif type == 6 or type == 7 then
        for k, v in ppairs(poker) do
            if #v == 3 then
                key = k
            end
        end
    elseif type == 9 then
        for k, v in ppairs(poker) do
            if #v == 4 then
                key = k
            end
        end
    elseif type == 10 or type == 11 then
        for k, v in ppairs(poker) do
            if #v == 3 then
                if key == nil then
                    key = k
                elseif this.add(key, 1) == k then
                    key = k
                else
                    break
                end
            end
        end
    end
    return key
end
-- 获取所有提示的组合
function M.setTipPoker()
    if sendPoker == nil then -- 自己出的所有组合
        if sendHaveOnePoker then
            this.setTipPoker1() -- 有单张
        else
            this.setTipPoker2() --无单张
        end
    else -- 别人出的所有组合
        if sendHaveOnePoker then
            this.setTipPoker3() -- 有单张
        else
            this.setTipPoker4() -- 无单张
        end
    end
end
-- 自己出的所有组合,有单张
function M.setTipPoker1()
    local type = {}
    type[2] = this.getMyType2()
    type[3] = this.getMyType3()
    type[4] = this.getMyType4()
    type[5] = this.getMyType5()
    type[6] = this.getMyType6()
    type[7] = this.getMyType7()
    type[8] = this.getMyType8()
    type[9] = this.getMyType9()
    type[10] = this.getMyType10()
    type[11] = this.getMyType11()
    type[12] = this.getMyType12()
    type[13] = this.getMyType13()
    type[14] = this.getMyType14()
    type[15] = this.getMyType15()
    type[16] = this.getMyType16()
    --进行张数排序,从张数多到少
    tipPoker = {}
    for i = 13, 1, -1 do
        for k, v in ppairs(type) do
            for k2, v2 in ppairs(v) do
                if k2 == i then
                    for k3, v3 in ppairs(v2) do
                        table.insert(tipPoker, v3)
                    end
                end
            end
        end
    end
end
-- 自己出的所有组合
function M.setTipPoker2()
    local type = {}
    type[1] = this.getMyType1()
    type[2] = this.getMyType2()
    type[3] = this.getMyType3()
    type[4] = this.getMyType4()
    type[5] = this.getMyType5()
    type[6] = this.getMyType6()
    type[7] = this.getMyType7()
    type[8] = this.getMyType8()
    type[9] = this.getMyType9()
    type[10] = this.getMyType10()
    type[11] = this.getMyType11()
    type[12] = this.getMyType12()
    type[13] = this.getMyType13()
    type[14] = this.getMyType14()
    type[15] = this.getMyType15()
    tipPoker = {}
    for k, v in ppairs(type) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(v2) do
                if firstPut then
                    for k4, v4 in ppairs(v3) do
                        if firstPut == v4 then
                            table.insert(tipPoker, v3)
                            break
                        end
                    end
                else
                    table.insert(tipPoker, v3)
                end
            end
        end
    end
end
-- 别人出的所有组合,有单张
function M.setTipPoker3()
    local type = {}
    if sendType == 1 then
        type[16] = this.getMyType16()
    elseif sendType == 2 then
        type[2] = this.getMyType2()
    elseif sendType == 3 then
        type[3] = this.getMyType3()
    elseif sendType == 4 then
        type[4] = this.getMyType4()
    elseif sendType == 5 then
        type[5] = this.getMyType5()
    elseif sendType == 6 or sendType == 7 then
        -- 三带二很灵活:带单(6)/带对(7)算同一种,互相都能压(只比三张点数)。
        -- 不论对家出的是带单还是带对,都把"带单+带对"两种组合一起作为可压提示。
        type[6] = this.getMyType6()
        type[7] = this.getMyType7()
        type[12] = this.getMyType12()
        type[14] = this.getMyType14()
        if #myPoker == 1 then
            for k, v in ppairs(myPoker) do
                if #v == 3 then
                    type[5] = this.getMyType5()
                end
            end
        end
    elseif sendType == 9 then
        type[9] = this.getMyType9()
        type[13] = this.getMyType13()
    elseif sendType == 10 then
        type[10] = this.getMyType10()
    elseif sendType == 11 then
        type[11] = this.getMyType11()
        type[15] = this.getMyType15()
    end
    type[8] = this.getMyType8()
    for k, v in ppairs(type) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(v2) do
                if k == 8 and sendType ~= 8 then
                    table.insert(tipPoker, v3)
                elseif this.AGtB(this.getkey(this.sortMToL(v3), sendType), sendKeyPoker) then
                    table.insert(tipPoker, v3)
                end
            end
        end
    end
end
-- 别人出的所有组合
function M.setTipPoker4()
    local type = {}
    if sendType == 1 then
        type[1] = this.getMyType1()
    elseif sendType == 2 then
        type[2] = this.getMyType2()
    elseif sendType == 3 then
        type[3] = this.getMyType3()
    elseif sendType == 4 then
        type[4] = this.getMyType4()
    elseif sendType == 5 then
        type[5] = this.getMyType5()
    elseif sendType == 6 or sendType == 7 then
        -- 三带二很灵活:带单(6)/带对(7)算同一种,互相都能压(只比三张点数)。
        -- 不论对家出的是带单还是带对,都把"带单+带对"两种组合一起作为可压提示。
        type[6] = this.getMyType6()
        type[7] = this.getMyType7()
        type[12] = this.getMyType12()
        type[14] = this.getMyType14()
        if #myPoker == 1 then
            for k, v in ppairs(myPoker) do
                if #v == 3 then
                    type[5] = this.getMyType5()
                end
            end
        end
    elseif sendType == 9 then
        type[9] = this.getMyType9()
        type[13] = this.getMyType13()
    elseif sendType == 10 then
        type[10] = this.getMyType10()
    elseif sendType == 11 then
        type[11] = this.getMyType11()
        type[15] = this.getMyType15()
    end
    type[8] = this.getMyType8()
    for k, v in ppairs(type) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(v2) do
                if k == 8 and sendType ~= 8 then
                    table.insert(tipPoker, v3)
                elseif this.AGtB(this.getkey(this.sortMToL(v3), sendType), sendKeyPoker) and k2 == sendLength then
                    table.insert(tipPoker, v3)
                end
            end
        end
    end
end
function M.getPokerIndex()
    return {3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 1, 2}
end
-- 所有单张组合
function M.getMyType1()
    local type = {[1] = {}}
    local indexs = this.getPokerIndex()
    -- 优化:优先推荐"孤张"(该点数只有1张),避免拆对/拆三条。
    -- 孤张在前、对/三条里的单张在后,各自仍从小到大(getPokerIndex 已是 3..K,A,2 升序)。
    local lone = {}
    local rest = {}
    for k, v in ppairs(indexs) do
        if myPoker[v] then
            if #myPoker[v] == 1 then
                table.insert(lone, {myPoker[v][1]})
            else
                table.insert(rest, {myPoker[v][1]})
            end
        end
    end
    for k, v in ipairs(lone) do
        table.insert(type[1], v)
    end
    for k, v in ipairs(rest) do
        table.insert(type[1], v)
    end
    return type
end
-- 所有对子的组合
function M.getMyType2()
    local type = {[2] = {}}
    local indexs = this.getPokerIndex()
    for k, v in ppairs(indexs) do
        if myPoker[v] and #myPoker[v] >= 2 then
            table.insert(type[2], {myPoker[v][1], myPoker[v][2]})
        end
    end
    if #type[2] > 0 then
        return type
    else
        return {}
    end
end
-- 所有顺子的组合
function M.getMyType3()
    local type = {}
    local linkTab = {}
    local linkNum = 0
    local lastIndex
    for i = 1, 2 do
        for k, v in ppairs(myPoker) do
            if i == 2 and k == 13 then
                break
            end
            if k ~= 2 then -- 玩法:2永不入顺(跳过2,相当于序列断点);A因此也只能接在K后(高),不会形成A2低顺
            if lastIndex == nil then
                if i == 2 and k > 2 then
                    break
                end
                lastIndex = k
                linkNum = 1
            elseif this.add(lastIndex, 1) == k then
                linkNum = linkNum + 1
                lastIndex = k
            else
                if linkNum >= 5 then -- 顺子最少5张
                    linkTab[this.add(this.add(lastIndex, -linkNum), 1)] = linkNum
                end
                linkNum = 1
                lastIndex = k
                if i == 2 and k >= 3 then
                    break
                end
            end
            end -- if k ~= 2
        end
    end
    if linkNum >= 5 then -- 顺子最少5张
        linkTab[this.add(this.add(lastIndex, -linkNum), 1)] = linkNum
    end
    for k, v in ppairs(linkTab) do
        for k2, v2 in ppairs(linkTab) do
            if this.add(k, v) == this.add(k2, v2) and v > v2 then
                table.remove(linkTab, k2)
            end
        end
    end
    for k, v in ppairs(linkTab) do
        for i = 5, v do -- 顺子最少5张
            local typeT = {}
            for j = 1, v - i + 1 do
                local xS = k + j - 1
                if not (xS <= 13 and xS + i > 16) then
                    local typeT2 = {}
                    for x = xS, xS + i - 1 do
                        table.insert(typeT2, myPoker[this.add(x, 0)][1])
                    end
                    typeT[this.add(xS, 0)] = typeT2
                end
            end
            if this.sizeof(typeT) > 0 then
                local typeT2 = {}
                for j = 1, this.sizeof(typeT) do
                    local minTypeTV
                    local minTypeTIndex
                    for k2, v2 in ppairs(typeT) do
                        if v ~= nil and (minTypeTV == nil or this.AGtB(minTypeTV, k2 + i - 1)) then
                            minTypeTV = k2 + i - 1
                            minTypeTIndex = k2
                        end
                    end
                    table.insert(typeT2, typeT[minTypeTIndex])
                    typeT[minTypeTIndex] = nil
                end
                if type[i] == nil then
                    type[i] = {}
                end
                for k2, v2 in ppairs(typeT2) do
                    table.insert(type[i], v2)
                end
            end
        end
    end
    return type
end
-- 所有连对的组合
function M.getMyType4()
    local type = {}
    local linkTab = {}
    local linkNum = 0
    local lastIndex
    for i = 1, 2 do
        for k, v in ppairs(myPoker) do
            if #v >= 2 and k ~= 2 then -- 玩法:2永不入连对(跳过2,相当于序列断点)
                if lastIndex == nil then
                    if i == 2 and k > 2 then
                        break
                    end
                    lastIndex = k
                    linkNum = 1
                elseif this.add(lastIndex, 1) == k then
                    linkNum = linkNum + 1
                    lastIndex = k
                else
                    if linkNum >= 2 then
                        linkTab[this.add(this.add(lastIndex, -linkNum), 1)] = linkNum
                    end
                    linkNum = 1
                    lastIndex = k
                    if i == 2 and k >= 3 then
                        break
                    end
                end
            end
        end
    end
    if linkNum >= 2 then
        linkTab[this.add(this.add(lastIndex, -linkNum), 1)] = linkNum
    end
    for k, v in ppairs(linkTab) do
        for k2, v2 in ppairs(linkTab) do
            if this.add(k, v) == this.add(k2, v2) and v > v2 then
                table.remove(linkTab, k2)
            end
        end
    end
    for k, v in ppairs(linkTab) do
        for i = 2, v do
            local typeT = {}
            for j = 1, v - i + 1 do
                local xS = k + j - 1
                if not (xS <= 13 and xS + i > 16) then
                    local typeT2 = {}
                    for x = xS, xS + i - 1 do
                        table.insert(typeT2, myPoker[this.add(x, 0)][1])
                        table.insert(typeT2, myPoker[this.add(x, 0)][2])
                    end
                    typeT[this.add(xS, 0)] = typeT2
                end
            end
            if this.sizeof(typeT) > 0 then
                local typeT2 = {}
                for j = 1, this.sizeof(typeT) do
                    local minTypeTV
                    local minTypeTIndex
                    for k2, v2 in ppairs(typeT) do
                        if v ~= nil and (minTypeTV == nil or this.AGtB(minTypeTV, k2 + i - 1)) then
                            minTypeTV = k2 + i - 1
                            minTypeTIndex = k2
                        end
                    end
                    table.insert(typeT2, typeT[minTypeTIndex])
                    typeT[minTypeTIndex] = nil
                end
                if type[i * 2] == nil then
                    type[i * 2] = {}
                end
                for k2, v2 in ppairs(typeT2) do
                    table.insert(type[i * 2], v2)
                end
            end
        end
    end
    return type
end
-- 所有3条的组合
function M.getMyType5()
    local type = {[3] = {}}
    for k, v in ppairs(myPoker) do
        if #v >= 3 and k > 2 then
            table.insert(type[3], {v[1], v[2], v[3]})
        end
    end
    for k, v in ppairs(myPoker) do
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
-- 所有3带2的组合
function M.getMyType6()
    local type = {[5] = {}}
    local p3 = {}
    for k, v in ppairs(myPoker) do
        if #v >= 3 and k > 2 then
            table.insert(p3, {[k] = {v[1], v[2], v[3]}})
        end
    end
    for k, v in ppairs(myPoker) do
        if #v >= 3 and k <= 2 then
            table.insert(p3, {[k] = {v[1], v[2], v[3]}})
        end
    end
    for k, v in ppairs(p3) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(myPoker) do
                if k3 ~= k2 and k3 > 2 then
                    for k4, v4 in ppairs(myPoker) do
                        if k4 > 2 and k4 ~= k2 and this.AGtB(k4, k3) then
                            table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v4[1]})
                        end
                    end
                    for k4, v4 in ppairs(myPoker) do
                        if k4 <= 2 and k4 ~= k2 then
                            table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v4[1]})
                        end
                    end
                end
            end
            for k3, v3 in ppairs(myPoker) do
                if k3 ~= k2 and k3 < 2 then
                    for k4, v4 in ppairs(myPoker) do
                        if k4 ~= k2 and this.AGtB(k4, k3) then
                            table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v4[1]})
                        end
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
--所有3带对的组合
function M.getMyType7()
    local type = {[5] = {}}
    local p3 = {}
    for k, v in ppairs(myPoker) do
        if #v >= 3 and k > 2 then
            table.insert(p3, {[k] = {v[1], v[2], v[3]}})
        end
    end
    for k, v in ppairs(myPoker) do
        if #v >= 3 and k <= 2 then
            table.insert(p3, {[k] = {v[1], v[2], v[3]}})
        end
    end
    for k, v in ppairs(p3) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(myPoker) do
                if k3 ~= k2 and k3 > 2 and #v3 >= 2 then
                    table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v3[2]})
                end
            end
            for k3, v3 in ppairs(myPoker) do
                if k3 ~= k2 and k3 <= 2 and #v3 >= 2 then
                    table.insert(type[5], {v2[1], v2[2], v2[3], v3[1], v3[2]})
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
--所有炸弹的组合
function M.getMyType8()
    local type = {[4] = {}}
    for k, v in ppairs(myPoker) do
        if #v == 4 and k > 2 then
            table.insert(type[4], {v[1], v[2], v[3], v[4]})
        end
    end
    for k, v in ppairs(myPoker) do
        if #v == 4 and k <= 2 then
            table.insert(type[4], {v[1], v[2], v[3], v[4]})
        end
    end
    if #type[4] > 0 then
        return type
    else
        return {}
    end
end
--所有4带3的组合
function M.getMyType9()
    local type = {[7] = {}}
    local p4 = {}
    for k, v in ppairs(myPoker) do
        if #v == 4 and k > 2 then
            table.insert(p4, {[k] = {v[1], v[2], v[3], v[4]}})
        end
    end
    for k, v in ppairs(myPoker) do
        if #v == 4 and k <= 2 then
            table.insert(p4, {[k] = {v[1], v[2], v[3], v[4]}})
        end
    end
    for k, v in ppairs(p4) do
        for k2, v2 in ppairs(v) do
            for k3, v3 in ppairs(myPoker) do
                if k3 ~= k2 and k3 > 2 then
                    for k4, v4 in ppairs(myPoker) do
                        if k4 ~= k2 and k4 > 2 then
                            if this.AGtB(k4, k3) then
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            elseif #v4 >= 2 and k4 == k3 then
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if this.AGtB(k5, k4) then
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
                    for k4, v4 in ppairs(myPoker) do
                        if k4 ~= k2 and k4 <= 2 then
                            if this.AGtB(k4, k3) then
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            elseif #v4 >= 2 and k4 == k3 then
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if this.AGtB(k5, k4) then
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
            for k3, v3 in ppairs(myPoker) do
                if k3 ~= k2 and k3 <= 2 then
                    for k4, v4 in ppairs(myPoker) do
                        if k4 ~= k2 and k4 > 2 then
                            if this.AGtB(k4, k3) then
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            elseif #v4 >= 2 and k4 == k3 then
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if this.AGtB(k5, k4) then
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
                    for k4, v4 in ppairs(myPoker) do
                        if k4 ~= k2 and k4 <= 2 then
                            if this.AGtB(k4, k3) then
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v4[1], v4[2]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                            elseif #v4 >= 2 and k4 == k3 then
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 > 2 then
                                        if this.AGtB(k5, k4) then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v5[1]}
                                            table.insert(type[7], tbl)
                                        elseif k5 == k4 and #v5 > 1 then
                                            local tbl = {v2[1], v2[2], v2[3], v2[4], v3[1], v3[2], v3[3]}
                                            table.insert(type[7], tbl)
                                        end
                                    end
                                end
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k2 and k5 <= 2 then
                                        if this.AGtB(k5, k4) then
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
--所有3条飞机的组合
function M.getMyType10()
    local type = {}
    local linkTab = {}
    local linkNum = 0
    local lastIndex
    for i = 1, 2 do
        for k, v in ppairs(myPoker) do
            if #v >= 3 then
                if lastIndex == nil then
                    if i == 2 and k > 2 then
                        break
                    end
                    lastIndex = k
                    linkNum = 1
                elseif this.add(lastIndex, 1) == k then
                    linkNum = linkNum + 1
                    lastIndex = k
                else
                    if linkNum >= 2 then
                        linkTab[this.add(this.add(lastIndex, -linkNum), 1)] = linkNum
                    end
                    linkNum = 1
                    lastIndex = k
                end
            end
        end
    end
    if linkNum >= 2 then
        linkTab[this.add(this.add(lastIndex, -linkNum), 1)] = linkNum
    end
    for k, v in ppairs(linkTab) do
        for k2, v2 in ppairs(linkTab) do
            if this.add(k, v) == this.add(k2, v2) and v > v2 then
                table.remove(linkTab, k2)
            end
        end
    end
    for k, v in ppairs(linkTab) do
        for i = 2, v do
            local typeT = {}
            for j = 1, v - i + 1 do
                local xS = k + j - 1
                local typeT2 = {}
                for x = xS, xS + i - 1 do
                    table.insert(typeT2, myPoker[this.add(x, 0)][1])
                    table.insert(typeT2, myPoker[this.add(x, 0)][2])
                    table.insert(typeT2, myPoker[this.add(x, 0)][3])
                end
                typeT[this.add(xS, 0)] = typeT2
            end
            if this.sizeof(typeT) > 0 then
                local typeT2 = {}
                for j = 1, this.sizeof(typeT) do
                    local minTypeTV
                    local minTypeTIndex
                    for k2, v2 in ppairs(typeT) do
                        if v ~= nil and (minTypeTV == nil or this.AGtB(minTypeTV, k2 + i - 1)) then
                            minTypeTV = k2 + i - 1
                            minTypeTIndex = k2
                        end
                    end
                    table.insert(typeT2, typeT[minTypeTIndex])
                    typeT[minTypeTIndex] = nil
                end
                if type[i * 3] == nil then
                    type[i * 3] = {}
                end
                for k2, v2 in ppairs(typeT2) do
                    table.insert(type[i * 3], v2)
                end
            end
        end
    end
    return type
end
--所有3带2飞机的组合
function M.getMyType11()
    local type = {[10] = {}}
    local linkTab = {}
    local linkNum = 0
    local lastIndex
    for k, v in ppairs(myPoker) do
        if #v >= 3 then
            if lastIndex == nil then
                lastIndex = k
                linkNum = 1
            elseif this.add(lastIndex, 1) == k then
                lastIndex = k
                linkTab[this.add(k, -1)] = 2
            else
                lastIndex = nil
            end
        end
    end
    if lastIndex == 13 and myPoker[1] ~= nil and #myPoker[1] >= 3 then
        linkTab[13] = 2
    end
    if linkNum >= 2 then
        linkTab[this.add(this.add(lastIndex, -linkNum), 1)] = linkNum
    end
    local typeT2 = {}
    for k, v in ppairs(linkTab) do
        local typeLT = {}
        local k1 = this.add(k, 1)
        for k2, v2 in ppairs(myPoker) do
            if k2 ~= k and k2 ~= this.add(k, 1) then
                for k3, v3 in ppairs(myPoker) do
                    if k3 ~= k and k3 ~= k1 and k3 >= k2 and (#v3 >= 2 or k3 > k2) then
                        for k4, v4 in ppairs(myPoker) do
                            if k4 ~= k and k4 ~= k1 and k4 >= k3 and (#v4 >= 2 and k4 > k2 or k4 > k3) then
                                for k5, v5 in ppairs(myPoker) do
                                    if k5 ~= k and k5 ~= k1 and k5 >= k4 and (#v5 >= 2 and k5 > k3 or k5 > k4) then
                                        local p1 = myPoker[k]
                                        local p2 = myPoker[k + 1]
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
                                        if this.AGtB(k3, lk) then
                                            lk = k3
                                        end
                                        if this.AGtB(k4, lk) then
                                            lk = k4
                                        end
                                        if this.AGtB(k5, lk) then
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
--只有4张牌，并且是3带1
function M.getMyType12()
    local mp3 = nil
    local mp1 = nil
    local length = 0
    for k, v in ppairs(myPoker) do
        length = length + #v
        if #v == 3 then
            mp3 = v
        elseif #v == 1 then
            mp1 = v
        end
    end
    if length == 4 and mp3 ~= nil then
        return {[5] = {{mp3[1], mp3[2], mp3[3], mp1[1]}}}
    else
        return {}
    end
end
--只有5张牌并且是4带1,或者只有6张牌,并且是4带2
function M.getMyType13()
    local mp4 = nil
    local mpo = {}
    local length = 0
    for k, v in ppairs(myPoker) do
        length = length + #v
        if #v == 4 then
            mp4 = v
        else
            for k2, v2 in ppairs(v) do
                table.insert(mpo, v2)
            end
        end
    end
    if length >= 5 and length <= 6 and mp4 ~= nil then
        local t = {}
        for k, v in ppairs(mp4) do
            table.insert(t, v)
        end
        for k, v in ppairs(mpo) do
            table.insert(t, v)
        end
        return {[7] = {t}}
    else
        return {}
    end
end
--不完整的3带2飞机
function M.getMyType14()
    local k1 = false
    local length = 0
    local lastK = nil
    for k, v in ppairs(myPoker) do
        if #v == 4 then
            return {}
        elseif #v == 3 then
            length = length + 5
            if k == 1 then
                k1 = true
            end
            if lastK == nil then
                lastK = k
            elseif lastK + 1 == k then
                lastK = k
            elseif k1 and myPoker[13] ~= nil and #myPoker[13] == 3 then
                if k >= 12 then
                    break
                elseif k == 11 and myPoker[12] ~= nil and #myPoker[12] == 3 then
                    break
                else
                    return {}
                end
            else
                return {}
            end
        end
    end
    if length >= 10 then
        local tbl = {}
        for k, v in ppairs(myPoker) do
            for k2, v2 in ppairs(v) do
                table.insert(tbl, v2)
            end
        end
        return {[length] = {tbl}}
    else
        return {}
    end
end
--不完整的4带3飞机
function M.getMyType15()
    local k1 = false
    local length = 0
    local lastK = nil
    for k, v in ppairs(myPoker) do
        if #v == 4 then
            length = length + 7
            if k == 1 then
                k1 = true
            end
            if lastK == nil then
                lastK = k
            elseif lastK + 1 == k then
                lastK = k
            elseif k1 and myPoker[13] ~= nil and #myPoker[13] == 4 and k >= 12 then
                break
            else
                return {}
            end
        end
    end
    if length >= 14 then
        local tbl = {}
        for k, v in ppairs(myPoker) do
            for k2, v2 in ppairs(v) do
                table.insert(tbl, v2)
            end
        end
        return {[length] = {tbl}}
    else
        return {}
    end
end
--不完整的4带3飞机
function M.getMyType16()
    local maxK = nil
    for k, v in ppairs(myPoker) do
        if maxK == nil or this.AGtB(k, maxK) then
            maxK = k
        end
    end
    return {[1] = {{myPoker[maxK][1]}}}
end
-- 测试
function Lout(str, tab)
    if tab ~= "" then
        if type(tab) == "table" then
            str = str .. "=" .. GetTableString(tab)
        elseif tab == nil then
            str = str .. "=" .. type(tab)
        else
            str = str .. "=" .. tab
        end
    end
    print(str)
end
--table 输出日志
function GetTableString(table, tabCount)
    if nil == table then
        return "Table为空"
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
                        luaTableStr = luaTableStr .. tabs .. tab .. "[" .. k .. "]" .. " = true\n"
                    else
                        luaTableStr = luaTableStr .. tabs .. tab .. "[" .. k .. "]" .. " = false\n"
                    end
                elseif type(v) == "number" then
                    luaTableStr = luaTableStr .. tabs .. tab .. "[" .. k .. "]" .. " = " .. v .. "\n" --string.format(tabs .. tab .. '[%d] = %d\n', k, v)
                elseif type(v) == "string" then
                    luaTableStr = luaTableStr .. tabs .. tab .. "[" .. k .. "] = " .. v .. "\n"
                elseif type(v) == "table" then
                    luaTableStr =
                        luaTableStr .. tabs .. tab .. "[" .. k .. "] = " .. GetTableString(v, tabCount + 1) .. "\n"
                elseif type(v) == "userdata" then
                    luaTableStr = luaTableStr .. tabs .. tab .. "[" .. k .. "] = " .. tostring(v) .. "\n"
                elseif type(v) == "function" then
                    luaTableStr = luaTableStr .. tabs .. tab .. k .. " = " .. type(v) .. "\n"
                end
            elseif type(k) == "string" then
                if type(v) == "boolean" then
                    if v then
                        luaTableStr = luaTableStr .. tabs .. tab .. "[" .. k .. "]" .. " = true\n"
                    else
                        luaTableStr = luaTableStr .. tabs .. tab .. "[" .. k .. "]" .. " = false\n"
                    end
                elseif type(v) == "number" then
                    luaTableStr = luaTableStr .. tabs .. tab .. k .. " = " .. v .. "\n" --string.format(tabs .. tab .. '%s = %d\n', k, v)
                elseif type(v) == "string" then
                    luaTableStr = luaTableStr .. tabs .. tab .. k .. " = " .. v .. "\n"
                elseif type(v) == "table" then
                    luaTableStr = luaTableStr .. tabs .. tab .. k .. " = " .. GetTableString(v, tabCount + 1) .. "\n"
                elseif type(v) == "userdata" then
                    luaTableStr = luaTableStr .. tabs .. tab .. k .. "(userdata) = " .. tostring(v) .. "\n"
                elseif type(v) == "function" then
                    luaTableStr = luaTableStr .. tabs .. tab .. k .. " = " .. type(v) .. "\n"
                end
            end
        end
        luaTableStr = luaTableStr .. tabs .. "}"
    end
    return luaTableStr
end
-- 测试
function this.test()
    print("hellow world")
    -- local p1 = {410, 402, 403, 404, 405, 406, 207, 208, 209, 211, 312, 301, 313}
    -- local p1 = {401, 301, 402, 302, 403, 303, 404, 304, 405, 305, 407, 313, 413}
    -- local p1 = {202, 203, 402, 302, 403, 102, 104, 304, 405, 209, 404, 303, 103}
    -- local p1 = {202, 203, 402, 302}
    -- local p1 = {101, 201, 301, 302, 402, 102, 204, 304, 404, 106, 208, 307, 412}
    -- local p1 = {201, 313, 110, 209, 309, 108, 408, 107, 106, 404, 103, 203, 303}
    local p1 = {406, 407, 108, 109}
    local p2 = {213, 413, 412, 111, 211, 411, 310, 307}
    this.newTip(p1, p2, false)
    Lout("sendType", sendType)
    Lout("tipPoker", tipPoker)
    this.getNextPokers()
end
-- this.test()
return M

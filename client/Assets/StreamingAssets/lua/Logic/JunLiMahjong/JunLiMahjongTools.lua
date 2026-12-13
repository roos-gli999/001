local M = {}

local schemes = {}
schemes[1] = {
    { 0 },
    { 1 },
}
schemes[2] = {
    { 0, 0 },
    { 0, 1 },
    { 1, 1 },
}
schemes[3] = {
    { 0, 0, 0 },
    { 0, 0, 1 },
    { 0, 1, 1 },
    { 1, 1, 1 }
}
schemes[4] = {
    { 0, 0, 0, 0 },
    { 0, 0, 0, 1 },
    { 0, 0, 1, 1 },
    { 0, 1, 1, 1 },
    { 1, 1, 1, 1 }
}
schemes[5] = {
    { 0, 0, 0, 0, 0 },
    { 0, 0, 0, 1, 0 },
    { 0, 0, 1, 1, 0 },
    { 0, 1, 1, 1, 0 },
    { 1, 1, 1, 1, 0 },
    { 0, 0, 0, 0, 1 },
    { 0, 0, 0, 1, 1 },
    { 0, 0, 1, 1, 1 },
    { 0, 1, 1, 1, 1 },
    { 1, 1, 1, 1, 1 }
}

local cardsConfig = {
    11, 12, 13, 14, 15, 16, 17, 18, 19,
    21, 22, 23, 24, 25, 26, 27, 28, 29,
    31, 32, 33, 34, 35, 36, 37, 38, 39,
    41, 43, 45, 47, 51, 53, 55,
}

local pai = {}
pai.__index = pai

local function newPai(t)
    local p = {}
    p = setmetatable(p, pai)
    p.pai = {}
    p.index = {}
    local tt, c
    table.sort(t, function(l, r)
        return l < r
    end)
    for k, v in ipairs(t) do
        if tt ~= v then
            if tt then
                table.insert(p.pai, { tt, c })
                p.index[tt] = p.pai[#p.pai]
            end
            tt = v
            c = 1
        else
            c = c + 1
        end
    end
    table.insert(p.pai, { tt, c })
    return p
end

function pai:Copy()
    local p = {}
    p = setmetatable(p, pai)
    p.pai = {}
    p.index = {}
    for k, v in pairs(self.pai) do
        if v[2] > 0 then
            table.insert(p.pai, { v[1], v[2] })
            p.index[v[1]] = p.pai[#p.pai]
        end
    end
    return p
end

--移除一组刻子
function pai:RemoveKe()
    for k, v in pairs(self.pai) do
        if v[2] >= 3 then
            v[2] = v[2] - 3
            return true
        end
    end
    return false
end

--移除一组顺子
function pai:RemoveOrder()
    for k, v in pairs(self.pai) do
        if v[2] > 0 then
            local n = v[1] + 1
            local nn = n + 1
            local _n = self.index[n]
            local _nn = self.index[nn]
            if _n and _nn and _n[2] > 0 and _nn[2] > 0 then
                v[2] = v[2] - 1
                _n[2] = _n[2] - 1
                _nn[2] = _nn[2] - 1
                return true
            end
        end
    end
    return false
end

function M.CheckScheme(s, p)
    local f = { [0] = p.RemoveKe, [1] = p.RemoveOrder }
    for k, v in pairs(p.pai) do
        --先抽将牌
        if v[2] >= 2 then
            local pp = p:Copy()
            local t = pp.index[v[1]]
            t[2] = t[2] - 2
            local ok = true
            for i = 1, #s do
                if not f[s[i]](pp) then
                    ok = false
                    break
                end
            end
            if ok then
                return true
            end
        end
    end
    return false
end

function M.GetScheme(pai) --获取方案
    local tab = {}
    if (nil ~= pai) and (2 ~= #pai) then
        local index = math.floor(((#pai - 2) / 3) + 0.5)
        if (nil ~= schemes[index]) then
            tab = schemes[index]
        end
    end
    return tab
end

function M.CheckHu(pai) --检查是否胡牌
    if (nil ~= pai) and (2 == #pai) then
        return pai[1] == pai[2]
    end
    local scheme = M.GetScheme(pai)
    local p = newPai(M.GetCads(pai))
    for k, v in pairs(scheme) do
        if M.CheckScheme(v, p) then
            return true
        end
    end
    return false
end

function M.GetCads(pai) --转换一下牌
    local noCards = {} --用于判断还有没有这类型的牌的
    local cards = {}    --手牌
    if nil ~= pai then
        for k, v in ipairs(pai) do
            local card = v % 100
            table.insert(cards, card)
            if nil == noCards[card] then
                noCards[card] = {}
            end
            table.insert(noCards[card], card)
        end
    end
    return cards, noCards
end

function M.GetTing(pai)
    local tingTab = {} --可以听的牌
    if (nil ~= pai) and (1 == #pai) then
        tingTab = {[1] = pai[1]}
    else
        local cards, noCards = M.GetCads(pai)
        local cards1 = {}
        local scheme = M.GetScheme(pai)
        for k, v in ipairs(cardsConfig) do
            if (nil == noCards) or (nil == noCards[v]) or (#noCards[v] < 4) then
                --------------------------------------------------------------------------------
                cards1 = {}
                for k1,v1 in ipairs(cards) do
                    cards1[k1] = v1
                end
                table.insert(cards1,v)
                --------------------------------------------------------------------------------
                local p = newPai(cards1)
                for k1, v1 in pairs(scheme) do
                    if M.CheckScheme(v1, p) then
                        ------------------------------去重复---------------------------------
                        local isRepeat = false
                        for k2,v2 in ipairs(tingTab) do
                            if v2 == v then
                                isRepeat = true
                            end
                        end
                        ---------------------------------------------------------------
                        if not isRepeat then
                            table.insert(tingTab, v)
                        end
                    end
                end
            end
        end
    end
    return tingTab
end

function M.CheckTing(pai)
    if (nil ~= pai) and (1 == #pai) then
        return true
    end
    ------------------------------------------------------------------
    local cards, noCards = M.GetCads(pai)
    local cards1 = {}
    local scheme = M.GetScheme(pai)
    for k, v in ipairs(cardsConfig) do
        if (nil == noCards) or (nil == noCards[v]) or (#noCards[v] < 4) then
            --------------------------------------------------------------------------------
            cards1 = {}
            for k1,v1 in ipairs(cards) do
                cards1[k1] = v1
            end
            table.insert(cards1,v)
            --------------------------------------------------------------------------------
            local p = newPai(cards1)
            for k1, v1 in pairs(scheme) do
                if M.CheckScheme(v1, p) then
                    return true
                end
            end
        end
    end
    return false
end

return M
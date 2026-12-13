--[[
11--1万     21--1筒      31--1条       41--东    51--春
12--2万     22--2筒      32--2条       42--南    52--夏
13--3万     23--3筒      33--3条       43--西    53--秋
14--4万     24--4筒      34--4条       44--北    54--冬
15--5万     25--5筒      35--5条       45--中    55--梅
16--6万     26--6筒      36--6条       46--发    56--兰
17--7万     27--7筒      37--7条       47--白    57--菊
18--8万     28--8筒      38--8条                 58--竹
19--9万     29--9筒      39--9条       
]]



local M = {}

--计算牌面ID
function M.CalculateTitle(obj)
    if obj == nil then
        return -1
    end
    -- local mahjong = obj.transform:FindChild("majiang")
    local renderer = LuaHelper.FindComponent(obj.transform, "majiang", "Renderer")
    local offset = renderer.material.mainTextureOffset
    if offset == Vector2.New(0.25, -0.625) then
        return -1
    end

    if offset == Vector2.New(0, -0.625) then
        return 19
    elseif offset == Vector2.New(0, -0.125) then
        return 29
    elseif offset == Vector2.New(0, -0.375) then
        return 39
    elseif offset == Vector2.New(0.125, -0.630) then
        return 57
    elseif offset == Vector2.New(0.875, -0.375) then
        return 58
    else
        for i = 1, 8 do
            if offset == Vector2.New((i - 1) * 0.125, -0.5) then
                return 10 + i
            end
            if offset == Vector2.New((i - 1) * 0.125, 0) then
                return 20 + i
            end
            if offset == Vector2.New((i - 1) * 0.125, -0.25) then
                return 30 + i
            end
            if offset == Vector2.New((i - 1) * 0.125, -0.25) then
                return 30 + i
            end
            if offset == Vector2.New((i - 1) * 0.125, -0.125) then
                return 40 + i
            end
            if offset == Vector2.New((i - 1) * 0.125, -0.375) then
                return 50 + i
            end
        end
    end
end

-- 计算OFFSET
function M.CalculateOffSet(titleID)
    if titleID == -1 then
        return Vector2.New(0.25, -0.625)
    end
    -- 999=牌背:牌背面UV已硬编码到图集右下角绿色牌背区(majiang_paimian牌背submesh UV[0.825,0.902]x[0.107,0.213])。
    -- 之前返回(0.25,-0.625)会把牌背面UV平移+wrap到图集左上角纯白区(行5列2=255,255,255)→牌背成白色大方块。
    -- 改为(0,0)让牌背面UV自然映射到绿色牌背区,牌面(submesh[0])朝下不可见不受影响。
    if titleID == 999 then
        return Vector2.New(0, 0)
    end
    if titleID ~= nil then
        if titleID == 19 then
            return Vector2.New(0, -0.625)
        elseif titleID == 29 then
            return Vector2.New(0, -0.125)
        elseif titleID == 39 then
            return Vector2.New(0, -0.375)
        elseif titleID == 57 then
            return Vector2.New(0.125, -0.630)
        elseif titleID == 58 then
            return Vector2.New(0.875, -0.375)
        else
            if titleID > 10 and titleID < 19 then
                return Vector2.New((titleID % 10 - 1) * 0.125, -0.5)
            elseif titleID > 20 and titleID < 29 then
                return Vector2.New((titleID % 10 - 1) * 0.125, 0)
            elseif titleID > 30 and titleID < 39 then
                return Vector2.New((titleID % 10 - 1) * 0.125, -0.25)
            elseif titleID > 40 and titleID < 48 then
                return Vector2.New(titleID % 10 * 0.125, -0.125)
            elseif titleID > 50 and titleID < 59 then
                return Vector2.New(titleID % 10 * 0.125, -0.375)
            else
                return Vector2.New(0.25, -0.625)
            end
        end
    end
    return Vector2.New(0.25, -0.625)
end

--获取牌面
function M.GetOffset(obj)
    if obj == nil then
        return
    end
    local renderer = LuaHelper.FindComponent(obj.transform, "majiang", "Renderer")
    local offset = renderer.material.mainTextureOffset
    return offset
end

--设置牌面颜色
function M.SetMaJiangColor(obj,color)
    if obj == nil then
        return
    end
    local renderer = LuaHelper.FindComponent(obj.transform, "majiang", "Renderer")
    renderer.materials[0].color = color
    renderer.materials[1].color = color
end

--设置牌面
function M.SetMaJiangOffSet(obj, titleID)
    if obj == nil then
        return
    end
    -- tolua 未绑定 UnityEngine.Material 类型,renderer.material.mainTextureOffset 在 Lua 里访问不到
    -- (报 "field or property mainTextureOffset does not exist"),故改走 C# 桥接设置牌面图集UV偏移。
    local offset = M.CalculateOffSet(titleID)
    local mgr = nativeMgr
    if mgr == nil and type(GetNativeMgr) == "function" then
        mgr = GetNativeMgr()
    end
    if mgr ~= nil then
        mgr:SetMahjongTileOffset(obj, offset.x, offset.y)
        if not M.loggedOffSet then
            M.loggedOffSet = true
            UnityEditorLog(string.format("SetMaJiangOffSet 首次生效 titleID:%s offset:(%.3f,%.3f)",
                tostring(titleID), offset.x, offset.y))
        end
    elseif not M.loggedNilMgr then
        M.loggedNilMgr = true
        UnityEditorLog("SetMaJiangOffSet: nativeMgr 为 nil,牌面UV偏移被跳过(会全部显示成一筒)")
    end
end
--判断牌是否合法
function M.DetectionTitleLegal(titleID)
    local legal = true
    if titleID < 11 then 
        legal = false
    end
    if titleID > 19 and titleID < 21 then
        legal = false
    end
    if titleID > 29 and titleID < 31 then
        legal = false
    end
    if titleID > 39 and titleID < 41 then
        legal = false
    end
    if titleID > 47 and titleID < 51 then
        legal = false
    end
    if titleID > 58 then
        legal = false
    end
    if legal == false then
        print("牌非法",titleID)
    end
    return legal
end

return M

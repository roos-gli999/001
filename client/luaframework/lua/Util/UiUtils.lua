require "Common.define"
local luaAppConfig = require "Common.LuaAppConfig"

local M = {}

M.Tiles = "atlas/tiles"
M.DefaultHeadImage = "animal1"
M.rawHeadUrls = {}

-- M.PaiJiuTiles = "atlas/paijiutiles"
M.PaiJiuTiles = "atlas/tiles"
M.PaiJiuRubTiles = "atlas/paijiurubcard"
M.PaiJiuTips = "atlas/paijiugame"
M.XiaPaiRubTiles = "atlas/gamecommonrubcard"
M.MahjongCards = "atlas/mahjongcards"
M.MahjongBuHuaTiles = "atlas/junlimahjongbuhuatiles"

M.imageData = {} --缓存一下图片数据

---@param spriteName string sprite名字
---@param images image iamge组件
---@param abpath string ab包路径
function M.UpdateSprite(spriteName, image, abpath)
	if nil ~= spriteName then
		if abpath == M.Tiles then -- 扑克图集:多副牌的牌id是 10000+base(如10206),图集只有base,去掉副数索引
			local n = tonumber(spriteName)
			if n then spriteName = tostring(n % 10000) end
		end
		resMgr:SyncLoadSprite(abpath, spriteName,
		function(args, extraData)
			image.sprite = args[0]
			-- 不再每次加载后卸载共享图集bundle：bundle已由PreloadAllBundles常驻内存，
			-- 反复"加载→卸载→重载"是发牌翻牌/搓牌卡顿主因，也会破坏跨bundle引用(UI全白)。
		end)
	end
end

---@param spriteNames table sprite名字数组
---@param images table image组件数组
---@param abpath string ab包路径
-- 注：原版依赖 C# SyncLoadSprite 支持 string[] 重载，当前 Go 项目只保留单 string 版本。
-- 这里按 name 逐个同步加载，保持原有调用签名不变，避免业务代码改动。
function M.UpdateSprites(spriteNames, images, abpath)
	if spriteNames == nil or images == nil then
		return
	end
	for i, spriteName in ipairs(spriteNames) do
		local targetImage = images[i]
		if targetImage ~= nil and spriteName ~= nil then
			local sn = tostring(spriteName)
			if abpath == M.Tiles then -- 扑克图集:多副牌id去掉副数索引(10206→206)
				local n = tonumber(spriteName)
				if n then sn = tostring(n % 10000) end
			end
			resMgr:SyncLoadSprite(abpath, sn,
			function(args, extraData)
				if args and args[0] and targetImage then
					targetImage.sprite = args[0]
				end
			end)
		end
	end
	-- 不卸载共享图集bundle(常驻内存)，避免反复重载导致卡顿
end

---@param code number
---@param seatside number
---@param isHandTile boolean
function M.mahjong_code_2_spritename(code, seatside, isHandTile)
	local mCode = code + 1
	if isHandTile == true then
		if seatside == 0 then
			return "h"..seatside.."_o_"..mCode
		else
			return "h"..seatside
		end
	else
		if code == 255 then
			return "h"..seatside.."_255"
		else
			return "h"..seatside.."_"..mCode
		end
	end
end

---@param code number
---@param seatSide number
---@param isHandTile boolean
---@param image Image
function M.UpdateMahjongSprite(code, seatSide, isHandTile, image)
	local mSpriteName = M.mahjong_code_2_spritename(code, seatSide,  isHandTile)
	if nil ~= mSpriteName then
		--resMgr:LoadSprite("atlas/mahjongtiles", mSpriteName,
		--function(args, extraData)
		--	image.sprite = args[0]
		--	image.gameObject:SetActive(true)
		--end)
		resMgr:SyncLoadSprite("atlas/mahjongtiles", mSpriteName,
		function(args, extraData)
			image.sprite = args[0]
			image.gameObject:SetActive(true)
		end)
	end
end

---@param codes table
---@param seatSide number
---@param isHandTile boolean
---@param images table Image
---@param isReverse boolean
function M.UpdateMahjongSprites(codes, seatSide, isHandTile, images, isReverse)
	local mSpriteNames = {}
	for i,v in pairs(codes) do
		mSpriteNames[i] = M.mahjong_code_2_spritename(v, seatSide,  isHandTile)
	end
	--resMgr:LoadSprite("atlas/mahjongtiles", mSpriteNames,
	--function(args, extraData)
	--	if isReverse == true then
	--		local mStartIndex = #images - args.Length
	--			for i=0, args.Length-1 do
	--				images[i+mStartIndex+1].sprite = args[i]
	--				images[i+mStartIndex+1].gameObject:SetActive(true)
	--			end
	--		for i=1, mStartIndex+1 do
	--			images[i].gameObject:SetActive(false)
	--		end
	--	else
	--		local mStartIndex = #images - args.Length
	--			for i=0, args.Length-1 do
	--				images[i+1].sprite = args[i]
	--				images[i+1].gameObject:SetActive(true)
	--			end
	--		for i=args.Length+1, #images do
	--			images[i].gameObject:SetActive(false)
	--		end
	--	end
	--end)
	-- 逐个加载（C# 端不支持 string[] 重载）
	local n = #mSpriteNames
	if isReverse == true then
		local mStartIndex = #images - n
		for i = 1, n do
			local img = images[i + mStartIndex]
			local name = mSpriteNames[i]
			if img and name then
				resMgr:SyncLoadSprite("atlas/mahjongtiles", tostring(name),
				function(args, extraData)
					if args and args[0] and img then
						img.sprite = args[0]
						img.gameObject:SetActive(true)
					end
				end)
			end
		end
		for i = 1, mStartIndex do
			if images[i] then images[i].gameObject:SetActive(false) end
		end
	else
		for i = 1, n do
			local img = images[i]
			local name = mSpriteNames[i]
			if img and name then
				resMgr:SyncLoadSprite("atlas/mahjongtiles", tostring(name),
				function(args, extraData)
					if args and args[0] and img then
						img.sprite = args[0]
						img.gameObject:SetActive(true)
					end
				end)
			end
		end
		for i = n + 1, #images do
			if images[i] then images[i].gameObject:SetActive(false) end
		end
	end
end


---@param codes table 扑克牌Id
---@param images table 扑克牌image组件
---@param abpath string 扑克牌图集ab包路径
-- 同 UpdateSprites：C# SyncLoadSprite 不支持 string[] 重载，按 code 逐个加载
function M.UpdatePokerSprites(codes, images, abpath)
	if codes == nil or images == nil then return end
	for i, v in ipairs(codes) do
		local img = images[i]
		if img ~= nil then
			local sn = tostring(v)
			local n = tonumber(v)
			if n then sn = tostring(n % 10000) end -- 多副牌:去掉副数索引(10206→206),用基础牌id找图集
			resMgr:SyncLoadSprite(abpath, sn,
			function(args, extraData)
				if args and args[0] and img then
					img.sprite = args[0]
					LuaHelper.SetActive(img, true)
				end
			end)
		end
	end
	-- 多出来的 image 隐藏
	for i = #codes + 1, #images do
		if images[i] then
			LuaHelper.SetActive(images[i], false)
		end
	end
	-- 不卸载扑克图集bundle(常驻内存)，避免每张牌重载图集导致翻牌/搓牌卡顿
end

---@param codes table 扑克牌Id
---@param images table 扑克牌iamge组件
---@param abpath string 扑克牌图集ab包路径
function M.UpdatePokerSprite(code, image, abpath)
	if nil ~= image and nil ~= abpath then
		local mSpriteName = tostring(code)
		local n = tonumber(code)
		if n then mSpriteName = tostring(n % 10000) end -- 多副牌:去掉副数索引(10206→206)
		if nil ~= mSpriteName then
			resMgr:SyncLoadSprite(abpath, mSpriteName,
			function(args, extraData)
				if args and args[0] then
					image.sprite = args[0]
				end
				image.gameObject:SetActive(true)
				-- 不卸载扑克图集bundle(常驻内存)：搓牌一次加载~12张牌面，反复重载图集正是卡3秒的根因
			end)
		end
	end
end

---@param spriteName string
---@param image Image
function M.UpdateDefaultHeadSprite(spriteName, image)
	--resMgr:LoadSprite("atlas/head", spriteName,
	--	function(args, extraData)
	--		image.sprite = args[0]
	--		resMgr:UnloadAssetBundle("atlas/head")
	--	end)
	if nil ~= image then
		resMgr:SyncLoadSprite("atlas/head", spriteName,
		function(args, extraData)
			image.sprite = args[0]
			-- 不卸载头像图集bundle(常驻内存)，避免每个头像重载图集卡顿
		end)
	end
end

---@param imageName string
---@param rawImage RawImage
function M.UpdateDefaultHeadImage(imageName, rawImage)
	if (nil ~= M.imageData)and (nil ~= M.imageData[imageName]) then
		rawImage.texture = M.imageData[imageName]
		return
	end
	--resMgr:LoadTexture("texture/head", imageName,
	--	function(args, extraData)
	--		rawImage.texture = args[0]
	--		resMgr:UnloadAssetBundle("texture/head")
	--	end)
	if nil ~= rawImage then
		resMgr:SyncLoadTexture("texture/head", imageName,
				function(args, extraData)
					if args and args[0] then
						rawImage.texture = args[0]
						M.imageData[imageName] = args[0]
					end
					-- 不卸载头像纹理bundle(常驻内存)，避免重载卡顿
				end)
	end
end

---@param url string
---@param rawImage RawImage
function M.UpdateWebHeadImage(url, rawImage)
	if rawImage ~= nil then
		M.rawHeadUrls[rawImage] = url
	end
	coroutine.start(M.UpdateWebHeadImage_coroutine, url, rawImage)
end

---@param url string
---@param rawImage RawImage
function M.UpdateWebHeadImage_coroutine(url, rawImage)
	if rawImage == nil then
		return
	end
	if (nil ~= M.imageData) and (nil ~= M.imageData[url]) then
		if M.rawHeadUrls[rawImage] == url then
			rawImage.texture = M.imageData[url]
		end
		return
	end
	------------------------------------------------------------------------
	local www = WWW(url)
	coroutine.www(www)
	if M.rawHeadUrls[rawImage] ~= url then
		return
	end
	if nil ~= www.error and "" ~= www.error then
		-- url有误，回退默认头像，避免显示空白
		logWarn("url error :"..url)
		M.UpdateDefaultHeadImage(M.DefaultHeadImage, rawImage)
	else
		if (nil ~= rawImage) then
			--UnityEditorLog("下载完头像url:"..url)
			rawImage.texture = www.texture
		end
		M.imageData[url] = www.texture
	end
end

-----@param url string
-----@param rawImage RawImage
--function M.UpdateWebHeadImage_coroutine(url, rawImage)
--	local www = WWW(url)
--	coroutine.www(www)
--	if nil ~= www.error and "" ~= www.error then
--		-- url有误
--		--logWarn("url error :"..url)
--		rawImage.texture = nil
--	else
--		if nil ~= rawImage then
--			rawImage.texture = www.texture
--		end
--	end
--end

---@param url string
---@param rawImage RawImage
function M.UpdateRawHead(url, rawImage)

	if nil == rawImage then
		return
	end

	url = tostring(url or "")
	if url == "" then
		-- 测试账号/空头像显示默认头像，避免滚动列表复用时残留上一位玩家头像
		M.rawHeadUrls[rawImage] = M.DefaultHeadImage
		M.UpdateDefaultHeadImage(M.DefaultHeadImage, rawImage)
		return
	end

	if string.find(url, "/api/avatar", 1, true) == 1 then
		url = luaAppConfig.ApiBaseUrl .. url
	end

	local s,e = string.find(url, "http://", 1, true)
	if (nil == s) or (nil == e) then
		s,e = string.find(url, "https://", 1, true)
	end
	if nil ~= s and nil ~= e then
		M.UpdateWebHeadImage(url, rawImage)
	else
		M.rawHeadUrls[rawImage] = url
		M.UpdateDefaultHeadImage(url, rawImage)
	end
end

function M.SetTextColorHex(content, hex)
	return string.format("<color=#%s>%s</color>", hex, content)
end

------------------------------------------------------------------------
-- 运行时替换面板背景图：从 StreamingAssets/custom/ 读取本地图片设到背景 RawImage
-- 不改二进制预制体、不重建AssetBundle，纯Lua热加载
-- @param root       面板根 transform
-- @param candidates 候选背景节点路径数组(相对root)，命中的RawImage都会被替换
-- @param fileName   custom 目录下的文件名，如 "login_bg.jpg"
------------------------------------------------------------------------
-- 把 StreamingAssets/custom/ 下的本地图片设到指定 Image 上(运行时热加载,不进AssetBundle)
-- @param img      目标 Image 组件
-- @param fileName custom 目录下的文件名,如 "auto_btn.png"
-- @return 是否成功
function M.SetCustomImage(img, fileName)
	if nil == img or nil == fileName then return false end
	local path = Util.DataPath .. "custom/" .. fileName
	return LuaHelper.SetImageFromFile(img, path)
end

function M.SetLocalBg(root, candidates, fileName)
	if nil == root or nil == fileName then return end
	-- 编辑器/DebugMode 下 Util.DataPath => <工程>/Assets/StreamingAssets/
	local path = Util.DataPath .. "custom/" .. fileName
	local hit = false
	for i = 1, #candidates do
		local img = LuaHelper.FindComponent(root, candidates[i], "Image")
		if nil ~= img and LuaHelper.SetImageFromFile(img, path) then
			hit = true
			logWarn("[SetLocalBg] 已替换背景: " .. candidates[i] .. " <= " .. path)
		end
	end
	if not hit then
		logWarn("[SetLocalBg] 替换失败(节点未找到或文件不存在), 候选: " .. table.concat(candidates, ", ") .. " 路径: " .. path)
	end
end

------------------------------------------------------------------------
-- 让背景图节点真正铺满整屏：
-- 1) 关掉Image的preserveAspect(等比)——否则超宽屏下按比例缩放会在左右留边，露出后面界面的背景；
-- 2) 顺带把RectTransform拉伸到四角(0,0)-(1,1)、归零sizeDelta/pos，确保与父节点等大。
-- 配合 SetImageFromFile 设的 Type.Simple，最终把图拉满rect铺满整屏。
------------------------------------------------------------------------
function M.StretchFull(root, nodePath)
	if nil == root then return end
	local img = LuaHelper.FindComponent(root, nodePath, "Image")
	if nil ~= img then
		img.preserveAspect = false   -- 关键：关等比，背景图铺满不留边
	end
	local rt = LuaHelper.FindRectTransform(root, nodePath)
	if nil ~= rt then
		rt.anchorMin = Vector2(0, 0)
		rt.anchorMax = Vector2(1, 1)
		rt.sizeDelta = Vector2(0, 0)
		rt.anchoredPosition = Vector2(0, 0)
	end
end

------------------------------------------------------------------------
-- 背景"等比铺满(cover)"：保持图片原始比例缩放到恰好盖满全屏，多出的部分超出屏幕被裁掉，
-- 而不是把图拉伸变形。适合主体居中的背景(如大厅俱乐部卡片)——卡片不会被左右拉伸。
-- @param imgW/imgH 图片原始像素(默认按 home_bg 1880x1024)
------------------------------------------------------------------------
function M.CoverFull(root, nodePath, imgW, imgH)
	imgW = (imgW and imgW > 0) and imgW or 1880
	imgH = (imgH and imgH > 0) and imgH or 1024
	local ok = pcall(function()
		local rt = LuaHelper.FindRectTransform(root, nodePath)
		if nil == rt then return end
		local img = LuaHelper.FindComponent(root, nodePath, "Image")
		if nil ~= img then img.preserveAspect = false end
		-- 先铺满父节点，读取全屏在画布坐标系下的尺寸
		rt.anchorMin = Vector2(0, 0)
		rt.anchorMax = Vector2(1, 1)
		rt.pivot = Vector2(0.5, 0.5)
		rt.sizeDelta = Vector2(0, 0)
		rt.anchoredPosition = Vector2(0, 0)
		local sw = rt.rect.width
		local sh = rt.rect.height
		if sw <= 0 or sh <= 0 then return end          -- 还没布局好就放弃(保持铺满，不变形也不崩)
		local scale = math.max(sw / imgW, sh / imgH)   -- cover：取较大缩放，保证两个方向都盖满
		-- 改成中心锚点 + 按图片比例的尺寸，居中放置，多余部分超出屏幕(被裁)
		rt.anchorMin = Vector2(0.5, 0.5)
		rt.anchorMax = Vector2(0.5, 0.5)
		rt.sizeDelta = Vector2(imgW * scale, imgH * scale)
		rt.anchoredPosition = Vector2(0, 0)
	end)
	if not ok then logWarn("[CoverFull] 失败，保持原显示") end
end

------------------------------------------------------------------------
-- 运行时替换logo等图片：按指定宽度显示，高度按图片原始比例自适应(不拉伸)
-- @param root     面板根 transform
-- @param nodePath 目标Image节点路径(相对root)
-- @param fileName custom 目录下的文件名
-- @param width    可选，目标显示宽度(像素)；不传则保持节点当前宽度
-- @param posY      可选，垂直位置(anchoredPosition.y)；不传则保持原位置
------------------------------------------------------------------------
function M.SetLocalImageKeepWidth(root, nodePath, fileName, width, posY)
	if nil == root or nil == fileName then return end
	local path = Util.DataPath .. "custom/" .. fileName
	local img = LuaHelper.FindComponent(root, nodePath, "Image")
	if nil == img then
		logWarn("[SetLocalImageKeepWidth] 节点未找到: " .. nodePath)
		return
	end
	-- 先按需设置目标宽度，高度交给C#按图片比例计算
	if nil ~= width and width > 0 then
		local rt = LuaHelper.FindRectTransform(root, nodePath)
		if nil ~= rt then
			rt.sizeDelta = Vector2(width, rt.sizeDelta.y)
		end
	end
	if LuaHelper.SetImageFromFileKeepWidth(img, path) then
		-- 按需调整垂直位置
		if nil ~= posY then
			local rt = LuaHelper.FindRectTransform(root, nodePath)
			if nil ~= rt then
				rt.anchoredPosition = Vector2(rt.anchoredPosition.x, posY)
			end
		end
		logWarn("[SetLocalImageKeepWidth] 已替换: " .. nodePath .. " <= " .. path)
	else
		logWarn("[SetLocalImageKeepWidth] 替换失败(文件不存在?): " .. path)
	end
end

return M
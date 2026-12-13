require "Common.define"
---------------------------------------------------------------------
local Event = require "events" --上日志使用
---------------------------------------------------------------------

---log 输出日志
---@param content string
function log(content)
	Util.Log(string.format("lua-> %s", content))
end

---logUi
---@param content string
function logUi(content)
	Util.Log(string.format("lua-> %s", content))
end

---logNet
---@param content string
function logNet(content)
	Util.Log(string.format("lua-> %s", content))
end

---logError 错误日志
---@param content string
function logError(content)
	Util.LogError(string.format("lua-> %s", content))
end

---logWarn 警告日志
---@param content string
function logWarn(content)
	Util.LogWarning(string.format("lua-> %s", content))
end

--Editor状态时输出日志--
function UnityEditorLog(content)
	local isTest = true --是否测试模式，测试状态下其他平台也输出log，非测试状态下只在UnityEditor下输出log
	Util.UnityEditorLog(string.format("luaEditor-> %s", content), isTest);
end

--table 输出日志
function getTableString(table, tabCount)
	if nil == table then
		print("Table为空")
		return
	end
	tabCount = tabCount or 0
	-- 缺省参数
	local tab = '    '
	local tabs = ''
	for i = 1, tabCount do
		tabs = tabs .. tab
	end
	local luaTableStr = ''
	if type(table) == 'table' then
		luaTableStr = luaTableStr .. '\n' .. tabs .. '{\n'
		for k, v in pairs(table) do
			if type(k) == 'number' then
				if type(v) == 'boolean' then
					if v then
						luaTableStr = luaTableStr .. tabs .. tab .. '[' .. k .. ']' .. ' = true\n'
					else
						luaTableStr = luaTableStr .. tabs .. tab .. '[' .. k .. ']' .. ' = false\n'
					end
				elseif type(v) == 'number' then
					luaTableStr = luaTableStr .. tabs .. tab .. '[' .. k .. ']' .. ' = ' .. v .. '\n' --string.format(tabs .. tab .. '[%d] = %d\n', k, v)
				elseif type(v) == 'string' then
					luaTableStr = luaTableStr .. string.format(tabs .. tab .. '[%d] = \'%s\'\n', k, v)
				elseif type(v) == 'table' then
					luaTableStr = luaTableStr .. string.format(tabs .. tab .. '[%d] = %s\n', k, getTableString(v, tabCount + 1))
				elseif type(v) == 'userdata' then
					--if Util.GetTypeName(v) == 'System.Int64' then
					--	luaTableStr = luaTableStr .. string.format(tabs .. tab .. '[%d] = %s (int64)\n', k, tostring(v))
					--else
					--	luaTableStr = luaTableStr .. string.format(tabs .. tab .. '[%d] = %s\n', k, getUserDataType(v))
					--end
					luaTableStr = luaTableStr .. string.format(tabs .. tab .. '[%d] = %s\n', k, tostring(v))
				elseif type(v) == 'function' then
					luaTableStr = luaTableStr .. string.format(tabs .. tab .. '%s = %s\n', k, type(v))
				end
			elseif type(k) == 'string' then
				if type(v) == 'boolean' then
					if v then
						luaTableStr = luaTableStr .. tabs .. tab .. '[' .. k .. ']' .. ' = true\n'
					else
						luaTableStr = luaTableStr .. tabs .. tab .. '[' .. k .. ']' .. ' = false\n'
					end
				elseif type(v) == 'number' then
					luaTableStr = luaTableStr .. tabs .. tab .. k .. ' = ' .. v .. '\n' --string.format(tabs .. tab .. '%s = %d\n', k, v)
				elseif type(v) == 'string' then
					luaTableStr = luaTableStr .. string.format(tabs .. tab .. '%s = \'%s\'\n', k, v)
				elseif type(v) == 'table' then
					luaTableStr = luaTableStr .. string.format(tabs .. tab .. '%s = %s\n', k, getTableString(v, tabCount + 1))
				elseif type(v) == 'userdata' then
					--if Util.GetTypeName(v) == 'System.Int64' then
					--	luaTableStr = luaTableStr .. string.format(tabs .. tab .. '%s = %s (int64)\n', k, tostring(v))
					--else
					--	luaTableStr = luaTableStr .. string.format(tabs .. tab .. '%s = %s\n', k, getUserDataType(v))
					--end
					luaTableStr = luaTableStr .. string.format(tabs .. tab .. '%s(userdata) = %s\n', k, tostring(v))
				elseif type(v) == 'function' then
					luaTableStr = luaTableStr .. string.format(tabs .. tab .. '%s = %s\n', k, type(v))
				end
			end
		end
		luaTableStr = luaTableStr .. tabs .. '}'
	end

	return luaTableStr
end

--table 转代码字符串
function GetTableCode(table, tabCount)
    if nil == table then
        return 'nil'
    end
    tabCount = tabCount or 0
    local tab = '    '
    local tabs = ''
    for i = 1, tabCount do
        tabs = tabs .. tab
    end
    local luaTableStr = ''
    if type(table) == 'table' then
        luaTableStr = luaTableStr .. '\n' .. tabs .. '{\n'
        for k, v in pairs(table) do
            if type(k) == 'number' then
                if type(v) == 'boolean' then
                    if v then
                        luaTableStr = luaTableStr .. tabs .. tab .. '[' .. k .. ']' .. ' = true,\n'
                    else
                        luaTableStr = luaTableStr .. tabs .. tab .. '[' .. k .. ']' .. ' = false,\n'
                    end
                elseif type(v) == 'number' then
                    luaTableStr = luaTableStr .. tabs .. tab .. '[' .. k .. ']' .. ' = ' .. v .. ',\n'
                elseif type(v) == 'string' then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '[%d] = \'%s\',\n', k, v)
                elseif type(v) == 'table' then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '[%d] = %s,\n', k, GetTableCode(v, tabCount + 1))
                elseif type(v) == 'userdata' then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '[%d] = %s,\n', k, tostring(v))
                elseif type(v) == 'function' then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '[%d] = \'[%s]\',\n', k, type(v))
                end
            elseif type(k) == 'string' then
                if type(v) == 'boolean' then
                    if v then
                        luaTableStr = luaTableStr .. tabs .. tab .. '["' .. k .. '"]' .. ' = true,\n'
                    else
                        luaTableStr = luaTableStr .. tabs .. tab .. '["' .. k .. '"]' .. ' = false,\n'
                    end
                elseif type(v) == 'number' then
                    luaTableStr = luaTableStr .. tabs .. tab .. '["' .. k .. '"]' .. ' = ' .. v .. ',\n'
                elseif type(v) == 'string' then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '["%s"] = \'%s\',\n', k, v)
                elseif type(v) == 'table' then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '["%s"] = %s,\n', k, GetTableCode(v, tabCount + 1))
                elseif type(v) == 'userdata' then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '["%s"] = %s,\n', k, tostring(v))
                elseif type(v) == 'function' then
                    luaTableStr = luaTableStr .. string.format(tabs .. tab .. '["%s"] = \'[%s]\',\n', k, type(v))
                end
            end
        end
        luaTableStr = luaTableStr .. tabs .. '}'
    end
    return luaTableStr
end


function IsPanelActive(uiName)
	return panelMgr:IsActive(uiName)
end

function PecuniaryUnit(num)
	-- if (num >= 9999) or (num <= -9999) then
	-- 	return (num / 10000) .. "万"
	-- else
	-- 	return tostring(num)
	-- end
	
	-- if (num > 9999) or (num < -9999) then 
	-- 	local tmp1,tmp2 = math.modf(num/10000)
	-- 	return tmp1 .. "万"
	-- else
	-- 	return tostring(num)
	-- end
	return tostring(num)
end

function SplitString( str,reps )
    local resultStrList = {}
    string.gsub(str,'[^'..reps..']+',function ( w )
        table.insert(resultStrList,w)
    end)
    return resultStrList
end

--function GetPokerResourceName(PokerID)
--	if (PokerID <= 13) and (PokerID >= 1) then
--		return PokerID + 100
--	elseif (PokerID <= 26) and (PokerID >= 14) then
--		return PokerID + 200 - 13
--	elseif (PokerID <= 39) and (PokerID >= 17) then
--		return PokerID + 300 - 26
--	elseif (PokerID <= 52) and (PokerID >= 40) then
--		return PokerID + 400 - 39
--	elseif (PokerID <= 54) and (PokerID >= 53) then
--		return PokerID + 500 - 35
--	end
--	return nil
--end

-----干掉 DOTween 的 tweenter
-----@param tweener Tweener @
--function killTweener(tweener)
--	if tweener ~= nil then
--		DG.Tweening.Tween.Kill(tweener, false)
--		tweener = nil
--	end
--end

----- 上传图片
-----@param string url @ 上传的地址
-----@param string texture @ 上传的图片
-----@param string filename @ 图片的名字
-----@param string callFun @ 上传图片后的返回函数 上传失败参数是为空 成功参数为图片地址
function TransmitPicture(url, texture, filename, callFun)
	if (nil ~= url) and (nil ~= texture) and (nil ~= filename) then
		local bs = texture:EncodeToJPG();
		local form = WWWForm()
		form:AddBinaryData("file", bs, filename, "image/png");
		form:AddField("validTime", -1)
		form:AddField("compress", "150x150")

		local www = WWW(url, form)
		coroutine.www(www)
		if nil ~= www.error and "" ~= www.error then
			logWarn("上传失败 url有误" .. tostring(www.error))
			if nil ~= callFun then
				callFun()
			end
		else
			local json = require "cjson"
			local text = json.decode(www.text)
			text = json.decode(text)
			if (nil ~= next(text)) and text.code == 0 then
				UnityEditorLog("上传成功:" .. getTableString(text))
				if nil ~= callFun then
					callFun(text.downloadUrl_0)
				end
			else
				logWarn("上传图片失败~")
			end
		end
	end
end

----- 上传文件到阿里云oss
-----@param string bucketName @ 阿里云bucketName
-----@param string objectName @ 路径文件名
-----@param string bytes @ 图片的数据
-----@param string callFun @ 上传图片后的返回函数 上传失败参数是为空 成功参数为图片地址
function PutFileToOss(bucketName, objectName, bytes, callFun)
	local luaAppConfig = require "Common.LuaAppConfig"
	if (nil ~= luaAppConfig) and (nil ~= luaAppConfig.Endpoint) and (nil ~= luaAppConfig.AccessKeyId) and (nil ~= luaAppConfig.AccessKeySecret) then
		if (nil ~= bucketName) and (nil ~= objectName) and (nil ~= bytes) then
			LuaHelper.PutFileToOss(luaAppConfig.Endpoint, luaAppConfig.AccessKeyId, luaAppConfig.AccessKeySecret, bucketName, objectName, bytes, callFun)
		else
			logWarn("上传文件失败~")
		end
	else
		logWarn("上传文件失败~")
	end
end

function UploadLogToOss(bucketName, objectName,isShowTip)
	if (nil ~= bucketName) and (nil ~= objectName) then
		local index = 0
		local fun = function()
			--if (Application.platform == RuntimePlatform.Android) then
				local outPath = LuaHelper.GetOutPath()
				if (nil ~= outPath) and ("" ~= outPath) then
					index = index + 1
					UnityEditorLog("--------------------------------这是第" .. index .. "次上传log-------------------------------------")
					UnityEditorLog("输出log地址：" .. tostring(outPath))
					local txtName = string.sub(outPath, string.len(outPath) - 27, string.len(outPath))
					--local bucketName = "jinniulog"
					local objectName1 = objectName .. "/" .. txtName--..".txt"
					local bytes = LuaHelper.AuthGetFileData(outPath)--rawImageHead.texture:EncodeToJPG();
					local fun = function(url)
						--url 为上传成功的图片地址
						UnityEditorLog("上传成功~url：" .. tostring(url))
						--if nil ~= callFun then
						--	callFun(url)
						--end
						--Event.Brocast(GameEvent.ShowUI,"TipPanel",{content = "上传Log成功~url："..tostring(url)})
						if (nil ~= isShowTip) and (isShowTip) and (1 == index) then
							Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "上传Log成功~url：" .. tostring(url)})
						end
						--if 1 == index then
						--	Event.Brocast(GameEvent.ShowUI, "TipPanel", {content = "上传Log成功~url：" .. tostring(url)})
						--end
					end
					PutFileToOss(bucketName, objectName1, bytes, fun)
				else
					UnityEditorLog("上传log失败，log地址：" .. tostring(outPath))
				end
			--end
		end
		local timer = Timer.New(fun, 3, 2, false)
		timer:Start()
		----------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
		local timer1 = Timer.New(fun, 60, 2, false)
		timer1:Start()
		--------------------------------------------------------------------------------------------------------------------------------------
	end
end

--function UploadLog1(bucketName, objectName)
--	local fun = function()
--		UnityEditorLog("AAAA")
--	end
--	local timer = Timer.New(fun, 3, 2, false)
--	timer:Start()
--	----------------------------------------------------log线程和主线程时间不统一，这里最大延迟2分钟-------------------------------------
--	local timer1 = Timer.New(fun, 60, 2, false)
--	timer1:Start()
--	--------------------------------------------------------------------------------------------------------------------------------------
--end
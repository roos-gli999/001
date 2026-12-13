require "Common.functions"

local cmdHandler = require "Network.CmdHandler"

Network = {}

function Network.Start()
	cmdHandler.Init()
    --logWarn("Network.Start!!")
end

--卸载网络监听--
function Network.Unload()
    --logWarn("Unload Network...")
end

---@param msg string
function Network.OnDebugMessage(msg)
	--logWarn("OnDebugMessage:"..msg)
end

---@param msg string
function Network.OnInfoMessage(msg)
	--logWarn("OnInfoMessage:"..msg)
end

---@param msg string
function Network.OnWarnMessage(msg)
	--logWarn("OnWarnMessage:"..msg)
end

---@param msg string
function Network.OnErrorMessage(msg)
	--logWarn("OnErrorMessage:"..msg)
end
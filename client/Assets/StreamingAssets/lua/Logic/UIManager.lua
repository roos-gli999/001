require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local uiTable = require "ConfigTable.ui"

--管理器--
UIManager = {}
local this = UIManager

function UIManager.Init()
	for k, v in pairs(uiTable) do
		panelMgr:InitPanelInfo(v.Id, v.Name, v.FullPathName, v.LuaScriptPath, v.UIType, v.IsDestroyOnUnload)
	end

	Event.AddListener(GameEvent.ShowUI,this.OpenPanel)
	Event.AddListener(GameEvent.CloseUI,this.ClosePanel)
	Event.AddListener(GameEvent.SetScreenOrientation,this.SetScreenOrientation)

end

function UIManager.OpenPanel(uiName, extraData)
	panelMgr:OpenPanel(uiName, extraData)
end

function UIManager.ClosePanel(uiName, forcibly)
	local bforcibly = false
	if nil ~= forcibly then
		bforcibly = forcibly
	end
	panelMgr:ClosePanel(uiName, bforcibly)
end

function UIManager.SetScreenOrientation(type)
	panelMgr:SetCanvasScaler(type)
end
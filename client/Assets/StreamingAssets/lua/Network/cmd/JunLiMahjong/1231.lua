---
--- 用户出牌

require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local randomFun = math.random

local M = {};
M.cmd = "1231";
function  M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    -- code==1 = 服务端判定「手牌/回合与客户端不同步」，会由 Callback_1231 走「手牌纠错中」+cmd_1294
    -- 自动重连快照自愈，这里不要再弹服务端原始文案(否则玩家先看到「无效行为/手牌中没有这张牌」
    -- 一闪的吓人提示，其实下一刻就自动纠正了)。只有真正的错误(code<0)才展示文案。
    if msg.code ~= 0 and msg.code ~= 1 then
        -- 优先展示服务端下发的具体错误文案(如「吃的牌组合非法」「报听后只能打出摸到的牌」)，
        -- 只有服务端没带 error 字段时才退回 code 映射(否则 -1 一律显示成无意义的「未知错误[-1]」)。
        local errMsg = sfsObj:GetUtfString("error");
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        -- 「本局已结束」是良性竞态：对家先胡/本局已进入小结算，而本方在掉线/卡顿窗口里点了残留的
        -- 胡/碰/杠/出牌按钮，服务端据实拒绝。下一刻 1261 小结算/1281 重连快照就会把牌桌同步成结算态，
        -- 这里再弹一条吓人的红字提示只会让玩家以为出 bug(正是重连到已胡牌小结算时截图里的那条)。静默跳过。
        if errMsg ~= "本局已结束" then
            Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=errMsg})
        end
    end
    Event.Brocast(M.cmd,msg);

    UnityEditorLog("1231 listener 用户出牌"..getTableString(msg))
end

function M.request(actionId,tobeCardIds)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutInt("actionId",actionId);
    if nil ~= tobeCardIds then
        sfsObj:PutUtfString("tobeCardIds",tobeCardIds);
    end
    -------------------------------------------------------log temp----------------------------------------------------------------
    local requestId = tostring(os.time()).."_"..randomFun(1000)
    sfsObj:PutUtfString("requestId",requestId); --服务端对比行为先后的时间
    UnityEditorLog("1231 request 用户出牌 actionId:"..tostring(actionId).." tobeCardIds:"..tostring(tobeCardIds).." requestId:"..tostring(requestId))
    -----------------------------------------------------------------------------------------------------------------------
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,exRequest);
end

return M;
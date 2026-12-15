---
--- Created by Administrator.
--- DateTime: 2018/3/21 13:51
--- Info:创建房间
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"
local errDefine = require "Common.ErrDefine"

local M = {};
M.cmd = "1211";
function M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    if msg.code == 0 then
        msg.roomId = sfsObj:GetUtfString("roomId");
        msg.token = sfsObj:GetUtfString("token");
    else
        -- 优先展示服务端下发的具体错误文案，只有服务端没带 error 字段时才退回 code 映射。
        local errMsg = sfsObj:GetUtfString("error");
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=errMsg});
    end
    Event.Brocast(M.cmd, msg);
    -- UnityEditorLog("1211 listener 创建房间"..getTableString(msg))
end


function M.request(params_table)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    if nil ~= params_table then
        sfsObj:PutInt("id",params_table.id);            --配置项的id
        if nil ~= params_table.baNum then
            sfsObj:PutInt("baNum",params_table.baNum);  --局数(4/8/16):深圳Go服务端据此定总局数+扣房卡(不查7705配置表)
        end
        sfsObj:PutUtfString("playType",params_table.playType);      --玩法，三三制:sansan  四八制：siba  八八制:baba
        sfsObj:PutInt("mapaiNum",params_table.ma);    --抓花数量,例如4代表4码，8代表8码
        sfsObj:PutInt("difen",params_table.difen);      --底分，例如m涨n,底分代指m
        sfsObj:PutInt("zhangfen",params_table.zhangfen);        --涨分，例如m涨n,底分代指n
        sfsObj:PutInt("chahua",params_table.chahua);       --是否可以插花(0未选,1不插花,2插花)
        sfsObj:PutBool("tanpai",params_table.tanpai);       --是否可以探牌
        sfsObj:PutBool("sxe",params_table.sxe);         --反作弊是否开启
        sfsObj:PutInt("limitEnter",params_table.limitEnter);         --进场限制（金币）
        if nil ~= params_table.limitEnterFaPai then
            sfsObj:PutInt("limitFapai",params_table.limitEnterFaPai);         --发牌限制（玩牌中掉到该分以下整桌大结算解散）
        end
        if nil ~= params_table.autoReady then
            sfsObj:PutInt("autoReady",params_table.autoReady);         --每小局倒计时n秒后自动准备时间，0表示不自动准备。例如:n=10表示小局倒计时10秒自动点击准备。（不传则默认0）
        end
    end
    -- sfsObj:PutBool("laizi",params_table.gui);
    -- sfsObj:PutBool("magengang",params_table.maGenGang);
    -- sfsObj:PutBool("dianpao",params_table.dianPao);
    -- sfsObj:PutInt("cardNum",params_table.cardNum);
    -- sfsObj:PutBool("trusteeship",false);
    --sfsObj:PutInt("mapai",params_table.ma);
    -- sfsObj:PutUtfString("huTypes",params_table.huTypes);
    --if params_table.clubId ~= nil then
    --    UnityEditorLog("clubId" .. params_table.clubId)
    --    sfsObj:PutInt("clubId",params_table.clubId)
    --end
    UnityEditorLog(string.format("----c2s---createRoom---->:%s",getTableString(params_table)))
    local exRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd,sfsObj);
    cmdHandler.Send(M.cmd,exRequest);
    -- UnityEditorLog("1211 request 创建房间 params_table:"..tostring(params_table))
end

return M;
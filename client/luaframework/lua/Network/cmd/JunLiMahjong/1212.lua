---
--- Created by Administrator.
--- DateTime: 2018/3/21 13:51
--- Info:加入房间
---
require "Common.define"
local Event = require "events"
local cmdHandler = require "Network.CmdHandler"
local json = require "cjson"

-- 【SFS空串防崩】GetUtfString 对缺失/空键返回 ""(非 nil),json.decode("") 抛 "T_END" 异常会打断整条监听器。
-- safeDecode 统一兜底:空串/nil 返回 nil,解析失败 pcall 吞掉并记日志。
local function safeDecode(s)
    if s == nil or s == "" then return nil end
    local ok, v = pcall(json.decode, s)
    if not ok then UnityEditorLog("[json解析失败已跳过] raw="..tostring(s)); return nil end
    return v
end
local errDefine = require "Common.ErrDefine"

local M = {};
M.cmd = "1212";
function M.listener(evt)
    local msg = {};
    local sfsObj = LuaHelper.GetBaseEventParam(evt,"params");
    msg.code = sfsObj:GetInt("code");
    if msg.code == 0 then
        msg.roomId = sfsObj:GetUtfString("roomId");
        msg.roomType = sfsObj:GetInt("roomType");
        msg.playerInfo = {};
        local sfsArray = sfsObj:GetSFSArray("playerInfo");
        if nil ~= sfsArray then
            for i=0,sfsArray:Size()-1 do
                local item = {};
                local arrayObj = sfsArray:GetSFSObject(i);
                item.sitDownIndex = arrayObj:GetInt("sitDownIndex");
                item.nickName = arrayObj:GetUtfString("nickName");
                item.icon = arrayObj:GetUtfString("icon");
                item.userId = arrayObj:GetInt("userId");
                item.status = arrayObj:GetInt("status");
                item.score = arrayObj:GetLong("score");
                item.sex = arrayObj:GetInt("sex");
                item.onlineStatus = arrayObj:GetInt("onlineStatus");
                item.longitude = arrayObj:GetUtfString("longitude");
                item.latitude = arrayObj:GetUtfString("latitude");
                item.ip = arrayObj:GetUtfString("ip");
                item.chahua = arrayObj:GetInt("chahua");
                item.trusteeship = arrayObj:GetBool("trusteeship");
                item.tingpai = arrayObj:GetBool("tingpai");
                item.lianzhuangTimes = arrayObj:GetInt("lianzhuangTimes");
                table.insert(msg.playerInfo, item);
            end
        end
        msg.ruleInfo = safeDecode(sfsObj:GetUtfString("ruleInfo"));

        msg.currentBaNo = sfsObj:GetInt("currentBaNo");
        msg.currentBankerUid = sfsObj:GetInt("currentBankerUid");
        msg.timeout = sfsObj:GetLong("timeout");
        msg.owner = sfsObj:GetInt("owner");
        msg.clubId = sfsObj:GetInt("clubId");
        msg.chahuaTimeout = sfsObj:GetLong("chahuaTimeout");
        msg.roomClubId = sfsObj:GetInt("roomClubId")              --当前房间的俱乐部
        msg.isDissolve = sfsObj:GetInt("isDissolve")              --当前房间的俱乐部
    else
        -- 优先展示服务端下发的具体错误文案(如「服务器维护中」「不是俱乐部成员」「积分不足」等)，
        -- 只有服务端没带 error 字段时才退回 code 映射(否则 -1 一律显示成无意义的「未知错误[-1]」)。
        local errMsg = sfsObj:GetUtfString("error");
        if errMsg == nil or errMsg == "" then errMsg = errDefine.idToContent(msg.code) end
        Event.Brocast(GameEvent.ShowUI, "TipPanel", {content=errMsg});
    end
    Event.Brocast(M.cmd, msg);
end
function M.request(roomId,token,clubId)
    local sfsObj = Sfs2X.Entities.Data.SFSObject.New();
    sfsObj:PutUtfString("roomId",roomId);
    -- 【麻将资源版本门槛·热更安全】上报本机【真实】原生版本(AppConst.NativeVersionCode,APK编译期固化、非热更Lua)。
    -- 绝不能硬编码 8:本文件会随热更下发到老包,硬编码会让老包谎报 8 绕过门槛→加载缺失的麻将3D/特效资源崩溃。
    -- 读真实值后:新包读到 8(wrap 已改 8 并重出包)放行;老包读到旧值/nil→0→服务端 MJMinNativeVersion 拦下提示更新。
    local nativeVer = 0
    pcall(function() nativeVer = AppConst.NativeVersionCode or 0 end)
    sfsObj:PutInt("nativeVersion", nativeVer);
    if token ~= nil then
        sfsObj:PutUtfString("token",token);
    end
    if nil ~= clubId then
        sfsObj:PutInt("clubId",clubId);
    end
    local extensionRequest = Sfs2X.Requests.ExtensionRequest.New(M.cmd, sfsObj);
    cmdHandler.Send(M.cmd,extensionRequest);
    UnityEditorLog("1212 request 加入房间 roomId:"..tostring(roomId).." token:"..tostring(token))
end
return M;
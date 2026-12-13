---
--- Created by Administrator.
--- DateTime: 2018/4/27 17:20
--- Des: 错误信息
---
local M = {}

local tbl = {

    { id = 1, content = "失败" },
    -- {id = 2, content="你已经在其它游戏当中"},
    -- {id = 3, content="游戏没有开放"},
    { id = 4, content = "系统错误" },
    { id = 5, content = "非法操作" },
    { id = 6, content = "参数为空" },
    { id = 7, content = "参数错误" },
    -- {id = 100, content="服务器报错"},

    { id = 101, content = "账号已经登录" },
    { id = 102, content = "账号被封" },
    { id = 103, content = "房卡不足" },
    { id = 104, content = "创建房间失败" },
    { id = 105, content = "加入房间失败，房间不存在" },
    { id = 106, content = "游戏已经开始，请等待下一局开始" },
    { id = 107, content = "房间满人" },
    { id = 108, content = "游戏已结束" },
    { id = 109, content = "游戏已开始或重复发送指令" },
    { id = 110, content = "出牌错误" },
    { id = 111, content = "操作错误" },
    { id = 112, content = "摸牌错误" },
    { id = 113, content = "申请退出错误" },
    { id = 114, content = "获取开房列表错误" },
    { id = 115, content = "获取战绩列表错误" },
    { id = 116, content = "获取录像回放信息错误" },
    { id = 117, content = "重连错误" },
    { id = 118, content = "PASS错误,只能出牌" },
    { id = 119, content = "房间不存在或已解散" },
    { id = 120, content = "重复操作" },
    { id = 121, content = "重复的动作" },
    -- {id = 122, content="解散请求太频繁"},

    { id = 130, content = "已在房间中" },
    { id = 131, content = "房间已经解散" },

    { id = 218, content = "玩家游戏中无法操作" },

    { id = 331, content = "游戏规则错误" },
    { id = 332, content = "房间模版错误" },
    { id = 333, content = "存在解散申请或者不允许连续申请解散" },
    { id = 334, content = "令牌错误" },
    { id = 335, content = "D币不足" },
    { id = 336, content = "房卡不足" },
    { id = 337, content = "您的积分不足，请联系管理员" },
    { id = 338, content = "申请分数低于房间最小额度" },
    { id = 339, content = "非准备阶段" },
    { id = 340, content = "麻券不足" },
    { id = 337, content = "金币不足" },
    { id = 338, content = "申请分数低于房间最小额度" },
    { id = 339, content = "请取消托管" },
    { id = 340, content = "下注分数错误" },
    { id = 341, content = "硬叫局 不能弃牌" },
    { id = 342, content = "房间已结束" },
    { id = 343, content = "重复动作" },
    { id = 344, content = "游戏尚未开始" },
    { id = 345, content = "无效行为" },
    { id = 346, content = "已在提起执行列表中" },
    { id = 347, content = "俱乐部分数不足" },
    { id = 348, content = "小局结算后才能退出房间" },
    { id = 349, content = "已超过提前操作时间" },
    { id = 350, content = "倒水" },
    { id = 351, content = "人数上限" },

    { id = 431, content = "	牛豆不足" },
    { id = 432, content = "	已达到下注最高额" },
    { id = 434, content = "	令牌错误" },
    { id = 435, content = "	游戏尚未开始" },
    { id = 436, content = "	游戏已开始" },
    { id = 437, content = "	玩家处于非静止状态" },
    { id = 438, content = "	领取救济金超过次数" },
    { id = 441, content = "	正在坐庄" },
    { id = 442, content = "	非正在坐庄" },
    { id = 443, content = "	在庄家列表" },
    { id = 444, content = "	不在团队中" },
    { id = 445, content = "	没有庄家" },
    { id = 446, content = "	最后一回合" },
    { id = 447, content = "	非投注阶段" },
    { id = 448, content = "	玩家正在投注" },
    { id = 449, content = " 牛豆过多" },
    { id = 450, content = " 人数不足" },

    { id = 531, content = " 牛豆不足" },
    { id = 532, content = "	牛豆过多" },
    { id = 533, content = "	投注超出限额" },
    { id = 534, content = "	不在俱乐部" },
    { id = 535, content = "	不在该房间" },
    { id = 536, content = "	不在庄家列表中" },
    { id = 537, content = "	非法参数" },
    { id = 538, content = "	单挑机会被抢走了" },
    { id = 539, content = "	非准备阶段" },
    { id = 541, content = "	单挑阶段 无法投注" },
    { id = 542, content = "	打扫数据切庄中----无法操作" },
    { id = 543, content = "	单挑玩家不能离开" },
    { id = 544, content = "	房间调整中" },
    { id = 545, content = "	没牌" },
    { id = 546, content = "	非投注阶段" },
    { id = 547, content = "	玩家正在投注" },
    { id = 548, content = " 玩家正在逃跑" },
    { id = 550, content = " 权限不足" },
    { id = 551, content = " 俱乐部房卡不足" },
    { id = 552, content = " 金币不足" },
    { id = 553, content = " 申请分数低于房间最小额度" },
    { id = 554, content = " 庄家才能确认" },
    { id = 555, content = " 请勿重复确认" },
    { id = 556, content = " 该回合并未投注" },
    { id = 557, content = " 非撤注阶段，禁止撤注" },

    { id = 5000, content = "俱乐部已达到上限" },
    { id = 5001, content = "俱乐部名称已存在" },
    { id = 5002, content = "创建俱乐部失败" },
    { id = 5003, content = "退出俱乐部失败" },
    { id = 5004, content = "解散俱乐部失败" },
    { id = 5005, content = "还有在线房间，无法解散俱乐部" },
    { id = 5006, content = "俱乐部不存在或者已解散" },
    { id = 5007, content = "玩家不在俱乐部中" },
    { id = 5008, content = "房间唯一编号获取失败" },
    { id = 5009, content = "没有权限" },
    { id = 5010, content = "非法行为" },
    { id = 5011, content = "此房间已经开始游戏" },
    { id = 5012, content = "房间维护中" },
    { id = 5013, content = "非法操作" },
    { id = 5014, content = "无效的参数" },
    { id = 5015, content = "输入的邀请码无效" },
    { id = 5016, content = "不允许的行为" },
    { id = 5017, content = "俱乐部满员" },
    { id = 5018, content = "玩家已加入该俱乐部" },
    { id = 5020, content = "成员分数清零才能踢出" },
    { id = 5022, content = "已申请加入该俱乐部，请等待审核" },
    { id = 5026, content = "有重复玩家" },
    { id = 5027, content = "俱乐部已合并，无法解散" },

    { id = 5401, content = "游戏中不能离开" },
    { id = 5402, content = "游戏中途不能准备" },

    -- 房间会话门禁(reconnectToken)
    { id = -401, content = "房间会话失效,请重新进入房间" },

}

local _idTbl = {}

for i, v in ipairs(tbl) do
    _idTbl[v.id] = v.content
end

function M.idToContent(id)
    local content = _idTbl[id]
    if not content then
        return string.format("未知错误[%d]",id)
    end
    return content
end

return M
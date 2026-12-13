local M = {}

M.LoginViewShowing = false     -- 登陆界面中

M.CheckVersion = false         -- 检查版本号

M.LoadedGameResource = {}      -- 已加载游戏 key:游戏id,value:是否已加载过

M.AddGameCmd = {}              -- 加载对应游戏的Cmd key:游戏id,value:加载func

M.ReconnectLogin = false       -- 断线重连登陆

M.CurGameCode = 0              -- 当前游戏id

M.CurClubId = 0               -- 进入当前牌桌时的"来源俱乐部"(玩家正在看的那个俱乐部id)。
                              -- 合并俱乐部里牌桌归属创建者的副俱乐部,而中途加入者可能属于树里另一个俱乐部;
                              -- 结算/退出后必须返回玩家自己来源的俱乐部(否则查该副俱乐部积分会报"未知错误"且为空)。

M.UrlRoomId = nil              -- Url自动进入房间 --------------------> 注意:用完一定要清空

M.ShowAD = true                -- 显示广告

M.EnabledGameZones = {}        -- 服务端启用的游戏zone列表（由1008协议填充）

M.ReconnectMaskContent = nil   -- 重连遮罩文案覆盖:非nil时StartReconnect显示这个文案而不是"网络重连中"。
                                -- 用于牌局进行中断线重连时避免"网络重连中"和游戏内等待提示来回跳字;
                                -- 由具体游戏面板在"一局进行中"区间设置、结束/退出时清空,Game.lua不需要认识具体游戏。

return M
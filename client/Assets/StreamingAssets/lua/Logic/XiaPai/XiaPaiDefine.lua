--
--

local M = {};

M.isZhuangjia = false;--是否为庄家标记
--玩家不为庄家时
M.PlayerPos={
    Cards = Vector3.New(0, 0, 0),
    Card5 = Vector3.New(0, 223, 0),
    CardHeap_Img = Vector3.New(515.6, 281.3, 0),
    Bet_GridLayout = Vector3.New(2, -9.25, 0),
    List = Vector3.New(-199, 364.5, 0),
    Innings_Txt = Vector3.New(-617, 503.5, 0),
    Player1 = Vector3.New(-761.2, 458.6, 0),
}
--玩家为庄家时
M.ZhuangJiaPos={
    Cards = Vector3.New(0, 0, 0),
    Card5 = Vector3.New(0, 223, 0),
    CardHeap_Img = Vector3.New(515.6, 281.3, 0),
    Bet_GridLayout = Vector3.New(2, -9.25, 0),
    List = Vector3.New(-199, 364.5, 0),
    Innings_Txt = Vector3.New(-617, 503.5, 0),
    Player1 = Vector3.New(-761.2, 458.6, 0),
}



return M;
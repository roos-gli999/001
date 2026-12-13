
--

JunLiMahjongEvent = {
	StartGame = "JunLiMahjong_StartGame",			--开始游戏
    SendCard = "JunLiMahjong_SendCard",				--发牌
    ZhuanPan = "JunLiMahjong_ZhuanPan",				--转盘
    GetCard = "JunLiMahjong_GetCard",				--摸牌
    Discard = "JunLiMahjong_Discard",				--出牌
    SelectCard = "JunLiMahjong_SelectCard",			--选中牌
    PengCard = "JunLiMahjong_PengCard",				--碰
    ChiCard = "JunLiMahjong_ChiCard",				--吃
    BuGang = "JunLiMahjong_BuGang",					--补杠
    MingGang = "JunLiMahjong_MingGang",				--明杠
    AnGang = "JunLiMahjong_AnGang",					--暗杠

    Initialization = "JunLiMahjong_Initialization",          
    ReconnectStackCard = "JunLiMahjong_ReconnectStackCard",          
    ReconnectHandCard = "JunLiMahjong_ReconnectHandCard",            
    ClearDesk = "JunLiMahjong_ClearDesk",   
    ShowEndCard = "JunLiMahjong_ShowEndCard",
    ResetAllHandCardsPos = "JunLiMahjong_ResetAllHandCardsPos",

    GameEnd = "JunLiMahjong_GameEnd",               -- game End
    ReturnMain = "JunLiMahjong_ReturnMain",         -- return main
    CreatedCard = "Created_Card_Successfully",         -- 创建手牌成功
    ShowAllCards = "ShowAllCards",         -- 显示所有玩家的手牌
    ShowAnGang = "ShowAnGang",          --显示暗杠--一般为探牌和小结算时显示
    SetSelectCardDiscolour = "SetSelectCardDiscolour",         -- 设置选择的牌变颜色
    ReplaceCard = "ReplaceCard",         -- 替换玩家的手牌，移除的牌不放在桌面的
    ShowRemainingCards = "ShowRemainingCards",         -- 显示剩余的卡
}
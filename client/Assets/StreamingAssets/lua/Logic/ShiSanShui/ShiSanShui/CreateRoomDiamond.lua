--创建房间消耗的钻石
local M = {
    {
        baNum = 12, --局数
        --玩家数，消耗的钻石数
        info = {
            {playerNum = 10, diamond = 13},
            {playerNum = 8, diamond = 11},
            {playerNum = 6, diamond = 8},
            {playerNum = 4, diamond = 6}
        }
    },
    {
        baNum = 24, --局数
        --玩家数，消耗的钻石数
        info = {
            {playerNum = 10, diamond = 24},
            {playerNum = 8, diamond = 22},
            {playerNum = 6, diamond = 19},
            {playerNum = 4, diamond = 17}
        }
    },
    {
        baNum = 36, --局数
        --玩家数，消耗的钻石数
        info = {
            {playerNum = 10, diamond = 32},
            {playerNum = 8, diamond = 30},
            {playerNum = 6, diamond = 27},
            {playerNum = 4, diamond = 25}
        }
    }
}
return M

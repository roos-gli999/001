local M = {}

M.FaceContent = {
    {abName="atlas/dynamicfacebaituo",fileName="BaiTuo",count=16,frame=16},
    {abName="atlas/dynamicfacecahan",fileName="CaHan",count=40,frame=20},
    {abName="atlas/dynamicfacechijing",fileName="ChiJing",count=16,frame=16},
    {abName="atlas/dynamicfacecry",fileName="cry",count=7,frame=7},
    {abName="atlas/dynamicfacedai",fileName="Dai",count=33,frame=11},
    {abName="atlas/dynamicfacejinyan",fileName="jy",count=12,frame=12},
    {abName="atlas/dynamicfacekun",fileName="s",count=39,frame=13},
    {abName="atlas/dynamicfacese",fileName="ss",count=8,frame=8},
    {abName="atlas/dynamicfaceshengqi",fileName="h",count=12,frame=12},
    {abName="atlas/dynamicfacetiaopi",fileName="TiaoPi",count=4,frame=4},
    {abName="atlas/dynamicfacetuxue",fileName="TuXue",count=13,frame=13},
    {abName="atlas/dynamicfacexiao",fileName="Xiao",count=6,frame=6},
    {abName="atlas/dynamicfaceyun",fileName="Yun",count=4,frame=4},
    {abName="atlas/dynamicfacezhuakuang",fileName="ZhuaKuang",count=4,frame=4},
}

M.InteractiveEmoticons = {
    [1] = {abName="atlas/faceeffectbomb",fileName="bomb",count=11,frame=11},
    [2] = {abName="atlas/faceeffectcheers",fileName="cheers",count=10,frame=10},
    [3] = {abName="atlas/faceeffectegg",fileName="egg",count=7,frame=7},
    [4] = {abName="atlas/faceeffectkiss",fileName="kiss",count=13,frame=13},
    [5] = {abName="atlas/faceeffectshoe",fileName="shoe",count=9,frame=9},
}

-- M.GameRule = {
--     [7] = {ms = "晋级赛" , rs = "满6人开" , jf = "每人1000积分,每局底分10" , ttgz = "第一轮1局6进3\n第二轮3局积分排行"},
--     [8] = {ms = "晋级赛" , rs = "满15人开" , jf = "每人1000积分,每局底分10" , ttgz = "第一轮1局15进12        第二轮1局12进9\n第三轮1局9进6        第四轮1局6进3\n第五轮3局积分排行"},
--     [9] = {ms = "晋级赛" , rs = "满30人开" , jf = "每人1000积分,每局底分10" , ttgz = "第一轮1局30进21        第二轮1局21进15\n第三轮1局15进12        第四轮1局12进9\n第五轮1局9进6           第六轮1局6进3\n第七轮3局积分排行"},

-- }
-- --青铜赛奖励
-- M.RankReward7 = {
--     [1] = {id = 6 , rewardText = "1元话费" },
--     -- [2] = {id = 3 , rewardText = "20钻石" },
--     -- [3] = {id = 2 , rewardText = "10钻石" },
--     -- [4] = {id = 1 , rewardText = "5钻石 " },
-- }
-- --白银赛奖励
-- M.RankReward8 = {
--     [1] = {id = 7 , rewardText = "2元话费" },
--     [2] = {id = 3 , rewardText = "10钻石" },
--     [3] = {id = 2 , rewardText = "5钻石" },
--     [4] = {id = 1 , rewardText = "3钻石" },
--     [5] = {id = 1 , rewardText = "3钻石" },
-- }
-- --黄金赛奖励
-- M.RankReward9 = {
--     [1] = {id = 8 , rewardText = "5元话费" },
--     [2] = {id = 5 , rewardText = "30钻石" },
--     [3] = {id = 4 , rewardText = "20钻石" },
--     [4] = {id = 3 , rewardText = "10钻石" },
--     [5] = {id = 3 , rewardText = "10钻石" },
--     [6] = {id = 3 , rewardText = "10钻石" },
--     [7] = {id = 2 , rewardText = "5钻石" },
--     [8] = {id = 2 , rewardText = "5钻石" },
-- }


--M.WordContent = {
--    "大家好，很高兴见到各位",
--    "快点拉，等到花儿都谢了",
--    "我是庄家，谁敢挑战我",
--    "风水轮流转，底裤都输光了",
--    "一点小钱，那都不是事",
--    "大家一起楞起来",
--    "不要走，决战到天亮",
--    "你真是一个天生的演员",
--}

M.WordContent = {
    "把握好时机",
    "不怕不怕就不怕",
    "很受伤",
    "欢快",
    "欢喜就好",
    "靠我的本领",
    "你的良心到底在哪里",
    "身骑白马",
}

M.EffectContent = {
    [1] = {abName="atlas/mahjongeffectgang",fileName="gang-",count=19,frame=19},
    [2] = {abName="atlas/mahjongeffecthu",fileName="hu-",count=19,frame=19},
    [3] = {abName="atlas/mahjongeffectpeng",fileName="peng-",count=19,frame=19},
    -- {abName="atlas/junlimahjongeffectfa",fileName="fa",count=10,frame=10},
    [4] = {abName="atlas/mahjongeffectzimo",fileName="ZiMo-",count=19,frame=19},
}

M.GameEndInfo = nil --总结算信息

return M
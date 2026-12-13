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

M.WordContent = {
    "快点吧，我等的花儿都谢了",
    "你的牌打的也太好了",
    "吐了个槽的，整个一个悲剧呀",
    "一手烂牌臭到底",
    "怎么炸弹这么多，我都被炸晕了",
    "投降输一半，速度投降吧",
    "不要吵了，有什么好吵的，专心玩牌吧",
    "大清早的，鸡都还没叫，慌什么嘛",
}

M.EffectContent = {
    [1] = {abName="atlas/mahjongeffectgang",fileName="gang-",count=19,frame=19},
    [2] = {abName="atlas/mahjongeffecthu",fileName="hu-",count=19,frame=19},
    [3] = {abName="atlas/mahjongeffectpeng",fileName="peng-",count=19,frame=19},
    [4] = {abName="atlas/mahjongeffectzimo",fileName="ZiMo-",count=19,frame=19},
}

M.GameEndInfo = nil --总结算信息

return M
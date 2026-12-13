local M = {};

    M.jettonListConfig = {1,5,10,50,100};
 --    M.createData={
 --        [1] = { shangZhuang = "5000",zhunRu = "10",shangXian = "1万", betList = {5, 10, 50, 100 ,500 }, },
 --        [2] = { shangZhuang = "10000",zhunRu = "100",shangXian = "5万", betList = {5, 10, 50, 100 ,500 }, },
 --        [3] = { shangZhuang = "30000",zhunRu = "300",shangXian = "10万", betList = {5, 10, 50, 100 ,500 }, },
 --        [4] = { shangZhuang = "50000",zhunRu = "500",shangXian = "20万", betList = {5, 10, 50, 100 ,500 }, },
 --        [5] = { shangZhuang = "0",zhunRu = "10",shangXian = "20万", betList = {5, 10, 50, 100 ,500 }, },
 --    }

 --    M.startPos = {
 --    	[1] = Vector3.New(471.7, 246.9, 0),
 --    	[2] = Vector3.New(471.7, 246.9, 0),
 --    	[3] = Vector3.New(471.7, 246.9, 0),
 --    	[4] = Vector3.New(471.7, 246.9, 0),
 --    	[5] = Vector3.New(471.7, 246.9, 0),
 --    	[6] = Vector3.New(471.7, 246.9, 0),
 --    	[7] = Vector3.New(471.7, 246.9, 0),
 --    	[8] = Vector3.New(471.7, 246.9, 0),
 --    	[9] = Vector3.New(471.7, 246.9, 0),
 --    	[10] = Vector3.New(471.7, 246.9, 0),
	-- }
	-- M.endPos = {
	-- 	[1] = Vector3.New(-510.2, 50.5, 0),
	-- 	[2] = Vector3.New(0, -15.2, 0),
	-- 	[3] = Vector3.New(506.7, 50.5, 0),
	-- 	[4] = Vector3.New(0, 222.6, 0),
	-- 	[5] = Vector3.New(0, 0, 0),
	-- }

    M.EffectContent = {
        [1] = {abName="atlas/gamecommoneffecthanpaidikdongha",fileName="hanpaidikdongha-",count=6,frame=6}, --喊牌扑克底框动画
        [2] = {abName="atlas/gamecommoneffecthuoyianxiaog",fileName="huoyianxiaog-",count=14,frame=14}, --赢家牌面火焰动画
    }

    M.InteractiveEmoticons = {
        [1] = {abName="atlas/faceeffectbomb",fileName="bomb",count=11,frame=11},
        [2] = {abName="atlas/faceeffectcheers",fileName="cheers",count=10,frame=10},
        [3] = {abName="atlas/faceeffectegg",fileName="egg",count=7,frame=7},
        [4] = {abName="atlas/faceeffectkiss",fileName="kiss",count=13,frame=13},
        [5] = {abName="atlas/faceeffectshoe",fileName="shoe",count=9,frame=9},
    }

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

    M.WordContent = {
        "我喜欢你",
        "大家好，很高兴见到各位",
        "这把牌全垒打有希望了",
        "快点呀，我等的花都谢了",
        "这一手牌有毒啊",
        "我讨厌你",
        "这局我赢定了",
    }
    M.Sound ={
        {id = 1, soundId = 70016, content = "我喜欢你"},
        {id = 2, soundId = 70017, content = "大家好，很高兴见到各位"},
        {id = 3, soundId = 70018, content = "这把牌全垒打有希望了"},
        {id = 4, soundId = 70019, content = "快点呀，我等的花都谢了"},
        {id = 5, soundId = 70020, content = "这一手牌有毒啊"},
        {id = 6, soundId = 70021, content = "我讨厌你"},
        {id = 7, soundId = 70022, content = "这局我赢定了"}
    }
    M.apeed = 1
return M;
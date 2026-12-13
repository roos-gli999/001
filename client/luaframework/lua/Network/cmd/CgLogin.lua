require "BaseCmd"
CgLogin = BaseCmd:new();
local this = CgLogin;
local Event = require "events";

function CgLogin:Init()
	-- 初始化各种监听
	return self;
end

function CgLogin.Proccess(data)
	local content = data:ReadString();
	logWarn('CgLogin.Proccess--->>>'..content);
end
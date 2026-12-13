---
--- 统一重连门禁: 单飞请求 / 超时解除 / 增量广播排队 / 快照后 drain
--- 四游戏面板各自 New 一个实例,互不共享。
---
local M = {}

-- opts:
--   timeoutSec  超时强制 end (默认 8)
--   onTimeout   function() 超时回调(可选)
function M.New(opts)
    opts = opts or {}
    local self = {
        active = false,
        pending = nil, -- 只保留最新一条关键增量
        timeoutSec = opts.timeoutSec or 8,
        onTimeout = opts.onTimeout,
        _timer = nil,
        _token = 0, -- 每次 begin 递增,超时回调校验防串扰
    }

    function self:IsActive()
        return self.active == true
    end

    -- 开始重连窗口。若已在重连中返回 false(去重)。
    function self:TryBegin()
        if self.active then
            return false
        end
        self.active = true
        self.pending = nil
        self._token = self._token + 1
        local token = self._token
        if self._timer then
            pcall(function() self._timer:Stop() end)
            self._timer = nil
        end
        self._timer = Timer.New(function()
            if self.active and self._token == token then
                print("[ReconnectGate] 重连超时,强制解除拦截")
                self.active = false
                local timeoutPending = self.pending
                self.pending = nil
                if self.onTimeout then
                    pcall(self.onTimeout, timeoutPending)
                end
            end
        end, self.timeoutSec, 1, false)
        self._timer:Start()
        return true
    end

    -- 强制进入重连(不查重,用于二次纠错等)
    function self:ForceBegin()
        self.active = false
        return self:TryBegin()
    end

    -- 结束重连窗口。返回排队的最新增量(可能为 nil)。
    function self:End()
        if self._timer then
            pcall(function() self._timer:Stop() end)
            self._timer = nil
        end
        self.active = false
        local pending = self.pending
        self.pending = nil
        return pending
    end

    -- 重连期间缓存增量;只保留最新一条。返回 true 表示已入队应跳过即时处理。
    function self:QueueLatest(msg)
        if not self.active then
            return false
        end
        self.pending = msg
        return true
    end

    -- 取出并清空排队消息
    function self:TakePending()
        local pending = self.pending
        self.pending = nil
        return pending
    end

    function self:Reset()
        if self._timer then
            pcall(function() self._timer:Stop() end)
            self._timer = nil
        end
        self.active = false
        self.pending = nil
    end

    return self
end

return M

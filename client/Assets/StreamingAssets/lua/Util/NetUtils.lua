---
--- Created by Administrator.
--- DateTime: 2018/5/30 10:23
--- Des: 网络工具
---
require "Common.define"

local M = {}

---@param s string
function M.urlEncode(s)
    s = string.gsub(s, "([^%w%.%- ])", function(c) return string.format("%%%02X", string.byte(c)) end)
    return string.gsub(s, " ", "+")
end

---@param s string
function M.urlDecode(s)
    s = string.gsub(s, '%%(%x%x)', function(h) return string.char(tonumber(h, 16)) end)
    return s
end

return M

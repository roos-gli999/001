-- 出牌错误码
local outErrorCode = {
    [1] = "正常出牌",
    [0] = "不要/要不起",
    [-1] = "小于目标牌",
    [-3] = "不允许过牌",
    [-4] = "不能比较",
    [-5] = "不支持的操作",
    [-6] = "出牌是空",
    [-7] = "比牌错误",
    [-9] = "非法操作",
    [-11] = "不符合出牌规则",
    [-12] = "不存在的手牌",
    [-14] = "出牌错误",
    [-15] = "对家报单，必须出最大单张"
}
local M = {}
function M.idToCode(code)
    if outErrorCode[code] then
        return outErrorCode[code]
    else
        return "outErrorCode=[" .. code .. "]"
    end
end
return M

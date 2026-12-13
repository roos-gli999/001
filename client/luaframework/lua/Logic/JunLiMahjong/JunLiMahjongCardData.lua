local M = {}

function M.Reset()
	M.Players = {
		[1] = {handCard = {} , outCard = {} , groupCard = {} },
		[2] = {handCard = {} , outCard = {} , groupCard = {} },
		[3] = {handCard = {} , outCard = {} , groupCard = {} },
		[4] = {handCard = {} , outCard = {} , groupCard = {} },
	}
end

M.Players = {
	[1] = {handCard = {} , outCard = {} , groupCard = {} },
	[2] = {handCard = {} , outCard = {} , groupCard = {} },
	[3] = {handCard = {} , outCard = {} , groupCard = {} },
	[4] = {handCard = {} , outCard = {} , groupCard = {} },
}

return M
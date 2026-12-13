--2018.8.9 wen new

ObjectPool = 
{ 
	root,		-- 对象所在的父节点 transform
	prefab,		-- 对象生成使用的预制 GameObject
	usedList,	-- 正在使用的对象 { id(number), object(GameObject) }
	unusedList,	-- 未使用的对象 { id(number), object(GameObject) }	
	counter,	-- 计数器
}

ObjectPool.__index = ObjectPool 

-- 构造函数
-- @param root (Transform) 对象池根节点
-- @param prefab (GameObject) 对象模板
function ObjectPool:New(root, prefab) 
    local self = {}  
    setmetatable(self, ObjectPool)
    self.root = root
    self.prefab = prefab
	self.usedList = {}
	self.unusedList = {}
	self.objectList = {}
	self.counter = 0
    return self 
end

-- 预加载
-- @param amount (number) 预加载数量
function ObjectPool:Preload(amount)
   local needAmount = amount - #self.unusedList

   if needAmount <= 0 then return end

   for i = 1, needAmount do
		self.counter = self.counter + 1
		local obj = GameObject.Instantiate(self.prefab)
		obj.name = self.counter
		local trans = obj.transform	
		trans.parent = self.root
		trans.localScale = Vector3.one
		local objTable = { id = self.counter, object = obj }
		table.insert(self.unusedList, objTable)		
		obj:SetActive(false)		
	end
end

-- 生产
-- @param active (boolean)是否激活（可选）
-- @retrun 对象的Transform, 对象在对象池中的唯一ID (number)
function ObjectPool:Spawn(active) 	
	active = active ~= false
		
    if #self.unusedList > 0 then		

		local objTable = table.remove(self.unusedList, 1)			
		table.insert(self.usedList, objTable)
		
		if active then
			objTable.object:SetActive(true)
		else
			objTable.object:SetActive(false)
		end

		return objTable.object.transform, objTable.id
	else
		self.counter = self.counter + 1
		local obj = GameObject.Instantiate(self.prefab)
		obj.name = self.counter
		local trans = obj.transform	
		trans.parent = self.root
		--obj.name = string.gsub(obj.name, 'Prefab%(Clone%)', ' ')..self.counter	-- 	
		trans.localScale = Vector3.one
		--trans.localPosition = Vector3.zero

		local objTable = { id = self.counter, object = obj }
		table.insert(self.usedList, objTable)

		if active then
			objTable.object:SetActive(true)
		else
			objTable.object:SetActive(false)
		end

		return objTable.object.transform, objTable.id
	end
end

-- 回收
-- @param obj (GameObject) 回收的对象 
function ObjectPool:Despawn(obj)
	for k, v in ipairs(self.usedList) do
		if v.object == obj then			
			local objTable = table.remove(self.usedList, k)		
			objTable.object:SetActive(false)
			table.insert(self.unusedList, objTable)				
			return -- break
		end
	end
end

-- 回收全部
function ObjectPool:DespawnAll()	
	local count = #self.usedList
	while count > 0 do
		for i = 1, count do				
			local objTable = table.remove(self.usedList, 1)
			objTable.object:SetActive(false)
			table.insert(self.unusedList, objTable)		
		end
		count = #self.usedList
	end	
end

-- 销毁对象池
function ObjectPool:Destroy()
	GameObject.DestroyImmediate(self.root.gameObject, true)
	GameObject.DestroyImmediate(self.prefab, true)		
	self.root = nil
	self.prefab = nil
	self.usedList = nil	
	self.unusedList = nil
	self.counter = nil
end
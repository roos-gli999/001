---
--- Created by Administrator.
--- DateTime: 2018/3/29 10:50
---
require "Logic.Object.class"
require "Logic.FSM.FSMLogic"

---@class BaseGObject
BaseGObject = class();

function BaseGObject:ctor()
    self.CanLogic = true;
    self.FSMLogic = FSMLogic.new(self);
    --print("BaseGObject.ctor:"..tostring(self));
end
---
--- Created by Administrator.
--- DateTime: 2018/3/29 10:40
--- Des 状态机逻辑
---
require "Logic.Object.class"
require "Logic.FSM.StateMachine"

FSMLogic = class()

function FSMLogic:ctor(obj)
    self.StateMachine = StateMachine.new()
    self.StateMachine.Owner = obj
end

function FSMLogic:SetObj(obj)
    self.StateMachine.Owner = obj
end

function FSMLogic:Update()
    if nil ~= self.StateMachine and self.CanLogic == true then
        self.StateMachine:UpdateStateMachine()
    end
end

function FSMLogic:Reset(obj)
    self.StateMachine = StateMachine.new()
    self.StateMachine.Owner = obj
end
---
--- Created by Administrator.
--- DateTime: 2018/3/29 10:28
--- Des 状态机
---
require "Logic.Object.class"

StateMachine = class()

function StateMachine:ctor()
    self.Owner = nil
    self.CurrentState = nil
    self.PreviousState = nil
    self.GlobalState = nil
end

function StateMachine:SetCurrentState(state)
    self.CurrentState = state
end

function StateMachine:SetPreviousState(state)
    self.PreviousState = state
end

function StateMachine:SetGlobalState(state)
    self.GlobalState = state
end

function StateMachine:ChangeState(newState)

    if nil ~= self.CurrentState and newState ~= self.CurrentState then
        self.CurrentState.Exit(self.Owner)
    end

    self.CurrentState = newState
    if nil ~= self.CurrentState then
        self.CurrentState.Enter(self.Owner)
    else
        print("state is nil")
    end
end

function StateMachine:ReverToPreviousState()
    if nil ~= self.PreviousState then
        self:ChangeState(self.PreviousState)
    end
end

function StateMachine:IsInState(state)
    return state == self.CurrentState
end

function StateMachine:UpdateStateMachine()
    if nil ~= self.GlobalState then
        self.GlobalState.Excute(self.Owner)
    else
        if nil ~= self.CurrentState then
            self.CurrentState.Execute(self.Owner)
        end
    end
end
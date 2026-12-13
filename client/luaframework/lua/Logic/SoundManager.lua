require "Common.define"
require "Common.GameEvent"
local Event = require "events"
local soundTable = require "ConfigTable.sound"


--管理器--
SoundManager = {}
local this = SoundManager

function SoundManager.Init()
	for k, v in pairs(soundTable) do
		soundMgr:AddSoundInfo(v.Id, v.Name, v.FullPathName, v.PanLevel, v.Volume, v.MinDistance, v.Spread, v.IsLoop, v.Delay, v.FadeInTime, v.FadeOutTime, v.CurMaxPlayingCount, v.Priority)
	end

	Event.AddListener(GameEvent.PlayBGM,this.PlayBGM)
	Event.AddListener(GameEvent.PlaySFX,this.PlaySFX)
	Event.AddListener(GameEvent.OpenBGM,this.EnableBGM)
	Event.AddListener(GameEvent.CloseBGM,this.DisableBGM)
	Event.AddListener(GameEvent.OpenSFX,this.EnableSFX)
	Event.AddListener(GameEvent.CloseSFX,this.DisableSFX)
	Event.AddListener(GameEvent.SFXVolume,this.SFXVolume)
	Event.AddListener(GameEvent.BGMVolume,this.BGMVolume)
end

function SoundManager.PlayBGM(soundId)
	soundMgr:PlayBGMusic(soundId)
end

function SoundManager.PlaySFX(soundId)
	soundMgr:PlaySoundEffect(soundId)
end

function SoundManager.EnableBGM()
	soundMgr.EnableBGM = true
end

function SoundManager.DisableBGM()
	soundMgr.EnableBGM = false
end

function SoundManager.EnableSFX()
	soundMgr.EnableSFX = true
end

function SoundManager.DisableSFX()
	soundMgr.EnableSFX = false
end

function SoundManager.SFXVolume(volume)
	soundMgr:SetSFXVolume(volume)
end

function SoundManager.BGMVolume(volume)
	soundMgr:SetBGAudioSourceVolume(volume)
end
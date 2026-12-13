using System;
using LuaFramework;
using LuaInterface;
using UnityEngine;

public class LuaFramework_SoundManagerWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(SoundManager), typeof(Manager));
		L.RegFunction("LoadAudioClip", LoadAudioClip);
		L.RegFunction("LoadClip", LoadClip);
		L.RegFunction("CanPlayBackSound", CanPlayBackSound);
		L.RegFunction("PlayBacksound", PlayBacksound);
		L.RegFunction("CanPlaySoundEffect", CanPlaySoundEffect);
		L.RegFunction("Play", Play);
		L.RegFunction("AddSoundInfo", AddSoundInfo);
		L.RegFunction("PlayBGMusic", PlayBGMusic);
		L.RegFunction("PlaySoundEffect", PlaySoundEffect);
		L.RegFunction("SetBGAudioSourceVolume", SetBGAudioSourceVolume);
		L.RegFunction("SetSFXVolume", SetSFXVolume);
		L.RegFunction("__eq", op_Equality);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int LoadAudioClip(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SoundManager obj = (SoundManager)ToLua.CheckObject<SoundManager>(L, 1);
			string path = ToLua.CheckString(L, 2);
			AudioClip o = obj.LoadAudioClip(path);
			ToLua.PushSealed(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int LoadClip(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SoundManager obj = (SoundManager)ToLua.CheckObject<SoundManager>(L, 1);
			string bundle = ToLua.CheckString(L, 2);
			string clipName = ToLua.CheckString(L, 3);
			AudioClip o = obj.LoadClip(bundle, clipName);
			ToLua.PushSealed(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int CanPlayBackSound(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			bool value = ((SoundManager)ToLua.CheckObject<SoundManager>(L, 1)).CanPlayBackSound();
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PlayBacksound(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SoundManager obj = (SoundManager)ToLua.CheckObject<SoundManager>(L, 1);
			string name = ToLua.CheckString(L, 2);
			bool canPlay = LuaDLL.luaL_checkboolean(L, 3);
			obj.PlayBacksound(name, canPlay);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int CanPlaySoundEffect(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			bool value = ((SoundManager)ToLua.CheckObject<SoundManager>(L, 1)).CanPlaySoundEffect();
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Play(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SoundManager obj = (SoundManager)ToLua.CheckObject<SoundManager>(L, 1);
			AudioClip clip = (AudioClip)ToLua.CheckObject(L, 2, typeof(AudioClip));
			Vector3 position = ToLua.ToVector3(L, 3);
			obj.Play(clip, position);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddSoundInfo(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 14);
			SoundManager obj = (SoundManager)ToLua.CheckObject<SoundManager>(L, 1);
			int id = (int)LuaDLL.luaL_checknumber(L, 2);
			string name = ToLua.CheckString(L, 3);
			string fullPath = ToLua.CheckString(L, 4);
			float panLevel = (float)LuaDLL.luaL_checknumber(L, 5);
			float volume = (float)LuaDLL.luaL_checknumber(L, 6);
			float minDistance = (float)LuaDLL.luaL_checknumber(L, 7);
			float spread = (float)LuaDLL.luaL_checknumber(L, 8);
			bool isLoop = LuaDLL.luaL_checkboolean(L, 9);
			float delay = (float)LuaDLL.luaL_checknumber(L, 10);
			float fadeInTime = (float)LuaDLL.luaL_checknumber(L, 11);
			float fadeOutTime = (float)LuaDLL.luaL_checknumber(L, 12);
			int maxPlayingCount = (int)LuaDLL.luaL_checknumber(L, 13);
			int priority = (int)LuaDLL.luaL_checknumber(L, 14);
			obj.AddSoundInfo(id, name, fullPath, panLevel, volume, minDistance, spread, isLoop, delay, fadeInTime, fadeOutTime, maxPlayingCount, priority);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PlayBGMusic(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SoundManager obj = (SoundManager)ToLua.CheckObject<SoundManager>(L, 1);
			int soundId = (int)LuaDLL.luaL_checknumber(L, 2);
			obj.PlayBGMusic(soundId);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PlaySoundEffect(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SoundManager obj = (SoundManager)ToLua.CheckObject<SoundManager>(L, 1);
			int soundId = (int)LuaDLL.luaL_checknumber(L, 2);
			obj.PlaySoundEffect(soundId);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetBGAudioSourceVolume(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SoundManager obj = (SoundManager)ToLua.CheckObject<SoundManager>(L, 1);
			float bGAudioSourceVolume = (float)LuaDLL.luaL_checknumber(L, 2);
			obj.SetBGAudioSourceVolume(bGAudioSourceVolume);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetSFXVolume(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SoundManager obj = (SoundManager)ToLua.CheckObject<SoundManager>(L, 1);
			float sFXVolume = (float)LuaDLL.luaL_checknumber(L, 2);
			obj.SetSFXVolume(sFXVolume);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int op_Equality(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			UnityEngine.Object obj = (UnityEngine.Object)ToLua.ToObject(L, 1);
			UnityEngine.Object obj2 = (UnityEngine.Object)ToLua.ToObject(L, 2);
			bool value = obj == obj2;
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

using System;
using LuaFramework;
using LuaInterface;
using UnityEngine;

public class LuaFramework_ResourceManagerWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(ResourceManager), typeof(Manager));
		L.RegFunction("Initialize", Initialize);
		L.RegFunction("SyncLoadSprite", SyncLoadSprite);
		L.RegFunction("LoadSprite", LoadSprite);
		L.RegFunction("SyncLoadTexture", SyncLoadTexture);
		L.RegFunction("LoadTexture", LoadTexture);
		L.RegFunction("UnloadAssetBundle", UnloadAssetBundle);
		L.RegFunction("LoadPrefab", LoadPrefab);
		L.RegFunction("PreloadAllBundles", PreloadAllBundles);
		L.RegFunction("LoadAssetBundle", LoadAssetBundle);
		L.RegFunction("__eq", op_Equality);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Initialize(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			((ResourceManager)ToLua.CheckObject<ResourceManager>(L, 1)).Initialize();
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SyncLoadSprite(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 4);
			ResourceManager obj = (ResourceManager)ToLua.CheckObject<ResourceManager>(L, 1);
			string abpath = ToLua.CheckString(L, 2);
			string spriteName = ToLua.CheckString(L, 3);
			LuaFunction callback = ToLua.CheckLuaFunction(L, 4);
			obj.SyncLoadSprite(abpath, spriteName, callback);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int LoadSprite(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 4);
			ResourceManager obj = (ResourceManager)ToLua.CheckObject<ResourceManager>(L, 1);
			string abpath = ToLua.CheckString(L, 2);
			string spriteName = ToLua.CheckString(L, 3);
			LuaFunction callback = ToLua.CheckLuaFunction(L, 4);
			obj.LoadSprite(abpath, spriteName, callback);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SyncLoadTexture(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 4);
			ResourceManager obj = (ResourceManager)ToLua.CheckObject<ResourceManager>(L, 1);
			string abpath = ToLua.CheckString(L, 2);
			string textureName = ToLua.CheckString(L, 3);
			LuaFunction callback = ToLua.CheckLuaFunction(L, 4);
			obj.SyncLoadTexture(abpath, textureName, callback);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int LoadTexture(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 4);
			ResourceManager obj = (ResourceManager)ToLua.CheckObject<ResourceManager>(L, 1);
			string abpath = ToLua.CheckString(L, 2);
			string textureName = ToLua.CheckString(L, 3);
			LuaFunction callback = ToLua.CheckLuaFunction(L, 4);
			obj.LoadTexture(abpath, textureName, callback);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int UnloadAssetBundle(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			ResourceManager obj = (ResourceManager)ToLua.CheckObject<ResourceManager>(L, 1);
			string abpath = ToLua.CheckString(L, 2);
			obj.UnloadAssetBundle(abpath);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int LoadPrefab(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 4);
			ResourceManager obj = (ResourceManager)ToLua.CheckObject<ResourceManager>(L, 1);
			string abName = ToLua.CheckString(L, 2);
			string[] assetNames = ToLua.CheckStringArray(L, 3);
			LuaFunction func = ToLua.CheckLuaFunction(L, 4);
			obj.LoadPrefab(abName, assetNames, func);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PreloadAllBundles(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			((ResourceManager)ToLua.CheckObject<ResourceManager>(L, 1)).PreloadAllBundles();
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int LoadAssetBundle(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			ResourceManager obj = (ResourceManager)ToLua.CheckObject<ResourceManager>(L, 1);
			string abname = ToLua.CheckString(L, 2);
			AssetBundle obj2 = obj.LoadAssetBundle(abname);
			ToLua.Push(L, obj2);
			return 1;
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

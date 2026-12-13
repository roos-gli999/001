using System;
using LuaFramework;
using LuaInterface;
using UnityEngine;

public class LuaFramework_NativeManagerWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(NativeManager), typeof(MonoBehaviour));
		L.RegFunction("CallNative", CallNative);
		L.RegFunction("OnWechatAuthResp", OnWechatAuthResp);
		L.RegFunction("SetMahjongTileOffset", SetMahjongTileOffset);
		L.RegFunction("__eq", op_Equality);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int CallNative(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 4);
			NativeManager obj = (NativeManager)ToLua.CheckObject<NativeManager>(L, 1);
			string className = ToLua.CheckString(L, 2);
			string methodName = ToLua.CheckString(L, 3);
			string args = ToLua.CheckString(L, 4);
			obj.CallNative(className, methodName, args);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int OnWechatAuthResp(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			NativeManager obj = (NativeManager)ToLua.CheckObject<NativeManager>(L, 1);
			string json = ToLua.CheckString(L, 2);
			obj.OnWechatAuthResp(json);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetMahjongTileOffset(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 4);
			NativeManager obj = (NativeManager)ToLua.CheckObject<NativeManager>(L, 1);
			GameObject tile = (GameObject)ToLua.CheckObject<GameObject>(L, 2);
			float x = (float)LuaDLL.luaL_checknumber(L, 3);
			float y = (float)LuaDLL.luaL_checknumber(L, 4);
			obj.SetMahjongTileOffset(tile, x, y);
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

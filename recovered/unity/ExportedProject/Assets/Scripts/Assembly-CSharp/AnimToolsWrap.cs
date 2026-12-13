using System;
using LuaInterface;
using UnityEngine;

public class AnimToolsWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(AnimTools), typeof(MonoBehaviour));
		L.RegFunction("PlayAnim", PlayAnim);
		L.RegFunction("__eq", op_Equality);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PlayAnim(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 7);
			AnimTools obj = (AnimTools)ToLua.CheckObject<AnimTools>(L, 1);
			string abName = ToLua.CheckString(L, 2);
			string fileName = ToLua.CheckString(L, 3);
			int fileCount = (int)LuaDLL.luaL_checknumber(L, 4);
			int loopCount = (int)LuaDLL.luaL_checknumber(L, 5);
			int frame = (int)LuaDLL.luaL_checknumber(L, 6);
			LuaFunction luaFunc = ToLua.CheckLuaFunction(L, 7);
			obj.PlayAnim(abName, fileName, fileCount, loopCount, frame, luaFunc);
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
			UnityEngine.Object obj = ToLua.ToObject(L, 1) as UnityEngine.Object;
			UnityEngine.Object obj2 = ToLua.ToObject(L, 2) as UnityEngine.Object;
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

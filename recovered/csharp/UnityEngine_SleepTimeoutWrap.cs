using System;
using LuaInterface;
using UnityEngine;

public class UnityEngine_SleepTimeoutWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(SleepTimeout), typeof(object));
		L.RegFunction("New", _CreateUnityEngine_SleepTimeout);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.RegConstant("NeverSleep", -1.0);
		L.RegConstant("SystemSetting", -2.0);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateUnityEngine_SleepTimeout(IntPtr L)
	{
		try
		{
			if (LuaDLL.lua_gettop(L) == 0)
			{
				SleepTimeout o = new SleepTimeout();
				ToLua.PushSealed(L, o);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: UnityEngine.SleepTimeout.New");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

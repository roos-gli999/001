using System;
using LuaInterface;
using Sfs2X.Core;

public class Sfs2X_Core_EventListenerDelegateWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(EventListenerDelegate), typeof(object));
		L.RegFunction("New", _CreateSfs2X_Core_EventListenerDelegate);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.RegVar("Handler", get_Handler, null);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateSfs2X_Core_EventListenerDelegate(IntPtr L)
	{
		try
		{
			int num = LuaDLL.lua_gettop(L);
			if (num == 1 && TypeChecker.CheckTypes<LuaFunction>(L, 1))
			{
				EventListenerDelegate o = new EventListenerDelegate(ToLua.ToLuaFunction(L, 1));
				ToLua.PushObject(L, o);
				return 1;
			}
			if (num == 1 && TypeChecker.CheckTypes<Action<BaseEvent>>(L, 1))
			{
				EventListenerDelegate o2 = new EventListenerDelegate((Action<BaseEvent>)ToLua.ToObject(L, 1));
				ToLua.PushObject(L, o2);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: Sfs2X.Core.EventListenerDelegate.New");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Handler(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Action<BaseEvent> handler = ((EventListenerDelegate)obj).Handler;
			ToLua.Push(L, handler);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Handler on a nil value");
		}
	}
}

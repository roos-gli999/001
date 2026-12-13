using System;
using System.Collections.Generic;
using LuaInterface;
using Sfs2X.Core;

public class Sfs2X_Core_BaseEventWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(BaseEvent), typeof(object));
		L.RegFunction("get_Item", get_Item);
		L.RegFunction("set_Item", set_Item);
		L.RegFunction("New", _CreateSfs2X_Core_BaseEvent);
		L.RegVar("this", _this, null);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.RegVar("Params", get_Params, null);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateSfs2X_Core_BaseEvent(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 0:
			{
				BaseEvent o2 = new BaseEvent();
				ToLua.PushObject(L, o2);
				return 1;
			}
			case 1:
			{
				BaseEvent o = new BaseEvent((Dictionary<string, object>)ToLua.CheckObject(L, 1, typeof(Dictionary<string, object>)));
				ToLua.PushObject(L, o);
				return 1;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: Sfs2X.Core.BaseEvent.New");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _get_this(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			BaseEvent obj = (BaseEvent)ToLua.CheckObject<BaseEvent>(L, 1);
			string key = ToLua.CheckString(L, 2);
			object obj2 = obj[key];
			ToLua.Push(L, obj2);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _set_this(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			BaseEvent obj = (BaseEvent)ToLua.CheckObject<BaseEvent>(L, 1);
			string key = ToLua.CheckString(L, 2);
			object value = ToLua.ToVarObject(L, 3);
			obj[key] = value;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _this(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushvalue(L, 1);
			LuaDLL.tolua_bindthis(L, _get_this, _set_this);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Item(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			BaseEvent obj = (BaseEvent)ToLua.CheckObject<BaseEvent>(L, 1);
			string key = ToLua.CheckString(L, 2);
			object obj2 = obj[key];
			ToLua.Push(L, obj2);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_Item(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			BaseEvent obj = (BaseEvent)ToLua.CheckObject<BaseEvent>(L, 1);
			string key = ToLua.CheckString(L, 2);
			object value = ToLua.ToVarObject(L, 3);
			obj[key] = value;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Params(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Dictionary<string, object> o = ((BaseEvent)obj).Params;
			ToLua.PushSealed(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Params on a nil value");
		}
	}
}

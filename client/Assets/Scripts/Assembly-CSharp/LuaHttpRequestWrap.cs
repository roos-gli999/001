using System;
using LuaInterface;
using UnityEngine;

public class LuaHttpRequestWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(LuaHttpRequest), typeof(object));
		L.RegFunction("Dispose", Dispose);
		L.RegFunction("New", _CreateLuaHttpRequest);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.RegVar("isDone", get_isDone, null);
		L.RegVar("error", get_error, null);
		L.RegVar("text", get_text, null);
		L.RegVar("texture", get_texture, null);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateLuaHttpRequest(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 1:
			{
				LuaHttpRequest o2 = new LuaHttpRequest(ToLua.CheckString(L, 1));
				ToLua.PushObject(L, o2);
				return 1;
			}
			case 2:
			{
				string url = ToLua.CheckString(L, 1);
				LuaFormData formData = (LuaFormData)ToLua.CheckObject<LuaFormData>(L, 2);
				LuaHttpRequest o = new LuaHttpRequest(url, formData);
				ToLua.PushObject(L, o);
				return 1;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: LuaHttpRequest.New");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Dispose(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			((LuaHttpRequest)ToLua.CheckObject<LuaHttpRequest>(L, 1)).Dispose();
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_isDone(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			bool isDone = ((LuaHttpRequest)obj).isDone;
			LuaDLL.lua_pushboolean(L, isDone);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index isDone on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_error(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			string error = ((LuaHttpRequest)obj).error;
			LuaDLL.lua_pushstring(L, error);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index error on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_text(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			string text = ((LuaHttpRequest)obj).text;
			LuaDLL.lua_pushstring(L, text);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index text on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_texture(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Texture2D texture = ((LuaHttpRequest)obj).texture;
			ToLua.PushSealed(L, texture);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index texture on a nil value");
		}
	}
}

using System;
using System.Collections.Generic;
using LuaInterface;
using Sfs2X.Entities.Data;

public class Sfs2X_Entities_Data_SFSArrayWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(SFSArray), typeof(object));
		L.RegFunction("New", New);
		L.RegFunction("FromList", FromList);
		L.RegFunction("AddSFSObject", AddSFSObject);
		L.RegFunction("AddInt", AddInt);
		L.RegFunction("AddUtfString", AddUtfString);
		L.RegFunction("AddBool", AddBool);
		L.RegFunction("AddLong", AddLong);
		L.RegFunction("Size", Size);
		L.RegFunction("GetSFSObject", GetSFSObject);
		L.RegFunction("GetInt", GetInt);
		L.RegFunction("GetUtfString", GetUtfString);
		L.RegFunction("GetBool", GetBool);
		L.RegFunction("ToJson", ToJson);
		L.RegFunction("ToList", ToList);
		L.RegFunction("New", _CreateSfs2X_Entities_Data_SFSArray);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateSfs2X_Entities_Data_SFSArray(IntPtr L)
	{
		try
		{
			if (LuaDLL.lua_gettop(L) == 0)
			{
				SFSArray o = new SFSArray();
				ToLua.PushObject(L, o);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: Sfs2X.Entities.Data.SFSArray.New");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int New(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			SFSArray o = SFSArray.New();
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int FromList(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			SFSArray o = SFSArray.FromList((List<object>)ToLua.CheckObject(L, 1, typeof(List<object>)));
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddSFSObject(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSArray obj = (SFSArray)ToLua.CheckObject<SFSArray>(L, 1);
			SFSObject obj2 = (SFSObject)ToLua.CheckObject<SFSObject>(L, 2);
			obj.AddSFSObject(obj2);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddInt(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSArray obj = (SFSArray)ToLua.CheckObject<SFSArray>(L, 1);
			int value = (int)LuaDLL.luaL_checknumber(L, 2);
			obj.AddInt(value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddUtfString(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSArray obj = (SFSArray)ToLua.CheckObject<SFSArray>(L, 1);
			string value = ToLua.CheckString(L, 2);
			obj.AddUtfString(value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddBool(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSArray obj = (SFSArray)ToLua.CheckObject<SFSArray>(L, 1);
			bool value = LuaDLL.luaL_checkboolean(L, 2);
			obj.AddBool(value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddLong(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSArray obj = (SFSArray)ToLua.CheckObject<SFSArray>(L, 1);
			long value = LuaDLL.tolua_checkint64(L, 2);
			obj.AddLong(value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Size(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			int n = ((SFSArray)ToLua.CheckObject<SFSArray>(L, 1)).Size();
			LuaDLL.lua_pushinteger(L, n);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetSFSObject(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSArray obj = (SFSArray)ToLua.CheckObject<SFSArray>(L, 1);
			int index = (int)LuaDLL.luaL_checknumber(L, 2);
			SFSObject sFSObject = obj.GetSFSObject(index);
			ToLua.PushObject(L, sFSObject);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetInt(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSArray obj = (SFSArray)ToLua.CheckObject<SFSArray>(L, 1);
			int index = (int)LuaDLL.luaL_checknumber(L, 2);
			int n = obj.GetInt(index);
			LuaDLL.lua_pushinteger(L, n);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetUtfString(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSArray obj = (SFSArray)ToLua.CheckObject<SFSArray>(L, 1);
			int index = (int)LuaDLL.luaL_checknumber(L, 2);
			string utfString = obj.GetUtfString(index);
			LuaDLL.lua_pushstring(L, utfString);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetBool(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSArray obj = (SFSArray)ToLua.CheckObject<SFSArray>(L, 1);
			int index = (int)LuaDLL.luaL_checknumber(L, 2);
			bool value = obj.GetBool(index);
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ToJson(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			string str = ((SFSArray)ToLua.CheckObject<SFSArray>(L, 1)).ToJson();
			LuaDLL.lua_pushstring(L, str);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ToList(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			List<object> o = ((SFSArray)ToLua.CheckObject<SFSArray>(L, 1)).ToList();
			ToLua.PushSealed(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

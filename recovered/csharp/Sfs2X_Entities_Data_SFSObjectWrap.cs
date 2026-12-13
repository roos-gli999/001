using System;
using System.Collections.Generic;
using LuaInterface;
using Sfs2X.Entities.Data;

public class Sfs2X_Entities_Data_SFSObjectWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(SFSObject), typeof(object));
		L.RegFunction("New", New);
		L.RegFunction("FromDict", FromDict);
		L.RegFunction("PutInt", PutInt);
		L.RegFunction("PutLong", PutLong);
		L.RegFunction("PutUtfString", PutUtfString);
		L.RegFunction("PutBool", PutBool);
		L.RegFunction("PutFloat", PutFloat);
		L.RegFunction("PutDouble", PutDouble);
		L.RegFunction("PutSFSObject", PutSFSObject);
		L.RegFunction("PutSFSArray", PutSFSArray);
		L.RegFunction("PutIntArray", PutIntArray);
		L.RegFunction("GetInt", GetInt);
		L.RegFunction("GetLong", GetLong);
		L.RegFunction("GetUtfString", GetUtfString);
		L.RegFunction("GetBool", GetBool);
		L.RegFunction("GetFloat", GetFloat);
		L.RegFunction("GetDouble", GetDouble);
		L.RegFunction("GetSFSObject", GetSFSObject);
		L.RegFunction("GetSFSArray", GetSFSArray);
		L.RegFunction("GetIntArray", GetIntArray);
		L.RegFunction("ToJson", ToJson);
		L.RegFunction("ContainsKey", ContainsKey);
		L.RegFunction("ToDict", ToDict);
		L.RegFunction("GetRawData", GetRawData);
		L.RegFunction("New", _CreateSfs2X_Entities_Data_SFSObject);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateSfs2X_Entities_Data_SFSObject(IntPtr L)
	{
		try
		{
			if (LuaDLL.lua_gettop(L) == 0)
			{
				SFSObject o = new SFSObject();
				ToLua.PushObject(L, o);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: Sfs2X.Entities.Data.SFSObject.New");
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
			SFSObject o = SFSObject.New();
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int FromDict(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			SFSObject o = SFSObject.FromDict((Dictionary<string, object>)ToLua.CheckObject(L, 1, typeof(Dictionary<string, object>)));
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PutInt(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			int value = (int)LuaDLL.luaL_checknumber(L, 3);
			obj.PutInt(key, value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PutLong(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			long value = LuaDLL.tolua_checkint64(L, 3);
			obj.PutLong(key, value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PutUtfString(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			string value = ToLua.CheckString(L, 3);
			obj.PutUtfString(key, value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PutBool(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			bool value = LuaDLL.luaL_checkboolean(L, 3);
			obj.PutBool(key, value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PutFloat(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			float value = (float)LuaDLL.luaL_checknumber(L, 3);
			obj.PutFloat(key, value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PutDouble(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			double value = LuaDLL.luaL_checknumber(L, 3);
			obj.PutDouble(key, value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PutSFSObject(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			SFSObject value = (SFSObject)ToLua.CheckObject<SFSObject>(L, 3);
			obj.PutSFSObject(key, value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PutSFSArray(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			SFSArray value = (SFSArray)ToLua.CheckObject<SFSArray>(L, 3);
			obj.PutSFSArray(key, value);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PutIntArray(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			int[] values = ToLua.CheckNumberArray<int>(L, 3);
			obj.PutIntArray(key, values);
			return 0;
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
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			int n = obj.GetInt(key);
			LuaDLL.lua_pushinteger(L, n);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetLong(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			long n = obj.GetLong(key);
			LuaDLL.tolua_pushint64(L, n);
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
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			string utfString = obj.GetUtfString(key);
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
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			bool value = obj.GetBool(key);
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetFloat(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			float num = obj.GetFloat(key);
			LuaDLL.lua_pushnumber(L, num);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetDouble(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			double number = obj.GetDouble(key);
			LuaDLL.lua_pushnumber(L, number);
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
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			SFSObject sFSObject = obj.GetSFSObject(key);
			ToLua.PushObject(L, sFSObject);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetSFSArray(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			SFSArray sFSArray = obj.GetSFSArray(key);
			ToLua.PushObject(L, sFSArray);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetIntArray(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			int[] intArray = obj.GetIntArray(key);
			ToLua.Push(L, intArray);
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
			string str = ((SFSObject)ToLua.CheckObject<SFSObject>(L, 1)).ToJson();
			LuaDLL.lua_pushstring(L, str);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ContainsKey(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			SFSObject obj = (SFSObject)ToLua.CheckObject<SFSObject>(L, 1);
			string key = ToLua.CheckString(L, 2);
			bool value = obj.ContainsKey(key);
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ToDict(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			Dictionary<string, object> o = ((SFSObject)ToLua.CheckObject<SFSObject>(L, 1)).ToDict();
			ToLua.PushSealed(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetRawData(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			Dictionary<string, object> rawData = ((SFSObject)ToLua.CheckObject<SFSObject>(L, 1)).GetRawData();
			ToLua.PushSealed(L, rawData);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

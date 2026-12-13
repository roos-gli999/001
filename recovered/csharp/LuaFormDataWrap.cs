using System;
using System.Collections.Generic;
using LuaInterface;

public class LuaFormDataWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(LuaFormData), typeof(object));
		L.RegFunction("AddField", AddField);
		L.RegFunction("AddBinaryData", AddBinaryData);
		L.RegFunction("GetFields", GetFields);
		L.RegFunction("GetBinaryFields", GetBinaryFields);
		L.RegFunction("HasBinaryData", HasBinaryData);
		L.RegFunction("New", _CreateLuaFormData);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateLuaFormData(IntPtr L)
	{
		try
		{
			if (LuaDLL.lua_gettop(L) == 0)
			{
				LuaFormData o = new LuaFormData();
				ToLua.PushObject(L, o);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: LuaFormData.New");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddField(IntPtr L)
	{
		try
		{
			int num = LuaDLL.lua_gettop(L);
			if (num == 3 && TypeChecker.CheckTypes<string>(L, 3))
			{
				LuaFormData obj = (LuaFormData)ToLua.CheckObject<LuaFormData>(L, 1);
				string fieldName = ToLua.CheckString(L, 2);
				string value = ToLua.ToString(L, 3);
				obj.AddField(fieldName, value);
				return 0;
			}
			if (num == 3 && TypeChecker.CheckTypes<int>(L, 3))
			{
				LuaFormData obj2 = (LuaFormData)ToLua.CheckObject<LuaFormData>(L, 1);
				string fieldName2 = ToLua.CheckString(L, 2);
				int value2 = (int)LuaDLL.lua_tonumber(L, 3);
				obj2.AddField(fieldName2, value2);
				return 0;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaFormData.AddField");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddBinaryData(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 5);
			LuaFormData obj = (LuaFormData)ToLua.CheckObject<LuaFormData>(L, 1);
			string fieldName = ToLua.CheckString(L, 2);
			byte[] data = ToLua.CheckByteBuffer(L, 3);
			string fileName = ToLua.CheckString(L, 4);
			string mimeType = ToLua.CheckString(L, 5);
			obj.AddBinaryData(fieldName, data, fileName, mimeType);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetFields(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			List<KeyValuePair<string, string>> fields = ((LuaFormData)ToLua.CheckObject<LuaFormData>(L, 1)).GetFields();
			ToLua.PushSealed(L, fields);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetBinaryFields(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			List<LuaFormData.BinaryField> binaryFields = ((LuaFormData)ToLua.CheckObject<LuaFormData>(L, 1)).GetBinaryFields();
			ToLua.PushSealed(L, binaryFields);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int HasBinaryData(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			bool value = ((LuaFormData)ToLua.CheckObject<LuaFormData>(L, 1)).HasBinaryData();
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

using System;
using LuaInterface;
using Sfs2X.Entities.Data;
using Sfs2X.Requests;

public class Sfs2X_Requests_ExtensionRequestWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(ExtensionRequest), typeof(object));
		L.RegFunction("New", New);
		L.RegFunction("New", _CreateSfs2X_Requests_ExtensionRequest);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.RegVar("Cmd", get_Cmd, set_Cmd);
		L.RegVar("Params", get_Params, set_Params);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateSfs2X_Requests_ExtensionRequest(IntPtr L)
	{
		try
		{
			int num = LuaDLL.lua_gettop(L);
			switch (num)
			{
			case 0:
			{
				ExtensionRequest o2 = new ExtensionRequest();
				ToLua.PushObject(L, o2);
				return 1;
			}
			case 2:
				if (TypeChecker.CheckTypes<string, SFSObject>(L, 1))
				{
					string cmd = ToLua.ToString(L, 1);
					SFSObject parameters = (SFSObject)ToLua.ToObject(L, 2);
					ExtensionRequest o = new ExtensionRequest(cmd, parameters);
					ToLua.PushObject(L, o);
					return 1;
				}
				break;
			}
			if (num == 2 && TypeChecker.CheckTypes<int, SFSObject>(L, 1))
			{
				int cmd2 = (int)LuaDLL.lua_tonumber(L, 1);
				SFSObject parameters2 = (SFSObject)ToLua.ToObject(L, 2);
				ExtensionRequest o3 = new ExtensionRequest(cmd2, parameters2);
				ToLua.PushObject(L, o3);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: Sfs2X.Requests.ExtensionRequest.New");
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
			int num = LuaDLL.lua_gettop(L);
			if (num == 2 && TypeChecker.CheckTypes<string, SFSObject>(L, 1))
			{
				string cmd = ToLua.ToString(L, 1);
				SFSObject parameters = (SFSObject)ToLua.ToObject(L, 2);
				ExtensionRequest o = ExtensionRequest.New(cmd, parameters);
				ToLua.PushObject(L, o);
				return 1;
			}
			if (num == 2 && TypeChecker.CheckTypes<int, SFSObject>(L, 1))
			{
				int cmd2 = (int)LuaDLL.lua_tonumber(L, 1);
				SFSObject parameters2 = (SFSObject)ToLua.ToObject(L, 2);
				ExtensionRequest o2 = ExtensionRequest.New(cmd2, parameters2);
				ToLua.PushObject(L, o2);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to method: Sfs2X.Requests.ExtensionRequest.New");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Cmd(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			string cmd = ((ExtensionRequest)obj).Cmd;
			LuaDLL.lua_pushstring(L, cmd);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Cmd on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Params(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			SFSObject o = ((ExtensionRequest)obj).Params;
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Params on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_Cmd(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			ExtensionRequest obj2 = (ExtensionRequest)obj;
			string cmd = ToLua.CheckString(L, 2);
			obj2.Cmd = cmd;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Cmd on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_Params(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			ExtensionRequest obj2 = (ExtensionRequest)obj;
			SFSObject sFSObject = (SFSObject)ToLua.CheckObject<SFSObject>(L, 2);
			obj2.Params = sFSObject;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Params on a nil value");
		}
	}
}

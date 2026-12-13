using System;
using LuaInterface;
using Sfs2X.Entities.Data;
using Sfs2X.Requests;

public class Sfs2X_Requests_LoginRequestWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(LoginRequest), typeof(object));
		L.RegFunction("New", New);
		L.RegFunction("New", _CreateSfs2X_Requests_LoginRequest);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.RegVar("UserName", get_UserName, set_UserName);
		L.RegVar("Password", get_Password, set_Password);
		L.RegVar("Zone", get_Zone, set_Zone);
		L.RegVar("Params", get_Params, set_Params);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateSfs2X_Requests_LoginRequest(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 0:
			{
				LoginRequest o2 = new LoginRequest();
				ToLua.PushObject(L, o2);
				return 1;
			}
			case 4:
			{
				string userName = ToLua.CheckString(L, 1);
				string password = ToLua.CheckString(L, 2);
				string zone = ToLua.CheckString(L, 3);
				SFSObject parameters = (SFSObject)ToLua.CheckObject<SFSObject>(L, 4);
				LoginRequest o = new LoginRequest(userName, password, zone, parameters);
				ToLua.PushObject(L, o);
				return 1;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: Sfs2X.Requests.LoginRequest.New");
			}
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
			ToLua.CheckArgsCount(L, 4);
			string userName = ToLua.CheckString(L, 1);
			string password = ToLua.CheckString(L, 2);
			string zone = ToLua.CheckString(L, 3);
			SFSObject parameters = (SFSObject)ToLua.CheckObject<SFSObject>(L, 4);
			LoginRequest o = LoginRequest.New(userName, password, zone, parameters);
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_UserName(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			string userName = ((LoginRequest)obj).UserName;
			LuaDLL.lua_pushstring(L, userName);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index UserName on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Password(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			string password = ((LoginRequest)obj).Password;
			LuaDLL.lua_pushstring(L, password);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Password on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Zone(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			string zone = ((LoginRequest)obj).Zone;
			LuaDLL.lua_pushstring(L, zone);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Zone on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Params(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			SFSObject o = ((LoginRequest)obj).Params;
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Params on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_UserName(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LoginRequest obj2 = (LoginRequest)obj;
			string userName = ToLua.CheckString(L, 2);
			obj2.UserName = userName;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index UserName on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_Password(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LoginRequest obj2 = (LoginRequest)obj;
			string password = ToLua.CheckString(L, 2);
			obj2.Password = password;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Password on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_Zone(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LoginRequest obj2 = (LoginRequest)obj;
			string zone = ToLua.CheckString(L, 2);
			obj2.Zone = zone;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index Zone on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_Params(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LoginRequest obj2 = (LoginRequest)obj;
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

using System;
using LuaInterface;

public class Sfs2X_Core_SFSEventWrap
{
	public static void Register(LuaState L)
	{
		L.BeginStaticLibs("SFSEvent");
		L.RegVar("CONNECTION", get_CONNECTION, null);
		L.RegVar("CONNECTION_LOST", get_CONNECTION_LOST, null);
		L.RegVar("CONNECTION_RETRY", get_CONNECTION_RETRY, null);
		L.RegVar("CONNECTION_RESUME", get_CONNECTION_RESUME, null);
		L.RegVar("LOGIN", get_LOGIN, null);
		L.RegVar("LOGIN_ERROR", get_LOGIN_ERROR, null);
		L.RegVar("PING_PONG", get_PING_PONG, null);
		L.RegVar("SOCKET_ERROR", get_SOCKET_ERROR, null);
		L.RegVar("EXTENSION_RESPONSE", get_EXTENSION_RESPONSE, null);
		L.EndStaticLibs();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_CONNECTION(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "connection");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_CONNECTION_LOST(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "connectionLost");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_CONNECTION_RETRY(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "connectionRetry");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_CONNECTION_RESUME(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "connectionResume");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_LOGIN(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "login");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_LOGIN_ERROR(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "loginError");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_PING_PONG(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "pingPong");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_SOCKET_ERROR(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "socketError");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_EXTENSION_RESPONSE(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "extensionResponse");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

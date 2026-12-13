using System;
using LuaFramework;
using LuaInterface;

public class LuaFramework_AppConstWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(AppConst), typeof(object));
		L.RegFunction("New", _CreateLuaFramework_AppConst);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.RegConstant("DebugMode", 1.0);
		L.RegConstant("ExampleMode", 0.0);
		L.RegConstant("UpdateMode", 1.0);
		L.RegConstant("LuaByteMode", 0.0);
		L.RegConstant("LuaBundleMode", 0.0);
		L.RegConstant("TimerInterval", 1.0);
		L.RegConstant("GameFrameRate", 30.0);
		L.RegVar("AppName", get_AppName, null);
		L.RegVar("LuaTempDir", get_LuaTempDir, null);
		L.RegVar("AppPrefix", get_AppPrefix, null);
		L.RegVar("ExtName", get_ExtName, null);
		L.RegVar("AssetDir", get_AssetDir, null);
		L.RegVar("WebUrl", get_WebUrl, null);
		L.RegVar("HotUpdateUrl", get_HotUpdateUrl, null);
		L.RegConstant("NativeVersionCode", 8.0);
		L.RegVar("ApkDownloadUrl", get_ApkDownloadUrl, null);
		L.RegVar("UpdatePublicKeyModulus", get_UpdatePublicKeyModulus, null);
		L.RegVar("UpdatePublicKeyExponent", get_UpdatePublicKeyExponent, null);
		L.RegVar("Host", get_Host, set_Host);
		L.RegVar("WsPort", get_WsPort, set_WsPort);
		L.RegVar("Zone", get_Zone, set_Zone);
		L.RegVar("UserId", get_UserId, set_UserId);
		L.RegVar("SocketPort", get_SocketPort, set_SocketPort);
		L.RegVar("SocketAddress", get_SocketAddress, set_SocketAddress);
		L.RegVar("TcpPort", get_TcpPort, set_TcpPort);
		L.RegVar("FrameworkRoot", get_FrameworkRoot, null);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateLuaFramework_AppConst(IntPtr L)
	{
		try
		{
			if (LuaDLL.lua_gettop(L) == 0)
			{
				AppConst o = new AppConst();
				ToLua.PushObject(L, o);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: LuaFramework.AppConst.New");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_AppName(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "LuaFramework");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_LuaTempDir(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "Lua/");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_AppPrefix(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "LuaFramework_");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_ExtName(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, ".unity3d");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_AssetDir(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "StreamingAssets");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_WebUrl(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "http://localhost:6688/");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_HotUpdateUrl(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "https://xixiangfeng-cn.oss-cn-shenzhen.aliyuncs.com/hotupdate/");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_ApkDownloadUrl(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "https://xixiangfeng-cn.oss-cn-shenzhen.aliyuncs.com/download/xixiangfeng.apk");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_UpdatePublicKeyModulus(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "w/b3OfkwE5YsZ/pbP87LFLRzkozdZTF7e0hMDswZDATI/w7virVU5PtWZVU8epAwkpQztB1X8hOOL9qHW31rS+7JE7tunJPxAZYh4Q6ulQ7V8o50kwGAMoZkjx2owVRMau1tXUhsgPJun5L+ljrFXELPJZUvdX4QSKbZUpf4aDa/U0whnbvdfWmNRlnLEFKsCwszBR10GVv841vAiqg2eDp5QQSuAvaqv5HvySnwYrMtY5qIlQSDD/zVa6udnFf0i3WJYQFRs769Xvhu1dlSlPO6xR8n1arPPQ2kuicI+Oa0NzgSdKFkswKsUnzjFylaT6OsDcPXkBfXDWHfCfvd5w==");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_UpdatePublicKeyExponent(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, "AQAB");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Host(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, AppConst.Host);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_WsPort(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushinteger(L, AppConst.WsPort);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Zone(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, AppConst.Zone);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_UserId(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, AppConst.UserId);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_SocketPort(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushinteger(L, AppConst.SocketPort);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_SocketAddress(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, AppConst.SocketAddress);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_TcpPort(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushinteger(L, AppConst.TcpPort);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_FrameworkRoot(IntPtr L)
	{
		try
		{
			LuaDLL.lua_pushstring(L, AppConst.FrameworkRoot);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_Host(IntPtr L)
	{
		try
		{
			AppConst.Host = ToLua.CheckString(L, 2);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_WsPort(IntPtr L)
	{
		try
		{
			AppConst.WsPort = (int)LuaDLL.luaL_checknumber(L, 2);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_Zone(IntPtr L)
	{
		try
		{
			AppConst.Zone = ToLua.CheckString(L, 2);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_UserId(IntPtr L)
	{
		try
		{
			AppConst.UserId = ToLua.CheckString(L, 2);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_SocketPort(IntPtr L)
	{
		try
		{
			AppConst.SocketPort = (int)LuaDLL.luaL_checknumber(L, 2);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_SocketAddress(IntPtr L)
	{
		try
		{
			AppConst.SocketAddress = ToLua.CheckString(L, 2);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_TcpPort(IntPtr L)
	{
		try
		{
			AppConst.TcpPort = (int)LuaDLL.luaL_checknumber(L, 2);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

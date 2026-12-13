using System;
using LuaFramework;
using LuaInterface;
using Sfs2X.Core;
using Sfs2X.Requests;
using UnityEngine;

public class LuaFramework_WebSocketNetworkManagerWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(WebSocketNetworkManager), typeof(MonoBehaviour));
		L.RegFunction("Connect", Connect);
		L.RegFunction("Stop", Stop);
		L.RegFunction("ClearRoomSession", ClearRoomSession);
		L.RegFunction("Send", Send);
		L.RegFunction("AddEventListener", AddEventListener);
		L.RegFunction("RemoveEventListener", RemoveEventListener);
		L.RegFunction("GetIP", GetIP);
		L.RegFunction("__eq", op_Equality);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.RegVar("AuthToken", get_AuthToken, set_AuthToken);
		L.RegVar("ReconnectToken", get_ReconnectToken, set_ReconnectToken);
		L.RegVar("SessionVer", get_SessionVer, set_SessionVer);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Connect(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			((WebSocketNetworkManager)ToLua.CheckObject<WebSocketNetworkManager>(L, 1)).Connect();
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Stop(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			((WebSocketNetworkManager)ToLua.CheckObject<WebSocketNetworkManager>(L, 1)).Stop();
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ClearRoomSession(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			((WebSocketNetworkManager)ToLua.CheckObject<WebSocketNetworkManager>(L, 1)).ClearRoomSession();
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Send(IntPtr L)
	{
		try
		{
			int num = LuaDLL.lua_gettop(L);
			if (num == 2 && TypeChecker.CheckTypes<ExtensionRequest>(L, 2))
			{
				WebSocketNetworkManager obj = (WebSocketNetworkManager)ToLua.CheckObject<WebSocketNetworkManager>(L, 1);
				ExtensionRequest request = (ExtensionRequest)ToLua.ToObject(L, 2);
				obj.Send(request);
				return 0;
			}
			if (num == 2 && TypeChecker.CheckTypes<LoginRequest>(L, 2))
			{
				WebSocketNetworkManager obj2 = (WebSocketNetworkManager)ToLua.CheckObject<WebSocketNetworkManager>(L, 1);
				LoginRequest request2 = (LoginRequest)ToLua.ToObject(L, 2);
				obj2.Send(request2);
				return 0;
			}
			if (num == 2 && TypeChecker.CheckTypes<PingPongRequest>(L, 2))
			{
				WebSocketNetworkManager obj3 = (WebSocketNetworkManager)ToLua.CheckObject<WebSocketNetworkManager>(L, 1);
				PingPongRequest request3 = (PingPongRequest)ToLua.ToObject(L, 2);
				obj3.Send(request3);
				return 0;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaFramework.WebSocketNetworkManager.Send");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddEventListener(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			WebSocketNetworkManager obj = (WebSocketNetworkManager)ToLua.CheckObject<WebSocketNetworkManager>(L, 1);
			string eventName = ToLua.CheckString(L, 2);
			EventListenerDelegate del = (EventListenerDelegate)ToLua.CheckObject<EventListenerDelegate>(L, 3);
			obj.AddEventListener(eventName, del);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int RemoveEventListener(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			WebSocketNetworkManager obj = (WebSocketNetworkManager)ToLua.CheckObject<WebSocketNetworkManager>(L, 1);
			string eventName = ToLua.CheckString(L, 2);
			EventListenerDelegate del = (EventListenerDelegate)ToLua.CheckObject<EventListenerDelegate>(L, 3);
			obj.RemoveEventListener(eventName, del);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetIP(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			string iP = ((WebSocketNetworkManager)ToLua.CheckObject<WebSocketNetworkManager>(L, 1)).GetIP();
			LuaDLL.lua_pushstring(L, iP);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int op_Equality(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			UnityEngine.Object obj = (UnityEngine.Object)ToLua.ToObject(L, 1);
			UnityEngine.Object obj2 = (UnityEngine.Object)ToLua.ToObject(L, 2);
			bool value = obj == obj2;
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_AuthToken(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			string authToken = ((WebSocketNetworkManager)obj).AuthToken;
			LuaDLL.lua_pushstring(L, authToken);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index AuthToken on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_ReconnectToken(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			string reconnectToken = ((WebSocketNetworkManager)obj).ReconnectToken;
			LuaDLL.lua_pushstring(L, reconnectToken);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index ReconnectToken on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_SessionVer(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			long sessionVer = ((WebSocketNetworkManager)obj).SessionVer;
			LuaDLL.tolua_pushint64(L, sessionVer);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index SessionVer on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_AuthToken(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			WebSocketNetworkManager obj2 = (WebSocketNetworkManager)obj;
			string authToken = ToLua.CheckString(L, 2);
			obj2.AuthToken = authToken;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index AuthToken on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_ReconnectToken(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			WebSocketNetworkManager obj2 = (WebSocketNetworkManager)obj;
			string reconnectToken = ToLua.CheckString(L, 2);
			obj2.ReconnectToken = reconnectToken;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index ReconnectToken on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_SessionVer(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			WebSocketNetworkManager obj2 = (WebSocketNetworkManager)obj;
			long sessionVer = LuaDLL.tolua_checkint64(L, 2);
			obj2.SessionVer = sessionVer;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index SessionVer on a nil value");
		}
	}
}

using System;
using LuaInterface;
using Sfs2X.Requests;

public class Sfs2X_Requests_PingPongRequestWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(PingPongRequest), typeof(object));
		L.RegFunction("New", New);
		L.RegFunction("New", _CreateSfs2X_Requests_PingPongRequest);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateSfs2X_Requests_PingPongRequest(IntPtr L)
	{
		try
		{
			if (LuaDLL.lua_gettop(L) == 0)
			{
				PingPongRequest o = new PingPongRequest();
				ToLua.PushObject(L, o);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: Sfs2X.Requests.PingPongRequest.New");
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
			PingPongRequest o = PingPongRequest.New();
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

using System;
using System.Collections;
using LuaInterface;

public class LuaTweenEngine_TweenActionWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(LuaTweenEngine.TweenAction), typeof(object));
		L.RegFunction("SetLoops", SetLoops);
		L.RegFunction("Run", Run);
		L.RegFunction("Kill", Kill);
		L.RegFunction("New", _CreateLuaTweenEngine_TweenAction);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateLuaTweenEngine_TweenAction(IntPtr L)
	{
		try
		{
			if (LuaDLL.lua_gettop(L) == 1)
			{
				LuaTweenEngine.TweenAction o = new LuaTweenEngine.TweenAction((Func<IEnumerator>)ToLua.CheckDelegate<Func<IEnumerator>>(L, 1));
				ToLua.PushObject(L, o);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: LuaTweenEngine.TweenAction.New");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetLoops(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 2:
			{
				LuaTweenEngine.TweenAction obj2 = (LuaTweenEngine.TweenAction)ToLua.CheckObject<LuaTweenEngine.TweenAction>(L, 1);
				int loopCount2 = (int)LuaDLL.luaL_checknumber(L, 2);
				LuaTweenEngine.TweenAction o2 = obj2.SetLoops(loopCount2);
				ToLua.PushObject(L, o2);
				return 1;
			}
			case 3:
			{
				LuaTweenEngine.TweenAction obj = (LuaTweenEngine.TweenAction)ToLua.CheckObject<LuaTweenEngine.TweenAction>(L, 1);
				int loopCount = (int)LuaDLL.luaL_checknumber(L, 2);
				int loopType = (int)LuaDLL.luaL_checknumber(L, 3);
				LuaTweenEngine.TweenAction o = obj.SetLoops(loopCount, loopType);
				ToLua.PushObject(L, o);
				return 1;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaTweenEngine.TweenAction.SetLoops");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Run(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			IEnumerator iter = ((LuaTweenEngine.TweenAction)ToLua.CheckObject<LuaTweenEngine.TweenAction>(L, 1)).Run();
			ToLua.Push(L, iter);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Kill(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 1:
				((LuaTweenEngine.TweenAction)ToLua.CheckObject<LuaTweenEngine.TweenAction>(L, 1)).Kill();
				return 0;
			case 2:
			{
				LuaTweenEngine.TweenAction obj = (LuaTweenEngine.TweenAction)ToLua.CheckObject<LuaTweenEngine.TweenAction>(L, 1);
				bool complete = LuaDLL.luaL_checkboolean(L, 2);
				obj.Kill(complete);
				return 0;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaTweenEngine.TweenAction.Kill");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

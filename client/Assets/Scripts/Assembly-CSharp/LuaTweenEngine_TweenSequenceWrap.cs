using System;
using LuaInterface;

public class LuaTweenEngine_TweenSequenceWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(LuaTweenEngine.TweenSequence), typeof(object));
		L.RegFunction("Append", Append);
		L.RegFunction("AppendCallback", AppendCallback);
		L.RegFunction("SetDelay", SetDelay);
		L.RegFunction("Play", Play);
		L.RegFunction("Kill", Kill);
		L.RegFunction("New", _CreateLuaTweenEngine_TweenSequence);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateLuaTweenEngine_TweenSequence(IntPtr L)
	{
		try
		{
			if (LuaDLL.lua_gettop(L) == 0)
			{
				LuaTweenEngine.TweenSequence o = new LuaTweenEngine.TweenSequence();
				ToLua.PushObject(L, o);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: LuaTweenEngine.TweenSequence.New");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Append(IntPtr L)
	{
		try
		{
			int num = LuaDLL.lua_gettop(L);
			if (num == 2 && TypeChecker.CheckTypes<LuaTweenEngine.Tweener>(L, 2))
			{
				LuaTweenEngine.TweenSequence obj = (LuaTweenEngine.TweenSequence)ToLua.CheckObject<LuaTweenEngine.TweenSequence>(L, 1);
				LuaTweenEngine.Tweener tweener = (LuaTweenEngine.Tweener)ToLua.ToObject(L, 2);
				LuaTweenEngine.TweenSequence o = obj.Append(tweener);
				ToLua.PushObject(L, o);
				return 1;
			}
			if (num == 2 && TypeChecker.CheckTypes<LuaTweenEngine.TweenAction>(L, 2))
			{
				LuaTweenEngine.TweenSequence obj2 = (LuaTweenEngine.TweenSequence)ToLua.CheckObject<LuaTweenEngine.TweenSequence>(L, 1);
				LuaTweenEngine.TweenAction action = (LuaTweenEngine.TweenAction)ToLua.ToObject(L, 2);
				LuaTweenEngine.TweenSequence o2 = obj2.Append(action);
				ToLua.PushObject(L, o2);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaTweenEngine.TweenSequence.Append");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AppendCallback(IntPtr L)
	{
		try
		{
			int num = LuaDLL.lua_gettop(L);
			if (num == 2 && TypeChecker.CheckTypes<Action>(L, 2))
			{
				LuaTweenEngine.TweenSequence obj = (LuaTweenEngine.TweenSequence)ToLua.CheckObject<LuaTweenEngine.TweenSequence>(L, 1);
				Action callback = (Action)ToLua.ToObject(L, 2);
				LuaTweenEngine.TweenSequence o = obj.AppendCallback(callback);
				ToLua.PushObject(L, o);
				return 1;
			}
			if (num == 2 && TypeChecker.CheckTypes<LuaFunction>(L, 2))
			{
				LuaTweenEngine.TweenSequence obj2 = (LuaTweenEngine.TweenSequence)ToLua.CheckObject<LuaTweenEngine.TweenSequence>(L, 1);
				LuaFunction luaFunc = ToLua.ToLuaFunction(L, 2);
				LuaTweenEngine.TweenSequence o2 = obj2.AppendCallback(luaFunc);
				ToLua.PushObject(L, o2);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaTweenEngine.TweenSequence.AppendCallback");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetDelay(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			LuaTweenEngine.TweenSequence obj = (LuaTweenEngine.TweenSequence)ToLua.CheckObject<LuaTweenEngine.TweenSequence>(L, 1);
			float delay = (float)LuaDLL.luaL_checknumber(L, 2);
			LuaTweenEngine.TweenSequence o = obj.SetDelay(delay);
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Play(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			((LuaTweenEngine.TweenSequence)ToLua.CheckObject<LuaTweenEngine.TweenSequence>(L, 1)).Play();
			return 0;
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
				((LuaTweenEngine.TweenSequence)ToLua.CheckObject<LuaTweenEngine.TweenSequence>(L, 1)).Kill();
				return 0;
			case 2:
			{
				LuaTweenEngine.TweenSequence obj = (LuaTweenEngine.TweenSequence)ToLua.CheckObject<LuaTweenEngine.TweenSequence>(L, 1);
				bool complete = LuaDLL.luaL_checkboolean(L, 2);
				obj.Kill(complete);
				return 0;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaTweenEngine.TweenSequence.Kill");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

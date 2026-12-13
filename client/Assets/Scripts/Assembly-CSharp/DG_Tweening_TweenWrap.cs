using System;
using DG.Tweening;
using LuaInterface;

public class DG_Tweening_TweenWrap
{
	public static void Register(LuaState L)
	{
		L.BeginStaticLibs("Tween");
		L.RegFunction("Kill", Kill);
		L.EndStaticLibs();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Kill(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 1:
				Tween.Kill(ToLua.ToVarObject(L, 1));
				return 0;
			case 2:
			{
				object tweener = ToLua.ToVarObject(L, 1);
				bool complete = LuaDLL.luaL_checkboolean(L, 2);
				Tween.Kill(tweener, complete);
				return 0;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to method: DG.Tweening.Tween.Kill");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

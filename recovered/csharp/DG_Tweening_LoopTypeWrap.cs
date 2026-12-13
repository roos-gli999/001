using System;
using DG.Tweening;
using LuaInterface;

public class DG_Tweening_LoopTypeWrap
{
	public static void Register(LuaState L)
	{
		L.BeginEnum(typeof(LoopType));
		L.RegVar("Restart", get_Restart, null);
		L.RegVar("Yoyo", get_Yoyo, null);
		L.RegVar("Incremental", get_Incremental, null);
		L.RegFunction("IntToEnum", IntToEnum);
		L.EndEnum();
		TypeTraits<LoopType>.Check = CheckType;
		StackTraits<LoopType>.Push = Push;
	}

	private static void Push(IntPtr L, LoopType arg)
	{
		ToLua.Push(L, arg);
	}

	private static bool CheckType(IntPtr L, int pos)
	{
		return TypeChecker.CheckEnumType(typeof(LoopType), L, pos);
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Restart(IntPtr L)
	{
		ToLua.Push(L, LoopType.Restart);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Yoyo(IntPtr L)
	{
		ToLua.Push(L, LoopType.Yoyo);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Incremental(IntPtr L)
	{
		ToLua.Push(L, LoopType.Incremental);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int IntToEnum(IntPtr L)
	{
		LoopType loopType = (LoopType)LuaDLL.lua_tonumber(L, 1);
		ToLua.Push(L, loopType);
		return 1;
	}
}

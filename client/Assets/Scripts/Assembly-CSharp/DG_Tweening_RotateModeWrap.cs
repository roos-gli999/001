using System;
using DG.Tweening;
using LuaInterface;

public class DG_Tweening_RotateModeWrap
{
	public static void Register(LuaState L)
	{
		L.BeginEnum(typeof(RotateMode));
		L.RegVar("Fast", get_Fast, null);
		L.RegVar("FastBeyond360", get_FastBeyond360, null);
		L.RegVar("WorldAxisAdd", get_WorldAxisAdd, null);
		L.RegVar("LocalAxisAdd", get_LocalAxisAdd, null);
		L.RegFunction("IntToEnum", IntToEnum);
		L.EndEnum();
		TypeTraits<RotateMode>.Check = CheckType;
		StackTraits<RotateMode>.Push = Push;
	}

	private static void Push(IntPtr L, RotateMode arg)
	{
		ToLua.Push(L, arg);
	}

	private static bool CheckType(IntPtr L, int pos)
	{
		return TypeChecker.CheckEnumType(typeof(RotateMode), L, pos);
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Fast(IntPtr L)
	{
		ToLua.Push(L, RotateMode.Fast);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_FastBeyond360(IntPtr L)
	{
		ToLua.Push(L, RotateMode.FastBeyond360);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_WorldAxisAdd(IntPtr L)
	{
		ToLua.Push(L, RotateMode.WorldAxisAdd);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_LocalAxisAdd(IntPtr L)
	{
		ToLua.Push(L, RotateMode.LocalAxisAdd);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int IntToEnum(IntPtr L)
	{
		RotateMode rotateMode = (RotateMode)LuaDLL.lua_tonumber(L, 1);
		ToLua.Push(L, rotateMode);
		return 1;
	}
}

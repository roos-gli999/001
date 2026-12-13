using System;
using LuaInterface;
using UnityEngine.UI;

public class UnityEngine_UI_Scrollbar_DirectionWrap
{
	public static void Register(LuaState L)
	{
		L.BeginEnum(typeof(Scrollbar.Direction));
		L.RegVar("LeftToRight", get_LeftToRight, null);
		L.RegVar("RightToLeft", get_RightToLeft, null);
		L.RegVar("BottomToTop", get_BottomToTop, null);
		L.RegVar("TopToBottom", get_TopToBottom, null);
		L.RegFunction("IntToEnum", IntToEnum);
		L.EndEnum();
		TypeTraits<Scrollbar.Direction>.Check = CheckType;
		StackTraits<Scrollbar.Direction>.Push = Push;
	}

	private static void Push(IntPtr L, Scrollbar.Direction arg)
	{
		ToLua.Push(L, arg);
	}

	private static bool CheckType(IntPtr L, int pos)
	{
		return TypeChecker.CheckEnumType(typeof(Scrollbar.Direction), L, pos);
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_LeftToRight(IntPtr L)
	{
		ToLua.Push(L, Scrollbar.Direction.LeftToRight);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_RightToLeft(IntPtr L)
	{
		ToLua.Push(L, Scrollbar.Direction.RightToLeft);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_BottomToTop(IntPtr L)
	{
		ToLua.Push(L, Scrollbar.Direction.BottomToTop);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_TopToBottom(IntPtr L)
	{
		ToLua.Push(L, Scrollbar.Direction.TopToBottom);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int IntToEnum(IntPtr L)
	{
		Scrollbar.Direction direction = (Scrollbar.Direction)LuaDLL.lua_tonumber(L, 1);
		ToLua.Push(L, direction);
		return 1;
	}
}

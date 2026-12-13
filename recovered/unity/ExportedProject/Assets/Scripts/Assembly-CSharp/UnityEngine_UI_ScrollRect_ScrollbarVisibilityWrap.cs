using System;
using LuaInterface;
using UnityEngine.UI;

public class UnityEngine_UI_ScrollRect_ScrollbarVisibilityWrap
{
	public static void Register(LuaState L)
	{
		L.BeginEnum(typeof(ScrollRect.ScrollbarVisibility));
		L.RegVar("Permanent", get_Permanent, null);
		L.RegVar("AutoHide", get_AutoHide, null);
		L.RegVar("AutoHideAndExpandViewport", get_AutoHideAndExpandViewport, null);
		L.RegFunction("IntToEnum", IntToEnum);
		L.EndEnum();
		TypeTraits<ScrollRect.ScrollbarVisibility>.Check = CheckType;
		StackTraits<ScrollRect.ScrollbarVisibility>.Push = Push;
	}

	private static void Push(IntPtr L, ScrollRect.ScrollbarVisibility arg)
	{
		ToLua.Push(L, arg);
	}

	private static bool CheckType(IntPtr L, int pos)
	{
		return TypeChecker.CheckEnumType(typeof(ScrollRect.ScrollbarVisibility), L, pos);
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Permanent(IntPtr L)
	{
		ToLua.Push(L, ScrollRect.ScrollbarVisibility.Permanent);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_AutoHide(IntPtr L)
	{
		ToLua.Push(L, ScrollRect.ScrollbarVisibility.AutoHide);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_AutoHideAndExpandViewport(IntPtr L)
	{
		ToLua.Push(L, ScrollRect.ScrollbarVisibility.AutoHideAndExpandViewport);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int IntToEnum(IntPtr L)
	{
		ScrollRect.ScrollbarVisibility scrollbarVisibility = (ScrollRect.ScrollbarVisibility)LuaDLL.lua_tonumber(L, 1);
		ToLua.Push(L, scrollbarVisibility);
		return 1;
	}
}

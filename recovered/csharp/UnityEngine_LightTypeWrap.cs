using System;
using LuaInterface;
using UnityEngine;

public class UnityEngine_LightTypeWrap
{
	public static void Register(LuaState L)
	{
		L.BeginEnum(typeof(LightType));
		L.RegVar("Spot", get_Spot, null);
		L.RegVar("Directional", get_Directional, null);
		L.RegVar("Point", get_Point, null);
		L.RegVar("Area", get_Area, null);
		L.RegVar("Rectangle", get_Rectangle, null);
		L.RegVar("Disc", get_Disc, null);
		L.RegFunction("IntToEnum", IntToEnum);
		L.EndEnum();
		TypeTraits<LightType>.Check = CheckType;
		StackTraits<LightType>.Push = Push;
	}

	private static void Push(IntPtr L, LightType arg)
	{
		ToLua.Push(L, arg);
	}

	private static bool CheckType(IntPtr L, int pos)
	{
		return TypeChecker.CheckEnumType(typeof(LightType), L, pos);
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Spot(IntPtr L)
	{
		ToLua.Push(L, LightType.Spot);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Directional(IntPtr L)
	{
		ToLua.Push(L, LightType.Directional);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Point(IntPtr L)
	{
		ToLua.Push(L, LightType.Point);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Area(IntPtr L)
	{
		ToLua.Push(L, LightType.Area);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Rectangle(IntPtr L)
	{
		ToLua.Push(L, LightType.Area);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Disc(IntPtr L)
	{
		ToLua.Push(L, LightType.Disc);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int IntToEnum(IntPtr L)
	{
		LightType lightType = (LightType)LuaDLL.lua_tonumber(L, 1);
		ToLua.Push(L, lightType);
		return 1;
	}
}

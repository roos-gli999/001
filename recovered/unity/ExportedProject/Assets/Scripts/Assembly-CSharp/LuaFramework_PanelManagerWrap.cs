using System;
using LuaFramework;
using LuaInterface;
using UnityEngine;

public class LuaFramework_PanelManagerWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(PanelManager), typeof(Manager));
		L.RegFunction("CreatePanel", CreatePanel);
		L.RegFunction("ClosePanel", ClosePanel);
		L.RegFunction("InitPanelInfo", InitPanelInfo);
		L.RegFunction("OpenPanel", OpenPanel);
		L.RegFunction("IsActive", IsActive);
		L.RegFunction("SetCanvasScaler", SetCanvasScaler);
		L.RegFunction("__eq", op_Equality);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int CreatePanel(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 2:
			{
				PanelManager obj2 = (PanelManager)ToLua.CheckObject<PanelManager>(L, 1);
				string name2 = ToLua.CheckString(L, 2);
				obj2.CreatePanel(name2);
				return 0;
			}
			case 3:
			{
				PanelManager obj = (PanelManager)ToLua.CheckObject<PanelManager>(L, 1);
				string name = ToLua.CheckString(L, 2);
				LuaFunction func = ToLua.CheckLuaFunction(L, 3);
				obj.CreatePanel(name, func);
				return 0;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaFramework.PanelManager.CreatePanel");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ClosePanel(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 2:
			{
				PanelManager obj2 = (PanelManager)ToLua.CheckObject<PanelManager>(L, 1);
				string name2 = ToLua.CheckString(L, 2);
				obj2.ClosePanel(name2);
				return 0;
			}
			case 3:
			{
				PanelManager obj = (PanelManager)ToLua.CheckObject<PanelManager>(L, 1);
				string name = ToLua.CheckString(L, 2);
				bool forcibly = LuaDLL.luaL_checkboolean(L, 3);
				obj.ClosePanel(name, forcibly);
				return 0;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaFramework.PanelManager.ClosePanel");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int InitPanelInfo(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 7);
			PanelManager obj = (PanelManager)ToLua.CheckObject<PanelManager>(L, 1);
			int id = (int)LuaDLL.luaL_checknumber(L, 2);
			string name = ToLua.CheckString(L, 3);
			string fullPathName = ToLua.CheckString(L, 4);
			string luaScriptPath = ToLua.CheckString(L, 5);
			int uiType = (int)LuaDLL.luaL_checknumber(L, 6);
			bool isDestroyOnUnload = LuaDLL.luaL_checkboolean(L, 7);
			obj.InitPanelInfo(id, name, fullPathName, luaScriptPath, uiType, isDestroyOnUnload);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int OpenPanel(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 2:
			{
				PanelManager obj2 = (PanelManager)ToLua.CheckObject<PanelManager>(L, 1);
				string uiName2 = ToLua.CheckString(L, 2);
				obj2.OpenPanel(uiName2);
				return 0;
			}
			case 3:
			{
				PanelManager obj = (PanelManager)ToLua.CheckObject<PanelManager>(L, 1);
				string uiName = ToLua.CheckString(L, 2);
				object extraData = ToLua.ToVarObject(L, 3);
				obj.OpenPanel(uiName, extraData);
				return 0;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaFramework.PanelManager.OpenPanel");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int IsActive(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			PanelManager obj = (PanelManager)ToLua.CheckObject<PanelManager>(L, 1);
			string uiName = ToLua.CheckString(L, 2);
			bool value = obj.IsActive(uiName);
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetCanvasScaler(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			PanelManager obj = (PanelManager)ToLua.CheckObject<PanelManager>(L, 1);
			int canvasScaler = (int)LuaDLL.luaL_checknumber(L, 2);
			obj.SetCanvasScaler(canvasScaler);
			return 0;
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
}

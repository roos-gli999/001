using System;
using System.Reflection;
using LuaInterface;
using UnityEngine;
using UnityEngine.Events;

public class UnityEngine_Events_UnityEventBaseWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(UnityEventBase), typeof(object));
		L.RegFunction("GetPersistentEventCount", GetPersistentEventCount);
		L.RegFunction("GetPersistentTarget", GetPersistentTarget);
		L.RegFunction("GetPersistentMethodName", GetPersistentMethodName);
		L.RegFunction("SetPersistentListenerState", SetPersistentListenerState);
		L.RegFunction("GetPersistentListenerState", GetPersistentListenerState);
		L.RegFunction("RemoveAllListeners", RemoveAllListeners);
		L.RegFunction("ToString", ToString);
		L.RegFunction("GetValidMethodInfo", GetValidMethodInfo);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetPersistentEventCount(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			int persistentEventCount = ((UnityEventBase)ToLua.CheckObject<UnityEventBase>(L, 1)).GetPersistentEventCount();
			LuaDLL.lua_pushinteger(L, persistentEventCount);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetPersistentTarget(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			UnityEventBase obj = (UnityEventBase)ToLua.CheckObject<UnityEventBase>(L, 1);
			int index = (int)LuaDLL.luaL_checknumber(L, 2);
			UnityEngine.Object persistentTarget = obj.GetPersistentTarget(index);
			ToLua.Push(L, persistentTarget);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetPersistentMethodName(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			UnityEventBase obj = (UnityEventBase)ToLua.CheckObject<UnityEventBase>(L, 1);
			int index = (int)LuaDLL.luaL_checknumber(L, 2);
			string persistentMethodName = obj.GetPersistentMethodName(index);
			LuaDLL.lua_pushstring(L, persistentMethodName);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetPersistentListenerState(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			UnityEventBase obj = (UnityEventBase)ToLua.CheckObject<UnityEventBase>(L, 1);
			int index = (int)LuaDLL.luaL_checknumber(L, 2);
			UnityEventCallState state = (UnityEventCallState)ToLua.CheckObject(L, 3, typeof(UnityEventCallState));
			obj.SetPersistentListenerState(index, state);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetPersistentListenerState(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			UnityEventBase obj = (UnityEventBase)ToLua.CheckObject<UnityEventBase>(L, 1);
			int index = (int)LuaDLL.luaL_checknumber(L, 2);
			UnityEventCallState persistentListenerState = obj.GetPersistentListenerState(index);
			ToLua.Push(L, persistentListenerState);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int RemoveAllListeners(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			((UnityEventBase)ToLua.CheckObject<UnityEventBase>(L, 1)).RemoveAllListeners();
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ToString(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			string str = ((UnityEventBase)ToLua.CheckObject<UnityEventBase>(L, 1)).ToString();
			LuaDLL.lua_pushstring(L, str);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetValidMethodInfo(IntPtr L)
	{
		try
		{
			int num = LuaDLL.lua_gettop(L);
			if (num == 3 && TypeChecker.CheckTypes<Type, string, Type[]>(L, 1))
			{
				Type objectType = (Type)ToLua.ToObject(L, 1);
				string functionName = ToLua.ToString(L, 2);
				Type[] argumentTypes = ToLua.ToObjectArray<Type>(L, 3);
				MethodInfo validMethodInfo = UnityEventBase.GetValidMethodInfo(objectType, functionName, argumentTypes);
				ToLua.PushObject(L, validMethodInfo);
				return 1;
			}
			if (num == 3 && TypeChecker.CheckTypes<object, string, Type[]>(L, 1))
			{
				object obj = ToLua.ToVarObject(L, 1);
				string functionName2 = ToLua.ToString(L, 2);
				Type[] argumentTypes2 = ToLua.ToObjectArray<Type>(L, 3);
				MethodInfo validMethodInfo2 = UnityEventBase.GetValidMethodInfo(obj, functionName2, argumentTypes2);
				ToLua.PushObject(L, validMethodInfo2);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to method: UnityEngine.Events.UnityEventBase.GetValidMethodInfo");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

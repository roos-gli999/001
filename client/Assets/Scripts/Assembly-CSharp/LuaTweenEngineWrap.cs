using System;
using LuaInterface;
using UnityEngine;

public class LuaTweenEngineWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(LuaTweenEngine), typeof(MonoBehaviour));
		L.RegFunction("CreateSequence", CreateSequence);
		L.RegFunction("DoLocalMove", DoLocalMove);
		L.RegFunction("DoLocalRotate", DoLocalRotate);
		L.RegFunction("DoScale", DoScale);
		L.RegFunction("DoBlendableMoveBy", DoBlendableMoveBy);
		L.RegFunction("__eq", op_Equality);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.RegVar("Instance", get_Instance, null);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int CreateSequence(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			LuaTweenEngine.TweenSequence o = LuaTweenEngine.CreateSequence();
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int DoLocalMove(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			Transform target = (Transform)ToLua.CheckObject<Transform>(L, 1);
			Vector3 endPos = ToLua.ToVector3(L, 2);
			float duration = (float)LuaDLL.luaL_checknumber(L, 3);
			LuaTweenEngine.TweenAction o = LuaTweenEngine.DoLocalMove(target, endPos, duration);
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int DoLocalRotate(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			Transform target = (Transform)ToLua.CheckObject<Transform>(L, 1);
			Vector3 endAngles = ToLua.ToVector3(L, 2);
			float duration = (float)LuaDLL.luaL_checknumber(L, 3);
			LuaTweenEngine.TweenAction o = LuaTweenEngine.DoLocalRotate(target, endAngles, duration);
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int DoScale(IntPtr L)
	{
		try
		{
			int num = LuaDLL.lua_gettop(L);
			if (num == 3 && TypeChecker.CheckTypes<float, float>(L, 2))
			{
				Transform target = (Transform)ToLua.CheckObject<Transform>(L, 1);
				float endScale = (float)LuaDLL.lua_tonumber(L, 2);
				float duration = (float)LuaDLL.lua_tonumber(L, 3);
				LuaTweenEngine.TweenAction o = LuaTweenEngine.DoScale(target, endScale, duration);
				ToLua.PushObject(L, o);
				return 1;
			}
			if (num == 3 && TypeChecker.CheckTypes<Vector3, float>(L, 2))
			{
				Transform target2 = (Transform)ToLua.CheckObject<Transform>(L, 1);
				Vector3 endScale2 = ToLua.ToVector3(L, 2);
				float duration2 = (float)LuaDLL.lua_tonumber(L, 3);
				LuaTweenEngine.TweenAction o2 = LuaTweenEngine.DoScale(target2, endScale2, duration2);
				ToLua.PushObject(L, o2);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaTweenEngine.DoScale");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int DoBlendableMoveBy(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			Transform target = (Transform)ToLua.CheckObject<Transform>(L, 1);
			Vector3 offset = ToLua.ToVector3(L, 2);
			float duration = (float)LuaDLL.luaL_checknumber(L, 3);
			LuaTweenEngine.TweenAction o = LuaTweenEngine.DoBlendableMoveBy(target, offset, duration);
			ToLua.PushObject(L, o);
			return 1;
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

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_Instance(IntPtr L)
	{
		try
		{
			ToLua.Push(L, LuaTweenEngine.Instance);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

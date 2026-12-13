using System;
using System.Collections;
using System.Reflection;
using LuaInterface;
using UnityEngine;

public static class LuaTableCompat
{
	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Lua_DOBlendableMoveBy(IntPtr L)
	{
		try
		{
			Transform t = (Transform)ToLua.CheckObject(L, 1, typeof(Transform));
			Vector3 offset = ToLua.ToVector3(L, 2);
			float duration = (float)LuaDLL.luaL_checknumber(L, 3);
			LuaTweenEngine.TweenAction o = new LuaTweenEngine.TweenAction(() => BlendMoveCoroutine(t, offset, duration));
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	private static IEnumerator BlendMoveCoroutine(Transform t, Vector3 offset, float dur)
	{
		if (t == null)
		{
			yield break;
		}
		Vector3 start = t.position;
		Vector3 end = start + offset;
		float elapsed = 0f;
		while (elapsed < dur)
		{
			elapsed += Time.deltaTime;
			float num = Mathf.Clamp01(elapsed / dur);
			num = 1f - (1f - num) * (1f - num);
			if (t != null)
			{
				t.position = Vector3.Lerp(start, end, num);
				yield return null;
				continue;
			}
			yield break;
		}
		if (t != null)
		{
			t.position = end;
		}
	}

	public static void Init(LuaState lua)
	{
		try
		{
			IntPtr l = (IntPtr)typeof(LuaStatePtr).GetField("L", BindingFlags.Instance | BindingFlags.NonPublic).GetValue(lua);
			RegisterMethodOnClass(l, typeof(Transform), "DOBlendableMoveBy", Lua_DOBlendableMoveBy);
			RegisterMethodOnClass(l, typeof(RectTransform), "DOBlendableMoveBy", Lua_DOBlendableMoveBy);
			Debug.Log("[LuaTableCompat] DOBlendableMoveBy registered");
			lua.DoString("\ndo\n    local ok, err = pcall(function()\n        local rawMt = getmetatable(Sfs2X.Entities.Data.SFSObject)\n        if rawMt and rawMt.__index and type(rawMt.__index) == 'table' then\n            rawMt.__index.GetIntArray = function(self, key)\n                local arr = self:GetSFSArray(key)\n                if arr == nil then return {Length = 0} end\n                local result = {}\n                local len = arr:Size()\n                for i = 0, len - 1 do\n                    result[i] = arr:GetInt(i)\n                end\n                result.Length = len\n                return result\n            end\n        end\n    end)\n    if not ok then print('[LuaTableCompat] GetIntArray: ' .. tostring(err)) end\nend\nprint('[LuaTableCompat] loaded')\n", "LuaTableCompat");
			Debug.Log("[LuaTableCompat] Init complete");
		}
		catch (Exception ex)
		{
			Debug.LogError("[LuaTableCompat] Init failed: " + ex.Message + "\n" + ex.StackTrace);
		}
	}

	private static void RegisterMethodOnClass(IntPtr L, Type classType, string methodName, LuaCSFunction func)
	{
		string fullName = classType.FullName;
		LuaDLL.lua_getfield(L, LuaIndexes.LUA_REGISTRYINDEX, fullName);
		if (LuaDLL.lua_isnil(L, -1))
		{
			LuaDLL.lua_pop(L, 1);
			Debug.LogWarning("[LuaTableCompat] Class not found in registry: " + fullName);
			return;
		}
		LuaDLL.lua_pushstring(L, methodName);
		LuaDLL.tolua_pushcfunction(L, func);
		LuaDLL.lua_rawset(L, -3);
		LuaDLL.lua_pop(L, 1);
	}
}

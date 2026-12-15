using LuaInterface;
using UnityEngine;

namespace LuaFramework
{
	public class LuaManager : Manager
	{
		private LuaState lua;

		private LuaLoader loader;

		private LuaLooper loop;

		private void Awake()
		{
			StartupGuard.Stage("构建 LuaState");
			SetupLuaState();
			StartupGuard.Stage("LuaState 就绪");
		}

		private void SetupLuaState()
		{
			loader = new LuaLoader();
			lua = new LuaState();
			// x86 模拟器执行 ARMv7 LuaJIT 动态机器码会触发 SIGILL，关闭 JIT 后逻辑保持一致。
			lua.DoString("if jit ~= nil then jit.off() end");
			OpenLibs();
			lua.LuaSetTop(0);
			LuaBinder.Bind(lua);
			DelegateFactory.Init();
			LuaCoroutine.Register(lua, this);
		}

		public void RestartLuaState()
		{
			if (loop != null)
			{
				loop.enabled = false;
				loop.Destroy();
				Object.Destroy(loop);
				loop = null;
			}
			if (lua != null)
			{
				lua.Dispose();
				lua = null;
			}
			loader = null;
			SetupLuaState();
		}

		public void InitStart()
		{
			InitLuaPath();
			InitLuaBundle();
			lua.Start();
			LuaTableCompat.Init(lua);
			StartMain();
			StartLooper();
		}

		private void StartLooper()
		{
			loop = base.gameObject.AddComponent<LuaLooper>();
			loop.luaState = lua;
		}

		protected void OpenCJson()
		{
			lua.LuaGetField(LuaIndexes.LUA_REGISTRYINDEX, "_LOADED");
			lua.OpenLibs(LuaDLL.luaopen_cjson);
			lua.LuaSetField(-2, "cjson");
			lua.OpenLibs(LuaDLL.luaopen_cjson_safe);
			lua.LuaSetField(-2, "cjson.safe");
		}

		private void StartMain()
		{
			lua.DoFile("Main.lua");
			LuaFunction function = lua.GetFunction("Main");
			function.Call();
			function.Dispose();
		}

		private void OpenLibs()
		{
			lua.OpenLibs(LuaDLL.luaopen_pb);
			lua.OpenLibs(LuaDLL.luaopen_lpeg);
			lua.OpenLibs(LuaDLL.luaopen_bit);
			lua.OpenLibs(LuaDLL.luaopen_socket_core);
			OpenCJson();
		}

		private void InitLuaPath()
		{
			lua.AddSearchPath(Util.DataPath + "lua");
		}

		private void InitLuaBundle()
		{
			if (loader.beZip)
			{
				loader.AddBundle("lua/lua.unity3d");
				loader.AddBundle("lua/lua_math.unity3d");
				loader.AddBundle("lua/lua_system.unity3d");
				loader.AddBundle("lua/lua_system_reflection.unity3d");
				loader.AddBundle("lua/lua_unityengine.unity3d");
				loader.AddBundle("lua/lua_common.unity3d");
				loader.AddBundle("lua/lua_logic.unity3d");
				loader.AddBundle("lua/lua_view.unity3d");
				loader.AddBundle("lua/lua_controller.unity3d");
				loader.AddBundle("lua/lua_misc.unity3d");
				loader.AddBundle("lua/lua_protobuf.unity3d");
				loader.AddBundle("lua/lua_3rd_cjson.unity3d");
				loader.AddBundle("lua/lua_3rd_luabitop.unity3d");
				loader.AddBundle("lua/lua_3rd_pbc.unity3d");
				loader.AddBundle("lua/lua_3rd_pblua.unity3d");
				loader.AddBundle("lua/lua_3rd_sproto.unity3d");
			}
		}

		public void DoFile(string filename)
		{
			lua.DoFile(filename);
		}

		public object[] CallFunction(string funcName, params object[] args)
		{
			LuaFunction function = lua.GetFunction(funcName);
			if (function != null)
			{
				return function.LazyCall(args);
			}
			return null;
		}

		public void LuaGC()
		{
			lua.LuaGC(LuaGCOptions.LUA_GCCOLLECT);
		}

		public void Close()
		{
			loop.Destroy();
			loop = null;
			lua.Dispose();
			lua = null;
			loader = null;
		}
	}
}

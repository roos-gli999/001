using System;

namespace LuaInterface
{
	public delegate void LuaHookFunc(IntPtr L, ref Lua_Debug ar);
}

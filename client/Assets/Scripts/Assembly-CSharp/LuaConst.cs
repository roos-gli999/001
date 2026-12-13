using UnityEngine;

public static class LuaConst
{
	public static string luaDir = Application.dataPath + "/LuaFramework/Lua";

	public static string toluaDir = Application.dataPath + "/LuaFramework/ToLua/Lua";

	public static string osDir = "Android";

	public static string luaResDir = $"{Application.persistentDataPath}/{osDir}/Lua";

	public static string zbsDir = luaResDir + "/mobdebug/";

	public static bool openLuaSocket = true;

	public static bool openLuaDebugger = false;
}

using UnityEngine;

namespace LuaFramework
{
	public class AppConst
	{
		public const bool DebugMode = false;

		public const bool ExampleMode = false;

		public const bool UpdateMode = true;

		public const bool LuaByteMode = false;

		public const bool LuaBundleMode = false;

		public const int TimerInterval = 1;

		public const int GameFrameRate = 60;

		public const string AppName = "LuaFramework";

		public const string LuaTempDir = "Lua/";

		public const string AppPrefix = "LuaFramework_";

		public const string ExtName = ".unity3d";

		public const string AssetDir = "StreamingAssets";

		public const string WebUrl = "http://localhost:6688/";

		public const string HotUpdateUrl = "https://xixiangfeng-cn.oss-cn-shenzhen.aliyuncs.com/hotupdate/";

		public const string DomainConfigUrl = "https://xixiangfeng-cn.oss-cn-shenzhen.aliyuncs.com/hotupdate/domain.json";

		public const int NativeVersionCode = 8;

		public const string ApkDownloadUrl = "https://xixiangfeng-cn.oss-cn-shenzhen.aliyuncs.com/download/xixiangfeng.apk";

		public const string UpdatePublicKeyModulus = "w/b3OfkwE5YsZ/pbP87LFLRzkozdZTF7e0hMDswZDATI/w7virVU5PtWZVU8epAwkpQztB1X8hOOL9qHW31rS+7JE7tunJPxAZYh4Q6ulQ7V8o50kwGAMoZkjx2owVRMau1tXUhsgPJun5L+ljrFXELPJZUvdX4QSKbZUpf4aDa/U0whnbvdfWmNRlnLEFKsCwszBR10GVv841vAiqg2eDp5QQSuAvaqv5HvySnwYrMtY5qIlQSDD/zVa6udnFf0i3WJYQFRs769Xvhu1dlSlPO6xR8n1arPPQ2kuicI+Oa0NzgSdKFkswKsUnzjFylaT6OsDcPXkBfXDWHfCfvd5w==";

		public const string UpdatePublicKeyExponent = "AQAB";

		public static string Host = "game.xixiangfeng.shop";

		public static int WsPort = 443;

		public static string Zone = "xiapai";

		public static string UserId = string.Empty;

		public static int SocketPort = 0;

		public static string SocketAddress = string.Empty;

		public static int TcpPort = 3000;

		public static string FrameworkRoot => Application.dataPath + "/LuaFramework";
	}
}

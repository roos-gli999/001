namespace LuaFramework
{
	public static class HotUpdateUI
	{
		public static bool dialogActive = false;

		public static string dialogText = "";

		public static string[] buttons = null;

		public static int result = -1;

		public static string downloadUrl = null;

		public static int downloadButtonIndex = -1;

		public static void Show(string text, string[] btns, string dlUrl, int dlIdx)
		{
			dialogText = text;
			buttons = btns;
			downloadUrl = dlUrl;
			downloadButtonIndex = dlIdx;
			result = -1;
			dialogActive = true;
		}

		public static void Close()
		{
			dialogActive = false;
			buttons = null;
		}
	}
}

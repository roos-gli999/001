using UnityEngine;

namespace LuaFramework
{
	public class Main : MonoBehaviour
	{
		private void Start()
		{
			StartupGuard.Stage("注册管理器(StartUpCommand)");
			AppFacade.Instance.StartUp();
		}
	}
}

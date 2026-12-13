using LuaFramework;
using UnityEngine;

public class StartUpCommand : ControllerCommand
{
	public override void Execute(IMessage message)
	{
		if (Util.CheckEnvironment())
		{
			GameObject gameObject = GameObject.Find("GlobalGenerator");
			if (gameObject != null)
			{
				gameObject.AddComponent<AppView>();
			}
			AppFacade.Instance.RegisterCommand("DispatchMessage", typeof(SocketCommand));
			GameObject gameObject2 = GameObject.FindWithTag("GuiCamera");
			if (gameObject2 != null && gameObject2.GetComponent<CanvasSetup>() == null)
			{
				gameObject2.AddComponent<CanvasSetup>();
			}
			AppFacade.Instance.AddManager<LuaManager>("LuaManager");
			AppFacade.Instance.AddManager<PanelManager>("PanelManager");
			AppFacade.Instance.AddManager<SoundManager>("SoundManager");
			AppFacade.Instance.AddManager<TimerManager>("TimeManager");
			AppFacade.Instance.AddManager<WebSocketNetworkManager>("NetworkManager");
			AppFacade.Instance.AddManager<ResourceManager>("ResourceManager");
			AppFacade.Instance.AddManager<ThreadManager>("ThreadManager");
			AppFacade.Instance.AddManager<ObjectPoolManager>("ObjectPoolManager");
			AppFacade.Instance.AddManager<GameManager>("GameManager");
			AppFacade.Instance.AddManager<NativeManager>("NativeManager");
		}
	}
}

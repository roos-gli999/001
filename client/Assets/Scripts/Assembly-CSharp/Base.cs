using System.Collections.Generic;
using LuaFramework;
using UnityEngine;

public class Base : MonoBehaviour
{
	private AppFacade m_Facade;

	private LuaManager m_LuaMgr;

	private ResourceManager m_ResMgr;

	private WebSocketNetworkManager m_NetMgr;

	private SoundManager m_SoundMgr;

	private TimerManager m_TimerMgr;

	private ThreadManager m_ThreadMgr;

	private ObjectPoolManager m_ObjectPoolMgr;

	protected AppFacade facade
	{
		get
		{
			if (m_Facade == null)
			{
				m_Facade = AppFacade.Instance;
			}
			return m_Facade;
		}
	}

	protected LuaManager LuaManager
	{
		get
		{
			if (m_LuaMgr == null)
			{
				m_LuaMgr = facade.GetManager<LuaManager>("LuaManager");
			}
			return m_LuaMgr;
		}
	}

	protected ResourceManager ResManager
	{
		get
		{
			if (m_ResMgr == null)
			{
				m_ResMgr = facade.GetManager<ResourceManager>("ResourceManager");
			}
			return m_ResMgr;
		}
	}

	protected WebSocketNetworkManager NetManager
	{
		get
		{
			if (m_NetMgr == null)
			{
				m_NetMgr = facade.GetManager<WebSocketNetworkManager>("NetworkManager");
			}
			return m_NetMgr;
		}
	}

	protected SoundManager SoundManager
	{
		get
		{
			if (m_SoundMgr == null)
			{
				m_SoundMgr = facade.GetManager<SoundManager>("SoundManager");
			}
			return m_SoundMgr;
		}
	}

	protected TimerManager TimerManager
	{
		get
		{
			if (m_TimerMgr == null)
			{
				m_TimerMgr = facade.GetManager<TimerManager>("TimeManager");
			}
			return m_TimerMgr;
		}
	}

	protected ThreadManager ThreadManager
	{
		get
		{
			if (m_ThreadMgr == null)
			{
				m_ThreadMgr = facade.GetManager<ThreadManager>("ThreadManager");
			}
			return m_ThreadMgr;
		}
	}

	protected ObjectPoolManager ObjPoolManager
	{
		get
		{
			if (m_ObjectPoolMgr == null)
			{
				m_ObjectPoolMgr = facade.GetManager<ObjectPoolManager>("ObjectPoolManager");
			}
			return m_ObjectPoolMgr;
		}
	}

	protected void RegisterMessage(IView view, List<string> messages)
	{
		if (messages != null && messages.Count != 0)
		{
			Controller.Instance.RegisterViewCommand(view, messages.ToArray());
		}
	}

	protected void RemoveMessage(IView view, List<string> messages)
	{
		if (messages != null && messages.Count != 0)
		{
			Controller.Instance.RemoveViewCommand(view, messages.ToArray());
		}
	}
}

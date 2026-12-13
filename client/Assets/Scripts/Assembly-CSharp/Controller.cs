using System;
using System.Collections.Generic;

public class Controller : IController
{
	protected IDictionary<string, Type> m_commandMap;

	protected IDictionary<IView, List<string>> m_viewCmdMap;

	protected static volatile IController m_instance;

	protected readonly object m_syncRoot = new object();

	protected static readonly object m_staticSyncRoot;

	public static IController Instance
	{
		get
		{
			if (m_instance == null)
			{
				lock (m_staticSyncRoot)
				{
					if (m_instance == null)
					{
						m_instance = new Controller();
					}
				}
			}
			return m_instance;
		}
	}

	protected Controller()
	{
		InitializeController();
	}

	static Controller()
	{
		m_staticSyncRoot = new object();
	}

	protected virtual void InitializeController()
	{
		m_commandMap = new Dictionary<string, Type>();
		m_viewCmdMap = new Dictionary<IView, List<string>>();
	}

	public virtual void ExecuteCommand(IMessage note)
	{
		Type type = null;
		List<IView> list = null;
		lock (m_syncRoot)
		{
			if (m_commandMap.ContainsKey(note.Name))
			{
				type = m_commandMap[note.Name];
			}
			else
			{
				list = new List<IView>();
				foreach (KeyValuePair<IView, List<string>> item in m_viewCmdMap)
				{
					if (item.Value.Contains(note.Name))
					{
						list.Add(item.Key);
					}
				}
			}
		}
		if (type != null)
		{
			object obj = Activator.CreateInstance(type);
			if (obj is ICommand)
			{
				((ICommand)obj).Execute(note);
			}
		}
		if (list != null && list.Count > 0)
		{
			for (int i = 0; i < list.Count; i++)
			{
				list[i].OnMessage(note);
			}
			list = null;
		}
	}

	public virtual void RegisterCommand(string commandName, Type commandType)
	{
		lock (m_syncRoot)
		{
			m_commandMap[commandName] = commandType;
		}
	}

	public virtual void RegisterViewCommand(IView view, string[] commandNames)
	{
		lock (m_syncRoot)
		{
			if (m_viewCmdMap.ContainsKey(view))
			{
				List<string> value = null;
				if (!m_viewCmdMap.TryGetValue(view, out value))
				{
					return;
				}
				for (int i = 0; i < commandNames.Length; i++)
				{
					if (!value.Contains(commandNames[i]))
					{
						value.Add(commandNames[i]);
					}
				}
			}
			else
			{
				m_viewCmdMap.Add(view, new List<string>(commandNames));
			}
		}
	}

	public virtual bool HasCommand(string commandName)
	{
		lock (m_syncRoot)
		{
			return m_commandMap.ContainsKey(commandName);
		}
	}

	public virtual void RemoveCommand(string commandName)
	{
		lock (m_syncRoot)
		{
			if (m_commandMap.ContainsKey(commandName))
			{
				m_commandMap.Remove(commandName);
			}
		}
	}

	public virtual void RemoveViewCommand(IView view, string[] commandNames)
	{
		lock (m_syncRoot)
		{
			if (!m_viewCmdMap.ContainsKey(view))
			{
				return;
			}
			List<string> value = null;
			if (!m_viewCmdMap.TryGetValue(view, out value))
			{
				return;
			}
			for (int i = 0; i < commandNames.Length; i++)
			{
				if (value.Contains(commandNames[i]))
				{
					value.Remove(commandNames[i]);
				}
			}
		}
	}
}

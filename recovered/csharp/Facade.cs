using System;
using System.Collections.Generic;
using UnityEngine;

public class Facade
{
	protected IController m_controller;

	private static GameObject m_GameManager;

	private static Dictionary<string, object> m_Managers = new Dictionary<string, object>();

	private GameObject AppGameManager
	{
		get
		{
			if (m_GameManager == null)
			{
				m_GameManager = GameObject.Find("GameManager");
			}
			return m_GameManager;
		}
	}

	protected Facade()
	{
		InitFramework();
	}

	protected virtual void InitFramework()
	{
		if (m_controller == null)
		{
			m_controller = Controller.Instance;
		}
	}

	public virtual void RegisterCommand(string commandName, Type commandType)
	{
		m_controller.RegisterCommand(commandName, commandType);
	}

	public virtual void RemoveCommand(string commandName)
	{
		m_controller.RemoveCommand(commandName);
	}

	public virtual bool HasCommand(string commandName)
	{
		return m_controller.HasCommand(commandName);
	}

	public void RegisterMultiCommand(Type commandType, params string[] commandNames)
	{
		int num = commandNames.Length;
		for (int i = 0; i < num; i++)
		{
			RegisterCommand(commandNames[i], commandType);
		}
	}

	public void RemoveMultiCommand(params string[] commandName)
	{
		int num = commandName.Length;
		for (int i = 0; i < num; i++)
		{
			RemoveCommand(commandName[i]);
		}
	}

	public void SendMessageCommand(string message, object body = null)
	{
		m_controller.ExecuteCommand(new Message(message, body));
	}

	public void AddManager(string typeName, object obj)
	{
		if (!m_Managers.ContainsKey(typeName))
		{
			m_Managers.Add(typeName, obj);
		}
	}

	public T AddManager<T>(string typeName) where T : Component
	{
		object value = null;
		m_Managers.TryGetValue(typeName, out value);
		if (value != null)
		{
			return (T)value;
		}
		Component value2 = AppGameManager.AddComponent<T>();
		m_Managers.Add(typeName, value2);
		return null;
	}

	public T GetManager<T>(string typeName) where T : class
	{
		if (!m_Managers.ContainsKey(typeName))
		{
			return null;
		}
		object value = null;
		m_Managers.TryGetValue(typeName, out value);
		return (T)value;
	}

	public void RemoveManager(string typeName)
	{
		if (m_Managers.ContainsKey(typeName))
		{
			object value = null;
			m_Managers.TryGetValue(typeName, out value);
			if (value.GetType().IsSubclassOf(typeof(MonoBehaviour)))
			{
				UnityEngine.Object.Destroy((Component)value);
			}
			m_Managers.Remove(typeName);
		}
	}
}

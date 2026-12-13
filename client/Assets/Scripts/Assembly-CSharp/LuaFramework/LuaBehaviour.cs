using System.Collections.Generic;
using LuaInterface;
using UnityEngine;
using UnityEngine.UI;

namespace LuaFramework
{
	public class LuaBehaviour : View
	{
		private string data;

		private Dictionary<string, LuaFunction> buttons = new Dictionary<string, LuaFunction>();

		protected void Awake()
		{
			Util.CallMethod(base.name, "Awake", base.gameObject);
		}

		protected void Start()
		{
			Util.CallMethod(base.name, "Start");
		}

		protected void OnClick()
		{
			Util.CallMethod(base.name, "OnClick");
		}

		protected void OnClickEvent(GameObject go)
		{
			Util.CallMethod(base.name, "OnClick", go);
		}

		public void AddClick(GameObject go, LuaFunction luafunc)
		{
			if (!(go == null) && !(luafunc == null))
			{
				buttons.Add(go.name, luafunc);
				go.GetComponent<Button>().onClick.AddListener(() =>
				{
					luafunc.Call(go);
				});
			}
		}

		public void RemoveClick(GameObject go)
		{
			if (!(go == null))
			{
				LuaFunction value = null;
				if (buttons.TryGetValue(go.name, out value))
				{
					value.Dispose();
					value = null;
					buttons.Remove(go.name);
				}
			}
		}

		public void ClearClick()
		{
			foreach (KeyValuePair<string, LuaFunction> button in buttons)
			{
				if (button.Value != null)
				{
					button.Value.Dispose();
				}
			}
			buttons.Clear();
		}

		protected void OnDestroy()
		{
			ClearClick();
			Util.ClearMemory();
			Debug.Log("~" + base.name + " was destroy!");
		}
	}
}

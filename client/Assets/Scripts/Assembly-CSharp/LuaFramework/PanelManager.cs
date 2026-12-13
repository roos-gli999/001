using System;
using System.Collections.Generic;
using LuaInterface;
using UnityEngine;

namespace LuaFramework
{
	public class PanelManager : Manager
	{
		private class PanelInfo
		{
			public int id;

			public string name;

			public string fullPathName;

			public string luaScriptPath;

			public int uiType;

			public bool isDestroyOnUnload;
		}

		private Transform parent;

		private Dictionary<string, PanelInfo> panelInfos = new Dictionary<string, PanelInfo>();

		private Transform Parent
		{
			get
			{
				if (parent == null)
				{
					GameObject gameObject = GameObject.FindWithTag("GuiCamera");
					if (gameObject != null)
					{
						parent = gameObject.transform;
					}
				}
				return parent;
			}
		}

		public void CreatePanel(string name, LuaFunction func = null)
		{
			string assetname = name + "Panel";
			_ = name.ToLower() + ".unity3d";
			if (Parent.Find(name) != null)
			{
				return;
			}
			GameObject gameObject = base.ResManager.LoadAsset<GameObject>(name, assetname);
			if (!(gameObject == null))
			{
				GameObject gameObject2 = UnityEngine.Object.Instantiate(gameObject);
				gameObject2.name = assetname;
				gameObject2.layer = LayerMask.NameToLayer("Default");
				gameObject2.transform.SetParent(Parent, worldPositionStays: false);
				gameObject2.AddComponent<LuaBehaviour>();
				if (func != null)
				{
					func.Call(gameObject2);
				}
				Debug.LogWarning("CreatePanel::>> " + name + " " + gameObject);
			}
		}

		public void ClosePanel(string name, bool forcibly = false)
		{
			if (!(Parent == null))
			{
				Transform transform = Parent.Find(name);
				if (transform == null)
				{
					transform = Parent.Find(name + "Panel");
				}
				if (!(transform == null))
				{
					Util.CallMethod(transform.name, "OnDisableView");
					Util.CallMethod(transform.name, "OnDestroy");
					UnityEngine.Object.Destroy(transform.gameObject);
				}
			}
		}

		public void InitPanelInfo(int id, string name, string fullPathName, string luaScriptPath, int uiType, bool isDestroyOnUnload)
		{
			panelInfos[name] = new PanelInfo
			{
				id = id,
				name = name,
				fullPathName = fullPathName,
				luaScriptPath = luaScriptPath,
				uiType = uiType,
				isDestroyOnUnload = isDestroyOnUnload
			};
		}

		public void OpenPanel(string uiName, object extraData = null)
		{
			if (!panelInfos.ContainsKey(uiName))
			{
				Debug.LogWarning("[PanelMgr] 未注册的面板: " + uiName);
				return;
			}
			PanelInfo panelInfo = panelInfos[uiName];
			string text = panelInfo.name;
			if (Parent != null && Parent.Find(text) != null)
			{
				Parent.Find(text).gameObject.SetActive(value: true);
				try
				{
					Util.CallMethod(text, "OnEnableView");
				}
				catch (Exception)
				{
				}
				try
				{
					Util.CallMethod(text, "ShowViewByArgs", extraData);
					return;
				}
				catch (Exception)
				{
					return;
				}
			}
			string fullPathName = panelInfo.fullPathName;
			AssetBundle assetBundle = base.ResManager.LoadAssetBundle(fullPathName);
			if (assetBundle == null)
			{
				Debug.LogWarning("[PanelMgr] AB加载失败: " + fullPathName);
				return;
			}
			GameObject gameObject = assetBundle.LoadAsset<GameObject>(text);
			if (gameObject == null)
			{
				string text2 = uiName.Replace("Panel", "");
				gameObject = assetBundle.LoadAsset<GameObject>(text2);
			}
			if (gameObject == null)
			{
				string[] allAssetNames = assetBundle.GetAllAssetNames();
				Debug.LogWarning("[PanelMgr] Prefab未找到: " + text + "，bundle包含: " + string.Join(", ", allAssetNames));
				return;
			}
			if (Parent == null)
			{
				Debug.LogWarning("[PanelMgr] 找不到GuiCamera tag的父物体");
				return;
			}
			GameObject gameObject2 = UnityEngine.Object.Instantiate(gameObject);
			gameObject2.name = text;
			gameObject2.layer = LayerMask.NameToLayer("Default");
			gameObject2.transform.SetParent(Parent, worldPositionStays: false);
			gameObject2.AddComponent<LuaBehaviour>();
			LuaManager manager = AppFacade.Instance.GetManager<LuaManager>("LuaManager");
			if (!(manager != null) || string.IsNullOrEmpty(panelInfo.luaScriptPath))
			{
				return;
			}
			try
			{
				manager.DoFile(panelInfo.luaScriptPath);
			}
			catch (Exception ex3)
			{
				Debug.LogError("[PanelMgr] DoFile异常: " + text + " -> " + ex3.Message);
			}
			try
			{
				Util.CallMethod(text, "Init", gameObject2);
			}
			catch (Exception ex4)
			{
				Debug.LogError("[PanelMgr] Init异常: " + text + " -> " + ex4.Message);
			}
			try
			{
				Util.CallMethod(text, "OnEnableView");
			}
			catch (Exception ex5)
			{
				Debug.LogError("[PanelMgr] OnEnableView异常: " + text + " -> " + ex5.Message);
			}
			try
			{
				Util.CallMethod(text, "ShowViewByArgs", extraData);
			}
			catch (Exception ex6)
			{
				Debug.LogError("[PanelMgr] ShowViewByArgs异常: " + text + " -> " + ex6.Message);
			}
			try
			{
				Util.CallMethod(text, "Start");
			}
			catch (Exception ex7)
			{
				Debug.LogError("[PanelMgr] Start异常: " + text + " -> " + ex7.Message);
			}
		}

		public bool IsActive(string uiName)
		{
			if (Parent == null)
			{
				return false;
			}
			Transform transform = Parent.Find(uiName);
			if (transform == null)
			{
				transform = Parent.Find(uiName + "Panel");
			}
			if (transform != null)
			{
				return transform.gameObject.activeSelf;
			}
			return false;
		}

		public void SetCanvasScaler(int type)
		{
			if (type == 1)
			{
				Screen.orientation = ScreenOrientation.LandscapeLeft;
			}
			else
			{
				Screen.orientation = ScreenOrientation.Portrait;
			}
		}
	}
}

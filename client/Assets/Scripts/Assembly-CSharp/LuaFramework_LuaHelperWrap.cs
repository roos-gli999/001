using System;
using System.Collections.Generic;
using LuaFramework;
using LuaInterface;
using Sfs2X.Core;
using UnityEngine;
using UnityEngine.UI;

public class LuaFramework_LuaHelperWrap
{
	public static void Register(LuaState L)
	{
		L.BeginStaticLibs("LuaHelper");
		L.RegFunction("GetType", GetType);
		L.RegFunction("GetPanelManager", GetPanelManager);
		L.RegFunction("GetResManager", GetResManager);
		L.RegFunction("GetNetManager", GetNetManager);
		L.RegFunction("GetSoundManager", GetSoundManager);
		L.RegFunction("GetNativeManager", GetNativeManager);
		L.RegFunction("GetGameManager", GetGameManager);
		L.RegFunction("LoadAndCloneTimerImg", LoadAndCloneTimerImg);
		L.RegFunction("FindComponent", FindComponent);
		L.RegFunction("SetImageFilled", SetImageFilled);
		L.RegFunction("SetImageFromFile", SetImageFromFile);
		L.RegFunction("SetImageFromFileKeepWidth", SetImageFromFileKeepWidth);
		L.RegFunction("FindTransform", FindTransform);
		L.RegFunction("FindRectTransform", FindRectTransform);
		L.RegFunction("GetComponent", GetComponent);
		L.RegFunction("SetActive", SetActive);
		L.RegFunction("CloneRectTransform", CloneRectTransform);
		L.RegFunction("SetSizeDelta", SetSizeDelta);
		L.RegFunction("SetTextCenter", SetTextCenter);
		L.RegFunction("ApplyRounded", ApplyRounded);
		L.RegFunction("ApplyRoundedFrame", ApplyRoundedFrame);
		L.RegFunction("CreateChildTextLike", CreateChildTextLike);
		L.RegFunction("SetPivotCenter", SetPivotCenter);
		L.RegFunction("SetHighlight", SetHighlight);
		L.RegFunction("SetLocalPosX", SetLocalPosX);
		L.RegFunction("SetScreenSize", SetScreenSize);
		L.RegFunction("SetDropdownOptionsData", SetDropdownOptionsData);
		L.RegFunction("GetBaseEventParam", GetBaseEventParam);
		L.RegFunction("DOTweenSequence", DOTweenSequence);
		L.RegFunction("DOScale", DOScale);
		L.RegFunction("DOLocalMoveX", DOLocalMoveX);
		L.RegFunction("DOLocalRotate", DOLocalRotate);
		L.RegFunction("TweenerKill", TweenerKill);
		L.RegFunction("SetFillAmount", SetFillAmount);
		L.RegFunction("CreateChildImage", CreateChildImage);
		L.RegFunction("SetRowHeight", SetRowHeight);
		L.RegFunction("StartDragonBones", StartDragonBones);
		L.RegFunction("StopDragonBones", StopDragonBones);
		L.RegFunction("GetOutPath", GetOutPath);
		L.RegFunction("AuthGetFileData", AuthGetFileData);
		L.RegFunction("ScreenShotFull", ScreenShotFull);
		L.RegFunction("ScreenShotUIPanel", ScreenShotUIPanel);
		L.RegFunction("OnCopy", OnCopy);
		L.RegFunction("PutFileToOss", PutFileToOss);
		L.RegFunction("GetShareSDKManager", GetShareSDKManager);
		L.RegFunction("GetGCloudVoiceManager", GetGCloudVoiceManager);
		// 本工程未接入 GCloudVoice SDK，但原版玩法脚本(麻将/十三水/生死渡/豹子/吓牌)会直接调用语音接口。
		// 这里注册同名空实现，保证脚本可以按原样运行而不抛 "field or property does not exist"。
		L.RegFunction("ResetDirectory", ResetVoiceDirectory);
		L.RegFunction("SetMode", VoiceNoop);
		L.RegFunction("ApplyMessageKey", VoiceNoop);
		L.RegFunction("SetMaxMessageLength", VoiceNoop);
		L.RegFunction("SetAppInfo", VoiceNoop);
		L.RegFunction("SetServerInfo", VoiceNoop);
		L.RegFunction("StartRecording", VoiceNoop);
		L.RegFunction("StopRecording", VoiceStopRecording);
		L.RegFunction("PlayRecordedFile", VoiceNoop);
		L.RegFunction("UploadRecordedFile", VoiceNoop);
		L.RegFunction("DownloadRecordedFile", VoiceNoop);
		L.RegFunction("OnCallLuaFunc", OnCallLuaFunc);
		L.RegFunction("OnJsonCallFunc", OnJsonCallFunc);
		L.EndStaticLibs();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetType(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			Type type = LuaHelper.GetType(ToLua.CheckString(L, 1));
			ToLua.Push(L, type);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetPanelManager(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			PanelManager panelManager = LuaHelper.GetPanelManager();
			ToLua.Push(L, panelManager);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetResManager(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			ResourceManager resManager = LuaHelper.GetResManager();
			ToLua.Push(L, resManager);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetNetManager(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			WebSocketNetworkManager netManager = LuaHelper.GetNetManager();
			ToLua.Push(L, netManager);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetSoundManager(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			SoundManager soundManager = LuaHelper.GetSoundManager();
			ToLua.Push(L, soundManager);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetNativeManager(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			NativeManager nativeManager = LuaHelper.GetNativeManager();
			ToLua.Push(L, nativeManager);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetGameManager(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			GameManager gameManager = LuaHelper.GetGameManager();
			ToLua.Push(L, gameManager);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int LoadAndCloneTimerImg(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			Transform parent = (Transform)ToLua.CheckObject<Transform>(L, 1);
			RectTransform positionRef = (RectTransform)ToLua.CheckObject(L, 2, typeof(RectTransform));
			LuaFunction callback = ToLua.CheckLuaFunction(L, 3);
			LuaHelper.LoadAndCloneTimerImg(parent, positionRef, callback);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int FindComponent(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			Transform parent = (Transform)ToLua.CheckObject<Transform>(L, 1);
			string path = ToLua.CheckString(L, 2);
			string componentType = ToLua.CheckString(L, 3);
			Component obj = LuaHelper.FindComponent(parent, path, componentType);
			ToLua.Push(L, obj);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetImageFilled(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			LuaHelper.SetImageFilled((Image)ToLua.CheckObject<Image>(L, 1));
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetImageFromFile(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Image img = (Image)ToLua.CheckObject<Image>(L, 1);
			string filepath = ToLua.CheckString(L, 2);
			bool value = LuaHelper.SetImageFromFile(img, filepath);
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetImageFromFileKeepWidth(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Image img = (Image)ToLua.CheckObject<Image>(L, 1);
			string filepath = ToLua.CheckString(L, 2);
			bool value = LuaHelper.SetImageFromFileKeepWidth(img, filepath);
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int FindTransform(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Transform parent = (Transform)ToLua.CheckObject<Transform>(L, 1);
			string path = ToLua.CheckString(L, 2);
			Transform obj = LuaHelper.FindTransform(parent, path);
			ToLua.Push(L, obj);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int FindRectTransform(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Transform parent = (Transform)ToLua.CheckObject<Transform>(L, 1);
			string path = ToLua.CheckString(L, 2);
			RectTransform o = LuaHelper.FindRectTransform(parent, path);
			ToLua.PushSealed(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetComponent(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			GameObject go = (GameObject)ToLua.CheckObject(L, 1, typeof(GameObject));
			string componentType = ToLua.CheckString(L, 2);
			Component component = LuaHelper.GetComponent(go, componentType);
			ToLua.Push(L, component);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetActive(IntPtr L)
	{
		try
		{
			int num = LuaDLL.lua_gettop(L);
			if (num == 2 && TypeChecker.CheckTypes<GameObject, bool>(L, 1))
			{
				GameObject go = (GameObject)ToLua.ToObject(L, 1);
				bool state = LuaDLL.lua_toboolean(L, 2);
				LuaHelper.SetActive(go, state);
				return 0;
			}
			if (num == 2 && TypeChecker.CheckTypes<Component, bool>(L, 1))
			{
				Component comp = (Component)ToLua.ToObject(L, 1);
				bool state2 = LuaDLL.lua_toboolean(L, 2);
				LuaHelper.SetActive(comp, state2);
				return 0;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaFramework.LuaHelper.SetActive");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int CloneRectTransform(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			RectTransform source = (RectTransform)ToLua.CheckObject(L, 1, typeof(RectTransform));
			Transform parent = (Transform)ToLua.CheckObject<Transform>(L, 2);
			RectTransform o = LuaHelper.CloneRectTransform(source, parent);
			ToLua.PushSealed(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetSizeDelta(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			RectTransform rt = (RectTransform)ToLua.CheckObject(L, 1, typeof(RectTransform));
			float x = (float)LuaDLL.luaL_checknumber(L, 2);
			float y = (float)LuaDLL.luaL_checknumber(L, 3);
			LuaHelper.SetSizeDelta(rt, x, y);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetTextCenter(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			LuaHelper.SetTextCenter((Text)ToLua.CheckObject<Text>(L, 1));
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ApplyRounded(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			LuaHelper.ApplyRounded((Image)ToLua.CheckObject<Image>(L, 1));
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ApplyRoundedFrame(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			LuaHelper.ApplyRoundedFrame((Image)ToLua.CheckObject<Image>(L, 1));
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int CreateChildTextLike(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			Transform parent = (Transform)ToLua.CheckObject<Transform>(L, 1);
			Text fontSrc = (Text)ToLua.CheckObject<Text>(L, 2);
			string content = ToLua.CheckString(L, 3);
			Text obj = LuaHelper.CreateChildTextLike(parent, fontSrc, content);
			ToLua.Push(L, obj);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetPivotCenter(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			LuaHelper.SetPivotCenter((RectTransform)ToLua.CheckObject(L, 1, typeof(RectTransform)));
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetHighlight(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Graphic g = (Graphic)ToLua.CheckObject<Graphic>(L, 1);
			bool flag = LuaDLL.luaL_checkboolean(L, 2);
			LuaHelper.SetHighlight(g, flag);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetLocalPosX(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Transform t = (Transform)ToLua.CheckObject<Transform>(L, 1);
			float x = (float)LuaDLL.luaL_checknumber(L, 2);
			LuaHelper.SetLocalPosX(t, x);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetScreenSize(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			LuaHelper.SetScreenSize((int)LuaDLL.luaL_checknumber(L, 1));
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetDropdownOptionsData(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Dropdown dropdown = (Dropdown)ToLua.CheckObject<Dropdown>(L, 1);
			List<string> options = (List<string>)ToLua.CheckObject(L, 2, typeof(List<string>));
			LuaHelper.SetDropdownOptionsData(dropdown, options);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetBaseEventParam(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			BaseEvent evt = (BaseEvent)ToLua.CheckObject<BaseEvent>(L, 1);
			string paramName = ToLua.CheckString(L, 2);
			object baseEventParam = LuaHelper.GetBaseEventParam(evt, paramName);
			ToLua.Push(L, baseEventParam);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int DOTweenSequence(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			LuaTweenEngine.TweenSequence o = LuaHelper.DOTweenSequence();
			ToLua.PushObject(L, o);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int DOScale(IntPtr L)
	{
		try
		{
			int num = LuaDLL.lua_gettop(L);
			if (num == 3 && TypeChecker.CheckTypes<Component, float, float>(L, 1))
			{
				Component comp = (Component)ToLua.ToObject(L, 1);
				float endValue = (float)LuaDLL.lua_tonumber(L, 2);
				float duration = (float)LuaDLL.lua_tonumber(L, 3);
				LuaTweenEngine.TweenAction o = LuaHelper.DOScale(comp, endValue, duration);
				ToLua.PushObject(L, o);
				return 1;
			}
			if (num == 3 && TypeChecker.CheckTypes<Transform, float, float>(L, 1))
			{
				Transform t = (Transform)ToLua.ToObject(L, 1);
				float endValue2 = (float)LuaDLL.lua_tonumber(L, 2);
				float duration2 = (float)LuaDLL.lua_tonumber(L, 3);
				LuaTweenEngine.TweenAction o2 = LuaHelper.DOScale(t, endValue2, duration2);
				ToLua.PushObject(L, o2);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to method: LuaFramework.LuaHelper.DOScale");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int DOLocalMoveX(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			Transform t = (Transform)ToLua.CheckObject<Transform>(L, 1);
			float endValue = (float)LuaDLL.luaL_checknumber(L, 2);
			float duration = (float)LuaDLL.luaL_checknumber(L, 3);
			LuaHelper.DOLocalMoveX(t, endValue, duration);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int DOLocalRotate(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			Transform t = (Transform)ToLua.CheckObject<Transform>(L, 1);
			Vector3 endValue = ToLua.ToVector3(L, 2);
			float duration = (float)LuaDLL.luaL_checknumber(L, 3);
			LuaHelper.DOLocalRotate(t, endValue, duration);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int TweenerKill(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			LuaHelper.TweenerKill(ToLua.ToVarObject(L, 1));
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetFillAmount(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Image img = (Image)ToLua.CheckObject<Image>(L, 1);
			float amount = (float)LuaDLL.luaL_checknumber(L, 2);
			LuaHelper.SetFillAmount(img, amount);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int CreateChildImage(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			Transform parent = (Transform)ToLua.CheckObject<Transform>(L, 1);
			float w = (float)LuaDLL.luaL_checknumber(L, 2);
			float h = (float)LuaDLL.luaL_checknumber(L, 3);
			Image obj = LuaHelper.CreateChildImage(parent, w, h);
			ToLua.Push(L, obj);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int SetRowHeight(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			RectTransform rt = (RectTransform)ToLua.CheckObject(L, 1, typeof(RectTransform));
			float h = (float)LuaDLL.luaL_checknumber(L, 2);
			LuaHelper.SetRowHeight(rt, h);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int StartDragonBones(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			GameObject go = (GameObject)ToLua.CheckObject(L, 1, typeof(GameObject));
			string animName = ToLua.CheckString(L, 2);
			float scale = (float)LuaDLL.luaL_checknumber(L, 3);
			LuaHelper.StartDragonBones(go, animName, scale);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int StopDragonBones(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			LuaHelper.StopDragonBones((GameObject)ToLua.CheckObject(L, 1, typeof(GameObject)));
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetOutPath(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			string outPath = LuaHelper.GetOutPath();
			LuaDLL.lua_pushstring(L, outPath);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AuthGetFileData(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			byte[] array = LuaHelper.AuthGetFileData(ToLua.CheckString(L, 1));
			ToLua.Push(L, array);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ScreenShotFull(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			LuaHelper.ScreenShotFull(ToLua.CheckString(L, 1));
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ScreenShotUIPanel(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Canvas canvas = (Canvas)ToLua.CheckObject(L, 1, typeof(Canvas));
			string filepath = ToLua.CheckString(L, 2);
			LuaHelper.ScreenShotUIPanel(canvas, filepath);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int OnCopy(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			LuaHelper.OnCopy(ToLua.CheckString(L, 1));
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int PutFileToOss(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 7);
			string endpoint = ToLua.CheckString(L, 1);
			string keyId = ToLua.CheckString(L, 2);
			string keySecret = ToLua.CheckString(L, 3);
			string bucket = ToLua.CheckString(L, 4);
			string objectName = ToLua.CheckString(L, 5);
			byte[] bytes = ToLua.CheckByteBuffer(L, 6);
			LuaFunction callback = ToLua.CheckLuaFunction(L, 7);
			LuaHelper.PutFileToOss(endpoint, keyId, keySecret, bucket, objectName, bytes, callback);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetShareSDKManager(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 0);
			object shareSDKManager = LuaHelper.GetShareSDKManager();
			ToLua.Push(L, shareSDKManager);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetGCloudVoiceManager(IntPtr L)
	{
		try
		{
			// 返回 LuaHelper 类表自身：脚本里的 :SetMode / :StartRecording 等会落到上面注册的空实现上，
			// 既保持原版脚本一字不改，又不会因为拿到 nil 而中断整个面板的初始化。
			LuaDLL.lua_getglobal(L, "LuaHelper");
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int ResetVoiceDirectory(IntPtr L)
	{
		// 原版用来清理录音缓存目录；没有语音 SDK 时无需执行，直接吞掉参数。
		return 0;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int VoiceNoop(IntPtr L)
	{
		// 语音接口空实现：不录音、不上传，也不报错。
		return 0;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int VoiceStopRecording(IntPtr L)
	{
		// 返回非 0，让原版脚本走"录音失败"分支，而不是拿着空文件继续播放/上传。
		LuaDLL.lua_pushnumber(L, -1);
		return 1;
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int OnCallLuaFunc(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			LuaByteBuffer data = new LuaByteBuffer(ToLua.CheckByteBuffer(L, 1));
			LuaFunction func = ToLua.CheckLuaFunction(L, 2);
			LuaHelper.OnCallLuaFunc(data, func);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int OnJsonCallFunc(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			string data = ToLua.CheckString(L, 1);
			LuaFunction func = ToLua.CheckLuaFunction(L, 2);
			LuaHelper.OnJsonCallFunc(data, func);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}
}

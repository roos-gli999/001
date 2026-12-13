using System;
using System.Runtime.InteropServices;
using System.Text;
using UnityEngine;
using UnityEngine.Rendering;

namespace LuaFramework
{
	public class NativeManager : MonoBehaviour
	{
		public void CallNative(string className, string methodName, string args)
		{
			Debug.Log($"[Native] {className}.{methodName}({args})");
			if (className == "WeChat" && methodName == "Login")
			{
				StartWechatLogin(args);
			}
			else if (className == "Lighting" && methodName == "Setup")
			{
				SetupMahjongLighting();
			}
			else if (className == "App" && methodName == "OpenURL")
			{
				if (!string.IsNullOrEmpty(args))
				{
					Application.OpenURL(args);
				}
			}
			else if (className == "App" && methodName == "Quit")
			{
				Application.Quit();
			}
		}

		public void SetMahjongTileOffset(GameObject tile, float x, float y)
		{
			if (tile == null)
			{
				return;
			}
			Transform transform = tile.transform.Find("majiang");
			if (transform == null)
			{
				return;
			}
			Renderer component = transform.GetComponent<Renderer>();
			if (!(component == null))
			{
				Material[] materials = component.materials;
				if (materials.Length != 0)
				{
					materials[0].mainTextureOffset = new Vector2(x, y);
				}
				component.materials = materials;
			}
		}

		public string GetTileInfo(GameObject tile)
		{
			try
			{
				if (tile == null)
				{
					return "tile=null";
				}
				Transform transform = tile.transform.Find("majiang");
				if (transform == null)
				{
					return "no-majiang";
				}
				Renderer component = transform.GetComponent<Renderer>();
				if (component == null)
				{
					return "no-renderer";
				}
				Material[] materials = component.materials;
				StringBuilder stringBuilder = new StringBuilder();
				for (int i = 0; i < materials.Length; i++)
				{
					Material material = materials[i];
					Vector2 mainTextureOffset = material.mainTextureOffset;
					Texture mainTexture = material.mainTexture;
					stringBuilder.Append(string.Format("[{0}]off=({1:F3},{2:F3}) col=({3:F2},{4:F2},{5:F2}) tex={6} shader={7} | ", i, mainTextureOffset.x, mainTextureOffset.y, material.color.r, material.color.g, material.color.b, (mainTexture != null) ? mainTexture.name : "NULL", (material.shader != null) ? material.shader.name : "NULL"));
				}
				return stringBuilder.ToString();
			}
			catch (Exception ex)
			{
				return "err:" + ex.Message;
			}
		}

		private void SetupMahjongLighting()
		{
			try
			{
				RenderSettings.ambientMode = AmbientMode.Flat;
				RenderSettings.ambientLight = new Color(0.62f, 0.62f, 0.62f, 1f);
				GameObject gameObject = GameObject.Find("MahjongKeyLight");
				if (gameObject == null)
				{
					gameObject = new GameObject("MahjongKeyLight");
				}
				Light light = gameObject.GetComponent<Light>();
				if (light == null)
				{
					light = gameObject.AddComponent<Light>();
				}
				light.type = LightType.Directional;
				light.intensity = 1.2f;
				light.color = Color.white;
				light.shadows = LightShadows.None;
				light.cullingMask = 1;
				gameObject.transform.rotation = Quaternion.Euler(50f, -30f, 0f);
				Debug.Log("[Lighting] 3D牌桌光照已设置 ambient=" + RenderSettings.ambientLight.ToString() + " dirIntensity=" + light.intensity);
				FixDeskCamera();
			}
			catch (Exception ex)
			{
				Debug.LogError("[Lighting] 设置失败: " + ex.Message);
			}
		}

		private void FixDeskCamera()
		{
			try
			{
				Camera camera = null;
				Camera[] array = UnityEngine.Object.FindObjectsOfType<Camera>(includeInactive: true);
				foreach (Camera camera2 in array)
				{
					if (camera2.cullingMask == 1 && camera2.clearFlags == CameraClearFlags.Skybox)
					{
						camera = camera2;
						break;
					}
				}
				if (camera == null)
				{
					Debug.LogWarning("[CamFix] 没找到 clear=Skybox 的桌面相机");
					return;
				}
				Debug.Log("[CamFix] 桌面相机 '" + camera.name + "' 原 clearFlags=" + camera.clearFlags.ToString() + " bgColor=" + camera.backgroundColor.ToString() + " skybox=" + ((RenderSettings.skybox != null) ? RenderSettings.skybox.name : "NULL"));
				camera.clearFlags = CameraClearFlags.Color;
				camera.backgroundColor = new Color(0.1f, 0.16f, 0.12f, 1f);
				Debug.Log("[CamFix] 已改 clearFlags=" + camera.clearFlags.ToString() + " bgColor=" + camera.backgroundColor.ToString());
			}
			catch (Exception ex)
			{
				Debug.LogError("[CamFix] 修复桌面相机失败: " + ex);
			}
		}

		[Serializable]
		private class WechatLoginArgs
		{
			public string appId;
			public string universalLink;
		}

#if UNITY_IOS
		[DllImport("__Internal")]
		private static extern void xxf_wechat_login(string appId, string universalLink);
#endif

		// args 约定：Lua 侧传 JSON {appId, universalLink}；兼容旧版本只传 appId 纯字符串。
		private void StartWechatLogin(string args)
		{
			string appId = args ?? "";
			string universalLink = "";
			if (!string.IsNullOrEmpty(args))
			{
				string trimmed = args.TrimStart();
				if (trimmed.Length > 0 && trimmed[0] == '{')
				{
					WechatLoginArgs parsed = null;
					try { parsed = JsonUtility.FromJson<WechatLoginArgs>(args); } catch { }
					if (parsed != null)
					{
						appId = parsed.appId ?? "";
						universalLink = parsed.universalLink ?? "";
					}
				}
			}
			Debug.Log("[WeChat] StartWechatLogin appId=" + appId);

#if UNITY_IOS
			try
			{
				xxf_wechat_login(appId, universalLink);
				Debug.Log("[WeChat] iOS xxf_wechat_login called");
			}
			catch (Exception ex)
			{
				Debug.LogError("[WeChat] iOS 调起微信登录失败: " + ex.ToString());
				OnWechatAuthResp("{\"errCode\":-100,\"msg\":\"调起微信失败\"}");
			}
#elif UNITY_ANDROID
			try
			{
				using AndroidJavaClass androidJavaClass = new AndroidJavaClass("com.unity3d.player.UnityPlayer");
				using AndroidJavaObject androidJavaObject = androidJavaClass.GetStatic<AndroidJavaObject>("currentActivity");
				using AndroidJavaClass androidJavaClass2 = new AndroidJavaClass("com.xilaifeng.app.WeChatHelper");
				Debug.Log("[WeChat] currentActivity=" + ((androidJavaObject == null) ? "null" : androidJavaObject.Call<string>("getPackageName", Array.Empty<object>())));
				// AppID 由服务端管理后台下发，Java 侧动态 registerApp，换 AppID 不用重新打包
				androidJavaClass2.CallStatic("login", androidJavaObject, appId);
				Debug.Log("[WeChat] WeChatHelper.login called");
			}
			catch (Exception ex)
			{
				Debug.LogError("[WeChat] 调起微信登录失败: " + ex.ToString());
				OnWechatAuthResp("{\"errCode\":-100,\"msg\":\"调起微信失败\"}");
			}
#else
			OnWechatAuthResp("{\"errCode\":-100,\"msg\":\"当前平台不支持微信登录\"}");
#endif
		}

		public void OnWechatAuthResp(string json)
		{
			Debug.Log("[WeChat] auth resp: " + json);
			LuaManager manager = AppFacade.Instance.GetManager<LuaManager>("LuaManager");
			if (manager != null)
			{
				manager.CallFunction("Game.OnWechatAuthResp", json);
			}
		}
	}
}

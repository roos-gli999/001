using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Reflection;
using LuaInterface;
using Sfs2X.Core;
using UnityEngine;
using UnityEngine.UI;

namespace LuaFramework
{
	public static class LuaHelper
	{
		private static Sprite _roundedSp;

		private static Sprite _roundedFrameSp;

		public static Type GetType(string classname)
		{
			return Assembly.GetExecutingAssembly().GetType(classname);
		}

		public static PanelManager GetPanelManager()
		{
			return AppFacade.Instance.GetManager<PanelManager>("PanelManager");
		}

		public static ResourceManager GetResManager()
		{
			return AppFacade.Instance.GetManager<ResourceManager>("ResourceManager");
		}

		public static WebSocketNetworkManager GetNetManager()
		{
			return AppFacade.Instance.GetManager<WebSocketNetworkManager>("NetworkManager");
		}

		public static SoundManager GetSoundManager()
		{
			return AppFacade.Instance.GetManager<SoundManager>("SoundManager");
		}

		public static NativeManager GetNativeManager()
		{
			NativeManager manager = AppFacade.Instance.GetManager<NativeManager>("NativeManager");
			if (manager != null)
			{
				return manager;
			}
			// 兜底: StartUpCommand 注册 NativeManager 晚于 Lua 里 define.lua 取句柄时, 这里会拿到 null,
			// 导致 nativeMgr 全局变量永远是 nil -> 麻将牌面 UV 偏移/3D 牌桌光照的 C# 桥接全部静默跳过
			// (表现:所有牌都是默认的一筒、桌面灰暗)。挂在常驻的 GameManager 上补齐并回登记。
			GameObject host = GameObject.Find("GameManager");
			if (host == null)
			{
				return null;
			}
			manager = host.GetComponent<NativeManager>();
			if (manager == null)
			{
				manager = host.AddComponent<NativeManager>();
			}
			AppFacade.Instance.AddManager("NativeManager", manager);
			return manager;
		}

		public static GameManager GetGameManager()
		{
			return AppFacade.Instance.GetManager<GameManager>("GameManager");
		}

		public static void LoadAndCloneTimerImg(Transform parent, RectTransform positionRef, LuaFunction callback)
		{
			ResourceManager manager = AppFacade.Instance.GetManager<ResourceManager>("ResourceManager");
			RectTransform rectTransform = null;
			try
			{
				AssetBundle assetBundle = manager.LoadAssetBundle("ui/shisanshuigame");
				if (assetBundle != null)
				{
					GameObject gameObject = assetBundle.LoadAsset<GameObject>("ShiSanShuiGamePanel");
					if (gameObject != null)
					{
						GameObject gameObject2 = UnityEngine.Object.Instantiate(gameObject);
						gameObject2.SetActive(value: false);
						Transform transform = gameObject2.transform.Find("Timer_Img");
						if (transform != null)
						{
							RectTransform component = transform.GetComponent<RectTransform>();
							if (component != null)
							{
								rectTransform = UnityEngine.Object.Instantiate(component.gameObject, parent, worldPositionStays: false).GetComponent<RectTransform>();
								if (rectTransform != null && positionRef != null)
								{
									rectTransform.anchorMin = positionRef.anchorMin;
									rectTransform.anchorMax = positionRef.anchorMax;
									rectTransform.pivot = positionRef.pivot;
									rectTransform.anchoredPosition = positionRef.anchoredPosition;
									rectTransform.sizeDelta = positionRef.sizeDelta;
									rectTransform.localScale = Vector3.one;
								}
								if (rectTransform != null)
								{
									rectTransform.gameObject.SetActive(value: false);
								}
							}
						}
						UnityEngine.Object.Destroy(gameObject2);
					}
				}
			}
			catch (Exception ex)
			{
				Debug.LogWarning("[LoadAndCloneTimerImg] " + ex.Message);
			}
			if (callback != null)
			{
				callback.Call(rectTransform);
				callback.Dispose();
			}
		}

		public static Component FindComponent(Transform parent, string path, string componentType)
		{
			if (parent == null)
			{
				return null;
			}
			Transform transform = parent.Find(path);
			if (transform == null)
			{
				return null;
			}
			return componentType switch
			{
				"Button" => transform.GetComponent<Button>(), 
				"Image" => transform.GetComponent<Image>(), 
				"RawImage" => transform.GetComponent<RawImage>(), 
				"Text" => transform.GetComponent<Text>(), 
				"InputField" => transform.GetComponent<InputField>(), 
				"Toggle" => transform.GetComponent<Toggle>(), 
				"ScrollRect" => transform.GetComponent<ScrollRect>(), 
				"Dropdown" => transform.GetComponent<Dropdown>(), 
				"Slider" => transform.GetComponent<Slider>(), 
				"RectTransform" => transform.GetComponent<RectTransform>(), 
				"Renderer" => transform.GetComponent<Renderer>(), 
				"AnimTools" => transform.GetComponent<AnimTools>(), 
				_ => transform.GetComponent(componentType), 
			};
		}

		public static void SetImageFilled(Image img)
		{
			if (!(img == null))
			{
				img.type = Image.Type.Filled;
				img.fillMethod = Image.FillMethod.Radial360;
				img.fillOrigin = 2;
				img.fillClockwise = true;
				img.fillAmount = 1f;
			}
		}

		public static bool SetImageFromFile(Image img, string filepath)
		{
			if (img == null || string.IsNullOrEmpty(filepath))
			{
				return false;
			}
			if (!File.Exists(filepath))
			{
				return false;
			}
			byte[] data = File.ReadAllBytes(filepath);
			Texture2D texture2D = new Texture2D(2, 2);
			if (!texture2D.LoadImage(data))
			{
				return false;
			}
			img.sprite = Sprite.Create(texture2D, new Rect(0f, 0f, texture2D.width, texture2D.height), new Vector2(0.5f, 0.5f));
			img.type = Image.Type.Simple;
			return true;
		}

		public static bool SetImageFromFileKeepWidth(Image img, string filepath)
		{
			if (img == null || string.IsNullOrEmpty(filepath))
			{
				return false;
			}
			if (!File.Exists(filepath))
			{
				return false;
			}
			byte[] data = File.ReadAllBytes(filepath);
			Texture2D texture2D = new Texture2D(2, 2);
			if (!texture2D.LoadImage(data))
			{
				return false;
			}
			img.sprite = Sprite.Create(texture2D, new Rect(0f, 0f, texture2D.width, texture2D.height), new Vector2(0.5f, 0.5f));
			img.type = Image.Type.Simple;
			if (texture2D.width > 0)
			{
				RectTransform rectTransform = img.rectTransform;
				float x = rectTransform.sizeDelta.x;
				rectTransform.sizeDelta = new Vector2(x, x * (float)texture2D.height / (float)texture2D.width);
			}
			return true;
		}

		public static Transform FindTransform(Transform parent, string path)
		{
			if (parent == null)
			{
				return null;
			}
			return parent.Find(path);
		}

		public static RectTransform FindRectTransform(Transform parent, string path)
		{
			if (parent == null)
			{
				return null;
			}
			Transform transform = parent.Find(path);
			if (!(transform != null))
			{
				return null;
			}
			return transform as RectTransform;
		}

		public static Component GetComponent(GameObject go, string componentType)
		{
			if (go == null)
			{
				return null;
			}
			return go.GetComponent(componentType);
		}

		public static void SetActive(GameObject go, bool state)
		{
			if (go != null)
			{
				go.SetActive(state);
			}
		}

		public static void SetActive(Component comp, bool state)
		{
			if (comp != null)
			{
				comp.gameObject.SetActive(state);
			}
		}

		public static RectTransform CloneRectTransform(RectTransform source, Transform parent)
		{
			if (source == null)
			{
				return null;
			}
			return UnityEngine.Object.Instantiate(source.gameObject, parent).GetComponent<RectTransform>();
		}

		public static void SetSizeDelta(RectTransform rt, float x, float y)
		{
			if (rt != null)
			{
				rt.sizeDelta = new Vector2(x, y);
			}
		}

		public static void SetTextCenter(Text txt)
		{
			if (txt != null)
			{
				txt.alignment = TextAnchor.MiddleCenter;
			}
		}

		private static bool RoundedInside(float x, float y, int w, int h, int r)
		{
			if (r < 1)
			{
				if (x >= 0f && x <= (float)w && y >= 0f)
				{
					return y <= (float)h;
				}
				return false;
			}
			float num = Mathf.Clamp(x, r, w - r);
			float num2 = Mathf.Clamp(y, r, h - r);
			float num3 = x - num;
			float num4 = y - num2;
			return num3 * num3 + num4 * num4 <= (float)r * (float)r;
		}

		public static void ApplyRounded(Image img)
		{
			if (img == null)
			{
				return;
			}
			if (_roundedSp == null)
			{
				int num = 24;
				int num2 = num * 2 + 6;
				Texture2D texture2D = new Texture2D(num2, num2, TextureFormat.RGBA32, mipChain: false);
				texture2D.wrapMode = TextureWrapMode.Clamp;
				Color32[] array = new Color32[num2 * num2];
				for (int i = 0; i < num2; i++)
				{
					for (int j = 0; j < num2; j++)
					{
						array[i * num2 + j] = new Color32(byte.MaxValue, byte.MaxValue, byte.MaxValue, (byte)(RoundedInside((float)j + 0.5f, (float)i + 0.5f, num2, num2, num) ? 255u : 0u));
					}
				}
				texture2D.SetPixels32(array);
				texture2D.Apply();
				_roundedSp = Sprite.Create(texture2D, new Rect(0f, 0f, num2, num2), new Vector2(0.5f, 0.5f), 100f, 0u, SpriteMeshType.FullRect, new Vector4(num, num, num, num));
			}
			img.sprite = _roundedSp;
			img.type = Image.Type.Sliced;
		}

		public static void ApplyRoundedFrame(Image img)
		{
			if (img == null)
			{
				return;
			}
			if (_roundedFrameSp == null)
			{
				int num = 24;
				int num2 = 4;
				int num3 = num * 2 + 6;
				Texture2D texture2D = new Texture2D(num3, num3, TextureFormat.RGBA32, mipChain: false);
				texture2D.wrapMode = TextureWrapMode.Clamp;
				Color32[] array = new Color32[num3 * num3];
				for (int i = 0; i < num3; i++)
				{
					for (int j = 0; j < num3; j++)
					{
						bool num4 = RoundedInside((float)j + 0.5f, (float)i + 0.5f, num3, num3, num);
						bool flag = RoundedInside((float)j + 0.5f - (float)num2, (float)i + 0.5f - (float)num2, num3 - 2 * num2, num3 - 2 * num2, num - num2);
						bool flag2 = num4 && !flag;
						array[i * num3 + j] = new Color32(byte.MaxValue, byte.MaxValue, byte.MaxValue, (byte)(flag2 ? 255u : 0u));
					}
				}
				texture2D.SetPixels32(array);
				texture2D.Apply();
				_roundedFrameSp = Sprite.Create(texture2D, new Rect(0f, 0f, num3, num3), new Vector2(0.5f, 0.5f), 100f, 0u, SpriteMeshType.FullRect, new Vector4(num, num, num, num));
			}
			img.sprite = _roundedFrameSp;
			img.type = Image.Type.Sliced;
		}

		public static Text CreateChildTextLike(Transform parent, Text fontSrc, string content)
		{
			GameObject gameObject = new GameObject("_RecText");
			RectTransform rectTransform = gameObject.AddComponent<RectTransform>();
			gameObject.transform.SetParent(parent, worldPositionStays: false);
			Text text = gameObject.AddComponent<Text>();
			if (fontSrc != null)
			{
				text.font = fontSrc.font;
				text.fontStyle = fontSrc.fontStyle;
				text.lineSpacing = fontSrc.lineSpacing;
			}
			text.text = content;
			text.alignment = TextAnchor.MiddleCenter;
			text.horizontalOverflow = HorizontalWrapMode.Overflow;
			text.verticalOverflow = VerticalWrapMode.Overflow;
			text.raycastTarget = false;
			text.color = Color.white;
			text.fontSize = 26;
			rectTransform.anchorMin = Vector2.zero;
			rectTransform.anchorMax = Vector2.one;
			rectTransform.offsetMin = Vector2.zero;
			rectTransform.offsetMax = Vector2.zero;
			return text;
		}

		public static void SetPivotCenter(RectTransform rt)
		{
			if (!(rt == null))
			{
				Vector2 size = rt.rect.size;
				Vector2 pivot = rt.pivot;
				Vector2 vector = new Vector2(0.5f, 0.5f);
				if (!(pivot == vector))
				{
					Vector2 vector2 = vector - pivot;
					Vector3 vector3 = new Vector3(vector2.x * size.x, vector2.y * size.y, 0f);
					rt.pivot = vector;
					rt.localPosition += vector3;
				}
			}
		}

		public static void SetHighlight(Graphic g, bool on)
		{
			if (g == null)
			{
				return;
			}
			Transform transform = g.transform.Find("_SelMask");
			if (on)
			{
				GameObject gameObject;
				if (transform == null)
				{
					gameObject = new GameObject("_SelMask");
					gameObject.transform.SetParent(g.transform, worldPositionStays: false);
					Image image = gameObject.AddComponent<Image>();
					image.color = new Color(0f, 0f, 0f, 0.5f);
					image.raycastTarget = false;
					RectTransform obj = (RectTransform)gameObject.transform;
					obj.anchorMin = Vector2.zero;
					obj.anchorMax = Vector2.one;
					obj.offsetMin = Vector2.zero;
					obj.offsetMax = Vector2.zero;
					obj.SetAsLastSibling();
				}
				else
				{
					gameObject = transform.gameObject;
				}
				gameObject.SetActive(value: true);
			}
			else if (transform != null)
			{
				transform.gameObject.SetActive(value: false);
			}
		}

		public static void SetLocalPosX(Transform t, float x)
		{
			if (!(t == null))
			{
				Vector3 localPosition = t.localPosition;
				localPosition.x = x;
				t.localPosition = localPosition;
			}
		}

		public static void SetScreenSize(int size)
		{
		}

		public static void SetDropdownOptionsData(Dropdown dropdown, List<string> options)
		{
			if (!(dropdown == null))
			{
				dropdown.ClearOptions();
				dropdown.AddOptions(options);
			}
		}

		public static object GetBaseEventParam(BaseEvent evt, string paramName)
		{
			return evt?[paramName];
		}

		public static LuaTweenEngine.TweenSequence DOTweenSequence()
		{
			return LuaTweenEngine.CreateSequence();
		}

		public static LuaTweenEngine.TweenAction DOScale(Component comp, float endValue, float duration)
		{
			if (comp == null)
			{
				return new LuaTweenEngine.TweenAction(() => EmptyCoroutine());
			}
			LuaTweenEngine.TweenAction tweenAction = LuaTweenEngine.DoScale(comp.transform, endValue, duration);
			LuaTweenEngine.Instance.StartCoroutine(tweenAction.Run());
			return tweenAction;
		}

		public static LuaTweenEngine.TweenAction DOScale(Transform t, float endValue, float duration)
		{
			if (t == null)
			{
				return new LuaTweenEngine.TweenAction(() => EmptyCoroutine());
			}
			LuaTweenEngine.TweenAction tweenAction = LuaTweenEngine.DoScale(t, endValue, duration);
			LuaTweenEngine.Instance.StartCoroutine(tweenAction.Run());
			return tweenAction;
		}

		public static void DOLocalMoveX(Transform t, float endValue, float duration)
		{
			if (!(t == null))
			{
				Vector3 localPosition = t.localPosition;
				localPosition.x = endValue;
				LuaTweenEngine.TweenAction tweenAction = LuaTweenEngine.DoLocalMove(t, localPosition, duration);
				LuaTweenEngine.Instance.StartCoroutine(tweenAction.Run());
			}
		}

		public static void DOLocalRotate(Transform t, Vector3 endValue, float duration)
		{
			if (!(t == null))
			{
				LuaTweenEngine.TweenAction tweenAction = LuaTweenEngine.DoLocalRotate(t, endValue, duration);
				LuaTweenEngine.Instance.StartCoroutine(tweenAction.Run());
			}
		}

		public static void TweenerKill(object tweener)
		{
			if (tweener is LuaTweenEngine.TweenSequence tweenSequence)
			{
				tweenSequence.Kill();
			}
			else if (tweener is LuaTweenEngine.TweenAction tweenAction)
			{
				tweenAction.Kill();
			}
		}

		private static IEnumerator EmptyCoroutine()
		{
			yield break;
		}

		public static void SetFillAmount(Image img, float amount)
		{
			if (!(img == null))
			{
				img.fillAmount = Mathf.Clamp01(amount);
			}
		}

		public static Image CreateChildImage(Transform parent, float w, float h)
		{
			GameObject gameObject = new GameObject("_Marquee");
			Image image = gameObject.AddComponent<Image>();
			gameObject.transform.SetParent(parent, worldPositionStays: false);
			RectTransform obj = (RectTransform)gameObject.transform;
			obj.anchorMin = new Vector2(0.5f, 0.5f);
			obj.anchorMax = new Vector2(0.5f, 0.5f);
			obj.pivot = new Vector2(0.5f, 0.5f);
			obj.sizeDelta = new Vector2(w, h);
			obj.anchoredPosition = Vector2.zero;
			image.color = new Color(1f, 0.85f, 0.15f, 1f);
			return image;
		}

		public static void SetRowHeight(RectTransform rt, float h)
		{
			if (!(rt == null))
			{
				Vector2 sizeDelta = rt.sizeDelta;
				sizeDelta.y = h;
				rt.sizeDelta = sizeDelta;
				LayoutElement layoutElement = rt.GetComponent<LayoutElement>();
				if (layoutElement == null)
				{
					layoutElement = rt.gameObject.AddComponent<LayoutElement>();
				}
				layoutElement.minHeight = h;
				layoutElement.preferredHeight = h;
			}
		}

		public static void StartDragonBones(GameObject go, string animName, float scale)
		{
		}

		public static void StopDragonBones(GameObject go)
		{
		}

		public static string GetOutPath()
		{
			return Application.persistentDataPath + "/output.log";
		}

		public static byte[] AuthGetFileData(string filepath)
		{
			if (File.Exists(filepath))
			{
				return File.ReadAllBytes(filepath);
			}
			return new byte[0];
		}

		public static void ScreenShotFull(string filepath)
		{
			ScreenCapture.CaptureScreenshot(filepath);
		}

		public static void ScreenShotUIPanel(Canvas canvas, string filepath)
		{
			ScreenCapture.CaptureScreenshot(filepath);
		}

		public static void OnCopy(string text)
		{
			GUIUtility.systemCopyBuffer = text;
		}

		public static void PutFileToOss(string endpoint, string keyId, string keySecret, string bucket, string objectName, byte[] bytes, LuaFunction callback)
		{
			Debug.LogWarning("[LuaHelper] OSS上传暂未实现");
			if (callback != null)
			{
				callback.Call("");
			}
		}

		public static object GetShareSDKManager()
		{
			return null;
		}

		public static object GetGCloudVoiceManager()
		{
			return null;
		}

		public static void OnCallLuaFunc(LuaByteBuffer data, LuaFunction func)
		{
			if (func != null)
			{
				func.Call(data);
			}
		}

		public static void OnJsonCallFunc(string data, LuaFunction func)
		{
			if (func != null)
			{
				func.Call(data);
			}
		}
	}
}

using System.Collections.Generic;
using LuaFramework;
using UnityEngine;

public class AppView : View
{
	private string message = "";

	private float progress;

	private Font cnFont;

	private Texture2D blackTex;

	private Texture2D barBgTex;

	private Texture2D barFillTex;

	private Texture2D glowTex;

	private GUIStyle titleStyle;

	private GUIStyle lineStyle;

	private GUIStyle statusStyle;

	private static readonly string HealthTitle = "健康游戏忠告";

	private static readonly string[] HealthLines = new string[4] { "抵制不良游戏，拒绝盗版游戏。", "注意自我保护，谨防受骗上当。", "适度游戏益脑，沉迷游戏伤身。", "合理安排时间，享受健康生活。" };

	private List<string> MessageList => new List<string> { "UpdateMessage", "UpdateExtract", "UpdateDownload", "UpdateProgress" };

	private void Awake()
	{
		RemoveMessage(this, MessageList);
		RegisterMessage(this, MessageList);
	}

	public override void OnMessage(IMessage message)
	{
		string text = message.Name;
		object body = message.Body;
		switch (text)
		{
		case "UpdateMessage":
			UpdateMessage(body.ToString());
			break;
		case "UpdateExtract":
			UpdateMessage(body.ToString());
			break;
		case "UpdateDownload":
			UpdateMessage(body.ToString());
			break;
		case "UpdateProgress":
			UpdateProgress(body.ToString());
			break;
		}
	}

	public void UpdateMessage(string data)
	{
		message = data;
	}

	public void UpdateProgress(string data)
	{
		if (int.TryParse(data, out var result))
		{
			progress = Mathf.Clamp01((float)result / 100f);
		}
	}

	private Texture2D MakeTex(Color c)
	{
		Texture2D texture2D = new Texture2D(1, 1);
		texture2D.SetPixel(0, 0, c);
		texture2D.Apply();
		return texture2D;
	}

	private Texture2D MakeGlow(int size)
	{
		Texture2D texture2D = new Texture2D(size, size, TextureFormat.ARGB32, mipChain: false);
		float num = (float)(size - 1) / 2f;
		for (int i = 0; i < size; i++)
		{
			for (int j = 0; j < size; j++)
			{
				float num2 = ((float)j - num) / num;
				float num3 = ((float)i - num) / num;
				float num4 = Mathf.Sqrt(num2 * num2 + num3 * num3);
				float num5 = Mathf.Clamp01(1f - num4);
				num5 *= num5;
				texture2D.SetPixel(j, i, new Color(1f, 1f, 1f, num5));
			}
		}
		texture2D.Apply();
		return texture2D;
	}

	private void EnsureRes(float sh)
	{
		if (blackTex == null)
		{
			blackTex = MakeTex(Color.black);
			barBgTex = MakeTex(new Color(1f, 1f, 1f, 0.18f));
			barFillTex = MakeTex(new Color(0.95f, 0.95f, 0.95f, 1f));
			glowTex = MakeGlow(48);
		}
		if (cnFont == null)
		{
			cnFont = Resources.Load<Font>("cnfont");
		}
		if (titleStyle == null)
		{
			titleStyle = new GUIStyle
			{
				alignment = TextAnchor.MiddleCenter
			};
			titleStyle.normal.textColor = new Color(0.92f, 0.92f, 0.92f, 1f);
			lineStyle = new GUIStyle
			{
				alignment = TextAnchor.MiddleCenter
			};
			lineStyle.normal.textColor = new Color(0.9f, 0.9f, 0.9f, 1f);
			statusStyle = new GUIStyle
			{
				alignment = TextAnchor.MiddleCenter
			};
			statusStyle.normal.textColor = new Color(0.85f, 0.85f, 0.85f, 1f);
		}
		if (cnFont != null)
		{
			titleStyle.font = cnFont;
			lineStyle.font = cnFont;
			statusStyle.font = cnFont;
		}
		titleStyle.fontSize = (int)Mathf.Max(sh * 0.05f, 22f);
		lineStyle.fontSize = (int)Mathf.Max(sh * 0.06f, 26f);
		statusStyle.fontSize = (int)Mathf.Max(sh * 0.034f, 18f);
	}

	private void OnGUI()
	{
		if (GameManager.resourceReady)
		{
			return;
		}
		float num = Screen.width;
		float num2 = Screen.height;
		EnsureRes(num2);
		GUI.color = Color.white;
		GUI.DrawTexture(new Rect(0f, 0f, num, num2), blackTex);
		float num3 = num2 * 0.085f;
		float num4 = num2 * 0.25f;
		GUI.Label(new Rect(0f, num4, num, num3), HealthTitle, titleStyle);
		for (int i = 0; i < HealthLines.Length; i++)
		{
			GUI.Label(new Rect(0f, num4 + num3 * (float)(i + 1), num, num3), HealthLines[i], lineStyle);
		}
		if (!string.IsNullOrEmpty(message))
		{
			float num5 = num * 0.52f;
			float num6 = Mathf.Max(num2 * 0.011f, 5f);
			float num7 = (num - num5) * 0.5f;
			float num8 = num2 * 0.82f;
			GUI.DrawTexture(new Rect(num7, num8, num5, num6), barBgTex);
			float num9 = num5 * progress;
			if (num9 > 0f)
			{
				GUI.DrawTexture(new Rect(num7, num8, num9, num6), barFillTex);
			}
			float num10 = num7 + num9;
			float num11 = num8 + num6 * 0.5f;
			Color color = new Color(1f, 0.92f, 0.55f, 1f);
			float num12 = num2 * 0.06f;
			GUI.color = new Color(color.r, color.g, color.b, 0.45f);
			GUI.DrawTexture(new Rect(num10 - num12 * 0.5f, num11 - num12 * 0.5f, num12, num12), glowTex);
			float num13 = num2 * 0.026f;
			GUI.color = new Color(1f, 0.98f, 0.85f, 1f);
			GUI.DrawTexture(new Rect(num10 - num13 * 0.5f, num11 - num13 * 0.5f, num13, num13), glowTex);
			GUI.color = Color.white;
			GUI.Label(new Rect(0f, num8 + num6 + num2 * 0.035f, num, num2 * 0.06f), message + "  " + Mathf.RoundToInt(progress * 100f) + "%", statusStyle);
		}
		DrawHotUpdateDialog(num, num2);
	}

	private void DrawHotUpdateDialog(float sw, float sh)
	{
		if (!HotUpdateUI.dialogActive || HotUpdateUI.buttons == null)
		{
			return;
		}
		GUI.color = new Color(0f, 0f, 0f, 0.7f);
		GUI.DrawTexture(new Rect(0f, 0f, sw, sh), blackTex);
		GUI.color = Color.white;
		float num = Mathf.Min(sw * 0.78f, sh * 1.2f);
		float num2 = sh * 0.34f;
		float num3 = (sw - num) * 0.5f;
		float num4 = (sh - num2) * 0.5f;
		GUI.DrawTexture(new Rect(num3, num4, num, num2), barBgTex);
		GUI.Label(new Rect(num3 + num * 0.06f, num4 + num2 * 0.12f, num * 0.88f, num2 * 0.45f), HotUpdateUI.dialogText, lineStyle);
		int num5 = HotUpdateUI.buttons.Length;
		float num6 = num * 0.36f;
		float height = num2 * 0.26f;
		float num7 = num * 0.08f;
		float num8 = (float)num5 * num6 + (float)(num5 - 1) * num7;
		float num9 = num3 + (num - num8) * 0.5f;
		float y = num4 + num2 * 0.62f;
		int fontSize = GUI.skin.button.fontSize;
		GUI.skin.button.fontSize = Mathf.Max((int)(sh * 0.032f), 18);
		for (int i = 0; i < num5; i++)
		{
			if (GUI.Button(new Rect(num9 + (float)i * (num6 + num7), y, num6, height), HotUpdateUI.buttons[i]))
			{
				if (i == HotUpdateUI.downloadButtonIndex && !string.IsNullOrEmpty(HotUpdateUI.downloadUrl))
				{
					Application.OpenURL(HotUpdateUI.downloadUrl);
				}
				else
				{
					HotUpdateUI.result = i;
				}
			}
		}
		GUI.skin.button.fontSize = fontSize;
	}
}

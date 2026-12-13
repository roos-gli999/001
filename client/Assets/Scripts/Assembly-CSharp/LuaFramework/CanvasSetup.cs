using UnityEngine;
using UnityEngine.EventSystems;
using UnityEngine.UI;

namespace LuaFramework
{
	public class CanvasSetup : MonoBehaviour
	{
		private void Awake()
		{
			SetupCanvas();
			SetupEventSystem();
		}

		private void SetupCanvas()
		{
			if (!(GetComponent<Canvas>() != null))
			{
				Canvas canvas = base.gameObject.AddComponent<Canvas>();
				canvas.renderMode = RenderMode.ScreenSpaceOverlay;
				canvas.sortingOrder = 0;
				CanvasScaler canvasScaler = base.gameObject.AddComponent<CanvasScaler>();
				canvasScaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
				canvasScaler.referenceResolution = new Vector2(1920f, 1080f);
				canvasScaler.screenMatchMode = CanvasScaler.ScreenMatchMode.MatchWidthOrHeight;
				canvasScaler.matchWidthOrHeight = 1f;
				base.gameObject.AddComponent<GraphicRaycaster>();
			}
		}

		private void SetupEventSystem()
		{
			if (!(Object.FindObjectOfType<EventSystem>() != null))
			{
				GameObject obj = new GameObject("EventSystem");
				obj.AddComponent<EventSystem>();
				obj.AddComponent<StandaloneInputModule>();
			}
		}
	}
}

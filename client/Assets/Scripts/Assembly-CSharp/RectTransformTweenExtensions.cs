using UnityEngine;

public static class RectTransformTweenExtensions
{
	public static LuaTweenEngine.TweenAction DOLocalMove(this RectTransform t, Vector3 endPos, float duration)
	{
		return LuaTweenEngine.DoLocalMove(t, endPos, duration);
	}
}

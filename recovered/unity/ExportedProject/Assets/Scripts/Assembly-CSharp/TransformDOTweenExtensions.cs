using UnityEngine;

public static class TransformDOTweenExtensions
{
	public static LuaTweenEngine.TweenAction DOBlendableMoveBy(this Transform t, Vector3 offset, float duration)
	{
		return LuaTweenEngine.DoBlendableMoveBy(t, offset, duration);
	}
}

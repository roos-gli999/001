using UnityEngine;

public static class TransformTweenExtensions
{
	public static LuaTweenEngine.TweenAction DOLocalMove(this Transform t, Vector3 endPos, float duration)
	{
		return LuaTweenEngine.DoLocalMove(t, endPos, duration);
	}

	public static LuaTweenEngine.TweenAction DOLocalRotate(this Transform t, Vector3 endAngles, float duration)
	{
		return LuaTweenEngine.DoLocalRotate(t, endAngles, duration);
	}

	public static LuaTweenEngine.TweenAction DOLocalRotate(this Transform t, Vector3 endAngles, float duration, int rotateMode)
	{
		return LuaTweenEngine.DoLocalRotate(t, endAngles, duration);
	}

	public static LuaTweenEngine.TweenAction DOScale(this Transform t, float endScale, float duration)
	{
		return LuaTweenEngine.DoScale(t, endScale, duration);
	}

	public static LuaTweenEngine.TweenAction DOScale(this Transform t, Vector3 endScale, float duration)
	{
		return LuaTweenEngine.DoScale(t, endScale, duration);
	}
}

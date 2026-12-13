using System;
using System.Collections;
using System.Collections.Generic;
using LuaInterface;
using UnityEngine;

public class LuaTweenEngine : MonoBehaviour
{
	public class Tweener
	{
		internal Coroutine coroutine;

		public bool IsKilled { get; private set; }

		public void Kill(bool complete = false)
		{
			IsKilled = true;
			if (coroutine != null && Instance != null)
			{
				Instance.StopCoroutine(coroutine);
				coroutine = null;
			}
		}
	}

	public class TweenSequence
	{
		private List<object> steps = new List<object>();

		private Coroutine runCoroutine;

		private bool isKilled;

		private float initialDelay;

		public TweenSequence Append(Tweener tweener)
		{
			steps.Add(tweener);
			return this;
		}

		public TweenSequence Append(TweenAction action)
		{
			steps.Add(action);
			return this;
		}

		public TweenSequence AppendCallback(Action callback)
		{
			steps.Add(callback);
			return this;
		}

		public TweenSequence AppendCallback(LuaFunction luaFunc)
		{
			steps.Add((Action)delegate
			{
				if (luaFunc != null)
				{
					luaFunc.Call();
				}
			});
			return this;
		}

		public TweenSequence SetDelay(float delay)
		{
			initialDelay = delay;
			return this;
		}

		public void Play()
		{
			if (Instance != null)
			{
				runCoroutine = Instance.StartCoroutine(RunSequence());
			}
		}

		public void Kill(bool complete = false)
		{
			isKilled = true;
			if (runCoroutine != null && Instance != null)
			{
				Instance.StopCoroutine(runCoroutine);
				runCoroutine = null;
			}
		}

		private IEnumerator RunSequence()
		{
			if (initialDelay > 0f)
			{
				yield return new WaitForSeconds(initialDelay);
			}
			foreach (object step in steps)
			{
				if (isKilled)
				{
					yield break;
				}
				if (step is TweenAction tweenAction)
				{
					yield return Instance.StartCoroutine(tweenAction.Run());
				}
				else if (step is Tweener tweener)
				{
					if (tweener.coroutine != null)
					{
						yield return tweener.coroutine;
					}
				}
				else if (step is Action action)
				{
					try
					{
						action();
					}
					catch (Exception ex)
					{
						Debug.LogError("[Tween] Callback error: " + ex.Message);
					}
				}
			}
		}

		internal void AutoPlay()
		{
			if (Instance != null)
			{
				runCoroutine = Instance.StartCoroutine(AutoPlayCoroutine());
			}
		}

		private IEnumerator AutoPlayCoroutine()
		{
			yield return null;
			yield return Instance.StartCoroutine(RunSequence());
		}
	}

	public class TweenAction
	{
		internal Func<IEnumerator> runFunc;

		private bool isKilled;

		private int loops = 1;

		private Coroutine loopCoroutine;

		public TweenAction(Func<IEnumerator> func)
		{
			runFunc = func;
		}

		public TweenAction SetLoops(int loopCount, int loopType = 0)
		{
			loops = loopCount;
			if (loops == -1 || loops > 1)
			{
				loopCoroutine = Instance.StartCoroutine(RunLooped());
			}
			return this;
		}

		public IEnumerator Run()
		{
			if (!isKilled && runFunc != null)
			{
				yield return Instance.StartCoroutine(runFunc());
			}
		}

		private IEnumerator RunLooped()
		{
			int count = 0;
			while (!isKilled && (loops == -1 || count < loops))
			{
				if (runFunc != null)
				{
					yield return Instance.StartCoroutine(runFunc());
				}
				count++;
			}
		}

		public void Kill(bool complete = false)
		{
			isKilled = true;
			if (loopCoroutine != null && Instance != null)
			{
				Instance.StopCoroutine(loopCoroutine);
				loopCoroutine = null;
			}
		}
	}

	private static LuaTweenEngine _instance;

	public static LuaTweenEngine Instance
	{
		get
		{
			if (_instance == null)
			{
				GameObject obj = new GameObject("[LuaTweenEngine]");
				UnityEngine.Object.DontDestroyOnLoad(obj);
				_instance = obj.AddComponent<LuaTweenEngine>();
			}
			return _instance;
		}
	}

	public static TweenSequence CreateSequence()
	{
		TweenSequence tweenSequence = new TweenSequence();
		tweenSequence.AutoPlay();
		return tweenSequence;
	}

	public static TweenAction DoLocalMove(Transform target, Vector3 endPos, float duration)
	{
		return new TweenAction(() => LerpLocalPosition(target, endPos, duration));
	}

	public static TweenAction DoLocalRotate(Transform target, Vector3 endAngles, float duration)
	{
		return new TweenAction(() => LerpLocalRotation(target, endAngles, duration));
	}

	public static TweenAction DoScale(Transform target, float endScale, float duration)
	{
		return new TweenAction(() => LerpScale(target, Vector3.one * endScale, duration));
	}

	public static TweenAction DoScale(Transform target, Vector3 endScale, float duration)
	{
		return new TweenAction(() => LerpScale(target, endScale, duration));
	}

	private static IEnumerator LerpLocalPosition(Transform t, Vector3 end, float dur)
	{
		if (t == null)
		{
			yield break;
		}
		Vector3 start = t.localPosition;
		float elapsed = 0f;
		while (elapsed < dur)
		{
			elapsed += Time.deltaTime;
			float num = Mathf.Clamp01(elapsed / dur);
			num = 1f - (1f - num) * (1f - num);
			if (t != null)
			{
				t.localPosition = Vector3.Lerp(start, end, num);
				yield return null;
				continue;
			}
			yield break;
		}
		if (t != null)
		{
			t.localPosition = end;
		}
	}

	private static IEnumerator LerpLocalRotation(Transform t, Vector3 endAngles, float dur)
	{
		if (t == null)
		{
			yield break;
		}
		Vector3 start = t.localEulerAngles;
		float elapsed = 0f;
		while (elapsed < dur)
		{
			elapsed += Time.deltaTime;
			float t2 = Mathf.Clamp01(elapsed / dur);
			if (t != null)
			{
				t.localEulerAngles = Vector3.Lerp(start, endAngles, t2);
				yield return null;
				continue;
			}
			yield break;
		}
		if (t != null)
		{
			t.localEulerAngles = endAngles;
		}
	}

	private static IEnumerator LerpScale(Transform t, Vector3 endScale, float dur)
	{
		if (t == null)
		{
			yield break;
		}
		Vector3 start = t.localScale;
		float elapsed = 0f;
		while (elapsed < dur)
		{
			elapsed += Time.deltaTime;
			float num = Mathf.Clamp01(elapsed / dur);
			num = 1f - (1f - num) * (1f - num);
			if (t != null)
			{
				t.localScale = Vector3.Lerp(start, endScale, num);
				yield return null;
				continue;
			}
			yield break;
		}
		if (t != null)
		{
			t.localScale = endScale;
		}
	}

	public static TweenAction DoBlendableMoveBy(Transform target, Vector3 offset, float duration)
	{
		return new TweenAction(() => LerpBlendableMoveBy(target, offset, duration));
	}

	private static IEnumerator LerpBlendableMoveBy(Transform t, Vector3 offset, float dur)
	{
		if (t == null)
		{
			yield break;
		}
		Vector3 start = t.position;
		Vector3 end = start + offset;
		float elapsed = 0f;
		while (elapsed < dur)
		{
			elapsed += Time.deltaTime;
			float num = Mathf.Clamp01(elapsed / dur);
			num = 1f - (1f - num) * (1f - num);
			if (t != null)
			{
				t.position = Vector3.Lerp(start, end, num);
				yield return null;
				continue;
			}
			yield break;
		}
		if (t != null)
		{
			t.position = end;
		}
	}
}

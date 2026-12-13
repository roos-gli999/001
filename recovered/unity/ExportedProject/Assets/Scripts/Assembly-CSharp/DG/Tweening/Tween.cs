namespace DG.Tweening
{
	public static class Tween
	{
		public static void Kill(object tweener, bool complete = false)
		{
			if (tweener is LuaTweenEngine.TweenSequence tweenSequence)
			{
				tweenSequence.Kill(complete);
			}
			else if (tweener is LuaTweenEngine.TweenAction tweenAction)
			{
				tweenAction.Kill(complete);
			}
		}
	}
}

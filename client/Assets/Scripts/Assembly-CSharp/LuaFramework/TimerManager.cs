using System.Collections.Generic;

namespace LuaFramework
{
	public class TimerManager : Manager
	{
		private float interval;

		private List<TimerInfo> objects = new List<TimerInfo>();

		public float Interval
		{
			get
			{
				return interval;
			}
			set
			{
				interval = value;
			}
		}

		private void Start()
		{
			StartTimer(1f);
		}

		public void StartTimer(float value)
		{
			interval = value;
			InvokeRepeating("Run", 0f, interval);
		}

		public void StopTimer()
		{
			CancelInvoke("Run");
		}

		public void AddTimerEvent(TimerInfo info)
		{
			if (!objects.Contains(info))
			{
				objects.Add(info);
			}
		}

		public void RemoveTimerEvent(TimerInfo info)
		{
			if (objects.Contains(info) && info != null)
			{
				info.delete = true;
			}
		}

		public void StopTimerEvent(TimerInfo info)
		{
			if (objects.Contains(info) && info != null)
			{
				info.stop = true;
			}
		}

		public void ResumeTimerEvent(TimerInfo info)
		{
			if (objects.Contains(info) && info != null)
			{
				info.delete = false;
			}
		}

		private void Run()
		{
			if (objects.Count == 0)
			{
				return;
			}
			for (int i = 0; i < objects.Count; i++)
			{
				TimerInfo timerInfo = objects[i];
				if (!timerInfo.delete && !timerInfo.stop)
				{
					(timerInfo.target as ITimerBehaviour).TimerUpdate();
					timerInfo.tick++;
				}
			}
			for (int num = objects.Count - 1; num >= 0; num--)
			{
				if (objects[num].delete)
				{
					objects.Remove(objects[num]);
				}
			}
		}
	}
}

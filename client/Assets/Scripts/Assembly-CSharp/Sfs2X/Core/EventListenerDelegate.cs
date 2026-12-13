using System;
using LuaInterface;
using UnityEngine;

namespace Sfs2X.Core
{
	public class EventListenerDelegate
	{
		private LuaFunction luaFunc;

		public Action<BaseEvent> Handler { get; private set; }

		public EventListenerDelegate(LuaFunction func)
		{
			luaFunc = func;
			Handler = (BaseEvent evt) =>
			{
				if (luaFunc != null)
				{
					try
					{
						luaFunc.Call(evt);
					}
					catch (Exception ex)
					{
						Debug.LogError("EventListener error: " + ex.Message);
					}
				}
			};
		}

		public EventListenerDelegate(Action<BaseEvent> handler)
		{
			Handler = handler;
		}
	}
}

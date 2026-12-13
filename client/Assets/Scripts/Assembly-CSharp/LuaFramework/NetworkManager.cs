using System.Collections.Generic;
using UnityEngine;

namespace LuaFramework
{
	public class NetworkManager : Manager
	{
		private SocketClient socket;

		private static readonly object m_lockObject = new object();

		private static Queue<KeyValuePair<int, ByteBuffer>> mEvents = new Queue<KeyValuePair<int, ByteBuffer>>();

		private SocketClient SocketClient
		{
			get
			{
				if (socket == null)
				{
					socket = new SocketClient();
				}
				return socket;
			}
		}

		private void Awake()
		{
			Init();
		}

		private void Init()
		{
			SocketClient.OnRegister();
		}

		public void OnInit()
		{
			CallMethod("Start");
		}

		public void Unload()
		{
			CallMethod("Unload");
		}

		public object[] CallMethod(string func, params object[] args)
		{
			return Util.CallMethod("Network", func, args);
		}

		public static void AddEvent(int _event, ByteBuffer data)
		{
			lock (m_lockObject)
			{
				mEvents.Enqueue(new KeyValuePair<int, ByteBuffer>(_event, data));
			}
		}

		private void Update()
		{
			if (mEvents.Count > 0)
			{
				while (mEvents.Count > 0)
				{
					KeyValuePair<int, ByteBuffer> keyValuePair = mEvents.Dequeue();
					base.facade.SendMessageCommand("DispatchMessage", keyValuePair);
				}
			}
		}

		public void SendConnect()
		{
			SocketClient.SendConnect();
		}

		public void SendMessage(ByteBuffer buffer)
		{
			SocketClient.SendMessage(buffer);
		}

		private void OnDestroy()
		{
			SocketClient.OnRemove();
			Debug.Log("~NetworkManager was destroy");
		}
	}
}

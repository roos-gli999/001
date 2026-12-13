using System;
using System.Collections.Generic;
using System.Threading;
using MiniJSON;
using Sfs2X.Core;
using Sfs2X.Entities.Data;
using Sfs2X.Requests;
using UnityEngine;

namespace LuaFramework
{
	public class WebSocketNetworkManager : MonoBehaviour
	{
		private WebSocketClient wsClient;

		private Dictionary<string, List<EventListenerDelegate>> eventListeners = new Dictionary<string, List<EventListenerDelegate>>();

		private Queue<Action> mainThreadQueue = new Queue<Action>();

		private readonly object queueLock = new object();

		[HideInInspector]
		public string AuthToken;

		[HideInInspector]
		public string ReconnectToken;

		[HideInInspector]
		public long SessionVer;

		private long actionIdSeq;

		private readonly string actionIdPrefix = Guid.NewGuid().ToString("N").Substring(0, 8);

		private static readonly HashSet<int> MutatingGameCmds = new HashSet<int>
		{
			1715, 1718, 1720, 1733, 1735, 1740, 1410, 1416, 1418, 3716,
			3719, 6721, 6731, 6741, 6742
		};

		private string currentUrl;

		private void Update()
		{
			lock (queueLock)
			{
				while (mainThreadQueue.Count > 0)
				{
					Action action = mainThreadQueue.Dequeue();
					try
					{
						action();
					}
					catch (Exception ex)
					{
						Debug.LogError("主线程回调异常: " + ex);
					}
				}
			}
		}

		public void Connect()
		{
			string arg = ((AppConst.WsPort == 443) ? "wss" : "ws");
			string text = $"{arg}://{AppConst.Host}:{AppConst.WsPort}/ws";
			Debug.Log("[WS] 连接: " + text + " (Host=" + AppConst.Host + ")");
			if (string.IsNullOrEmpty(AppConst.Host) || AppConst.Host == "0" || AppConst.Host.Contains(" "))
			{
				Debug.LogWarning("[WS] 无效Host，跳过连接: " + AppConst.Host);
				return;
			}
			if (wsClient != null && wsClient.IsConnected)
			{
				Debug.Log("[WS] 已连接，跳过重连 (当前=" + currentUrl + ", 请求=" + text + ")");
				EnqueueMainThread(() =>
				{
					FireEvent("connection", new Dictionary<string, object> { ["success"] = true });
				});
				return;
			}
			if (wsClient != null)
			{
				WebSocketClient webSocketClient = wsClient;
				webSocketClient.OnOpen -= OnWsOpen;
				webSocketClient.OnMessage -= OnWsMessage;
				webSocketClient.OnClose -= OnWsClose;
				webSocketClient.OnError -= OnWsError;
				wsClient = null;
				currentUrl = null;
				webSocketClient.Close();
			}
			currentUrl = text;
			wsClient = new WebSocketClient();
			wsClient.OnOpen += OnWsOpen;
			wsClient.OnMessage += OnWsMessage;
			wsClient.OnClose += OnWsClose;
			wsClient.OnError += OnWsError;
			wsClient.Connect(text);
		}

		public void Stop()
		{
			if (wsClient != null)
			{
				wsClient.OnOpen -= OnWsOpen;
				wsClient.OnMessage -= OnWsMessage;
				wsClient.OnClose -= OnWsClose;
				wsClient.OnError -= OnWsError;
				wsClient.Close();
				wsClient = null;
			}
			currentUrl = null;
			ClearRoomSession();
		}

		public void ClearRoomSession()
		{
			ReconnectToken = null;
			SessionVer = 0L;
		}

		public void Send(ExtensionRequest request)
		{
			if (wsClient == null || !wsClient.IsConnected)
			{
				Debug.LogWarning("[WS] 未连接，无法发送");
			}
			else
			{
				SendExtensionRequest(request);
			}
		}

		public void Send(LoginRequest request)
		{
			if (wsClient == null || !wsClient.IsConnected)
			{
				Debug.LogWarning("[WS] 未连接，无法发送");
			}
			else
			{
				SendLoginRequest(request);
			}
		}

		public void Send(PingPongRequest request)
		{
			if (wsClient != null && wsClient.IsConnected)
			{
				SendJson(1001, new Dictionary<string, object>());
			}
		}

		public void AddEventListener(string eventName, EventListenerDelegate del)
		{
			if (!eventListeners.ContainsKey(eventName))
			{
				eventListeners[eventName] = new List<EventListenerDelegate>();
			}
			eventListeners[eventName].Add(del);
		}

		public void RemoveEventListener(string eventName, EventListenerDelegate del)
		{
			if (eventListeners.ContainsKey(eventName))
			{
				eventListeners[eventName].Remove(del);
			}
		}

		public string GetIP()
		{
			return AppConst.Host;
		}

		private void SendExtensionRequest(ExtensionRequest req)
		{
			if (!int.TryParse(req.Cmd, out var result))
			{
				Debug.LogWarning("[WS] 无效的协议号: " + req.Cmd);
				return;
			}
			Dictionary<string, object> data = ((req.Params != null) ? req.Params.ToDict() : new Dictionary<string, object>());
			SendJson(result, data);
		}

		private void SendLoginRequest(LoginRequest req)
		{
			Dictionary<string, object> dictionary = new Dictionary<string, object>();
			dictionary["phone"] = req.UserName ?? "";
			if (req.Params != null)
			{
				foreach (KeyValuePair<string, object> item in req.Params.ToDict())
				{
					dictionary[item.Key] = item.Value;
				}
			}
			if (!string.IsNullOrEmpty(AuthToken))
			{
				dictionary["token"] = AuthToken;
			}
			else if (dictionary.ContainsKey("loginToken") && dictionary["loginToken"] != null && !string.IsNullOrEmpty(dictionary["loginToken"].ToString()))
			{
				dictionary["token"] = dictionary["loginToken"].ToString();
			}
			SendJson(1, dictionary);
		}

		private void SendJson(int cmd, Dictionary<string, object> data)
		{
			if (data == null)
			{
				data = new Dictionary<string, object>();
			}
			if (MutatingGameCmds.Contains(cmd))
			{
				if (!string.IsNullOrEmpty(ReconnectToken))
				{
					if (!data.TryGetValue("reconnectToken", out var value) || value == null || string.IsNullOrEmpty(value.ToString()))
					{
						data["reconnectToken"] = ReconnectToken;
					}
				}
				else
				{
					Debug.LogWarning("[WS] 写操作缺少本地 reconnectToken,依赖服务端同连接会话 cmd=" + cmd);
				}
				if (SessionVer > 0 && !data.ContainsKey("sessionVer"))
				{
					data["sessionVer"] = SessionVer;
				}
				if (!data.ContainsKey("clientActionId"))
				{
					data["clientActionId"] = NextClientActionId();
				}
			}
			string text = Json.Serialize(new Dictionary<string, object>
			{
				["cmd"] = cmd,
				["data"] = data
			});
			Debug.Log("[WS] 发送: " + text);
			wsClient.Send(text);
		}

		private string NextClientActionId()
		{
			long num = Interlocked.Increment(ref actionIdSeq);
			return string.Format("{0}-{1}-{2}-{3}", actionIdPrefix, DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(), num, Guid.NewGuid().ToString("N").Substring(0, 8));
		}

		private void CaptureSessionFields(Dictionary<string, object> data)
		{
			if (data == null)
			{
				return;
			}
			if (data.ContainsKey("reconnectToken") && data["reconnectToken"] != null)
			{
				string text = data["reconnectToken"].ToString();
				if (!string.IsNullOrEmpty(text))
				{
					ReconnectToken = text;
				}
			}
			if (data.ContainsKey("sessionVer") && data["sessionVer"] != null)
			{
				object obj = data["sessionVer"];
				long result;
				if (obj is long)
				{
					SessionVer = (long)obj;
				}
				else if (obj is int)
				{
					SessionVer = (int)obj;
				}
				else if (obj is double)
				{
					SessionVer = (long)(double)obj;
				}
				else if (long.TryParse(obj.ToString(), out result))
				{
					SessionVer = result;
				}
			}
		}

		private void OnWsOpen()
		{
			EnqueueMainThread(() =>
			{
				Debug.Log("[WS] 连接成功");
				FireEvent("connection", new Dictionary<string, object> { ["success"] = true });
			});
		}

		private void OnWsMessage(string message)
		{
			EnqueueMainThread(() =>
			{
				try
				{
					if (Json.Deserialize(message) is Dictionary<string, object> dictionary)
					{
						int num = 0;
						if (dictionary.ContainsKey("cmd"))
						{
							object obj = dictionary["cmd"];
							if (obj is long)
							{
								num = (int)(long)obj;
							}
							else if (obj is double)
							{
								num = (int)(double)obj;
							}
							else if (obj is int)
							{
								num = (int)obj;
							}
						}
						Dictionary<string, object> dictionary2 = (dictionary.ContainsKey("data") ? (dictionary["data"] as Dictionary<string, object>) : new Dictionary<string, object>());
						if (dictionary2 == null)
						{
							dictionary2 = new Dictionary<string, object>();
						}
						CaptureSessionFields(dictionary2);
						if (dictionary2.ContainsKey("needReconnect"))
						{
							object obj2 = dictionary2["needReconnect"];
							if ((obj2 is bool && (bool)obj2) || (obj2 is long && (long)obj2 != 0L) || (obj2 is int && (int)obj2 != 0) || (obj2 is double && (double)obj2 != 0.0))
							{
								Debug.LogWarning("[WS] 会话失效 needReconnect,清除房间令牌 cmd=" + num);
								ClearRoomSession();
							}
						}
						if (num == 1)
						{
							HandleAuthResponse(dictionary2);
						}
						else
						{
							HandleExtensionResponse(num, dictionary2);
						}
					}
				}
				catch (Exception ex)
				{
					Debug.LogError("[WS] 消息解析失败: " + ex.Message + "\n" + message);
				}
			});
		}

		private void OnWsClose()
		{
			EnqueueMainThread(() =>
			{
				Debug.Log("[WS] 连接断开");
				FireEvent("connectionLost", new Dictionary<string, object> { ["reason"] = "disconnect" });
			});
		}

		private void OnWsError(string error)
		{
			EnqueueMainThread(() =>
			{
				Debug.LogError("[WS] 错误: " + error);
				Dictionary<string, object> data = new Dictionary<string, object> { ["error"] = error };
				FireEvent("socketError", data);
			});
		}

		private void HandleAuthResponse(Dictionary<string, object> data)
		{
			int num = 0;
			if (data.ContainsKey("code"))
			{
				object obj = data["code"];
				if (obj is long)
				{
					num = (int)(long)obj;
				}
				else if (obj is double)
				{
					num = (int)(double)obj;
				}
				else if (obj is int)
				{
					num = (int)obj;
				}
			}
			if (num == 0)
			{
				if ((!data.ContainsKey("reconnectToken") || data["reconnectToken"] == null || string.IsNullOrEmpty(data["reconnectToken"].ToString())) && !string.IsNullOrEmpty(ReconnectToken) && (!data.ContainsKey("roomId") || data["roomId"] == null || string.IsNullOrEmpty(data["roomId"].ToString()) || data["roomId"].ToString() == "0"))
				{
					ReconnectToken = null;
				}
				SFSObject value = ConvertToSFSObject(data);
				BaseEvent baseEvent = new BaseEvent();
				baseEvent["data"] = value;
				FireEventDirect("login", baseEvent);
			}
			else
			{
				BaseEvent baseEvent2 = new BaseEvent();
				baseEvent2["errorMessage"] = (data.ContainsKey("error") ? data["error"].ToString() : "认证失败");
				baseEvent2["errorCode"] = num;
				FireEventDirect("loginError", baseEvent2);
			}
		}

		private void HandleExtensionResponse(int cmd, Dictionary<string, object> data)
		{
			SFSObject value = ConvertToSFSObject(data);
			BaseEvent baseEvent = new BaseEvent();
			baseEvent["cmd"] = cmd.ToString();
			baseEvent["params"] = value;
			FireEventDirect("extensionResponse", baseEvent);
		}

		private SFSObject ConvertToSFSObject(Dictionary<string, object> dict)
		{
			SFSObject sFSObject = SFSObject.New();
			if (dict == null)
			{
				return sFSObject;
			}
			foreach (KeyValuePair<string, object> item in dict)
			{
				if (item.Value == null)
				{
					continue;
				}
				if (item.Value is Dictionary<string, object>)
				{
					sFSObject.PutSFSObject(item.Key, ConvertToSFSObject((Dictionary<string, object>)item.Value));
				}
				else if (item.Value is List<object>)
				{
					sFSObject.PutSFSArray(item.Key, ConvertToSFSArray((List<object>)item.Value));
				}
				else if (item.Value is string)
				{
					sFSObject.PutUtfString(item.Key, (string)item.Value);
				}
				else if (item.Value is bool)
				{
					sFSObject.PutBool(item.Key, (bool)item.Value);
				}
				else if (item.Value is long)
				{
					sFSObject.PutInt(item.Key, (int)(long)item.Value);
				}
				else if (item.Value is int)
				{
					sFSObject.PutInt(item.Key, (int)item.Value);
				}
				else if (item.Value is double)
				{
					double num = (double)item.Value;
					if (num == Math.Floor(num) && !double.IsInfinity(num))
					{
						sFSObject.PutInt(item.Key, (int)num);
					}
					else
					{
						sFSObject.PutDouble(item.Key, num);
					}
				}
				else if (item.Value is float)
				{
					sFSObject.PutFloat(item.Key, (float)item.Value);
				}
				else
				{
					sFSObject.PutUtfString(item.Key, item.Value.ToString());
				}
			}
			return sFSObject;
		}

		private SFSArray ConvertToSFSArray(List<object> list)
		{
			SFSArray sFSArray = SFSArray.New();
			foreach (object item in list)
			{
				if (item is Dictionary<string, object>)
				{
					sFSArray.AddSFSObject(ConvertToSFSObject((Dictionary<string, object>)item));
				}
				else if (item is int)
				{
					sFSArray.AddInt((int)item);
				}
				else if (item is long)
				{
					sFSArray.AddInt((int)(long)item);
				}
				else if (item is double)
				{
					sFSArray.AddInt((int)(double)item);
				}
				else if (item is string)
				{
					sFSArray.AddUtfString((string)item);
				}
				else if (item is bool)
				{
					sFSArray.AddBool((bool)item);
				}
			}
			return sFSArray;
		}

		private void FireEvent(string eventName, Dictionary<string, object> data)
		{
			FireEventDirect(eventName, new BaseEvent(data));
		}

		private void FireEventDirect(string eventName, BaseEvent evt)
		{
			if (!eventListeners.ContainsKey(eventName))
			{
				return;
			}
			foreach (EventListenerDelegate item in new List<EventListenerDelegate>(eventListeners[eventName]))
			{
				try
				{
					if (item.Handler != null)
					{
						item.Handler(evt);
					}
				}
				catch (Exception ex)
				{
					Debug.LogError("[WS] 事件处理异常 " + eventName + ": " + ex);
				}
			}
		}

		private void EnqueueMainThread(Action action)
		{
			lock (queueLock)
			{
				mainThreadQueue.Enqueue(action);
			}
		}

		private void OnDestroy()
		{
			Stop();
		}
	}
}

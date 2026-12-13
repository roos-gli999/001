using System;
using System.IO;
using System.Net.WebSockets;
using System.Text;
using System.Threading;
using System.Threading.Tasks;
using UnityEngine;

public class WebSocketClient
{
	private ClientWebSocket ws;

	private CancellationTokenSource cts;

	private bool isConnected;

	private const double ReadTimeoutSeconds = 8.0;

	private DateTime lastReceiveTime;

	private volatile bool watchdogRunning;

	public bool IsConnected => isConnected;

	public event Action OnOpen;

	public event Action<string> OnMessage;

	public event Action OnClose;

	public event Action<string> OnError;

	public async void Connect(string url)
	{
		try
		{
			ws = new ClientWebSocket();
			cts = new CancellationTokenSource();
			await ws.ConnectAsync(new Uri(url), cts.Token);
			isConnected = true;
			lastReceiveTime = DateTime.UtcNow;
			if (this.OnOpen != null)
			{
				this.OnOpen();
			}
			ReceiveLoop();
			StartWatchdog();
		}
		catch (Exception ex)
		{
			isConnected = false;
			if (this.OnError != null)
			{
				this.OnError(ex.Message);
			}
		}
	}

	private async void StartWatchdog()
	{
		watchdogRunning = true;
		CancellationToken token = ((cts != null) ? cts.Token : CancellationToken.None);
		try
		{
			while (watchdogRunning && isConnected)
			{
				await Task.Delay(1000, token);
				if (!isConnected)
				{
					break;
				}
				if ((DateTime.UtcNow - lastReceiveTime).TotalSeconds > 8.0)
				{
					isConnected = false;
					watchdogRunning = false;
					Debug.LogWarning("[WebSocket] 读超时(" + 8.0 + "s无数据)，主动判定断线");
					if (cts != null)
					{
						cts.Cancel();
					}
					if (this.OnClose != null)
					{
						this.OnClose();
					}
					break;
				}
			}
		}
		catch (OperationCanceledException)
		{
		}
	}

	public async void Send(string message)
	{
		if (ws == null || ws.State != WebSocketState.Open)
		{
			return;
		}
		try
		{
			byte[] bytes = Encoding.UTF8.GetBytes(message);
			await ws.SendAsync(new ArraySegment<byte>(bytes), WebSocketMessageType.Text, endOfMessage: true, (cts != null) ? cts.Token : CancellationToken.None);
		}
		catch (Exception ex)
		{
			Debug.LogError("[WebSocket] 发送失败: " + ex.Message);
		}
	}

	public async void Close()
	{
		isConnected = false;
		watchdogRunning = false;
		if (ws != null && ws.State == WebSocketState.Open)
		{
			try
			{
				if (cts != null)
				{
					cts.Cancel();
				}
				await ws.CloseAsync(WebSocketCloseStatus.NormalClosure, "关闭", CancellationToken.None);
			}
			catch
			{
			}
		}
		if (ws != null)
		{
			ws.Dispose();
		}
		ws = null;
		if (cts != null)
		{
			cts.Dispose();
		}
		cts = null;
	}

	private async Task ReceiveLoop()
	{
		byte[] buffer = new byte[8192];
		try
		{
			while (ws != null && ws.State == WebSocketState.Open)
			{
				using MemoryStream ms = new MemoryStream();
				WebSocketReceiveResult webSocketReceiveResult;
				do
				{
					webSocketReceiveResult = await ws.ReceiveAsync(new ArraySegment<byte>(buffer), (cts != null) ? cts.Token : CancellationToken.None);
					lastReceiveTime = DateTime.UtcNow;
					if (webSocketReceiveResult.MessageType == WebSocketMessageType.Close)
					{
						isConnected = false;
						if (this.OnClose != null)
						{
							this.OnClose();
						}
						return;
					}
					ms.Write(buffer, 0, webSocketReceiveResult.Count);
				}
				while (!webSocketReceiveResult.EndOfMessage);
				if (webSocketReceiveResult.MessageType == WebSocketMessageType.Text)
				{
					string obj = Encoding.UTF8.GetString(ms.ToArray());
					if (this.OnMessage != null)
					{
						this.OnMessage(obj);
					}
				}
			}
		}
		catch (OperationCanceledException)
		{
		}
		catch (Exception ex2)
		{
			if (isConnected)
			{
				isConnected = false;
				if (this.OnError != null)
				{
					this.OnError(ex2.Message);
				}
				if (this.OnClose != null)
				{
					this.OnClose();
				}
			}
		}
	}
}

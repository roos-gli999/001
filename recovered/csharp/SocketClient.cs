using System;
using System.IO;
using System.Net;
using System.Net.Sockets;
using LuaFramework;
using UnityEngine;

public class SocketClient
{
	private TcpClient client;

	private NetworkStream outStream;

	private MemoryStream memStream;

	private BinaryReader reader;

	private const int MAX_READ = 8192;

	private byte[] byteBuffer = new byte[8192];

	public static bool loggedIn;

	public void OnRegister()
	{
		memStream = new MemoryStream();
		reader = new BinaryReader(memStream);
	}

	public void OnRemove()
	{
		Close();
		reader.Close();
		memStream.Close();
	}

	private void ConnectServer(string host, int port)
	{
		client = null;
		try
		{
			IPAddress[] hostAddresses = Dns.GetHostAddresses(host);
			if (hostAddresses.Length == 0)
			{
				Debug.LogError("host invalid");
				return;
			}
			if (hostAddresses[0].AddressFamily == AddressFamily.InterNetworkV6)
			{
				client = new TcpClient(AddressFamily.InterNetworkV6);
			}
			else
			{
				client = new TcpClient(AddressFamily.InterNetwork);
			}
			client.SendTimeout = 1000;
			client.ReceiveTimeout = 1000;
			client.NoDelay = true;
			client.BeginConnect(host, port, OnConnect, null);
		}
		catch (Exception ex)
		{
			Close();
			Debug.LogError(ex.Message);
		}
	}

	private void OnConnect(IAsyncResult asr)
	{
		try
		{
			if (client == null)
			{
				OnDisconnected(DisType.Disconnect, "client is null in OnConnect");
				return;
			}
			client.EndConnect(asr);
			outStream = client.GetStream();
			client.GetStream().BeginRead(byteBuffer, 0, 8192, OnRead, null);
			NetworkManager.AddEvent(101, new ByteBuffer());
		}
		catch (Exception ex)
		{
			Debug.LogError("OnConnect exception: " + ex.Message);
			OnDisconnected(DisType.Exception, ex.Message);
		}
	}

	private void WriteMessage(byte[] message)
	{
		MemoryStream memoryStream = null;
		using (memoryStream = new MemoryStream())
		{
			memoryStream.Position = 0L;
			BinaryWriter binaryWriter = new BinaryWriter(memoryStream);
			ushort value = (ushort)message.Length;
			binaryWriter.Write(value);
			binaryWriter.Write(message);
			binaryWriter.Flush();
			if (client != null && client.Connected)
			{
				byte[] array = memoryStream.ToArray();
				outStream.BeginWrite(array, 0, array.Length, OnWrite, null);
			}
			else
			{
				Debug.LogError("client.connected----->>false");
			}
		}
	}

	private void OnRead(IAsyncResult asr)
	{
		int num = 0;
		try
		{
			lock (client.GetStream())
			{
				num = client.GetStream().EndRead(asr);
			}
			if (num < 1)
			{
				OnDisconnected(DisType.Disconnect, "bytesRead < 1");
				return;
			}
			OnReceive(byteBuffer, num);
			lock (client.GetStream())
			{
				Array.Clear(byteBuffer, 0, byteBuffer.Length);
				client.GetStream().BeginRead(byteBuffer, 0, 8192, OnRead, null);
			}
		}
		catch (Exception ex)
		{
			OnDisconnected(DisType.Exception, ex.Message);
		}
	}

	private void OnDisconnected(DisType dis, string msg)
	{
		Close();
		int num = ((dis == DisType.Exception) ? 102 : 103);
		ByteBuffer byteBuffer = new ByteBuffer();
		byteBuffer.WriteShort((ushort)num);
		NetworkManager.AddEvent(num, byteBuffer);
		Debug.LogError("Connection was closed by the server:>" + msg + " Distype:>" + dis);
	}

	private void PrintBytes()
	{
		string text = string.Empty;
		for (int i = 0; i < byteBuffer.Length; i++)
		{
			text += byteBuffer[i].ToString("X2");
		}
		Debug.LogError(text);
	}

	private void OnWrite(IAsyncResult r)
	{
		try
		{
			outStream.EndWrite(r);
		}
		catch (Exception ex)
		{
			Debug.LogError("OnWrite--->>>" + ex.Message);
		}
	}

	private void OnReceive(byte[] bytes, int length)
	{
		memStream.Seek(0L, SeekOrigin.End);
		memStream.Write(bytes, 0, length);
		memStream.Seek(0L, SeekOrigin.Begin);
		while (RemainingBytes() > 2)
		{
			ushort num = reader.ReadUInt16();
			if (RemainingBytes() >= num)
			{
				MemoryStream memoryStream = new MemoryStream();
				new BinaryWriter(memoryStream).Write(reader.ReadBytes(num));
				memoryStream.Seek(0L, SeekOrigin.Begin);
				OnReceivedMessage(memoryStream);
				continue;
			}
			memStream.Position -= 2;
			break;
		}
		byte[] array = reader.ReadBytes((int)RemainingBytes());
		memStream.SetLength(0L);
		memStream.Write(array, 0, array.Length);
	}

	private long RemainingBytes()
	{
		return memStream.Length - memStream.Position;
	}

	private void OnReceivedMessage(MemoryStream ms)
	{
		ByteBuffer byteBuffer = new ByteBuffer(new BinaryReader(ms).ReadBytes((int)(ms.Length - ms.Position)));
		NetworkManager.AddEvent(byteBuffer.ReadShort(), byteBuffer);
	}

	private void SessionSend(byte[] bytes)
	{
		WriteMessage(bytes);
	}

	public void Close()
	{
		if (client != null)
		{
			if (client.Connected)
			{
				client.Close();
			}
			client = null;
		}
		loggedIn = false;
	}

	public void SendConnect()
	{
		ConnectServer(AppConst.SocketAddress, AppConst.SocketPort);
	}

	public void SendMessage(ByteBuffer buffer)
	{
		SessionSend(buffer.ToBytes());
		buffer.Close();
	}
}

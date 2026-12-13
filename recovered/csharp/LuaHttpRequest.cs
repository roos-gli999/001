using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Networking;

public class LuaHttpRequest
{
	private UnityWebRequest request;

	private UnityWebRequestAsyncOperation operation;

	public bool isDone
	{
		get
		{
			if (request != null)
			{
				return request.isDone;
			}
			return false;
		}
	}

	public string error
	{
		get
		{
			if (request == null)
			{
				return "request is null";
			}
			if (request.result == UnityWebRequest.Result.ConnectionError || request.result == UnityWebRequest.Result.ProtocolError || request.result == UnityWebRequest.Result.DataProcessingError)
			{
				return request.error;
			}
			return "";
		}
	}

	public string text
	{
		get
		{
			if (request == null)
			{
				return "";
			}
			if (request.downloadHandler == null)
			{
				return "";
			}
			return request.downloadHandler.text;
		}
	}

	public Texture2D texture
	{
		get
		{
			if (request == null || request.downloadHandler == null)
			{
				return null;
			}
			byte[] data = request.downloadHandler.data;
			if (data == null || data.Length == 0)
			{
				return null;
			}
			Texture2D texture2D = new Texture2D(2, 2, TextureFormat.RGBA32, mipChain: false);
			if (texture2D.LoadImage(data))
			{
				return texture2D;
			}
			Object.Destroy(texture2D);
			return null;
		}
	}

	public LuaHttpRequest(string url)
	{
		request = UnityWebRequest.Get(url);
		operation = request.SendWebRequest();
	}

	public LuaHttpRequest(string url, LuaFormData formData)
	{
		if (formData.HasBinaryData())
		{
			List<IMultipartFormSection> list = new List<IMultipartFormSection>();
			foreach (KeyValuePair<string, string> field in formData.GetFields())
			{
				list.Add(new MultipartFormDataSection(field.Key, field.Value));
			}
			foreach (LuaFormData.BinaryField binaryField in formData.GetBinaryFields())
			{
				list.Add(new MultipartFormFileSection(binaryField.fieldName, binaryField.data, binaryField.fileName, binaryField.mimeType));
			}
			request = UnityWebRequest.Post(url, list);
		}
		else
		{
			WWWForm wWWForm = new WWWForm();
			foreach (KeyValuePair<string, string> field2 in formData.GetFields())
			{
				wWWForm.AddField(field2.Key, field2.Value);
			}
			request = UnityWebRequest.Post(url, wWWForm);
		}
		operation = request.SendWebRequest();
	}

	public void Dispose()
	{
		if (request != null)
		{
			request.Dispose();
			request = null;
		}
	}
}

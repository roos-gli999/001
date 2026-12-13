using System.Collections.Generic;
using MiniJSON;

namespace Sfs2X.Entities.Data
{
	public class SFSObject
	{
		private Dictionary<string, object> data = new Dictionary<string, object>();

		public static SFSObject New()
		{
			return new SFSObject();
		}

		public static SFSObject FromDict(Dictionary<string, object> dict)
		{
			SFSObject sFSObject = new SFSObject();
			if (dict != null)
			{
				sFSObject.data = new Dictionary<string, object>(dict);
			}
			return sFSObject;
		}

		public void PutInt(string key, int value)
		{
			data[key] = value;
		}

		public void PutLong(string key, long value)
		{
			data[key] = value;
		}

		public void PutUtfString(string key, string value)
		{
			data[key] = value;
		}

		public void PutBool(string key, bool value)
		{
			data[key] = value;
		}

		public void PutFloat(string key, float value)
		{
			data[key] = value;
		}

		public void PutDouble(string key, double value)
		{
			data[key] = value;
		}

		public void PutSFSObject(string key, SFSObject value)
		{
			data[key] = value;
		}

		public void PutSFSArray(string key, SFSArray value)
		{
			data[key] = value;
		}

		public void PutIntArray(string key, int[] values)
		{
			data[key] = values ?? new int[0];
		}

		public int GetInt(string key)
		{
			if (!data.ContainsKey(key))
			{
				return 0;
			}
			object obj = data[key];
			if (obj is int)
			{
				return (int)obj;
			}
			if (obj is long)
			{
				return (int)(long)obj;
			}
			if (obj is float)
			{
				return (int)(float)obj;
			}
			if (obj is double)
			{
				return (int)(double)obj;
			}
			if (obj is string && int.TryParse((string)obj, out var result))
			{
				return result;
			}
			return 0;
		}

		public long GetLong(string key)
		{
			if (!data.ContainsKey(key))
			{
				return 0L;
			}
			object obj = data[key];
			if (obj is long)
			{
				return (long)obj;
			}
			if (obj is int)
			{
				return (int)obj;
			}
			if (obj is double)
			{
				return (long)(double)obj;
			}
			return 0L;
		}

		public string GetUtfString(string key)
		{
			if (!data.ContainsKey(key))
			{
				return "";
			}
			object obj = data[key];
			if (obj == null)
			{
				return "";
			}
			return obj.ToString();
		}

		public bool GetBool(string key)
		{
			if (!data.ContainsKey(key))
			{
				return false;
			}
			object obj = data[key];
			if (obj is bool)
			{
				return (bool)obj;
			}
			return false;
		}

		public float GetFloat(string key)
		{
			if (!data.ContainsKey(key))
			{
				return 0f;
			}
			object obj = data[key];
			if (obj is float)
			{
				return (float)obj;
			}
			if (obj is double)
			{
				return (float)(double)obj;
			}
			if (obj is int)
			{
				return (int)obj;
			}
			return 0f;
		}

		public double GetDouble(string key)
		{
			if (!data.ContainsKey(key))
			{
				return 0.0;
			}
			object obj = data[key];
			if (obj is double)
			{
				return (double)obj;
			}
			if (obj is float)
			{
				return (float)obj;
			}
			if (obj is int)
			{
				return (int)obj;
			}
			return 0.0;
		}

		public SFSObject GetSFSObject(string key)
		{
			if (!data.ContainsKey(key))
			{
				return null;
			}
			object obj = data[key];
			if (obj is SFSObject)
			{
				return (SFSObject)obj;
			}
			if (obj is Dictionary<string, object>)
			{
				return FromDict((Dictionary<string, object>)obj);
			}
			return null;
		}

		public SFSArray GetSFSArray(string key)
		{
			if (!data.ContainsKey(key))
			{
				return null;
			}
			object obj = data[key];
			if (obj is SFSArray)
			{
				return (SFSArray)obj;
			}
			if (obj is List<object>)
			{
				return SFSArray.FromList((List<object>)obj);
			}
			return null;
		}

		public int[] GetIntArray(string key)
		{
			if (!data.ContainsKey(key))
			{
				return new int[0];
			}
			object obj = data[key];
			if (obj is SFSArray)
			{
				SFSArray sFSArray = (SFSArray)obj;
				int[] array = new int[sFSArray.Size()];
				for (int i = 0; i < sFSArray.Size(); i++)
				{
					array[i] = sFSArray.GetInt(i);
				}
				return array;
			}
			if (obj is List<object>)
			{
				List<object> list = (List<object>)obj;
				int[] array2 = new int[list.Count];
				for (int j = 0; j < list.Count; j++)
				{
					if (list[j] is int)
					{
						array2[j] = (int)list[j];
					}
					else if (list[j] is long)
					{
						array2[j] = (int)(long)list[j];
					}
					else if (list[j] is double)
					{
						array2[j] = (int)(double)list[j];
					}
				}
				return array2;
			}
			return new int[0];
		}

		public string ToJson()
		{
			return Json.Serialize(ToDict());
		}

		public bool ContainsKey(string key)
		{
			return data.ContainsKey(key);
		}

		public Dictionary<string, object> ToDict()
		{
			Dictionary<string, object> dictionary = new Dictionary<string, object>();
			foreach (KeyValuePair<string, object> datum in data)
			{
				if (datum.Value is SFSObject)
				{
					dictionary[datum.Key] = ((SFSObject)datum.Value).ToDict();
				}
				else if (datum.Value is SFSArray)
				{
					dictionary[datum.Key] = ((SFSArray)datum.Value).ToList();
				}
				else
				{
					dictionary[datum.Key] = datum.Value;
				}
			}
			return dictionary;
		}

		public Dictionary<string, object> GetRawData()
		{
			return data;
		}
	}
}

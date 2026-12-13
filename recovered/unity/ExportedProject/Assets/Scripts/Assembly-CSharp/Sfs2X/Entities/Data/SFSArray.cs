using System.Collections.Generic;
using MiniJSON;

namespace Sfs2X.Entities.Data
{
	public class SFSArray
	{
		private List<object> items = new List<object>();

		public static SFSArray New()
		{
			return new SFSArray();
		}

		public static SFSArray FromList(List<object> list)
		{
			SFSArray sFSArray = new SFSArray();
			if (list != null)
			{
				sFSArray.items = new List<object>(list);
			}
			return sFSArray;
		}

		public void AddSFSObject(SFSObject obj)
		{
			items.Add(obj);
		}

		public void AddInt(int value)
		{
			items.Add(value);
		}

		public void AddUtfString(string value)
		{
			items.Add(value);
		}

		public void AddBool(bool value)
		{
			items.Add(value);
		}

		public void AddLong(long value)
		{
			items.Add(value);
		}

		public int Size()
		{
			return items.Count;
		}

		public SFSObject GetSFSObject(int index)
		{
			if (index < 0 || index >= items.Count)
			{
				return null;
			}
			object obj = items[index];
			if (obj is SFSObject)
			{
				return (SFSObject)obj;
			}
			if (obj is Dictionary<string, object>)
			{
				return SFSObject.FromDict((Dictionary<string, object>)obj);
			}
			return null;
		}

		public int GetInt(int index)
		{
			if (index < 0 || index >= items.Count)
			{
				return 0;
			}
			object obj = items[index];
			if (obj is int)
			{
				return (int)obj;
			}
			if (obj is double)
			{
				return (int)(double)obj;
			}
			if (obj is long)
			{
				return (int)(long)obj;
			}
			return 0;
		}

		public string GetUtfString(int index)
		{
			if (index < 0 || index >= items.Count)
			{
				return "";
			}
			object obj = items[index];
			if (obj == null)
			{
				return "";
			}
			return obj.ToString();
		}

		public bool GetBool(int index)
		{
			if (index < 0 || index >= items.Count)
			{
				return false;
			}
			if (items[index] is bool)
			{
				return (bool)items[index];
			}
			return false;
		}

		public string ToJson()
		{
			return Json.Serialize(ToList());
		}

		public List<object> ToList()
		{
			List<object> list = new List<object>();
			foreach (object item in items)
			{
				if (item is SFSObject)
				{
					list.Add(((SFSObject)item).ToDict());
				}
				else if (item is SFSArray)
				{
					list.Add(((SFSArray)item).ToList());
				}
				else
				{
					list.Add(item);
				}
			}
			return list;
		}
	}
}

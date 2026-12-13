using System.Collections.Generic;

namespace Sfs2X.Core
{
	public class BaseEvent
	{
		private Dictionary<string, object> parameters = new Dictionary<string, object>();

		public object this[string key]
		{
			get
			{
				if (!parameters.ContainsKey(key))
				{
					return null;
				}
				return parameters[key];
			}
			set
			{
				parameters[key] = value;
			}
		}

		public Dictionary<string, object> Params => parameters;

		public BaseEvent()
		{
		}

		public BaseEvent(Dictionary<string, object> data)
		{
			if (data != null)
			{
				parameters = data;
			}
		}
	}
}

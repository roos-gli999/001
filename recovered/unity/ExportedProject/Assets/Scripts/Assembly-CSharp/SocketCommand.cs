using System.Collections.Generic;
using LuaFramework;

public class SocketCommand : ControllerCommand
{
	public override void Execute(IMessage message)
	{
		object body = message.Body;
		if (body != null)
		{
			KeyValuePair<int, ByteBuffer> keyValuePair = (KeyValuePair<int, ByteBuffer>)body;
			_ = keyValuePair.Key;
			Util.CallMethod("Network", "OnSocket", keyValuePair.Key, keyValuePair.Value);
		}
	}
}

using Sfs2X.Entities.Data;

namespace Sfs2X.Requests
{
	public class ExtensionRequest
	{
		public string Cmd { get; set; }

		public SFSObject Params { get; set; }

		public ExtensionRequest()
		{
		}

		public ExtensionRequest(string cmd, SFSObject parameters)
		{
			Cmd = cmd;
			Params = parameters;
		}

		public ExtensionRequest(int cmd, SFSObject parameters)
		{
			Cmd = cmd.ToString();
			Params = parameters;
		}

		public static ExtensionRequest New(string cmd, SFSObject parameters)
		{
			return new ExtensionRequest(cmd, parameters);
		}

		public static ExtensionRequest New(int cmd, SFSObject parameters)
		{
			return new ExtensionRequest(cmd, parameters);
		}
	}
}

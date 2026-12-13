using Sfs2X.Entities.Data;

namespace Sfs2X.Requests
{
	public class LoginRequest
	{
		public string UserName { get; set; }

		public string Password { get; set; }

		public string Zone { get; set; }

		public SFSObject Params { get; set; }

		public LoginRequest()
		{
		}

		public LoginRequest(string userName, string password, string zone, SFSObject parameters)
		{
			UserName = userName;
			Password = password;
			Zone = zone;
			Params = parameters;
		}

		public static LoginRequest New(string userName, string password, string zone, SFSObject parameters)
		{
			return new LoginRequest(userName, password, zone, parameters);
		}
	}
}

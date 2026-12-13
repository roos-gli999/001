public class AppFacade : Facade
{
	private static AppFacade _instance;

	public static AppFacade Instance
	{
		get
		{
			if (_instance == null)
			{
				_instance = new AppFacade();
			}
			return _instance;
		}
	}

	protected override void InitFramework()
	{
		base.InitFramework();
		RegisterCommand("StartUp", typeof(StartUpCommand));
	}

	public void StartUp()
	{
		SendMessageCommand("StartUp");
		RemoveMultiCommand("StartUp");
	}
}

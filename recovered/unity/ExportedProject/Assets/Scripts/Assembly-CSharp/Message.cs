public class Message : IMessage
{
	private string m_name;

	private string m_type;

	private object m_body;

	public virtual string Name => m_name;

	public virtual object Body
	{
		get
		{
			return m_body;
		}
		set
		{
			m_body = value;
		}
	}

	public virtual string Type
	{
		get
		{
			return m_type;
		}
		set
		{
			m_type = value;
		}
	}

	public Message(string name)
		: this(name, null, null)
	{
	}

	public Message(string name, object body)
		: this(name, body, null)
	{
	}

	public Message(string name, object body, string type)
	{
		m_name = name;
		m_body = body;
		m_type = type;
	}

	public override string ToString()
	{
		return string.Concat(string.Concat("Notification Name: " + Name, "\nBody:", (Body == null) ? "null" : Body.ToString()), "\nType:", (Type == null) ? "null" : Type);
	}
}

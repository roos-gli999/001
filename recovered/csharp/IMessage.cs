public interface IMessage
{
	string Name { get; }

	object Body { get; set; }

	string Type { get; set; }

	new string ToString();
}

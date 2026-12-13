namespace LuaFramework
{
	public class TestObjectClass
	{
		public string name;

		public int value1;

		public float value2;

		public TestObjectClass(string name, int value1, float value2)
		{
			this.name = name;
			this.value1 = value1;
			this.value2 = value2;
		}

		public new string ToString()
		{
			return $"name={name} value1={value1} = value2={value2}";
		}
	}
}

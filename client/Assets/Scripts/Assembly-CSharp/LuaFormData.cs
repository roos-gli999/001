using System.Collections.Generic;

public class LuaFormData
{
	public struct BinaryField
	{
		public string fieldName;

		public byte[] data;

		public string fileName;

		public string mimeType;
	}

	private List<KeyValuePair<string, string>> fields = new List<KeyValuePair<string, string>>();

	private List<BinaryField> binaryFields = new List<BinaryField>();

	public void AddField(string fieldName, string value)
	{
		fields.Add(new KeyValuePair<string, string>(fieldName, value));
	}

	public void AddField(string fieldName, int value)
	{
		fields.Add(new KeyValuePair<string, string>(fieldName, value.ToString()));
	}

	public void AddBinaryData(string fieldName, byte[] data, string fileName, string mimeType)
	{
		binaryFields.Add(new BinaryField
		{
			fieldName = fieldName,
			data = data,
			fileName = fileName,
			mimeType = mimeType
		});
	}

	public List<KeyValuePair<string, string>> GetFields()
	{
		return fields;
	}

	public List<BinaryField> GetBinaryFields()
	{
		return binaryFields;
	}

	public bool HasBinaryData()
	{
		return binaryFields.Count > 0;
	}
}

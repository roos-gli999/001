using System;

namespace LuaFramework
{
	public class Converter
	{
		public static int GetBigEndian(int value)
		{
			if (BitConverter.IsLittleEndian)
			{
				return swapByteOrder(value);
			}
			return value;
		}

		public static ushort GetBigEndian(ushort value)
		{
			if (BitConverter.IsLittleEndian)
			{
				return swapByteOrder(value);
			}
			return value;
		}

		public static uint GetBigEndian(uint value)
		{
			if (BitConverter.IsLittleEndian)
			{
				return swapByteOrder(value);
			}
			return value;
		}

		public static long GetBigEndian(long value)
		{
			if (BitConverter.IsLittleEndian)
			{
				return swapByteOrder(value);
			}
			return value;
		}

		public static double GetBigEndian(double value)
		{
			if (BitConverter.IsLittleEndian)
			{
				return swapByteOrder(value);
			}
			return value;
		}

		public static float GetBigEndian(float value)
		{
			if (BitConverter.IsLittleEndian)
			{
				return swapByteOrder((int)value);
			}
			return value;
		}

		public static int GetLittleEndian(int value)
		{
			if (BitConverter.IsLittleEndian)
			{
				return value;
			}
			return swapByteOrder(value);
		}

		public static uint GetLittleEndian(uint value)
		{
			if (BitConverter.IsLittleEndian)
			{
				return value;
			}
			return swapByteOrder(value);
		}

		public static ushort GetLittleEndian(ushort value)
		{
			if (BitConverter.IsLittleEndian)
			{
				return value;
			}
			return swapByteOrder(value);
		}

		public static double GetLittleEndian(double value)
		{
			if (BitConverter.IsLittleEndian)
			{
				return value;
			}
			return swapByteOrder(value);
		}

		private static int swapByteOrder(int value)
		{
			return (int)((0xFF & (value >> 24)) | (0xFF00 & (value >> 8)) | (0xFF0000 & (value << 8)) | (0xFF000000u & (value << 24)));
		}

		private static long swapByteOrder(long value)
		{
			return (long)((0xFF & ((ulong)value >> 56)) | (0xFF00 & ((ulong)value >> 40)) | (0xFF0000 & ((ulong)value >> 24)) | (0xFF000000u & ((ulong)value >> 8)) | (ulong)(0xFF00000000L & (value << 8)) | (ulong)(0xFF0000000000L & (value << 24)) | (ulong)(0xFF000000000000L & (value << 40))) | (-72057594037927936L & (value << 56));
		}

		private static ushort swapByteOrder(ushort value)
		{
			return (ushort)((0xFF & (value >> 8)) | (0xFF00 & (value << 8)));
		}

		private static uint swapByteOrder(uint value)
		{
			return (0xFF & (value >> 24)) | (0xFF00 & (value >> 8)) | (0xFF0000 & (value << 8)) | (0xFF000000u & (value << 24));
		}

		private static double swapByteOrder(double value)
		{
			byte[] bytes = BitConverter.GetBytes(value);
			Array.Reverse(bytes, 0, bytes.Length);
			return BitConverter.ToDouble(bytes, 0);
		}
	}
}

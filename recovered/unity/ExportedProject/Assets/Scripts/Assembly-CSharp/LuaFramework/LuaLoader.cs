using System.IO;
using LuaInterface;
using UnityEngine;

namespace LuaFramework
{
	public class LuaLoader : LuaFileUtils
	{
		private ResourceManager m_resMgr;

		private ResourceManager resMgr
		{
			get
			{
				if (m_resMgr == null)
				{
					m_resMgr = AppFacade.Instance.GetManager<ResourceManager>("ResourceManager");
				}
				return m_resMgr;
			}
		}

		public LuaLoader()
		{
			LuaFileUtils.instance = this;
			beZip = false;
		}

		public void AddBundle(string bundleName)
		{
			string path = Util.DataPath + bundleName.ToLower();
			if (File.Exists(path))
			{
				AssetBundle assetBundle = AssetBundle.LoadFromMemory(File.ReadAllBytes(path));
				if (assetBundle != null)
				{
					bundleName = bundleName.Replace("lua/", "").Replace(".unity3d", "");
					AddSearchBundle(bundleName.ToLower(), assetBundle);
				}
			}
		}

		public override byte[] ReadFile(string fileName)
		{
			return base.ReadFile(fileName);
		}
	}
}

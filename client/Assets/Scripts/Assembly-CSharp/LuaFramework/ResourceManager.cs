using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using LuaInterface;
using UnityEngine;

namespace LuaFramework
{
	public class ResourceManager : Manager
	{
		private string[] m_Variants = new string[0];

		private AssetBundleManifest manifest;

		private AssetBundle shared;

		private AssetBundle assetbundle;

		private Dictionary<string, AssetBundle> bundles;

		private bool m_PreloadedAll;

		private void Awake()
		{
		}

		public void Initialize()
		{
			bundles = new Dictionary<string, AssetBundle>();
			string text = Application.dataPath + "/StreamingAssets/android";
			if (!File.Exists(text))
			{
				text = Util.DataPath + "android";
			}
			if (!File.Exists(text))
			{
				Debug.LogError("AssetBundleManifest 不存在: " + text);
				return;
			}
			assetbundle = AssetBundle.LoadFromFile(text);
			if (assetbundle != null)
			{
				manifest = assetbundle.LoadAsset<AssetBundleManifest>("AssetBundleManifest");
			}
			else
			{
				Debug.LogError("AssetBundleManifest 加载失败: " + text);
			}
		}

		public T LoadAsset<T>(string abname, string assetname) where T : UnityEngine.Object
		{
			abname = abname.ToLower();
			return LoadAssetBundle(abname).LoadAsset<T>(assetname);
		}

		public void SyncLoadSprite(string abpath, string spriteName, LuaFunction callback)
		{
			AssetBundle assetBundle = LoadAssetBundle(abpath);
			Sprite sprite = null;
			if (assetBundle != null)
			{
				sprite = assetBundle.LoadAsset<Sprite>(spriteName);
				if (sprite == null)
				{
					Sprite[] array = assetBundle.LoadAllAssets<Sprite>();
					string text = spriteName.ToLower();
					Sprite[] array2 = array;
					foreach (Sprite sprite2 in array2)
					{
						if (sprite2.name.ToLower() == text)
						{
							sprite = sprite2;
							break;
						}
					}
				}
			}
			if (callback != null)
			{
				callback.Call(new UnityEngine.Object[1] { sprite });
			}
		}

		public void LoadSprite(string abpath, string spriteName, LuaFunction callback)
		{
			SyncLoadSprite(abpath, spriteName, callback);
		}

		public void SyncLoadTexture(string abpath, string textureName, LuaFunction callback)
		{
			AssetBundle assetBundle = LoadAssetBundle(abpath);
			Texture texture = null;
			if (assetBundle != null)
			{
				texture = assetBundle.LoadAsset<Texture>(textureName);
			}
			if (callback != null)
			{
				callback.Call(new UnityEngine.Object[1] { texture });
			}
		}

		public void LoadTexture(string abpath, string textureName, LuaFunction callback)
		{
			SyncLoadTexture(abpath, textureName, callback);
		}

		public void UnloadAssetBundle(string abpath)
		{
			abpath = abpath.ToLower();
			if (!abpath.EndsWith(".unity3d"))
			{
				abpath += ".unity3d";
			}
			if (bundles.ContainsKey(abpath))
			{
				bundles[abpath].Unload(unloadAllLoadedObjects: false);
				bundles.Remove(abpath);
			}
		}

		public void LoadPrefab(string abName, string[] assetNames, LuaFunction func)
		{
			abName = abName.ToLower();
			List<UnityEngine.Object> list = new List<UnityEngine.Object>();
			for (int i = 0; i < assetNames.Length; i++)
			{
				UnityEngine.Object obj = LoadAsset<UnityEngine.Object>(abName, assetNames[i]);
				if (obj != null)
				{
					list.Add(obj);
				}
			}
			if (func != null)
			{
				func.Call((object)list.ToArray());
			}
		}

		public void PreloadAllBundles()
		{
			if (m_PreloadedAll)
			{
				return;
			}
			m_PreloadedAll = true;
			string text = (Application.dataPath + "/StreamingAssets/").Replace('\\', '/');
			if (!Directory.Exists(text))
			{
				text = Util.DataPath.Replace('\\', '/');
			}
			if (!text.EndsWith("/"))
			{
				text += "/";
			}
			if (!Directory.Exists(text))
			{
				return;
			}
			string[] files = Directory.GetFiles(text, "*.unity3d", SearchOption.AllDirectories);
			int num = 0;
			int num2 = 0;
			int num3 = 0;
			StringBuilder stringBuilder = new StringBuilder();
			stringBuilder.Append("=== BUNDLE DIAG ===\n");
			stringBuilder.Append("platform=").Append(Application.platform.ToString()).Append('\n');
			stringBuilder.Append("unityVersion=").Append(Application.unityVersion).Append('\n');
			stringBuilder.Append("baseDir=").Append(text).Append('\n');
			stringBuilder.Append("totalBundles=").Append(files.Length).Append('\n');
			StringBuilder stringBuilder2 = new StringBuilder();
			string[] array = files;
			for (int i = 0; i < array.Length; i++)
			{
				string text2 = array[i].Replace('\\', '/');
				string text3 = text2.Substring(text.Length).ToLower();
				if (bundles.ContainsKey(text3))
				{
					continue;
				}
				try
				{
					AssetBundle assetBundle = AssetBundle.LoadFromFile(text2);
					if (assetBundle != null)
					{
						bundles[text3] = assetBundle;
						num++;
						num2++;
					}
					else
					{
						num3++;
						stringBuilder2.Append("LOAD_NULL\t").Append(text3).Append('\n');
					}
				}
				catch (Exception ex)
				{
					num3++;
					stringBuilder2.Append("EXCEPTION\t").Append(text3).Append('\t')
						.Append(ex.Message)
						.Append('\n');
					Debug.LogWarning("预加载bundle失败: " + text2 + " " + ex.Message);
				}
			}
			stringBuilder.Append("okCount=").Append(num2).Append('\n');
			stringBuilder.Append("failCount=").Append(num3).Append('\n');
			stringBuilder.Append("=== FAIL LIST ===\n").Append(stringBuilder2.ToString());
			try
			{
				string text4 = Application.persistentDataPath + "/bundle_diag.txt";
				File.WriteAllText(text4, stringBuilder.ToString());
				Debug.Log("BUNDLE_DIAG 已写入: " + text4 + " ok=" + num2 + " fail=" + num3 + "/" + files.Length);
			}
			catch (Exception ex2)
			{
				Debug.LogWarning("写 bundle_diag.txt 失败: " + ex2.Message);
			}
			Debug.Log("PreloadAllBundles 预加载完成: " + num + " 个bundle");
		}

		public AssetBundle LoadAssetBundle(string abname)
		{
			if (!abname.EndsWith(".unity3d"))
			{
				abname += ".unity3d";
			}
			abname = abname.ToLower();
			AssetBundle value = null;
			if (!bundles.ContainsKey(abname))
			{
				string text = Application.dataPath + "/StreamingAssets/" + abname;
				if (!File.Exists(text))
				{
					text = Util.DataPath + abname;
				}
				Debug.Log("LoadAssetBundle::>> " + text);
				if (!File.Exists(text))
				{
					Debug.LogWarning("AssetBundle不存在: " + text);
					return null;
				}
				LoadDependencies(abname);
				value = AssetBundle.LoadFromFile(text);
				if (value != null)
				{
					bundles.Add(abname, value);
				}
				else
				{
					Debug.LogWarning("AssetBundle加载失败: " + text);
				}
			}
			else
			{
				bundles.TryGetValue(abname, out value);
			}
			return value;
		}

		private void LoadDependenciesFromTxt(string abname)
		{
			string text = abname.Replace(".unity3d", ".txt");
			string path = Application.dataPath + "/StreamingAssets/" + text;
			if (!File.Exists(path))
			{
				path = Util.DataPath + text;
			}
			if (!File.Exists(path))
			{
				return;
			}
			string[] array = File.ReadAllLines(path);
			for (int i = 0; i < array.Length; i++)
			{
				string text2 = array[i].Trim();
				if (!string.IsNullOrEmpty(text2) && !bundles.ContainsKey(text2))
				{
					LoadAssetBundle(text2.Replace(".unity3d", ""));
				}
			}
		}

		private void LoadDependencies(string name)
		{
			LoadDependenciesFromTxt(name);
			if (manifest == null)
			{
				Debug.LogError("Please initialize AssetBundleManifest by calling AssetBundleManager.Initialize()");
				return;
			}
			string[] allDependencies = manifest.GetAllDependencies(name);
			if (allDependencies.Length != 0)
			{
				for (int i = 0; i < allDependencies.Length; i++)
				{
					allDependencies[i] = RemapVariantName(allDependencies[i]);
				}
				for (int j = 0; j < allDependencies.Length; j++)
				{
					LoadAssetBundle(allDependencies[j]);
				}
			}
		}

		private string RemapVariantName(string assetBundleName)
		{
			string[] allAssetBundlesWithVariant = manifest.GetAllAssetBundlesWithVariant();
			if (Array.IndexOf(allAssetBundlesWithVariant, assetBundleName) < 0)
			{
				return assetBundleName;
			}
			string[] array = assetBundleName.Split('.');
			int num = int.MaxValue;
			int num2 = -1;
			for (int i = 0; i < allAssetBundlesWithVariant.Length; i++)
			{
				string[] array2 = allAssetBundlesWithVariant[i].Split('.');
				if (!(array2[0] != array[0]))
				{
					int num3 = Array.IndexOf(m_Variants, array2[1]);
					if (num3 != -1 && num3 < num)
					{
						num = num3;
						num2 = i;
					}
				}
			}
			if (num2 != -1)
			{
				return allAssetBundlesWithVariant[num2];
			}
			return assetBundleName;
		}

		private void OnDestroy()
		{
			if (shared != null)
			{
				shared.Unload(unloadAllLoadedObjects: true);
			}
			if (manifest != null)
			{
				manifest = null;
			}
			Debug.Log("~ResourceManager was destroy!");
		}
	}
}

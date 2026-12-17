using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Net;
using System.Net.Security;
using System.Security.Cryptography;
using System.Security.Cryptography.X509Certificates;
using System.Text;
using UnityEngine;
using UnityEngine.Networking;

namespace LuaFramework
{
	public class GameManager : Manager
	{
		[Serializable]
		private class HotVersionInfo
		{
			public string resVersion;

			public int minNativeVersion;

			public string filesSign;

			public string verSign;

			public string notice;

			public bool force;

			public int gray = 100;
		}

		[Serializable]
		private class DomainConfig
		{
			public string host;

			public int wsPort;

			public string zone;
		}

		protected static bool initialize;

		public static bool resourceReady;

		private static bool resourceInited;

		private List<string> downloadFiles = new List<string>();

		public static GameManager Instance { get; private set; }

		private void Awake()
		{
			Instance = this;
			ServicePointManager.ServerCertificateValidationCallback = (RemoteCertificateValidationCallback)Delegate.Combine(ServicePointManager.ServerCertificateValidationCallback, (RemoteCertificateValidationCallback)((object sender, X509Certificate cert, X509Chain chain, SslPolicyErrors sslPolicyErrors) => true));
			Init();
		}

		private void Init()
		{
			UnityEngine.Object.DontDestroyOnLoad(base.gameObject);
			CheckExtractResource();
			Screen.sleepTimeout = -1;
			Application.targetFrameRate = 60;
		}

		public void CheckExtractResource()
		{
			if (!Directory.Exists(Util.DataPath) || !Directory.Exists(Util.DataPath + "lua/") || !File.Exists(Util.DataPath + "files.txt"))
			{
				StartCoroutine(OnExtractResource());
			}
			else
			{
				StartCoroutine(CheckBakedChangedThenExtract());
			}
		}

		// 去掉 BOM 与首尾空白, 用于 files.txt 快照比较(两条读取路径对 BOM 处理不一致)
		private static string NormalizeManifest(string text)
		{
			if (string.IsNullOrEmpty(text))
			{
				return string.Empty;
			}
			return text.TrimStart('\uFEFF').Trim();
		}

		private IEnumerator CheckBakedChangedThenExtract()
		{
			StartupGuard.Stage("校验内置资源快照");
			string snapshot;
			try
			{
				snapshot = File.ReadAllText(Util.DataPath + "files_baked.txt");
			}
			catch
			{
				snapshot = null;
			}
			string baked = null;
			string text = Util.AppContentPath() + "files.txt";
			if (Application.platform == RuntimePlatform.Android)
			{
				using UnityWebRequest req = UnityWebRequest.Get(text);
				yield return req.SendWebRequest();
				if (req.result == UnityWebRequest.Result.Success)
				{
					baked = req.downloadHandler.text;
				}
			}
			else
			{
				try
				{
					if (File.Exists(text))
					{
						baked = File.ReadAllText(text);
					}
				}
				catch
				{
					baked = null;
				}
			}
			// 注意: files.txt 是带 UTF-8 BOM 的, File.ReadAllText 会剥掉 BOM, 而 UnityWebRequest.downloadHandler.text 会保留,
			// 直接 Trim 比较永远不相等 -> 每次启动都全量解包(约60s)。这里统一归一化后再比。
			if (!string.IsNullOrEmpty(baked) && (string.IsNullOrEmpty(snapshot) || NormalizeManifest(snapshot) != NormalizeManifest(baked)))
			{
				Debug.Log("[解包] 内置资源与上次解包快照不同(或快照缺失)，重新解包刷新缓存(修复 install -r 旧 lua 陷阱)");
				StartCoroutine(OnExtractResource());
			}
			else
			{
				StartCoroutine(OnUpdateResource());
			}
		}

		private IEnumerator OnExtractResource()
		{
			StartupGuard.Stage("解包内置资源");
			string dataPath = Util.DataPath;
			string resPath = Util.AppContentPath();
			if (Directory.Exists(dataPath))
			{
				Directory.Delete(dataPath, recursive: true);
			}
			Directory.CreateDirectory(dataPath);
			string infile = resPath + "files.txt";
			string outfile = dataPath + "files.txt";
			if (File.Exists(outfile))
			{
				File.Delete(outfile);
			}
			string body = "正在解包文件:>files.txt";
			base.facade.SendMessageCommand("UpdateMessage", body);
			base.facade.SendMessageCommand("UpdateProgress", "0");
			Debug.Log(infile);
			Debug.Log(outfile);
			if (Application.platform == RuntimePlatform.Android)
			{
				using UnityWebRequest req = UnityWebRequest.Get(infile);
				req.downloadHandler = new DownloadHandlerFile(outfile);
				yield return req.SendWebRequest();
				if (req.result != UnityWebRequest.Result.Success)
				{
					Debug.LogError("[解包] 失败: " + infile + " error=" + req.error + " code=" + req.responseCode);
				}
			}
			else
			{
				File.Copy(infile, outfile, overwrite: true);
			}
			yield return new WaitForEndOfFrame();
			string[] files = File.ReadAllLines(outfile);
			int total = files.Length;
			for (int idx = 0; idx < files.Length; idx++)
			{
				string text = files[idx];
				if (string.IsNullOrEmpty(text))
				{
					continue;
				}
				string[] array = text.Split('|');
				infile = resPath + array[0];
				outfile = dataPath + array[0];
				body = "正在解包文件:>" + array[0];
				Debug.Log("正在解包文件:>" + infile);
				base.facade.SendMessageCommand("UpdateMessage", body);
				base.facade.SendMessageCommand("UpdateProgress", ((total > 0) ? ((idx + 1) * 100 / total) : 100).ToString());
				string directoryName = Path.GetDirectoryName(outfile);
				if (!Directory.Exists(directoryName))
				{
					Directory.CreateDirectory(directoryName);
				}
				if (Application.platform == RuntimePlatform.Android)
				{
					using UnityWebRequest req = UnityWebRequest.Get(infile);
					req.downloadHandler = new DownloadHandlerFile(outfile);
					yield return req.SendWebRequest();
					if (req.result != UnityWebRequest.Result.Success)
					{
						Debug.LogError("[解包] 失败: " + infile + " error=" + req.error + " code=" + req.responseCode);
					}
				}
				else
				{
					if (File.Exists(outfile))
					{
						File.Delete(outfile);
					}
					File.Copy(infile, outfile, overwrite: true);
				}
				yield return new WaitForEndOfFrame();
			}
			body = "解包完成!!!";
			base.facade.SendMessageCommand("UpdateProgress", "100");
			base.facade.SendMessageCommand("UpdateMessage", body);
			yield return new WaitForSeconds(0.1f);
			body = string.Empty;
			base.facade.SendMessageCommand("UpdateMessage", body);
			try
			{
				File.Copy(dataPath + "files.txt", dataPath + "files_baked.txt", overwrite: true);
			}
			catch (Exception ex)
			{
				Debug.LogError("[解包] 写内置快照 files_baked.txt 失败: " + ex.Message);
			}
			StartCoroutine(OnUpdateResource());
		}

		private IEnumerator OnUpdateResource()
		{
			StartupGuard.Stage("准备 Lua 初始化");
			OnResourceInited();
			yield break;
		}

		private IEnumerator FetchDomainConfig()
		{
			string json = null;
			for (int tryN = 1; tryN <= 2; tryN++)
			{
				if (!string.IsNullOrEmpty(json))
				{
					break;
				}
				yield return StartCoroutine(HttpGetText("https://xixiangfeng-cn.oss-cn-shenzhen.aliyuncs.com/hotupdate/domain.json?t=" + DateTime.Now.Ticks, 3, (string t) =>
				{
					json = t;
				}));
				if (string.IsNullOrEmpty(json))
				{
					Debug.LogWarning("[域名] 拉取domain.json失败,第" + tryN + "次,稍后重试");
					yield return new WaitForSeconds(tryN);
				}
			}
			if (string.IsNullOrEmpty(json))
			{
				Debug.LogWarning("[域名] 拉取domain.json多次失败,用内置默认 " + AppConst.Host);
				yield break;
			}
			try
			{
				DomainConfig domainConfig = JsonUtility.FromJson<DomainConfig>(json);
				if (domainConfig != null && !string.IsNullOrEmpty(domainConfig.host))
				{
					AppConst.Host = domainConfig.host;
					if (domainConfig.wsPort > 0)
					{
						AppConst.WsPort = domainConfig.wsPort;
					}
					if (!string.IsNullOrEmpty(domainConfig.zone))
					{
						AppConst.Zone = domainConfig.zone;
					}
					Debug.Log("[域名] domain.json 生效 host=" + AppConst.Host + " wsPort=" + AppConst.WsPort + " zone=" + AppConst.Zone);
				}
				else
				{
					Debug.LogWarning("[域名] domain.json 无 host 字段,用内置默认 " + AppConst.Host);
				}
			}
			catch (Exception ex)
			{
				Debug.LogWarning("[域名] domain.json 解析失败:" + ex.Message + ",用内置默认 " + AppConst.Host);
			}
		}

		private IEnumerator HotUpdateFlow()
		{
			string dataPath = Util.DataPath;
			if (!Directory.Exists(dataPath))
			{
				Directory.CreateDirectory(dataPath);
			}
			base.facade.SendMessageCommand("UpdateMessage", "正在连接服务器...");
			string verJson = null;
			for (int tryN = 1; tryN <= 2; tryN++)
			{
				if (!string.IsNullOrEmpty(verJson))
				{
					break;
				}
				yield return StartCoroutine(HttpGetText("https://xixiangfeng-cn.oss-cn-shenzhen.aliyuncs.com/hotupdate/version.json?t=" + DateTime.Now.Ticks, 3, (string t) =>
				{
					verJson = t;
				}));
				if (string.IsNullOrEmpty(verJson))
				{
					Debug.LogWarning("[热更] 拉取version.json失败,第" + tryN + "次,稍后重试");
					yield return new WaitForSeconds(tryN);
				}
			}
			if (string.IsNullOrEmpty(verJson))
			{
				Debug.LogWarning("[热更] 拉取version.json多次失败,用本地资源进游戏");
				yield break;
			}
			HotVersionInfo vi = null;
			try
			{
				vi = JsonUtility.FromJson<HotVersionInfo>(verJson);
			}
			catch (Exception ex)
			{
				Debug.LogWarning("[热更] version.json解析失败:" + ex.Message);
			}
			if (vi == null || string.IsNullOrEmpty(vi.resVersion))
			{
				Debug.LogWarning("[热更] version.json无效");
				yield break;
			}
			string s = vi.resVersion + "|" + vi.minNativeVersion + "|" + vi.filesSign;
			if (string.IsNullOrEmpty(vi.verSign) || !VerifySign(Encoding.UTF8.GetBytes(s), vi.verSign))
			{
				Debug.LogError("[热更] version.json 关键字段验签失败！放弃更新(防降级/防伪造)");
				yield break;
			}
			if (vi.minNativeVersion > 8)
			{
				Debug.LogWarning("[热更] 需要更新客户端APK, minNative=" + vi.minNativeVersion + " 本机=" + 8);
				HotUpdateUI.Show("发现新版本客户端，请下载安装后体验完整功能", new string[2] { "去下载", "稍后进入" }, "https://xixiangfeng-cn.oss-cn-shenzhen.aliyuncs.com/download/xixiangfeng.apk", 0);
				while (HotUpdateUI.result < 0)
				{
					yield return null;
				}
				HotUpdateUI.Close();
				yield break;
			}
			string text = ReadLocalText(dataPath + "resver.txt");
			if (vi.resVersion == text)
			{
				Debug.Log("[热更] 资源已是最新 " + text);
				yield break;
			}
			string baseUrl = "https://xixiangfeng-cn.oss-cn-shenzhen.aliyuncs.com/hotupdate/" + vi.resVersion + "/";
			byte[] filesBytes = null;
			yield return StartCoroutine(HttpGetBytes(baseUrl + "files.txt?t=" + DateTime.Now.Ticks, 10, (byte[] b) =>
			{
				filesBytes = b;
			}));
			if (filesBytes == null)
			{
				Debug.LogWarning("[热更] 拉取files.txt失败");
				yield break;
			}
			if (string.IsNullOrEmpty(vi.filesSign) || !VerifySign(filesBytes, vi.filesSign))
			{
				Debug.LogError("[热更] files.txt 签名校验失败！放弃更新(防篡改/防作弊注入)");
				yield break;
			}
			List<string[]> list = ParseFiles(Encoding.UTF8.GetString(filesBytes));
			Dictionary<string, string> dictionary = ParseFilesDict(ReadLocalText(dataPath + "files.txt"));
			List<string[]> need = new List<string[]>();
			foreach (string[] item in list)
			{
				string text2 = dataPath + item[0];
				dictionary.TryGetValue(item[0], out var value);
				if (!File.Exists(text2) || value != item[1] || Util.md5file(text2) != item[1])
				{
					need.Add(item);
				}
			}
			if (need.Count == 0)
			{
				SafeWrite(dataPath + "files.txt", filesBytes);
				SafeWriteText(dataPath + "resver.txt", vi.resVersion);
				Debug.Log("[热更] 无差异文件，版本号更新为 " + vi.resVersion);
				yield break;
			}
			if (vi.gray > 0 && vi.gray < 100 && Mathf.Abs(SystemInfo.deviceUniqueIdentifier.GetHashCode()) % 100 >= vi.gray)
			{
				Debug.Log("[热更] 不在本次灰度批次(" + vi.gray + "%)，跳过");
				yield break;
			}
			string tmpDir = dataPath + "__hotupdate_tmp__/";
			bool applied = false;
			int forceFailRounds = 0;
			while (!applied)
			{
				Directory.CreateDirectory(tmpDir);
				base.facade.SendMessageCommand("UpdateMessage", "正在更新资源...");
				base.facade.SendMessageCommand("UpdateProgress", "0");
				bool allOk = true;
				int tryN = 0;
				foreach (string[] kv in need)
				{
					string tmpFile = tmpDir + kv[0];
					Directory.CreateDirectory(Path.GetDirectoryName(tmpFile));
					if (File.Exists(tmpFile) && Util.md5file(tmpFile) == kv[1])
					{
						tryN++;
						continue;
					}
					bool ok = false;
					for (int attempt = 0; attempt < 3; attempt++)
					{
						if (ok)
						{
							break;
						}
						yield return StartCoroutine(HttpDownloadFile(baseUrl + kv[0] + "?t=" + DateTime.Now.Ticks, tmpFile, 30, (bool flag) =>
						{
							ok = flag;
						}));
						if (ok && Util.md5file(tmpFile) != kv[1])
						{
							ok = false;
							try
							{
								File.Delete(tmpFile);
							}
							catch
							{
							}
						}
					}
					if (!ok)
					{
						allOk = false;
						break;
					}
					tryN++;
					base.facade.SendMessageCommand("UpdateProgress", (tryN * 100 / need.Count).ToString());
				}
				if (allOk)
				{
					foreach (string[] item2 in need)
					{
						string text3 = dataPath + item2[0];
						Directory.CreateDirectory(Path.GetDirectoryName(text3));
						if (File.Exists(text3))
						{
							File.Delete(text3);
						}
						File.Move(tmpDir + item2[0], text3);
					}
					SafeWrite(dataPath + "files.txt", filesBytes);
					SafeWriteText(dataPath + "resver.txt", vi.resVersion);
					try
					{
						Directory.Delete(tmpDir, recursive: true);
					}
					catch
					{
					}
					base.facade.SendMessageCommand("UpdateProgress", "100");
					base.facade.SendMessageCommand("UpdateMessage", "更新完成");
					Debug.Log("[热更] 更新完成 -> " + vi.resVersion + " 文件数=" + need.Count);
					applied = true;
					continue;
				}
				if (vi.force)
				{
					forceFailRounds++;
					Debug.LogWarning("[热更] 强更下载失败 第" + forceFailRounds + "次");
					if (forceFailRounds >= 3)
					{
						Debug.LogError("[热更] 强更连续失败达上限，本次用本地资源进游戏，下次启动再试");
						HotUpdateUI.Show("更新暂不可用，已用当前版本进入\n请稍后重启再试", new string[1] { "进入游戏" }, null, -1);
						while (HotUpdateUI.result < 0)
						{
							yield return null;
						}
						HotUpdateUI.Close();
						break;
					}
					HotUpdateUI.Show("更新失败，请检查网络后重试", new string[1] { "重试" }, null, -1);
					while (HotUpdateUI.result < 0)
					{
						yield return null;
					}
					HotUpdateUI.Close();
					continue;
				}
				Debug.LogError("[热更] 选更下载失败，放弃本次更新(本地资源不变)");
				try
				{
					Directory.Delete(tmpDir, recursive: true);
					break;
				}
				catch
				{
					break;
				}
			}
		}

		private bool VerifySign(byte[] data, string signB64)
		{
			try
			{
				using RSACryptoServiceProvider rSACryptoServiceProvider = new RSACryptoServiceProvider();
				rSACryptoServiceProvider.ImportParameters(new RSAParameters
				{
					Modulus = Convert.FromBase64String("w/b3OfkwE5YsZ/pbP87LFLRzkozdZTF7e0hMDswZDATI/w7virVU5PtWZVU8epAwkpQztB1X8hOOL9qHW31rS+7JE7tunJPxAZYh4Q6ulQ7V8o50kwGAMoZkjx2owVRMau1tXUhsgPJun5L+ljrFXELPJZUvdX4QSKbZUpf4aDa/U0whnbvdfWmNRlnLEFKsCwszBR10GVv841vAiqg2eDp5QQSuAvaqv5HvySnwYrMtY5qIlQSDD/zVa6udnFf0i3WJYQFRs769Xvhu1dlSlPO6xR8n1arPPQ2kuicI+Oa0NzgSdKFkswKsUnzjFylaT6OsDcPXkBfXDWHfCfvd5w=="),
					Exponent = Convert.FromBase64String("AQAB")
				});
				using SHA256 sHA = SHA256.Create();
				byte[] rgbHash = sHA.ComputeHash(data);
				return rSACryptoServiceProvider.VerifyHash(rgbHash, CryptoConfig.MapNameToOID("SHA256"), Convert.FromBase64String(signB64));
			}
			catch (Exception ex)
			{
				Debug.LogError("[热更] 验签异常:" + ex.Message);
				return false;
			}
		}

		private List<string[]> ParseFiles(string text)
		{
			List<string[]> list = new List<string[]>();
			if (string.IsNullOrEmpty(text))
			{
				return list;
			}
			string[] array = text.Split('\n');
			for (int i = 0; i < array.Length; i++)
			{
				string text2 = array[i].Trim();
				if (text2.Length != 0)
				{
					int num = text2.IndexOf('|');
					if (num > 0)
					{
						list.Add(new string[2]
						{
							text2.Substring(0, num).Trim(),
							text2.Substring(num + 1).Trim()
						});
					}
				}
			}
			return list;
		}

		private Dictionary<string, string> ParseFilesDict(string text)
		{
			Dictionary<string, string> dictionary = new Dictionary<string, string>();
			foreach (string[] item in ParseFiles(text))
			{
				dictionary[item[0]] = item[1];
			}
			return dictionary;
		}

		private string ReadLocalText(string path)
		{
			try
			{
				return File.Exists(path) ? File.ReadAllText(path) : null;
			}
			catch
			{
				return null;
			}
		}

		private void SafeWrite(string path, byte[] bytes)
		{
			try
			{
				File.WriteAllBytes(path, bytes);
			}
			catch (Exception ex)
			{
				Debug.LogError("[热更] 写文件失败:" + ex.Message);
			}
		}

		private void SafeWriteText(string path, string text)
		{
			try
			{
				File.WriteAllText(path, text);
			}
			catch (Exception ex)
			{
				Debug.LogError("[热更] 写文件失败:" + ex.Message);
			}
		}

		private IEnumerator HttpGetText(string url, int timeout, Action<string> cb)
		{
			using UnityWebRequest req = UnityWebRequest.Get(url);
			req.timeout = timeout;
			yield return req.SendWebRequest();
			if (req.result != UnityWebRequest.Result.Success)
			{
				Debug.LogWarning("[热更] HttpGetText 失败 url=" + url + " result=" + req.result.ToString() + " error=" + req.error + " code=" + req.responseCode);
			}
			cb((req.result == UnityWebRequest.Result.Success) ? req.downloadHandler.text : null);
		}

		private IEnumerator HttpGetBytes(string url, int timeout, Action<byte[]> cb)
		{
			using UnityWebRequest req = UnityWebRequest.Get(url);
			req.timeout = timeout;
			yield return req.SendWebRequest();
			cb((req.result == UnityWebRequest.Result.Success) ? req.downloadHandler.data : null);
		}

		private IEnumerator HttpDownloadFile(string url, string savePath, int timeout, Action<bool> cb)
		{
			long num = 0L;
			try
			{
				if (File.Exists(savePath))
				{
					num = new FileInfo(savePath).Length;
				}
			}
			catch
			{
			}
			using UnityWebRequest req = UnityWebRequest.Get(url);
			req.timeout = timeout;
			DownloadHandlerFile downloadHandlerFile = new DownloadHandlerFile(savePath, num > 0);
			downloadHandlerFile.removeFileOnAbort = false;
			req.downloadHandler = downloadHandlerFile;
			if (num > 0)
			{
				req.SetRequestHeader("Range", "bytes=" + num + "-");
			}
			yield return req.SendWebRequest();
			cb(req.result == UnityWebRequest.Result.Success);
		}

		private void OnUpdateFailed(string file)
		{
			string body = "更新失败!>" + file;
			base.facade.SendMessageCommand("UpdateMessage", body);
		}

		private bool IsDownOK(string file)
		{
			return downloadFiles.Contains(file);
		}

		private void BeginDownload(string url, string file)
		{
			object[] collection = new object[2] { url, file };
			ThreadEvent threadEvent = new ThreadEvent();
			threadEvent.Key = "UpdateDownload";
			threadEvent.evParams.AddRange(collection);
			base.ThreadManager.AddEvent(threadEvent, OnThreadCompleted);
		}

		private void OnThreadCompleted(NotiData data)
		{
			string evName = data.evName;
			if (!(evName == "UpdateExtract") && evName == "UpdateDownload")
			{
				downloadFiles.Add(data.evParam.ToString());
			}
		}

		private void OnApplicationPause(bool pause)
		{
			if (initialize)
			{
				Util.CallMethod("Game", "OnApplicationPause", pause);
			}
		}

		private void OnApplicationFocus(bool focus)
		{
			if (initialize)
			{
				Util.CallMethod("Game", "OnApplicationFocus", focus);
			}
		}

		public void OnResourceInited()
		{
			if (!resourceInited)
			{
				resourceInited = true;
				base.ResManager.Initialize();
			}
			OnInitialize();
		}

		private void OnInitialize()
		{
			StartupGuard.Stage("Lua 初始化");
			
			
			
			
			
			
			
			
			
			

			base.LuaManager.InitStart();
			base.LuaManager.DoFile("Logic/Game");
			base.LuaManager.DoFile("Logic/Network");
			Util.CallMethod("Network", "Start");
			Util.CallMethod("Game", "OnInitOK");
			initialize = true;
			resourceReady = true;
			StartupGuard.Finish();
			Debug.Log("[冷重启] OnInitialize 完成: LoginPanel 已请求加载，resourceReady=true");
		}

		public static void DoColdRestart()
		{
			if (Instance == null)
			{
				Debug.LogError("[冷重启] GameManager.Instance 为空，无法冷启动");
			}
			else
			{
				Instance.StartCoroutine(Instance.ColdRestartFlow());
			}
		}

		private IEnumerator ColdRestartFlow()
		{
			Debug.Log("[冷重启] 长时间后台切回，进入完整冷启动流程");
			resourceReady = false;
			initialize = false;
			DestroyAllPanels();
			if (base.NetManager != null)
			{
				try
				{
					base.NetManager.Stop();
				}
				catch (Exception ex)
				{
					Debug.LogError("[冷重启] 断网异常:" + ex.Message);
				}
			}
			yield return null;
			if (base.LuaManager != null)
			{
				try
				{
					base.LuaManager.RestartLuaState();
				}
				catch (Exception ex2)
				{
					Debug.LogError("[冷重启] Lua重建异常:" + ex2.Message);
				}
			}
			Debug.Log("[冷重启] 步骤6:重跑热更检测 + 资源/Lua初始化(resourceInited=" + resourceInited + ")");
			yield return StartCoroutine(OnUpdateResource());
			Debug.Log("[冷重启] 冷启动流程结束 resourceReady=" + resourceReady);
		}

		private void DestroyAllPanels()
		{
			GameObject gameObject = GameObject.FindWithTag("GuiCamera");
			if (gameObject == null)
			{
				return;
			}
			LuaBehaviour[] componentsInChildren = gameObject.GetComponentsInChildren<LuaBehaviour>(includeInactive: true);
			for (int num = componentsInChildren.Length - 1; num >= 0; num--)
			{
				if (!(componentsInChildren[num] == null))
				{
					try
					{
						UnityEngine.Object.Destroy(componentsInChildren[num].gameObject);
					}
					catch (Exception ex)
					{
						Debug.LogError("[冷重启] 销毁面板异常:" + ex.Message);
					}
				}
			}
		}

		private void OnPoolGetElement(TestObjectClass obj)
		{
			Debug.Log("OnPoolGetElement--->>>" + (object)obj);
		}

		private void OnPoolPushElement(TestObjectClass obj)
		{
			Debug.Log("OnPoolPushElement--->>>" + (object)obj);
		}

		private void OnDestroy()
		{
			if (base.NetManager != null)
			{
				base.NetManager.Stop();
			}
			if (base.LuaManager != null)
			{
				base.LuaManager.Close();
			}
			Debug.Log("~GameManager was destroyed");
		}
	}
}

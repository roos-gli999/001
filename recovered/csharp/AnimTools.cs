using System.Collections;
using System.Collections.Generic;
using System.IO;
using LuaFramework;
using LuaInterface;
using UnityEngine;
using UnityEngine.UI;

public class AnimTools : MonoBehaviour
{
	private Sprite[] sprites;

	private Image imageAnima;

	private int start;

	private int end;

	private float animTimer;

	private float animTime;

	private int loopCounter;

	private int count;

	private bool isLoop;

	private bool isPlaying;

	private LuaFunction luaFunction;

	private static Dictionary<string, Sprite[]> spriteCache = new Dictionary<string, Sprite[]>();

	private static HashSet<string> loadingABs = new HashSet<string>();

	private void Awake()
	{
		imageAnima = GetComponent<Image>();
	}

	private void Start()
	{
		if (sprites != null && sprites.Length != 0 && imageAnima != null)
		{
			imageAnima.sprite = sprites[0];
		}
	}

	private void Update()
	{
		if (!isPlaying)
		{
			return;
		}
		animTimer += Time.deltaTime;
		if (animTimer < animTime)
		{
			return;
		}
		animTimer = 0f;
		start++;
		if (start >= end)
		{
			if (isLoop)
			{
				start = 0;
			}
			else
			{
				loopCounter++;
				if (loopCounter >= count)
				{
					isPlaying = false;
					if (luaFunction != null)
					{
						luaFunction.Call();
					}
					return;
				}
				start = 0;
			}
		}
		if (imageAnima != null && sprites != null && start >= 0 && start < sprites.Length && sprites[start] != null)
		{
			imageAnima.sprite = sprites[start];
		}
	}

	public void PlayAnim(string abName, string fileName, int fileCount, int loopCount, int frame, LuaFunction luaFunc)
	{
		start = 0;
		end = fileCount - 1;
		count = loopCount;
		loopCounter = 0;
		isLoop = count == -1 || count == 0;
		animTimer = 0f;
		animTime = 1f / (float)frame;
		luaFunction = luaFunc;
		if (spriteCache.ContainsKey(abName))
		{
			sprites = spriteCache[abName];
			if (imageAnima != null && sprites.Length != 0 && sprites[0] != null)
			{
				imageAnima.sprite = sprites[0];
			}
			isPlaying = true;
		}
		else
		{
			StartCoroutine(LoadSpritesFromAB(abName, fileName, fileCount));
		}
	}

	private IEnumerator LoadSpritesFromAB(string abName, string fileName, int fileCount)
	{
		while (loadingABs.Contains(abName))
		{
			yield return null;
			if (spriteCache.ContainsKey(abName))
			{
				sprites = spriteCache[abName];
				if (imageAnima != null && sprites.Length != 0 && sprites[0] != null)
				{
					imageAnima.sprite = sprites[0];
				}
				isPlaying = true;
				yield break;
			}
		}
		if (spriteCache.ContainsKey(abName))
		{
			sprites = spriteCache[abName];
			if (imageAnima != null && sprites.Length != 0 && sprites[0] != null)
			{
				imageAnima.sprite = sprites[0];
			}
			isPlaying = true;
			yield break;
		}
		loadingABs.Add(abName);
		string text = Util.DataPath + abName + ".unity3d";
		if (!File.Exists(text))
		{
			text = Path.Combine(Application.streamingAssetsPath, abName + ".unity3d");
		}
		AssetBundle assetBundle = null;
		foreach (AssetBundle allLoadedAssetBundle in AssetBundle.GetAllLoadedAssetBundles())
		{
			if (allLoadedAssetBundle.name == abName || allLoadedAssetBundle.name == abName + ".unity3d")
			{
				assetBundle = allLoadedAssetBundle;
				break;
			}
		}
		if (assetBundle == null)
		{
			assetBundle = AssetBundle.LoadFromFile(text);
		}
		if (assetBundle == null)
		{
			Debug.LogWarning("[AnimTools] AB加载失败: " + text);
			loadingABs.Remove(abName);
			yield break;
		}
		Sprite[] array = assetBundle.LoadAllAssets<Sprite>();
		Sprite[] array2 = new Sprite[fileCount];
		for (int i = 0; i < fileCount; i++)
		{
			string text2 = fileName + (i + 1).ToString("D4");
			Sprite[] array3 = array;
			foreach (Sprite sprite in array3)
			{
				if (sprite.name == text2)
				{
					array2[i] = sprite;
					break;
				}
			}
		}
		spriteCache[abName] = array2;
		loadingABs.Remove(abName);
		sprites = array2;
		if (imageAnima != null && sprites.Length != 0 && sprites[0] != null)
		{
			imageAnima.sprite = sprites[0];
		}
		isPlaying = true;
	}
}

using System;
using System.Collections;
using System.Collections.Generic;
using UnityEngine;

namespace LuaFramework
{
	public class SoundManager : Manager
	{
		private class SoundInfo
		{
			public int id;

			public string name;

			public string fullPath;
		}

		private AudioSource audio;

		private AudioSource sfxSource;

		private Hashtable sounds = new Hashtable();

		private float m_bgmVolume = 1f;

		private float m_sfxVolume = 1f;

		private Dictionary<int, SoundInfo> soundInfos = new Dictionary<int, SoundInfo>();

		private void Start()
		{
			audio = GetComponent<AudioSource>();
			m_bgmVolume = Mathf.Clamp01(PlayerPrefs.GetFloat("BGM", 1f));
			m_sfxVolume = Mathf.Clamp01(PlayerPrefs.GetFloat("SFX", 1f));
			if (audio != null)
			{
				audio.volume = m_bgmVolume;
			}
		}

		private void Add(string key, AudioClip value)
		{
			if (sounds[key] == null && !(value == null))
			{
				sounds.Add(key, value);
			}
		}

		private AudioClip Get(string key)
		{
			if (sounds[key] == null)
			{
				return null;
			}
			return sounds[key] as AudioClip;
		}

		public AudioClip LoadAudioClip(string path)
		{
			return LoadClip(path, null);
		}

		public AudioClip LoadClip(string bundle, string clipName)
		{
			string key = (string.IsNullOrEmpty(clipName) ? bundle : (bundle + "#" + clipName));
			AudioClip audioClip = Get(key);
			if (audioClip == null)
			{
				audioClip = (AudioClip)Resources.Load(bundle, typeof(AudioClip));
				if (audioClip == null)
				{
					audioClip = LoadClipFromBundle(bundle, clipName);
				}
				Add(key, audioClip);
			}
			return audioClip;
		}

		private AudioClip LoadClipFromBundle(string bundle, string clipName)
		{
			try
			{
				ResourceManager manager = AppFacade.Instance.GetManager<ResourceManager>("ResourceManager");
				if (manager == null)
				{
					return null;
				}
				AssetBundle assetBundle = manager.LoadAssetBundle(bundle);
				if (assetBundle == null)
				{
					return null;
				}
				AudioClip audioClip = null;
				if (!string.IsNullOrEmpty(clipName))
				{
					audioClip = assetBundle.LoadAsset<AudioClip>(clipName);
				}
				if (audioClip == null)
				{
					string text = bundle;
					int num = bundle.LastIndexOf('/');
					if (num >= 0)
					{
						text = bundle.Substring(num + 1);
					}
					audioClip = assetBundle.LoadAsset<AudioClip>(text);
				}
				if (audioClip == null)
				{
					AudioClip[] array = assetBundle.LoadAllAssets<AudioClip>();
					if (array != null && array.Length != 0)
					{
						if (!string.IsNullOrEmpty(clipName))
						{
							string text2 = clipName.ToLower();
							AudioClip[] array2 = array;
							foreach (AudioClip audioClip2 in array2)
							{
								if (audioClip2 != null && audioClip2.name.ToLower() == text2)
								{
									audioClip = audioClip2;
									break;
								}
							}
						}
						if (audioClip == null)
						{
							audioClip = array[0];
						}
					}
				}
				return audioClip;
			}
			catch (Exception ex)
			{
				Debug.LogError("SoundManager.LoadClipFromBundle 失败: " + bundle + "/" + clipName + " -> " + ex.Message);
				return null;
			}
		}

		public bool CanPlayBackSound()
		{
			return PlayerPrefs.GetInt("LuaFramework_BackSound", 1) == 1;
		}

		public void PlayBacksound(string name, bool canPlay)
		{
			if (audio.clip != null && name.IndexOf(audio.clip.name) > -1)
			{
				if (!canPlay)
				{
					audio.Stop();
					audio.clip = null;
					Util.ClearMemory();
				}
			}
			else if (canPlay)
			{
				audio.loop = true;
				audio.clip = LoadAudioClip(name);
				audio.Play();
			}
			else
			{
				audio.Stop();
				audio.clip = null;
				Util.ClearMemory();
			}
		}

		public bool CanPlaySoundEffect()
		{
			return PlayerPrefs.GetInt("LuaFramework_SoundEffect", 1) == 1;
		}

		public void Play(AudioClip clip, Vector3 position)
		{
			if (CanPlaySoundEffect() && !(clip == null) && !(m_sfxVolume <= 0f))
			{
				if (sfxSource == null)
				{
					sfxSource = base.gameObject.AddComponent<AudioSource>();
					sfxSource.playOnAwake = false;
					sfxSource.loop = false;
					sfxSource.spatialBlend = 0f;
				}
				sfxSource.PlayOneShot(clip, m_sfxVolume);
			}
		}

		public void AddSoundInfo(int id, string name, string fullPath, float panLevel, float volume, float minDistance, float spread, bool isLoop, float delay, float fadeInTime, float fadeOutTime, int maxPlayingCount, int priority)
		{
			soundInfos[id] = new SoundInfo
			{
				id = id,
				name = name,
				fullPath = fullPath
			};
		}

		public void PlayBGMusic(int soundId)
		{
			if (!soundInfos.ContainsKey(soundId))
			{
				return;
			}
			SoundInfo soundInfo = soundInfos[soundId];
			if (audio == null)
			{
				audio = GetComponent<AudioSource>();
			}
			if (audio == null)
			{
				audio = base.gameObject.AddComponent<AudioSource>();
				audio.playOnAwake = false;
				audio.spatialBlend = 0f;
			}
			AudioClip audioClip = LoadClip(soundInfo.fullPath, soundInfo.name);
			if (!(audioClip == null))
			{
				audio.volume = m_bgmVolume;
				if (!(audio.clip == audioClip) || !audio.isPlaying)
				{
					audio.clip = audioClip;
					audio.loop = true;
					audio.Play();
				}
			}
		}

		public void PlaySoundEffect(int soundId)
		{
			if (soundInfos.ContainsKey(soundId))
			{
				SoundInfo soundInfo = soundInfos[soundId];
				AudioClip audioClip = LoadClip(soundInfo.fullPath, soundInfo.name);
				if (audioClip != null)
				{
					Play(audioClip, Vector3.zero);
				}
			}
		}

		public void SetBGAudioSourceVolume(float volume)
		{
			m_bgmVolume = Mathf.Clamp01(volume);
			if (audio != null)
			{
				audio.volume = m_bgmVolume;
			}
		}

		public void SetSFXVolume(float volume)
		{
			m_sfxVolume = Mathf.Clamp01(volume);
		}
	}
}

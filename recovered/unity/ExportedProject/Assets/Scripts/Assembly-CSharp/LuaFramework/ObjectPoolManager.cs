using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Events;

namespace LuaFramework
{
	public class ObjectPoolManager : Manager
	{
		private Transform m_PoolRootObject;

		private Dictionary<string, object> m_ObjectPools = new Dictionary<string, object>();

		private Dictionary<string, GameObjectPool> m_GameObjectPools = new Dictionary<string, GameObjectPool>();

		private Transform PoolRootObject
		{
			get
			{
				if (m_PoolRootObject == null)
				{
					GameObject gameObject = new GameObject("ObjectPool");
					gameObject.transform.SetParent(base.transform);
					gameObject.transform.localScale = Vector3.one;
					gameObject.transform.localPosition = Vector3.zero;
					m_PoolRootObject = gameObject.transform;
				}
				return m_PoolRootObject;
			}
		}

		public GameObjectPool CreatePool(string poolName, int initSize, int maxSize, GameObject prefab)
		{
			GameObjectPool gameObjectPool = new GameObjectPool(poolName, prefab, initSize, maxSize, PoolRootObject);
			m_GameObjectPools[poolName] = gameObjectPool;
			return gameObjectPool;
		}

		public GameObjectPool GetPool(string poolName)
		{
			if (m_GameObjectPools.ContainsKey(poolName))
			{
				return m_GameObjectPools[poolName];
			}
			return null;
		}

		public GameObject Get(string poolName)
		{
			GameObject gameObject = null;
			if (m_GameObjectPools.ContainsKey(poolName))
			{
				gameObject = m_GameObjectPools[poolName].NextAvailableObject();
				if (gameObject == null)
				{
					Debug.LogWarning("No object available in pool. Consider setting fixedSize to false.: " + poolName);
				}
			}
			else
			{
				Debug.LogError("Invalid pool name specified: " + poolName);
			}
			return gameObject;
		}

		public void Release(string poolName, GameObject go)
		{
			if (m_GameObjectPools.ContainsKey(poolName))
			{
				m_GameObjectPools[poolName].ReturnObjectToPool(poolName, go);
			}
			else
			{
				Debug.LogWarning("No pool available with name: " + poolName);
			}
		}

		public ObjectPool<T> CreatePool<T>(UnityAction<T> actionOnGet, UnityAction<T> actionOnRelease) where T : class
		{
			Type typeFromHandle = typeof(T);
			ObjectPool<T> objectPool = new ObjectPool<T>(actionOnGet, actionOnRelease);
			m_ObjectPools[typeFromHandle.Name] = objectPool;
			return objectPool;
		}

		public ObjectPool<T> GetPool<T>() where T : class
		{
			Type typeFromHandle = typeof(T);
			ObjectPool<T> result = null;
			if (m_ObjectPools.ContainsKey(typeFromHandle.Name))
			{
				result = m_ObjectPools[typeFromHandle.Name] as ObjectPool<T>;
			}
			return result;
		}

		public T Get<T>() where T : class
		{
			ObjectPool<T> pool = GetPool<T>();
			if (pool != null)
			{
				return pool.Get();
			}
			return null;
		}

		public void Release<T>(T obj) where T : class
		{
			GetPool<T>()?.Release(obj);
		}
	}
}

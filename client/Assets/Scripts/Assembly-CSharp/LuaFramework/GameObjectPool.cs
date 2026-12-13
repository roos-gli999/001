using System.Collections.Generic;
using UnityEngine;

namespace LuaFramework
{
	public class GameObjectPool
	{
		private int maxSize;

		private int poolSize;

		private string poolName;

		private Transform poolRoot;

		private GameObject poolObjectPrefab;

		private Stack<GameObject> availableObjStack = new Stack<GameObject>();

		public GameObjectPool(string poolName, GameObject poolObjectPrefab, int initCount, int maxSize, Transform pool)
		{
			this.poolName = poolName;
			poolSize = initCount;
			this.maxSize = maxSize;
			poolRoot = pool;
			this.poolObjectPrefab = poolObjectPrefab;
			for (int i = 0; i < initCount; i++)
			{
				AddObjectToPool(NewObjectInstance());
			}
		}

		private void AddObjectToPool(GameObject go)
		{
			if (!(go == null))
			{
				go.SetActive(value: false);
				availableObjStack.Push(go);
				go.transform.SetParent(poolRoot, worldPositionStays: false);
			}
		}

		private GameObject NewObjectInstance()
		{
			return Object.Instantiate(poolObjectPrefab);
		}

		public GameObject NextAvailableObject()
		{
			GameObject gameObject = null;
			if (availableObjStack.Count > 0)
			{
				gameObject = availableObjStack.Pop();
			}
			else
			{
				Debug.LogWarning("No object available & cannot grow pool: " + poolName);
			}
			if (gameObject != null)
			{
				gameObject.SetActive(value: true);
			}
			return gameObject;
		}

		public void ReturnObjectToPool(string pool, GameObject po)
		{
			if (poolName.Equals(pool))
			{
				AddObjectToPool(po);
			}
			else
			{
				Debug.LogError($"Trying to add object to incorrect pool {poolName} ");
			}
		}
	}
}

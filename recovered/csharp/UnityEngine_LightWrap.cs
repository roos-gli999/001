using System;
using LuaInterface;
using UnityEngine;
using UnityEngine.Rendering;

public class UnityEngine_LightWrap
{
	public static void Register(LuaState L)
	{
		L.BeginClass(typeof(Light), typeof(Behaviour));
		L.RegFunction("Reset", Reset);
		L.RegFunction("AddCommandBuffer", AddCommandBuffer);
		L.RegFunction("AddCommandBufferAsync", AddCommandBufferAsync);
		L.RegFunction("RemoveCommandBuffer", RemoveCommandBuffer);
		L.RegFunction("RemoveCommandBuffers", RemoveCommandBuffers);
		L.RegFunction("RemoveAllCommandBuffers", RemoveAllCommandBuffers);
		L.RegFunction("GetCommandBuffers", GetCommandBuffers);
		L.RegFunction("New", _CreateUnityEngine_Light);
		L.RegFunction("__eq", op_Equality);
		L.RegFunction("__tostring", ToLua.op_ToString);
		L.RegVar("type", get_type, set_type);
		L.RegVar("shape", get_shape, set_shape);
		L.RegVar("spotAngle", get_spotAngle, set_spotAngle);
		L.RegVar("innerSpotAngle", get_innerSpotAngle, set_innerSpotAngle);
		L.RegVar("color", get_color, set_color);
		L.RegVar("colorTemperature", get_colorTemperature, set_colorTemperature);
		L.RegVar("useColorTemperature", get_useColorTemperature, set_useColorTemperature);
		L.RegVar("intensity", get_intensity, set_intensity);
		L.RegVar("bounceIntensity", get_bounceIntensity, set_bounceIntensity);
		L.RegVar("useBoundingSphereOverride", get_useBoundingSphereOverride, set_useBoundingSphereOverride);
		L.RegVar("boundingSphereOverride", get_boundingSphereOverride, set_boundingSphereOverride);
		L.RegVar("useViewFrustumForShadowCasterCull", get_useViewFrustumForShadowCasterCull, set_useViewFrustumForShadowCasterCull);
		L.RegVar("shadowCustomResolution", get_shadowCustomResolution, set_shadowCustomResolution);
		L.RegVar("shadowBias", get_shadowBias, set_shadowBias);
		L.RegVar("shadowNormalBias", get_shadowNormalBias, set_shadowNormalBias);
		L.RegVar("shadowNearPlane", get_shadowNearPlane, set_shadowNearPlane);
		L.RegVar("useShadowMatrixOverride", get_useShadowMatrixOverride, set_useShadowMatrixOverride);
		L.RegVar("shadowMatrixOverride", get_shadowMatrixOverride, set_shadowMatrixOverride);
		L.RegVar("range", get_range, set_range);
		L.RegVar("flare", get_flare, set_flare);
		L.RegVar("bakingOutput", get_bakingOutput, set_bakingOutput);
		L.RegVar("cullingMask", get_cullingMask, set_cullingMask);
		L.RegVar("renderingLayerMask", get_renderingLayerMask, set_renderingLayerMask);
		L.RegVar("lightShadowCasterMode", get_lightShadowCasterMode, set_lightShadowCasterMode);
		L.RegVar("shadows", get_shadows, set_shadows);
		L.RegVar("shadowStrength", get_shadowStrength, set_shadowStrength);
		L.RegVar("shadowResolution", get_shadowResolution, set_shadowResolution);
		L.RegVar("layerShadowCullDistances", get_layerShadowCullDistances, set_layerShadowCullDistances);
		L.RegVar("cookieSize", get_cookieSize, set_cookieSize);
		L.RegVar("cookie", get_cookie, set_cookie);
		L.RegVar("renderMode", get_renderMode, set_renderMode);
		L.RegVar("commandBufferCount", get_commandBufferCount, null);
		L.EndClass();
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int _CreateUnityEngine_Light(IntPtr L)
	{
		try
		{
			if (LuaDLL.lua_gettop(L) == 0)
			{
				Light o = new Light();
				ToLua.PushSealed(L, o);
				return 1;
			}
			return LuaDLL.luaL_throw(L, "invalid arguments to ctor method: UnityEngine.Light.New");
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int Reset(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			((Light)ToLua.CheckObject(L, 1, typeof(Light))).Reset();
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddCommandBuffer(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 3:
			{
				Light obj2 = (Light)ToLua.CheckObject(L, 1, typeof(Light));
				LightEvent evt2 = (LightEvent)ToLua.CheckObject(L, 2, typeof(LightEvent));
				CommandBuffer buffer2 = (CommandBuffer)ToLua.CheckObject<CommandBuffer>(L, 3);
				obj2.AddCommandBuffer(evt2, buffer2);
				return 0;
			}
			case 4:
			{
				Light obj = (Light)ToLua.CheckObject(L, 1, typeof(Light));
				LightEvent evt = (LightEvent)ToLua.CheckObject(L, 2, typeof(LightEvent));
				CommandBuffer buffer = (CommandBuffer)ToLua.CheckObject<CommandBuffer>(L, 3);
				ShadowMapPass shadowPassMask = (ShadowMapPass)ToLua.CheckObject(L, 4, typeof(ShadowMapPass));
				obj.AddCommandBuffer(evt, buffer, shadowPassMask);
				return 0;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to method: UnityEngine.Light.AddCommandBuffer");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int AddCommandBufferAsync(IntPtr L)
	{
		try
		{
			switch (LuaDLL.lua_gettop(L))
			{
			case 4:
			{
				Light obj2 = (Light)ToLua.CheckObject(L, 1, typeof(Light));
				LightEvent evt2 = (LightEvent)ToLua.CheckObject(L, 2, typeof(LightEvent));
				CommandBuffer buffer2 = (CommandBuffer)ToLua.CheckObject<CommandBuffer>(L, 3);
				ComputeQueueType queueType2 = (ComputeQueueType)ToLua.CheckObject(L, 4, typeof(ComputeQueueType));
				obj2.AddCommandBufferAsync(evt2, buffer2, queueType2);
				return 0;
			}
			case 5:
			{
				Light obj = (Light)ToLua.CheckObject(L, 1, typeof(Light));
				LightEvent evt = (LightEvent)ToLua.CheckObject(L, 2, typeof(LightEvent));
				CommandBuffer buffer = (CommandBuffer)ToLua.CheckObject<CommandBuffer>(L, 3);
				ShadowMapPass shadowPassMask = (ShadowMapPass)ToLua.CheckObject(L, 4, typeof(ShadowMapPass));
				ComputeQueueType queueType = (ComputeQueueType)ToLua.CheckObject(L, 5, typeof(ComputeQueueType));
				obj.AddCommandBufferAsync(evt, buffer, shadowPassMask, queueType);
				return 0;
			}
			default:
				return LuaDLL.luaL_throw(L, "invalid arguments to method: UnityEngine.Light.AddCommandBufferAsync");
			}
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int RemoveCommandBuffer(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 3);
			Light obj = (Light)ToLua.CheckObject(L, 1, typeof(Light));
			LightEvent evt = (LightEvent)ToLua.CheckObject(L, 2, typeof(LightEvent));
			CommandBuffer buffer = (CommandBuffer)ToLua.CheckObject<CommandBuffer>(L, 3);
			obj.RemoveCommandBuffer(evt, buffer);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int RemoveCommandBuffers(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Light obj = (Light)ToLua.CheckObject(L, 1, typeof(Light));
			LightEvent evt = (LightEvent)ToLua.CheckObject(L, 2, typeof(LightEvent));
			obj.RemoveCommandBuffers(evt);
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int RemoveAllCommandBuffers(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 1);
			((Light)ToLua.CheckObject(L, 1, typeof(Light))).RemoveAllCommandBuffers();
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int GetCommandBuffers(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			Light obj = (Light)ToLua.CheckObject(L, 1, typeof(Light));
			LightEvent evt = (LightEvent)ToLua.CheckObject(L, 2, typeof(LightEvent));
			CommandBuffer[] commandBuffers = obj.GetCommandBuffers(evt);
			ToLua.Push(L, commandBuffers);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int op_Equality(IntPtr L)
	{
		try
		{
			ToLua.CheckArgsCount(L, 2);
			UnityEngine.Object obj = (UnityEngine.Object)ToLua.ToObject(L, 1);
			UnityEngine.Object obj2 = (UnityEngine.Object)ToLua.ToObject(L, 2);
			bool value = obj == obj2;
			LuaDLL.lua_pushboolean(L, value);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e);
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_type(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LightType type = ((Light)obj).type;
			ToLua.Push(L, type);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index type on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_shape(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LightShape shape = ((Light)obj).shape;
			ToLua.Push(L, shape);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shape on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_spotAngle(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float spotAngle = ((Light)obj).spotAngle;
			LuaDLL.lua_pushnumber(L, spotAngle);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index spotAngle on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_innerSpotAngle(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float innerSpotAngle = ((Light)obj).innerSpotAngle;
			LuaDLL.lua_pushnumber(L, innerSpotAngle);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index innerSpotAngle on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_color(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Color color = ((Light)obj).color;
			ToLua.Push(L, color);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index color on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_colorTemperature(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float colorTemperature = ((Light)obj).colorTemperature;
			LuaDLL.lua_pushnumber(L, colorTemperature);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index colorTemperature on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_useColorTemperature(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			bool useColorTemperature = ((Light)obj).useColorTemperature;
			LuaDLL.lua_pushboolean(L, useColorTemperature);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index useColorTemperature on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_intensity(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float intensity = ((Light)obj).intensity;
			LuaDLL.lua_pushnumber(L, intensity);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index intensity on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_bounceIntensity(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float bounceIntensity = ((Light)obj).bounceIntensity;
			LuaDLL.lua_pushnumber(L, bounceIntensity);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index bounceIntensity on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_useBoundingSphereOverride(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			bool useBoundingSphereOverride = ((Light)obj).useBoundingSphereOverride;
			LuaDLL.lua_pushboolean(L, useBoundingSphereOverride);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index useBoundingSphereOverride on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_boundingSphereOverride(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Vector4 boundingSphereOverride = ((Light)obj).boundingSphereOverride;
			ToLua.Push(L, boundingSphereOverride);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index boundingSphereOverride on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_useViewFrustumForShadowCasterCull(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			bool useViewFrustumForShadowCasterCull = ((Light)obj).useViewFrustumForShadowCasterCull;
			LuaDLL.lua_pushboolean(L, useViewFrustumForShadowCasterCull);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index useViewFrustumForShadowCasterCull on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_shadowCustomResolution(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			int shadowCustomResolution = ((Light)obj).shadowCustomResolution;
			LuaDLL.lua_pushinteger(L, shadowCustomResolution);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowCustomResolution on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_shadowBias(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float shadowBias = ((Light)obj).shadowBias;
			LuaDLL.lua_pushnumber(L, shadowBias);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowBias on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_shadowNormalBias(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float shadowNormalBias = ((Light)obj).shadowNormalBias;
			LuaDLL.lua_pushnumber(L, shadowNormalBias);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowNormalBias on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_shadowNearPlane(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float shadowNearPlane = ((Light)obj).shadowNearPlane;
			LuaDLL.lua_pushnumber(L, shadowNearPlane);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowNearPlane on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_useShadowMatrixOverride(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			bool useShadowMatrixOverride = ((Light)obj).useShadowMatrixOverride;
			LuaDLL.lua_pushboolean(L, useShadowMatrixOverride);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index useShadowMatrixOverride on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_shadowMatrixOverride(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Matrix4x4 shadowMatrixOverride = ((Light)obj).shadowMatrixOverride;
			ToLua.PushValue(L, shadowMatrixOverride);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowMatrixOverride on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_range(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float range = ((Light)obj).range;
			LuaDLL.lua_pushnumber(L, range);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index range on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_flare(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Flare flare = ((Light)obj).flare;
			ToLua.PushSealed(L, flare);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index flare on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_bakingOutput(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LightBakingOutput bakingOutput = ((Light)obj).bakingOutput;
			ToLua.PushValue(L, bakingOutput);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index bakingOutput on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_cullingMask(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			int cullingMask = ((Light)obj).cullingMask;
			LuaDLL.lua_pushinteger(L, cullingMask);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index cullingMask on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_renderingLayerMask(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			int renderingLayerMask = ((Light)obj).renderingLayerMask;
			LuaDLL.lua_pushinteger(L, renderingLayerMask);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index renderingLayerMask on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_lightShadowCasterMode(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LightShadowCasterMode lightShadowCasterMode = ((Light)obj).lightShadowCasterMode;
			ToLua.Push(L, lightShadowCasterMode);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index lightShadowCasterMode on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_shadows(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LightShadows shadows = ((Light)obj).shadows;
			ToLua.Push(L, shadows);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadows on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_shadowStrength(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float shadowStrength = ((Light)obj).shadowStrength;
			LuaDLL.lua_pushnumber(L, shadowStrength);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowStrength on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_shadowResolution(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LightShadowResolution shadowResolution = ((Light)obj).shadowResolution;
			ToLua.Push(L, shadowResolution);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowResolution on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_layerShadowCullDistances(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float[] layerShadowCullDistances = ((Light)obj).layerShadowCullDistances;
			ToLua.Push(L, layerShadowCullDistances);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index layerShadowCullDistances on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_cookieSize(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			float cookieSize = ((Light)obj).cookieSize;
			LuaDLL.lua_pushnumber(L, cookieSize);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index cookieSize on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_cookie(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Texture cookie = ((Light)obj).cookie;
			ToLua.Push(L, cookie);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index cookie on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_renderMode(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			LightRenderMode renderMode = ((Light)obj).renderMode;
			ToLua.Push(L, renderMode);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index renderMode on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int get_commandBufferCount(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			int commandBufferCount = ((Light)obj).commandBufferCount;
			LuaDLL.lua_pushinteger(L, commandBufferCount);
			return 1;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index commandBufferCount on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_type(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			LightType type = (LightType)ToLua.CheckObject(L, 2, typeof(LightType));
			obj2.type = type;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index type on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_shape(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			LightShape shape = (LightShape)ToLua.CheckObject(L, 2, typeof(LightShape));
			obj2.shape = shape;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shape on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_spotAngle(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float spotAngle = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.spotAngle = spotAngle;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index spotAngle on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_innerSpotAngle(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float innerSpotAngle = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.innerSpotAngle = innerSpotAngle;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index innerSpotAngle on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_color(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			Color color = ToLua.ToColor(L, 2);
			obj2.color = color;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index color on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_colorTemperature(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float colorTemperature = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.colorTemperature = colorTemperature;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index colorTemperature on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_useColorTemperature(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			bool useColorTemperature = LuaDLL.luaL_checkboolean(L, 2);
			obj2.useColorTemperature = useColorTemperature;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index useColorTemperature on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_intensity(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float intensity = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.intensity = intensity;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index intensity on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_bounceIntensity(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float bounceIntensity = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.bounceIntensity = bounceIntensity;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index bounceIntensity on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_useBoundingSphereOverride(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			bool useBoundingSphereOverride = LuaDLL.luaL_checkboolean(L, 2);
			obj2.useBoundingSphereOverride = useBoundingSphereOverride;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index useBoundingSphereOverride on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_boundingSphereOverride(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			Vector4 boundingSphereOverride = ToLua.ToVector4(L, 2);
			obj2.boundingSphereOverride = boundingSphereOverride;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index boundingSphereOverride on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_useViewFrustumForShadowCasterCull(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			bool useViewFrustumForShadowCasterCull = LuaDLL.luaL_checkboolean(L, 2);
			obj2.useViewFrustumForShadowCasterCull = useViewFrustumForShadowCasterCull;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index useViewFrustumForShadowCasterCull on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_shadowCustomResolution(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			int shadowCustomResolution = (int)LuaDLL.luaL_checknumber(L, 2);
			obj2.shadowCustomResolution = shadowCustomResolution;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowCustomResolution on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_shadowBias(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float shadowBias = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.shadowBias = shadowBias;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowBias on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_shadowNormalBias(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float shadowNormalBias = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.shadowNormalBias = shadowNormalBias;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowNormalBias on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_shadowNearPlane(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float shadowNearPlane = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.shadowNearPlane = shadowNearPlane;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowNearPlane on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_useShadowMatrixOverride(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			bool useShadowMatrixOverride = LuaDLL.luaL_checkboolean(L, 2);
			obj2.useShadowMatrixOverride = useShadowMatrixOverride;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index useShadowMatrixOverride on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_shadowMatrixOverride(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			Matrix4x4 shadowMatrixOverride = StackTraits<Matrix4x4>.Check(L, 2);
			obj2.shadowMatrixOverride = shadowMatrixOverride;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowMatrixOverride on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_range(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float range = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.range = range;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index range on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_flare(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			Flare flare = (Flare)ToLua.CheckObject(L, 2, typeof(Flare));
			obj2.flare = flare;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index flare on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_bakingOutput(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			LightBakingOutput bakingOutput = StackTraits<LightBakingOutput>.Check(L, 2);
			obj2.bakingOutput = bakingOutput;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index bakingOutput on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_cullingMask(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			int cullingMask = (int)LuaDLL.luaL_checknumber(L, 2);
			obj2.cullingMask = cullingMask;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index cullingMask on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_renderingLayerMask(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			int renderingLayerMask = (int)LuaDLL.luaL_checknumber(L, 2);
			obj2.renderingLayerMask = renderingLayerMask;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index renderingLayerMask on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_lightShadowCasterMode(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			LightShadowCasterMode lightShadowCasterMode = (LightShadowCasterMode)ToLua.CheckObject(L, 2, typeof(LightShadowCasterMode));
			obj2.lightShadowCasterMode = lightShadowCasterMode;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index lightShadowCasterMode on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_shadows(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			LightShadows shadows = (LightShadows)ToLua.CheckObject(L, 2, typeof(LightShadows));
			obj2.shadows = shadows;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadows on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_shadowStrength(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float shadowStrength = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.shadowStrength = shadowStrength;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowStrength on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_shadowResolution(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			LightShadowResolution shadowResolution = (LightShadowResolution)ToLua.CheckObject(L, 2, typeof(LightShadowResolution));
			obj2.shadowResolution = shadowResolution;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index shadowResolution on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_layerShadowCullDistances(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float[] layerShadowCullDistances = ToLua.CheckNumberArray<float>(L, 2);
			obj2.layerShadowCullDistances = layerShadowCullDistances;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index layerShadowCullDistances on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_cookieSize(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			float cookieSize = (float)LuaDLL.luaL_checknumber(L, 2);
			obj2.cookieSize = cookieSize;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index cookieSize on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_cookie(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			Texture cookie = (Texture)ToLua.CheckObject<Texture>(L, 2);
			obj2.cookie = cookie;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index cookie on a nil value");
		}
	}

	[MonoPInvokeCallback(typeof(LuaCSFunction))]
	private static int set_renderMode(IntPtr L)
	{
		object obj = null;
		try
		{
			obj = ToLua.ToObject(L, 1);
			Light obj2 = (Light)obj;
			LightRenderMode renderMode = (LightRenderMode)ToLua.CheckObject(L, 2, typeof(LightRenderMode));
			obj2.renderMode = renderMode;
			return 0;
		}
		catch (Exception e)
		{
			return LuaDLL.toluaL_exception(L, e, obj, "attempt to index renderMode on a nil value");
		}
	}
}

using System;
using System.Collections.Generic;
using LuaInterface;
using Sfs2X.Core;
using UnityEngine;
using UnityEngine.Events;
using UnityEngine.UI;

public class DelegateFactory
{
	public delegate Delegate DelegateCreate(LuaFunction func, LuaTable self, bool flag);

	private class System_Action_Event : LuaDelegate
	{
		public System_Action_Event(LuaFunction func)
			: base(func)
		{
		}

		public System_Action_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call()
		{
			func.Call();
		}

		public void CallWithSelf()
		{
			func.BeginPCall();
			func.Push(self);
			func.PCall();
			func.EndPCall();
		}
	}

	private class UnityEngine_Events_UnityAction_Event : LuaDelegate
	{
		public UnityEngine_Events_UnityAction_Event(LuaFunction func)
			: base(func)
		{
		}

		public UnityEngine_Events_UnityAction_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call()
		{
			func.Call();
		}

		public void CallWithSelf()
		{
			func.BeginPCall();
			func.Push(self);
			func.PCall();
			func.EndPCall();
		}
	}

	private class System_Predicate_int_Event : LuaDelegate
	{
		public System_Predicate_int_Event(LuaFunction func)
			: base(func)
		{
		}

		public System_Predicate_int_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public bool Call(int param0)
		{
			func.BeginPCall();
			func.Push(param0);
			func.PCall();
			bool result = func.CheckBoolean();
			func.EndPCall();
			return result;
		}

		public bool CallWithSelf(int param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.PCall();
			bool result = func.CheckBoolean();
			func.EndPCall();
			return result;
		}
	}

	private class System_Action_int_Event : LuaDelegate
	{
		public System_Action_int_Event(LuaFunction func)
			: base(func)
		{
		}

		public System_Action_int_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(int param0)
		{
			func.BeginPCall();
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(int param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class System_Comparison_int_Event : LuaDelegate
	{
		public System_Comparison_int_Event(LuaFunction func)
			: base(func)
		{
		}

		public System_Comparison_int_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public int Call(int param0, int param1)
		{
			func.BeginPCall();
			func.Push(param0);
			func.Push(param1);
			func.PCall();
			int result = (int)func.CheckNumber();
			func.EndPCall();
			return result;
		}

		public int CallWithSelf(int param0, int param1)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.Push(param1);
			func.PCall();
			int result = (int)func.CheckNumber();
			func.EndPCall();
			return result;
		}
	}

	private class System_Func_int_int_Event : LuaDelegate
	{
		public System_Func_int_int_Event(LuaFunction func)
			: base(func)
		{
		}

		public System_Func_int_int_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public int Call(int param0)
		{
			func.BeginPCall();
			func.Push(param0);
			func.PCall();
			int result = (int)func.CheckNumber();
			func.EndPCall();
			return result;
		}

		public int CallWithSelf(int param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.PCall();
			int result = (int)func.CheckNumber();
			func.EndPCall();
			return result;
		}
	}

	private class UIEventListener_VoidDelegate_Event : LuaDelegate
	{
		public UIEventListener_VoidDelegate_Event(LuaFunction func)
			: base(func)
		{
		}

		public UIEventListener_VoidDelegate_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(GameObject param0)
		{
			func.BeginPCall();
			func.PushSealed(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(GameObject param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.PushSealed(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class UnityEngine_Events_UnityAction_bool_Event : LuaDelegate
	{
		public UnityEngine_Events_UnityAction_bool_Event(LuaFunction func)
			: base(func)
		{
		}

		public UnityEngine_Events_UnityAction_bool_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(bool param0)
		{
			func.BeginPCall();
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(bool param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class UnityEngine_Events_UnityAction_float_Event : LuaDelegate
	{
		public UnityEngine_Events_UnityAction_float_Event(LuaFunction func)
			: base(func)
		{
		}

		public UnityEngine_Events_UnityAction_float_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(float param0)
		{
			func.BeginPCall();
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(float param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class UnityEngine_Events_UnityAction_string_Event : LuaDelegate
	{
		public UnityEngine_Events_UnityAction_string_Event(LuaFunction func)
			: base(func)
		{
		}

		public UnityEngine_Events_UnityAction_string_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(string param0)
		{
			func.BeginPCall();
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(string param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class UnityEngine_Events_UnityAction_UnityEngine_Vector2_Event : LuaDelegate
	{
		public UnityEngine_Events_UnityAction_UnityEngine_Vector2_Event(LuaFunction func)
			: base(func)
		{
		}

		public UnityEngine_Events_UnityAction_UnityEngine_Vector2_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(Vector2 param0)
		{
			func.BeginPCall();
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(Vector2 param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class UnityEngine_Camera_CameraCallback_Event : LuaDelegate
	{
		public UnityEngine_Camera_CameraCallback_Event(LuaFunction func)
			: base(func)
		{
		}

		public UnityEngine_Camera_CameraCallback_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(Camera param0)
		{
			func.BeginPCall();
			func.PushSealed(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(Camera param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.PushSealed(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class UnityEngine_AudioClip_PCMReaderCallback_Event : LuaDelegate
	{
		public UnityEngine_AudioClip_PCMReaderCallback_Event(LuaFunction func)
			: base(func)
		{
		}

		public UnityEngine_AudioClip_PCMReaderCallback_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(float[] param0)
		{
			func.BeginPCall();
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(float[] param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class UnityEngine_AudioClip_PCMSetPositionCallback_Event : LuaDelegate
	{
		public UnityEngine_AudioClip_PCMSetPositionCallback_Event(LuaFunction func)
			: base(func)
		{
		}

		public UnityEngine_AudioClip_PCMSetPositionCallback_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(int param0)
		{
			func.BeginPCall();
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(int param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class System_Action_UnityEngine_AsyncOperation_Event : LuaDelegate
	{
		public System_Action_UnityEngine_AsyncOperation_Event(LuaFunction func)
			: base(func)
		{
		}

		public System_Action_UnityEngine_AsyncOperation_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(AsyncOperation param0)
		{
			func.BeginPCall();
			func.PushObject(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(AsyncOperation param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.PushObject(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class UnityEngine_RectTransform_ReapplyDrivenProperties_Event : LuaDelegate
	{
		public UnityEngine_RectTransform_ReapplyDrivenProperties_Event(LuaFunction func)
			: base(func)
		{
		}

		public UnityEngine_RectTransform_ReapplyDrivenProperties_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(RectTransform param0)
		{
			func.BeginPCall();
			func.PushSealed(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(RectTransform param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.PushSealed(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class UnityEngine_UI_InputField_OnValidateInput_Event : LuaDelegate
	{
		public UnityEngine_UI_InputField_OnValidateInput_Event(LuaFunction func)
			: base(func)
		{
		}

		public UnityEngine_UI_InputField_OnValidateInput_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public char Call(string param0, int param1, char param2)
		{
			func.BeginPCall();
			func.Push(param0);
			func.Push(param1);
			func.Push(param2);
			func.PCall();
			ushort result = (ushort)func.CheckNumber();
			func.EndPCall();
			return (char)result;
		}

		public char CallWithSelf(string param0, int param1, char param2)
		{
			func.BeginPCall();
			func.Push(self);
			func.Push(param0);
			func.Push(param1);
			func.Push(param2);
			func.PCall();
			ushort result = (ushort)func.CheckNumber();
			func.EndPCall();
			return (char)result;
		}
	}

	private class System_Action_NotiData_Event : LuaDelegate
	{
		public System_Action_NotiData_Event(LuaFunction func)
			: base(func)
		{
		}

		public System_Action_NotiData_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(NotiData param0)
		{
			func.BeginPCall();
			func.PushObject(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(NotiData param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.PushObject(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	private class System_Action_Sfs2X_Core_BaseEvent_Event : LuaDelegate
	{
		public System_Action_Sfs2X_Core_BaseEvent_Event(LuaFunction func)
			: base(func)
		{
		}

		public System_Action_Sfs2X_Core_BaseEvent_Event(LuaFunction func, LuaTable self)
			: base(func, self)
		{
		}

		public void Call(BaseEvent param0)
		{
			func.BeginPCall();
			func.PushObject(param0);
			func.PCall();
			func.EndPCall();
		}

		public void CallWithSelf(BaseEvent param0)
		{
			func.BeginPCall();
			func.Push(self);
			func.PushObject(param0);
			func.PCall();
			func.EndPCall();
		}
	}

	public static Dictionary<Type, DelegateCreate> dict = new Dictionary<Type, DelegateCreate>();

	private static DelegateFactory factory = new DelegateFactory();

	public static void Init()
	{
		Register();
	}

	public static void Register()
	{
		dict.Clear();
		dict.Add(typeof(Action), factory.System_Action);
		dict.Add(typeof(UnityAction), factory.UnityEngine_Events_UnityAction);
		dict.Add(typeof(Predicate<int>), factory.System_Predicate_int);
		dict.Add(typeof(Action<int>), factory.System_Action_int);
		dict.Add(typeof(Comparison<int>), factory.System_Comparison_int);
		dict.Add(typeof(Func<int, int>), factory.System_Func_int_int);
		dict.Add(typeof(UIEventListener.VoidDelegate), factory.UIEventListener_VoidDelegate);
		dict.Add(typeof(UnityAction<bool>), factory.UnityEngine_Events_UnityAction_bool);
		dict.Add(typeof(UnityAction<float>), factory.UnityEngine_Events_UnityAction_float);
		dict.Add(typeof(UnityAction<string>), factory.UnityEngine_Events_UnityAction_string);
		dict.Add(typeof(UnityAction<Vector2>), factory.UnityEngine_Events_UnityAction_UnityEngine_Vector2);
		dict.Add(typeof(Camera.CameraCallback), factory.UnityEngine_Camera_CameraCallback);
		dict.Add(typeof(AudioClip.PCMReaderCallback), factory.UnityEngine_AudioClip_PCMReaderCallback);
		dict.Add(typeof(AudioClip.PCMSetPositionCallback), factory.UnityEngine_AudioClip_PCMSetPositionCallback);
		dict.Add(typeof(Action<AsyncOperation>), factory.System_Action_UnityEngine_AsyncOperation);
		dict.Add(typeof(RectTransform.ReapplyDrivenProperties), factory.UnityEngine_RectTransform_ReapplyDrivenProperties);
		dict.Add(typeof(InputField.OnValidateInput), factory.UnityEngine_UI_InputField_OnValidateInput);
		dict.Add(typeof(Action<NotiData>), factory.System_Action_NotiData);
		dict.Add(typeof(Action<BaseEvent>), factory.System_Action_Sfs2X_Core_BaseEvent);
		DelegateTraits<Action>.Init(factory.System_Action);
		DelegateTraits<UnityAction>.Init(factory.UnityEngine_Events_UnityAction);
		DelegateTraits<Predicate<int>>.Init(factory.System_Predicate_int);
		DelegateTraits<Action<int>>.Init(factory.System_Action_int);
		DelegateTraits<Comparison<int>>.Init(factory.System_Comparison_int);
		DelegateTraits<Func<int, int>>.Init(factory.System_Func_int_int);
		DelegateTraits<UIEventListener.VoidDelegate>.Init(factory.UIEventListener_VoidDelegate);
		DelegateTraits<UnityAction<bool>>.Init(factory.UnityEngine_Events_UnityAction_bool);
		DelegateTraits<UnityAction<float>>.Init(factory.UnityEngine_Events_UnityAction_float);
		DelegateTraits<UnityAction<string>>.Init(factory.UnityEngine_Events_UnityAction_string);
		DelegateTraits<UnityAction<Vector2>>.Init(factory.UnityEngine_Events_UnityAction_UnityEngine_Vector2);
		DelegateTraits<Camera.CameraCallback>.Init(factory.UnityEngine_Camera_CameraCallback);
		DelegateTraits<AudioClip.PCMReaderCallback>.Init(factory.UnityEngine_AudioClip_PCMReaderCallback);
		DelegateTraits<AudioClip.PCMSetPositionCallback>.Init(factory.UnityEngine_AudioClip_PCMSetPositionCallback);
		DelegateTraits<Action<AsyncOperation>>.Init(factory.System_Action_UnityEngine_AsyncOperation);
		DelegateTraits<RectTransform.ReapplyDrivenProperties>.Init(factory.UnityEngine_RectTransform_ReapplyDrivenProperties);
		DelegateTraits<InputField.OnValidateInput>.Init(factory.UnityEngine_UI_InputField_OnValidateInput);
		DelegateTraits<Action<NotiData>>.Init(factory.System_Action_NotiData);
		DelegateTraits<Action<BaseEvent>>.Init(factory.System_Action_Sfs2X_Core_BaseEvent);
		TypeTraits<Action>.Init(factory.Check_System_Action);
		TypeTraits<UnityAction>.Init(factory.Check_UnityEngine_Events_UnityAction);
		TypeTraits<Predicate<int>>.Init(factory.Check_System_Predicate_int);
		TypeTraits<Action<int>>.Init(factory.Check_System_Action_int);
		TypeTraits<Comparison<int>>.Init(factory.Check_System_Comparison_int);
		TypeTraits<Func<int, int>>.Init(factory.Check_System_Func_int_int);
		TypeTraits<UIEventListener.VoidDelegate>.Init(factory.Check_UIEventListener_VoidDelegate);
		TypeTraits<UnityAction<bool>>.Init(factory.Check_UnityEngine_Events_UnityAction_bool);
		TypeTraits<UnityAction<float>>.Init(factory.Check_UnityEngine_Events_UnityAction_float);
		TypeTraits<UnityAction<string>>.Init(factory.Check_UnityEngine_Events_UnityAction_string);
		TypeTraits<UnityAction<Vector2>>.Init(factory.Check_UnityEngine_Events_UnityAction_UnityEngine_Vector2);
		TypeTraits<Camera.CameraCallback>.Init(factory.Check_UnityEngine_Camera_CameraCallback);
		TypeTraits<AudioClip.PCMReaderCallback>.Init(factory.Check_UnityEngine_AudioClip_PCMReaderCallback);
		TypeTraits<AudioClip.PCMSetPositionCallback>.Init(factory.Check_UnityEngine_AudioClip_PCMSetPositionCallback);
		TypeTraits<Action<AsyncOperation>>.Init(factory.Check_System_Action_UnityEngine_AsyncOperation);
		TypeTraits<RectTransform.ReapplyDrivenProperties>.Init(factory.Check_UnityEngine_RectTransform_ReapplyDrivenProperties);
		TypeTraits<InputField.OnValidateInput>.Init(factory.Check_UnityEngine_UI_InputField_OnValidateInput);
		TypeTraits<Action<NotiData>>.Init(factory.Check_System_Action_NotiData);
		TypeTraits<Action<BaseEvent>>.Init(factory.Check_System_Action_Sfs2X_Core_BaseEvent);
		StackTraits<Action>.Push = factory.Push_System_Action;
		StackTraits<UnityAction>.Push = factory.Push_UnityEngine_Events_UnityAction;
		StackTraits<Predicate<int>>.Push = factory.Push_System_Predicate_int;
		StackTraits<Action<int>>.Push = factory.Push_System_Action_int;
		StackTraits<Comparison<int>>.Push = factory.Push_System_Comparison_int;
		StackTraits<Func<int, int>>.Push = factory.Push_System_Func_int_int;
		StackTraits<UIEventListener.VoidDelegate>.Push = factory.Push_UIEventListener_VoidDelegate;
		StackTraits<UnityAction<bool>>.Push = factory.Push_UnityEngine_Events_UnityAction_bool;
		StackTraits<UnityAction<float>>.Push = factory.Push_UnityEngine_Events_UnityAction_float;
		StackTraits<UnityAction<string>>.Push = factory.Push_UnityEngine_Events_UnityAction_string;
		StackTraits<UnityAction<Vector2>>.Push = factory.Push_UnityEngine_Events_UnityAction_UnityEngine_Vector2;
		StackTraits<Camera.CameraCallback>.Push = factory.Push_UnityEngine_Camera_CameraCallback;
		StackTraits<AudioClip.PCMReaderCallback>.Push = factory.Push_UnityEngine_AudioClip_PCMReaderCallback;
		StackTraits<AudioClip.PCMSetPositionCallback>.Push = factory.Push_UnityEngine_AudioClip_PCMSetPositionCallback;
		StackTraits<Action<AsyncOperation>>.Push = factory.Push_System_Action_UnityEngine_AsyncOperation;
		StackTraits<RectTransform.ReapplyDrivenProperties>.Push = factory.Push_UnityEngine_RectTransform_ReapplyDrivenProperties;
		StackTraits<InputField.OnValidateInput>.Push = factory.Push_UnityEngine_UI_InputField_OnValidateInput;
		StackTraits<Action<NotiData>>.Push = factory.Push_System_Action_NotiData;
		StackTraits<Action<BaseEvent>>.Push = factory.Push_System_Action_Sfs2X_Core_BaseEvent;
	}

	public static Delegate CreateDelegate(Type t, LuaFunction func = null)
	{
		DelegateCreate value = null;
		if (!dict.TryGetValue(t, out value))
		{
			throw new LuaException($"Delegate {LuaMisc.GetTypeName(t)} not register");
		}
		if (func != null)
		{
			LuaState luaState = func.GetLuaState();
			LuaDelegate luaDelegate = luaState.GetLuaDelegate(func);
			if (luaDelegate != null)
			{
				return Delegate.CreateDelegate(t, luaDelegate, luaDelegate.method);
			}
			Delegate obj = value(func, null, flag: false);
			luaDelegate = obj.Target as LuaDelegate;
			luaState.AddLuaDelegate(luaDelegate, func);
			return obj;
		}
		return value(null, null, flag: false);
	}

	public static Delegate CreateDelegate(Type t, LuaFunction func, LuaTable self)
	{
		DelegateCreate value = null;
		if (!dict.TryGetValue(t, out value))
		{
			throw new LuaException($"Delegate {LuaMisc.GetTypeName(t)} not register");
		}
		if (func != null)
		{
			LuaState luaState = func.GetLuaState();
			LuaDelegate luaDelegate = luaState.GetLuaDelegate(func, self);
			if (luaDelegate != null)
			{
				return Delegate.CreateDelegate(t, luaDelegate, luaDelegate.method);
			}
			Delegate obj = value(func, self, flag: true);
			luaDelegate = obj.Target as LuaDelegate;
			luaState.AddLuaDelegate(luaDelegate, func, self);
			return obj;
		}
		return value(null, null, flag: true);
	}

	public static Delegate RemoveDelegate(Delegate obj, LuaFunction func)
	{
		LuaState luaState = func.GetLuaState();
		Delegate[] invocationList = obj.GetInvocationList();
		for (int i = 0; i < invocationList.Length; i++)
		{
			LuaDelegate luaDelegate = invocationList[i].Target as LuaDelegate;
			if (luaDelegate != null && luaDelegate.func == func)
			{
				obj = Delegate.Remove(obj, invocationList[i]);
				luaState.DelayDispose(luaDelegate.func);
				break;
			}
		}
		return obj;
	}

	public static Delegate RemoveDelegate(Delegate obj, Delegate dg)
	{
		LuaDelegate luaDelegate = dg.Target as LuaDelegate;
		if (luaDelegate == null)
		{
			obj = Delegate.Remove(obj, dg);
			return obj;
		}
		LuaState luaState = luaDelegate.func.GetLuaState();
		Delegate[] invocationList = obj.GetInvocationList();
		for (int i = 0; i < invocationList.Length; i++)
		{
			LuaDelegate luaDelegate2 = invocationList[i].Target as LuaDelegate;
			if (luaDelegate2 != null && luaDelegate2 == luaDelegate)
			{
				obj = Delegate.Remove(obj, invocationList[i]);
				luaState.DelayDispose(luaDelegate2.func);
				luaState.DelayDispose(luaDelegate2.self);
				break;
			}
		}
		return obj;
	}

	public Action System_Action(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return () =>
			{
			};
		}
		if (!flag)
		{
			System_Action_Event system_Action_Event = new System_Action_Event(func);
			Action action = system_Action_Event.Call;
			system_Action_Event.method = action.Method;
			return action;
		}
		System_Action_Event system_Action_Event2 = new System_Action_Event(func, self);
		Action action2 = system_Action_Event2.CallWithSelf;
		system_Action_Event2.method = action2.Method;
		return action2;
	}

	private bool Check_System_Action(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(Action), L, pos);
	}

	private void Push_System_Action(IntPtr L, Action o)
	{
		ToLua.Push(L, o);
	}

	public UnityAction UnityEngine_Events_UnityAction(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return () =>
			{
			};
		}
		if (!flag)
		{
			UnityEngine_Events_UnityAction_Event unityEngine_Events_UnityAction_Event = new UnityEngine_Events_UnityAction_Event(func);
			UnityAction unityAction = unityEngine_Events_UnityAction_Event.Call;
			unityEngine_Events_UnityAction_Event.method = unityAction.Method;
			return unityAction;
		}
		UnityEngine_Events_UnityAction_Event unityEngine_Events_UnityAction_Event2 = new UnityEngine_Events_UnityAction_Event(func, self);
		UnityAction unityAction2 = unityEngine_Events_UnityAction_Event2.CallWithSelf;
		unityEngine_Events_UnityAction_Event2.method = unityAction2.Method;
		return unityAction2;
	}

	private bool Check_UnityEngine_Events_UnityAction(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(UnityAction), L, pos);
	}

	private void Push_UnityEngine_Events_UnityAction(IntPtr L, UnityAction o)
	{
		ToLua.Push(L, o);
	}

	public Predicate<int> System_Predicate_int(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (int param0) => false;
		}
		if (!flag)
		{
			System_Predicate_int_Event system_Predicate_int_Event = new System_Predicate_int_Event(func);
			Predicate<int> predicate = system_Predicate_int_Event.Call;
			system_Predicate_int_Event.method = predicate.Method;
			return predicate;
		}
		System_Predicate_int_Event system_Predicate_int_Event2 = new System_Predicate_int_Event(func, self);
		Predicate<int> predicate2 = system_Predicate_int_Event2.CallWithSelf;
		system_Predicate_int_Event2.method = predicate2.Method;
		return predicate2;
	}

	private bool Check_System_Predicate_int(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(Predicate<int>), L, pos);
	}

	private void Push_System_Predicate_int(IntPtr L, Predicate<int> o)
	{
		ToLua.Push(L, o);
	}

	public Action<int> System_Action_int(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (int param0) =>
			{
			};
		}
		if (!flag)
		{
			System_Action_int_Event system_Action_int_Event = new System_Action_int_Event(func);
			Action<int> action = system_Action_int_Event.Call;
			system_Action_int_Event.method = action.Method;
			return action;
		}
		System_Action_int_Event system_Action_int_Event2 = new System_Action_int_Event(func, self);
		Action<int> action2 = system_Action_int_Event2.CallWithSelf;
		system_Action_int_Event2.method = action2.Method;
		return action2;
	}

	private bool Check_System_Action_int(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(Action<int>), L, pos);
	}

	private void Push_System_Action_int(IntPtr L, Action<int> o)
	{
		ToLua.Push(L, o);
	}

	public Comparison<int> System_Comparison_int(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (int param0, int param1) => 0;
		}
		if (!flag)
		{
			System_Comparison_int_Event system_Comparison_int_Event = new System_Comparison_int_Event(func);
			Comparison<int> comparison = system_Comparison_int_Event.Call;
			system_Comparison_int_Event.method = comparison.Method;
			return comparison;
		}
		System_Comparison_int_Event system_Comparison_int_Event2 = new System_Comparison_int_Event(func, self);
		Comparison<int> comparison2 = system_Comparison_int_Event2.CallWithSelf;
		system_Comparison_int_Event2.method = comparison2.Method;
		return comparison2;
	}

	private bool Check_System_Comparison_int(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(Comparison<int>), L, pos);
	}

	private void Push_System_Comparison_int(IntPtr L, Comparison<int> o)
	{
		ToLua.Push(L, o);
	}

	public Func<int, int> System_Func_int_int(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (int param0) => 0;
		}
		if (!flag)
		{
			System_Func_int_int_Event system_Func_int_int_Event = new System_Func_int_int_Event(func);
			Func<int, int> func2 = system_Func_int_int_Event.Call;
			system_Func_int_int_Event.method = func2.Method;
			return func2;
		}
		System_Func_int_int_Event system_Func_int_int_Event2 = new System_Func_int_int_Event(func, self);
		Func<int, int> func3 = system_Func_int_int_Event2.CallWithSelf;
		system_Func_int_int_Event2.method = func3.Method;
		return func3;
	}

	private bool Check_System_Func_int_int(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(Func<int, int>), L, pos);
	}

	private void Push_System_Func_int_int(IntPtr L, Func<int, int> o)
	{
		ToLua.Push(L, o);
	}

	public UIEventListener.VoidDelegate UIEventListener_VoidDelegate(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (GameObject param0) =>
			{
			};
		}
		if (!flag)
		{
			UIEventListener_VoidDelegate_Event uIEventListener_VoidDelegate_Event = new UIEventListener_VoidDelegate_Event(func);
			UIEventListener.VoidDelegate voidDelegate = uIEventListener_VoidDelegate_Event.Call;
			uIEventListener_VoidDelegate_Event.method = voidDelegate.Method;
			return voidDelegate;
		}
		UIEventListener_VoidDelegate_Event uIEventListener_VoidDelegate_Event2 = new UIEventListener_VoidDelegate_Event(func, self);
		UIEventListener.VoidDelegate voidDelegate2 = uIEventListener_VoidDelegate_Event2.CallWithSelf;
		uIEventListener_VoidDelegate_Event2.method = voidDelegate2.Method;
		return voidDelegate2;
	}

	private bool Check_UIEventListener_VoidDelegate(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(UIEventListener.VoidDelegate), L, pos);
	}

	private void Push_UIEventListener_VoidDelegate(IntPtr L, UIEventListener.VoidDelegate o)
	{
		ToLua.Push(L, o);
	}

	public UnityAction<bool> UnityEngine_Events_UnityAction_bool(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (bool param0) =>
			{
			};
		}
		if (!flag)
		{
			UnityEngine_Events_UnityAction_bool_Event unityEngine_Events_UnityAction_bool_Event = new UnityEngine_Events_UnityAction_bool_Event(func);
			UnityAction<bool> unityAction = unityEngine_Events_UnityAction_bool_Event.Call;
			unityEngine_Events_UnityAction_bool_Event.method = unityAction.Method;
			return unityAction;
		}
		UnityEngine_Events_UnityAction_bool_Event unityEngine_Events_UnityAction_bool_Event2 = new UnityEngine_Events_UnityAction_bool_Event(func, self);
		UnityAction<bool> unityAction2 = unityEngine_Events_UnityAction_bool_Event2.CallWithSelf;
		unityEngine_Events_UnityAction_bool_Event2.method = unityAction2.Method;
		return unityAction2;
	}

	private bool Check_UnityEngine_Events_UnityAction_bool(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(UnityAction<bool>), L, pos);
	}

	private void Push_UnityEngine_Events_UnityAction_bool(IntPtr L, UnityAction<bool> o)
	{
		ToLua.Push(L, o);
	}

	public UnityAction<float> UnityEngine_Events_UnityAction_float(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (float param0) =>
			{
			};
		}
		if (!flag)
		{
			UnityEngine_Events_UnityAction_float_Event unityEngine_Events_UnityAction_float_Event = new UnityEngine_Events_UnityAction_float_Event(func);
			UnityAction<float> unityAction = unityEngine_Events_UnityAction_float_Event.Call;
			unityEngine_Events_UnityAction_float_Event.method = unityAction.Method;
			return unityAction;
		}
		UnityEngine_Events_UnityAction_float_Event unityEngine_Events_UnityAction_float_Event2 = new UnityEngine_Events_UnityAction_float_Event(func, self);
		UnityAction<float> unityAction2 = unityEngine_Events_UnityAction_float_Event2.CallWithSelf;
		unityEngine_Events_UnityAction_float_Event2.method = unityAction2.Method;
		return unityAction2;
	}

	private bool Check_UnityEngine_Events_UnityAction_float(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(UnityAction<float>), L, pos);
	}

	private void Push_UnityEngine_Events_UnityAction_float(IntPtr L, UnityAction<float> o)
	{
		ToLua.Push(L, o);
	}

	public UnityAction<string> UnityEngine_Events_UnityAction_string(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (string param0) =>
			{
			};
		}
		if (!flag)
		{
			UnityEngine_Events_UnityAction_string_Event unityEngine_Events_UnityAction_string_Event = new UnityEngine_Events_UnityAction_string_Event(func);
			UnityAction<string> unityAction = unityEngine_Events_UnityAction_string_Event.Call;
			unityEngine_Events_UnityAction_string_Event.method = unityAction.Method;
			return unityAction;
		}
		UnityEngine_Events_UnityAction_string_Event unityEngine_Events_UnityAction_string_Event2 = new UnityEngine_Events_UnityAction_string_Event(func, self);
		UnityAction<string> unityAction2 = unityEngine_Events_UnityAction_string_Event2.CallWithSelf;
		unityEngine_Events_UnityAction_string_Event2.method = unityAction2.Method;
		return unityAction2;
	}

	private bool Check_UnityEngine_Events_UnityAction_string(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(UnityAction<string>), L, pos);
	}

	private void Push_UnityEngine_Events_UnityAction_string(IntPtr L, UnityAction<string> o)
	{
		ToLua.Push(L, o);
	}

	public UnityAction<Vector2> UnityEngine_Events_UnityAction_UnityEngine_Vector2(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (Vector2 param0) =>
			{
			};
		}
		if (!flag)
		{
			UnityEngine_Events_UnityAction_UnityEngine_Vector2_Event unityEngine_Events_UnityAction_UnityEngine_Vector2_Event = new UnityEngine_Events_UnityAction_UnityEngine_Vector2_Event(func);
			UnityAction<Vector2> unityAction = unityEngine_Events_UnityAction_UnityEngine_Vector2_Event.Call;
			unityEngine_Events_UnityAction_UnityEngine_Vector2_Event.method = unityAction.Method;
			return unityAction;
		}
		UnityEngine_Events_UnityAction_UnityEngine_Vector2_Event unityEngine_Events_UnityAction_UnityEngine_Vector2_Event2 = new UnityEngine_Events_UnityAction_UnityEngine_Vector2_Event(func, self);
		UnityAction<Vector2> unityAction2 = unityEngine_Events_UnityAction_UnityEngine_Vector2_Event2.CallWithSelf;
		unityEngine_Events_UnityAction_UnityEngine_Vector2_Event2.method = unityAction2.Method;
		return unityAction2;
	}

	private bool Check_UnityEngine_Events_UnityAction_UnityEngine_Vector2(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(UnityAction<Vector2>), L, pos);
	}

	private void Push_UnityEngine_Events_UnityAction_UnityEngine_Vector2(IntPtr L, UnityAction<Vector2> o)
	{
		ToLua.Push(L, o);
	}

	public Camera.CameraCallback UnityEngine_Camera_CameraCallback(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (Camera param0) =>
			{
			};
		}
		if (!flag)
		{
			UnityEngine_Camera_CameraCallback_Event unityEngine_Camera_CameraCallback_Event = new UnityEngine_Camera_CameraCallback_Event(func);
			Camera.CameraCallback cameraCallback = unityEngine_Camera_CameraCallback_Event.Call;
			unityEngine_Camera_CameraCallback_Event.method = cameraCallback.Method;
			return cameraCallback;
		}
		UnityEngine_Camera_CameraCallback_Event unityEngine_Camera_CameraCallback_Event2 = new UnityEngine_Camera_CameraCallback_Event(func, self);
		Camera.CameraCallback cameraCallback2 = unityEngine_Camera_CameraCallback_Event2.CallWithSelf;
		unityEngine_Camera_CameraCallback_Event2.method = cameraCallback2.Method;
		return cameraCallback2;
	}

	private bool Check_UnityEngine_Camera_CameraCallback(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(Camera.CameraCallback), L, pos);
	}

	private void Push_UnityEngine_Camera_CameraCallback(IntPtr L, Camera.CameraCallback o)
	{
		ToLua.Push(L, o);
	}

	public AudioClip.PCMReaderCallback UnityEngine_AudioClip_PCMReaderCallback(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (float[] param0) =>
			{
			};
		}
		if (!flag)
		{
			UnityEngine_AudioClip_PCMReaderCallback_Event unityEngine_AudioClip_PCMReaderCallback_Event = new UnityEngine_AudioClip_PCMReaderCallback_Event(func);
			AudioClip.PCMReaderCallback pCMReaderCallback = unityEngine_AudioClip_PCMReaderCallback_Event.Call;
			unityEngine_AudioClip_PCMReaderCallback_Event.method = pCMReaderCallback.Method;
			return pCMReaderCallback;
		}
		UnityEngine_AudioClip_PCMReaderCallback_Event unityEngine_AudioClip_PCMReaderCallback_Event2 = new UnityEngine_AudioClip_PCMReaderCallback_Event(func, self);
		AudioClip.PCMReaderCallback pCMReaderCallback2 = unityEngine_AudioClip_PCMReaderCallback_Event2.CallWithSelf;
		unityEngine_AudioClip_PCMReaderCallback_Event2.method = pCMReaderCallback2.Method;
		return pCMReaderCallback2;
	}

	private bool Check_UnityEngine_AudioClip_PCMReaderCallback(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(AudioClip.PCMReaderCallback), L, pos);
	}

	private void Push_UnityEngine_AudioClip_PCMReaderCallback(IntPtr L, AudioClip.PCMReaderCallback o)
	{
		ToLua.Push(L, o);
	}

	public AudioClip.PCMSetPositionCallback UnityEngine_AudioClip_PCMSetPositionCallback(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (int param0) =>
			{
			};
		}
		if (!flag)
		{
			UnityEngine_AudioClip_PCMSetPositionCallback_Event unityEngine_AudioClip_PCMSetPositionCallback_Event = new UnityEngine_AudioClip_PCMSetPositionCallback_Event(func);
			AudioClip.PCMSetPositionCallback pCMSetPositionCallback = unityEngine_AudioClip_PCMSetPositionCallback_Event.Call;
			unityEngine_AudioClip_PCMSetPositionCallback_Event.method = pCMSetPositionCallback.Method;
			return pCMSetPositionCallback;
		}
		UnityEngine_AudioClip_PCMSetPositionCallback_Event unityEngine_AudioClip_PCMSetPositionCallback_Event2 = new UnityEngine_AudioClip_PCMSetPositionCallback_Event(func, self);
		AudioClip.PCMSetPositionCallback pCMSetPositionCallback2 = unityEngine_AudioClip_PCMSetPositionCallback_Event2.CallWithSelf;
		unityEngine_AudioClip_PCMSetPositionCallback_Event2.method = pCMSetPositionCallback2.Method;
		return pCMSetPositionCallback2;
	}

	private bool Check_UnityEngine_AudioClip_PCMSetPositionCallback(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(AudioClip.PCMSetPositionCallback), L, pos);
	}

	private void Push_UnityEngine_AudioClip_PCMSetPositionCallback(IntPtr L, AudioClip.PCMSetPositionCallback o)
	{
		ToLua.Push(L, o);
	}

	public Action<AsyncOperation> System_Action_UnityEngine_AsyncOperation(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (AsyncOperation param0) =>
			{
			};
		}
		if (!flag)
		{
			System_Action_UnityEngine_AsyncOperation_Event system_Action_UnityEngine_AsyncOperation_Event = new System_Action_UnityEngine_AsyncOperation_Event(func);
			Action<AsyncOperation> action = system_Action_UnityEngine_AsyncOperation_Event.Call;
			system_Action_UnityEngine_AsyncOperation_Event.method = action.Method;
			return action;
		}
		System_Action_UnityEngine_AsyncOperation_Event system_Action_UnityEngine_AsyncOperation_Event2 = new System_Action_UnityEngine_AsyncOperation_Event(func, self);
		Action<AsyncOperation> action2 = system_Action_UnityEngine_AsyncOperation_Event2.CallWithSelf;
		system_Action_UnityEngine_AsyncOperation_Event2.method = action2.Method;
		return action2;
	}

	private bool Check_System_Action_UnityEngine_AsyncOperation(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(Action<AsyncOperation>), L, pos);
	}

	private void Push_System_Action_UnityEngine_AsyncOperation(IntPtr L, Action<AsyncOperation> o)
	{
		ToLua.Push(L, o);
	}

	public RectTransform.ReapplyDrivenProperties UnityEngine_RectTransform_ReapplyDrivenProperties(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (RectTransform param0) =>
			{
			};
		}
		if (!flag)
		{
			UnityEngine_RectTransform_ReapplyDrivenProperties_Event unityEngine_RectTransform_ReapplyDrivenProperties_Event = new UnityEngine_RectTransform_ReapplyDrivenProperties_Event(func);
			RectTransform.ReapplyDrivenProperties reapplyDrivenProperties = unityEngine_RectTransform_ReapplyDrivenProperties_Event.Call;
			unityEngine_RectTransform_ReapplyDrivenProperties_Event.method = reapplyDrivenProperties.Method;
			return reapplyDrivenProperties;
		}
		UnityEngine_RectTransform_ReapplyDrivenProperties_Event unityEngine_RectTransform_ReapplyDrivenProperties_Event2 = new UnityEngine_RectTransform_ReapplyDrivenProperties_Event(func, self);
		RectTransform.ReapplyDrivenProperties reapplyDrivenProperties2 = unityEngine_RectTransform_ReapplyDrivenProperties_Event2.CallWithSelf;
		unityEngine_RectTransform_ReapplyDrivenProperties_Event2.method = reapplyDrivenProperties2.Method;
		return reapplyDrivenProperties2;
	}

	private bool Check_UnityEngine_RectTransform_ReapplyDrivenProperties(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(RectTransform.ReapplyDrivenProperties), L, pos);
	}

	private void Push_UnityEngine_RectTransform_ReapplyDrivenProperties(IntPtr L, RectTransform.ReapplyDrivenProperties o)
	{
		ToLua.Push(L, o);
	}

	public InputField.OnValidateInput UnityEngine_UI_InputField_OnValidateInput(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (string param0, int param1, char param2) => '\0';
		}
		if (!flag)
		{
			UnityEngine_UI_InputField_OnValidateInput_Event unityEngine_UI_InputField_OnValidateInput_Event = new UnityEngine_UI_InputField_OnValidateInput_Event(func);
			InputField.OnValidateInput onValidateInput = unityEngine_UI_InputField_OnValidateInput_Event.Call;
			unityEngine_UI_InputField_OnValidateInput_Event.method = onValidateInput.Method;
			return onValidateInput;
		}
		UnityEngine_UI_InputField_OnValidateInput_Event unityEngine_UI_InputField_OnValidateInput_Event2 = new UnityEngine_UI_InputField_OnValidateInput_Event(func, self);
		InputField.OnValidateInput onValidateInput2 = unityEngine_UI_InputField_OnValidateInput_Event2.CallWithSelf;
		unityEngine_UI_InputField_OnValidateInput_Event2.method = onValidateInput2.Method;
		return onValidateInput2;
	}

	private bool Check_UnityEngine_UI_InputField_OnValidateInput(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(InputField.OnValidateInput), L, pos);
	}

	private void Push_UnityEngine_UI_InputField_OnValidateInput(IntPtr L, InputField.OnValidateInput o)
	{
		ToLua.Push(L, o);
	}

	public Action<NotiData> System_Action_NotiData(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (NotiData param0) =>
			{
			};
		}
		if (!flag)
		{
			System_Action_NotiData_Event system_Action_NotiData_Event = new System_Action_NotiData_Event(func);
			Action<NotiData> action = system_Action_NotiData_Event.Call;
			system_Action_NotiData_Event.method = action.Method;
			return action;
		}
		System_Action_NotiData_Event system_Action_NotiData_Event2 = new System_Action_NotiData_Event(func, self);
		Action<NotiData> action2 = system_Action_NotiData_Event2.CallWithSelf;
		system_Action_NotiData_Event2.method = action2.Method;
		return action2;
	}

	private bool Check_System_Action_NotiData(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(Action<NotiData>), L, pos);
	}

	private void Push_System_Action_NotiData(IntPtr L, Action<NotiData> o)
	{
		ToLua.Push(L, o);
	}

	public Action<BaseEvent> System_Action_Sfs2X_Core_BaseEvent(LuaFunction func, LuaTable self, bool flag)
	{
		if (func == null)
		{
			return (BaseEvent param0) =>
			{
			};
		}
		if (!flag)
		{
			System_Action_Sfs2X_Core_BaseEvent_Event system_Action_Sfs2X_Core_BaseEvent_Event = new System_Action_Sfs2X_Core_BaseEvent_Event(func);
			Action<BaseEvent> action = system_Action_Sfs2X_Core_BaseEvent_Event.Call;
			system_Action_Sfs2X_Core_BaseEvent_Event.method = action.Method;
			return action;
		}
		System_Action_Sfs2X_Core_BaseEvent_Event system_Action_Sfs2X_Core_BaseEvent_Event2 = new System_Action_Sfs2X_Core_BaseEvent_Event(func, self);
		Action<BaseEvent> action2 = system_Action_Sfs2X_Core_BaseEvent_Event2.CallWithSelf;
		system_Action_Sfs2X_Core_BaseEvent_Event2.method = action2.Method;
		return action2;
	}

	private bool Check_System_Action_Sfs2X_Core_BaseEvent(IntPtr L, int pos)
	{
		return TypeChecker.CheckDelegateType(typeof(Action<BaseEvent>), L, pos);
	}

	private void Push_System_Action_Sfs2X_Core_BaseEvent(IntPtr L, Action<BaseEvent> o)
	{
		ToLua.Push(L, o);
	}
}

using UnityEngine;
using UnityEngine.EventSystems;

public class UIEventListener : MonoBehaviour, IPointerClickHandler, IEventSystemHandler, IPointerDownHandler, IPointerUpHandler, IPointerEnterHandler, IPointerExitHandler, IDragHandler, IBeginDragHandler, IEndDragHandler
{
	public delegate void VoidDelegate(GameObject go);

	public VoidDelegate onClick;

	public VoidDelegate onDown;

	public VoidDelegate onUp;

	public VoidDelegate onEnter;

	public VoidDelegate onExit;

	public VoidDelegate onDrag;

	public VoidDelegate onDragBegin;

	public VoidDelegate onDragEnd;

	public static UIEventListener Get(GameObject go)
	{
		UIEventListener uIEventListener = go.GetComponent<UIEventListener>();
		if (uIEventListener == null)
		{
			uIEventListener = go.AddComponent<UIEventListener>();
		}
		return uIEventListener;
	}

	public void OnPointerClick(PointerEventData eventData)
	{
		if (onClick != null)
		{
			onClick(base.gameObject);
		}
	}

	public void OnPointerDown(PointerEventData eventData)
	{
		if (onDown != null)
		{
			onDown(base.gameObject);
		}
	}

	public void OnPointerUp(PointerEventData eventData)
	{
		if (onUp != null)
		{
			onUp(base.gameObject);
		}
	}

	public void OnPointerEnter(PointerEventData eventData)
	{
		if (onEnter != null)
		{
			onEnter(base.gameObject);
		}
	}

	public void OnPointerExit(PointerEventData eventData)
	{
		if (onExit != null)
		{
			onExit(base.gameObject);
		}
	}

	public void OnDrag(PointerEventData eventData)
	{
		if (onDrag != null)
		{
			onDrag(base.gameObject);
		}
	}

	public void OnBeginDrag(PointerEventData eventData)
	{
		if (onDragBegin != null)
		{
			onDragBegin(base.gameObject);
		}
	}

	public void OnEndDrag(PointerEventData eventData)
	{
		if (onDragEnd != null)
		{
			onDragEnd(base.gameObject);
		}
	}
}

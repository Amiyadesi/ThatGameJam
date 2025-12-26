class_name SliderPhysicsComponent
extends WindowComponent

## 滑块物理组件
## 自动查找窗口中的滑块管理器并转发嵌入/取消嵌入事件

var slider_manager: Node = null

func _on_window_ready() -> void:
	# 查找窗口中的滑块管理器
	slider_manager = window.find_child("SliderPhysicsManager", true, false)
	
	if slider_manager:
		DebugHelper.log("SliderPhysicsComponent: Found slider manager in window '%s'" % window.title)
	else:
		DebugHelper.warning("SliderPhysicsComponent: No slider manager found in window '%s'" % window.title)

func on_window_embedded() -> void:
	if slider_manager and is_instance_valid(slider_manager):
		if slider_manager.has_method("on_embed"):
			slider_manager.on_embed()
			DebugHelper.log("SliderPhysicsComponent: Notified slider manager of embed")

func on_window_unembedded() -> void:
	if slider_manager and is_instance_valid(slider_manager):
		if slider_manager.has_method("on_unembed"):
			slider_manager.on_unembed()
			DebugHelper.log("SliderPhysicsComponent: Notified slider manager of unembed")

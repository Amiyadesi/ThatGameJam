extends Control

const FileScene := preload("uid://cetftgsyjefxx")
const FolderScene := preload("uid://3iuq1ssjsmu3")

var _state: ExplorerState
var selected_items: Array[ExplorerState.DeletedItem] = []

@onready var _restore_btn: Button = %RecoverBtn
@onready var _empty_btn: Button = %EmptyBtn
@onready var _confirm: ConfirmationDialog = %Confirm
@onready var _item_container: HFlowContainer = $HFlowContainer

func _ready() -> void:
	_state = get_tree().get_first_node_in_group("explorer_state")
	if _state == null:
		print("[RecycleBin] ExplorerState not found")
		return
	
	# 连接按钮信号
	if _restore_btn:
		_restore_btn.pressed.connect(_on_restore_pressed)
	if _empty_btn:
		_empty_btn.pressed.connect(func(): _confirm.popup_centered())
	if _confirm:
		_confirm.confirmed.connect(_on_confirm_empty)
	
	# 连接回收站变化信号
	_state.recycle_bin_changed.connect(_refresh_display)
	
	# 当窗口显示时刷新内容
	visibility_changed.connect(_on_visibility_changed)
	
	# 初始刷新
	call_deferred("_refresh_display")

func _on_visibility_changed() -> void:
	if visible:
		_refresh_display()
		var mgr = get_tree().get_first_node_in_group("window_manager")
		if mgr != null and mgr.has_method("notify_recyclebin_open"):
			mgr.notify_recyclebin_open(get_window())

func _refresh_display() -> void:
	if not _state or not is_instance_valid(_item_container):
		return
	
	# 清除现有显示
	for child in _item_container.get_children():
		child.queue_free()
	
	selected_items.clear()
	
	## 显示回收站中的项目
	#if _state.recycle_bin.is_empty():
		#var empty_label = Label.new()
		#empty_label.text = tr("FileExplorer_RecycleBinEmpty")
		#empty_label.add_theme_font_size_override("font_size", 16)
		#_item_container.add_child(empty_label)
		#return
	
	if _restore_btn:
		_restore_btn.disabled = false
	if _empty_btn:
		_empty_btn.disabled = false
	
	for deleted_item in _state.recycle_bin:
		_create_item_display(deleted_item)

func _create_item_display(deleted_item: ExplorerState.DeletedItem) -> void:
	var item_node: Control
	var container = VBoxContainer.new()
	container.custom_minimum_size = Vector2(120, 140)
	
	if deleted_item.item_type == "folder":
		item_node = FolderScene.instantiate()
		if item_node.has_method("load_from_resource"):
			item_node.load_from_resource(deleted_item.resource_data)
		# 禁用文件夹的双击打开
		if item_node.has_signal("folder_open"):
			# 断开所有连接
			for connection in item_node.folder_open.get_connections():
				item_node.folder_open.disconnect(connection.callable)
	else:
		item_node = FileScene.instantiate()
		if item_node.has_method("load_from_resource"):
			item_node.load_from_resource(deleted_item.resource_data)
		# 禁用文件的打开功能
		item_node.set_meta("in_recycle_bin", true)
		# 禁用 GUI 输入
		item_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	
	container.add_child(item_node)
	
	# 添加删除时间标签
	var time_label = Label.new()
	var datetime = Time.get_datetime_dict_from_unix_time(deleted_item.deleted_time)
	time_label.text = "%02d-%02d %02d:%02d" % [datetime.month, datetime.day, datetime.hour, datetime.minute]
	time_label.add_theme_font_size_override("font_size", 10)
	time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_label.modulate = Color(0.7, 0.7, 0.7)
	container.add_child(time_label)
	
	# 添加原始路径标签
	var path_label = Label.new()
	path_label.text = deleted_item.parent_path
	path_label.add_theme_font_size_override("font_size", 9)
	path_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	path_label.modulate = Color(0.5, 0.5, 0.5)
	path_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	path_label.custom_minimum_size.x = 100
	container.add_child(path_label)
	
	# 添加选择功能
	var panel = PanelContainer.new()
	# 设置 Panel 为透明（使用空的 StyleBox）
	var empty_style = StyleBoxEmpty.new()
	panel.add_theme_stylebox_override("panel", empty_style)
	
	panel.add_child(container)
	panel.gui_input.connect(_on_item_gui_input.bind(deleted_item, panel))
	panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	_item_container.add_child(panel)

func _on_item_gui_input(event: InputEvent, deleted_item: ExplorerState.DeletedItem, panel: PanelContainer) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.is_pressed():
		# 切换选择状态
		if deleted_item in selected_items:
			selected_items.erase(deleted_item)
			panel.modulate = Color.WHITE
		else:
			selected_items.append(deleted_item)
			panel.modulate = Color(0.7, 0.9, 1.0)
		
		# 双击恢复
		if event.double_click:
			_restore_item(deleted_item)

func _on_restore_pressed() -> void:
	if selected_items.is_empty():
		# 如果没有选中项，恢复所有
		for item in _state.recycle_bin.duplicate():
			_restore_item(item)
	else:
		# 恢复选中项
		for item in selected_items.duplicate():
			_restore_item(item)
	
	selected_items.clear()
	_refresh_display()

func _restore_item(deleted_item: ExplorerState.DeletedItem) -> void:
	if not _state:
		return
	
	if _state.restore_from_bin(deleted_item):
		print("[RecycleBin] Restored: ", deleted_item.item_name)
	else:
		print("[RecycleBin] Failed to restore: ", deleted_item.item_name)

func _on_confirm_empty() -> void:
	if _state == null:
		return
	_state.empty_recycle_bin()
	selected_items.clear()
	_refresh_display()
	
	# 通知管理器判定是否需要退出游戏
	var mgr = get_tree().get_first_node_in_group("window_manager")
	if mgr != null and mgr.has_method("clear_recyclebin"):
		mgr.clear_recyclebin(get_window())

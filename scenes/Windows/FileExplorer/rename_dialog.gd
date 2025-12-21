extends AcceptDialog
class_name RenameDialog

signal rename_confirmed(new_name: String)

var line_edit: LineEdit
var error_label: Label

var original_name: String = ""
var validation_func: Callable

func _ready() -> void:
	title = tr("FileExplorer_Rename")
	get_ok_button().text = tr("FileExplorer_OK")
	
	# 手动添加取消按钮
	add_button(tr("FileExplorer_Cancel"), false, "cancel")
	
	# 创建内容容器
	var vbox = VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(300, 80)
	add_child(vbox)
	
	# 创建输入框
	line_edit = LineEdit.new()
	line_edit.placeholder_text = tr("FileExplorer_EnterNewName")
	line_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_child(line_edit)
	
	# 创建错误标签
	error_label = Label.new()
	error_label.add_theme_font_size_override("font_size", 12)
	error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(error_label)
	
	# 连接信号
	confirmed.connect(_on_confirmed)
	line_edit.text_changed.connect(_on_text_changed)
	custom_action.connect(_on_button_pressed)

func setup_rename(original: String, validate_func: Callable) -> void:
	"""设置重命名对话框"""
	original_name = original
	validation_func = validate_func
	
	if line_edit:
		line_edit.text = original
		line_edit.select_all()
		line_edit.grab_focus()
	
	title = "重命名"

func _on_confirmed() -> void:
	if not line_edit:
		return
	
	var new_name = line_edit.text.strip_edges()
	
	# 验证新名称
	if not _validate_name(new_name):
		return
	
	emit_signal("rename_confirmed", new_name)

func _on_canceled() -> void:
	hide()

func _on_text_changed(new_text: String) -> void:
	"""实时验证输入文本"""
	if error_label:
		error_label.text = ""
		error_label.modulate = Color.WHITE
	
	var text_name = new_text.strip_edges()
	
	# 基本验证
	if text_name == "":
		_show_error(tr("FileExplorer_NameEmpty"))
		return
	
	if text_name == original_name:
		return  # 和原名相同不算错误，只是不需要重命名
	
	# 自定义验证
	if validation_func.is_valid():
		var result = validation_func.call(text_name)
		if result is String and result != "":
			_show_error(result)
			return

func _validate_name(text_name: String) -> bool:
	"""验证名称合法性"""
	if text_name == "":
		if error_label:
			_show_error(tr("FileExplorer_NameEmpty"))
		return false
	
	if text_name == original_name:
		return false  # 和原名相同不允许
	
	# 检查非法字符
	var invalid_chars = ['/', '\\', ':', '*', '?', '"', '<', '>', '|']
	for c in invalid_chars:
		if text_name.contains(c):
			if error_label:
				_show_error(tr("FileExplorer_InvalidChar") + ": " + c)
			return false
	
	# 自定义验证
	if validation_func.is_valid():
		var result = validation_func.call(text_name)
		if result is String and result != "":
			if error_label:
				_show_error(result)
			return false
	
	return true

func _show_error(message: String) -> void:
	"""显示错误信息"""
	if error_label:
		error_label.text = message
		error_label.modulate = Color.RED



func _on_button_pressed(action: String) -> void:
	"""处理按钮点击"""
	if action != "":
		emit_signal("custom_action", action)
	
	if action == "cancel":
		hide()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed():
		if event.keycode == KEY_ESCAPE:
			hide()
		elif event.keycode == KEY_ENTER:
			if get_ok_button().disabled:
				return
			_on_confirmed()

func get_vbox() -> VBoxContainer:
	"""获取VBoxContainer的引用"""
	for child in get_children():
		if child is VBoxContainer:
				return child
	return null

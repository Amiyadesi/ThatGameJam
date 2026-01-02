extends Control

## Mio.exe窗口 - 密码输入窗口

@export var correct_password: String = ""  ## 正确的密码
@export var success_window_scene: PackedScene  ## 输入正确密码后打开的窗口场景

var dialogue_resource: DialogueResource
var mio_folder_end_shown: bool = false

@onready var message_label: Label = $Panel/VBoxContainer/MessageLabel
@onready var password_input: LineEdit = $Panel/VBoxContainer/PasswordInput
@onready var ok_button: Button = $Panel/VBoxContainer/HBoxContainer/OkButton
@onready var cancel_button: Button = $Panel/VBoxContainer/HBoxContainer/CancelButton

func _ready() -> void:
	# 设置UI文本（使用翻译键）
	message_label.text = tr("MioExe_NoPermission")
	password_input.placeholder_text = tr("MioExe_Password")
	ok_button.text = tr("MioExe_OK")
	cancel_button.text = tr("MioExe_Cancel")
	
	# 启用输入和按钮
	password_input.editable = true
	password_input.secret = true  # 密码模式
	ok_button.disabled = false
	cancel_button.disabled = false
	
	# 连接按钮信号
	ok_button.pressed.connect(_on_ok_button_pressed)
	cancel_button.pressed.connect(_on_cancel_button_pressed)
	password_input.text_submitted.connect(_on_password_submitted)
	
	# 连接语言切换信号
	if not TranslationServer.is_connected("translation_changed", Callable(self, "_on_translation_changed")):
		TranslationServer.connect("translation_changed", Callable(self, "_on_translation_changed"))
	
	# 加载对话资源
	_load_dialogue_for_current_language()
	
	# 连接父窗口的关闭信号
	call_deferred("_connect_to_parent_window")
	
	# 聚焦到密码输入框
	password_input.grab_focus()

func _on_translation_changed() -> void:
	"""语言切换时更新UI文本"""
	message_label.text = tr("MioExe_NoPermission")
	password_input.placeholder_text = tr("MioExe_Password")
	ok_button.text = tr("MioExe_OK")
	cancel_button.text = tr("MioExe_Cancel")

func _on_ok_button_pressed() -> void:
	"""点击确定按钮"""
	_check_password()

func _on_cancel_button_pressed() -> void:
	"""点击取消按钮"""
	_close_window()

func _on_password_submitted(_text: String) -> void:
	"""按下回车键提交密码"""
	_check_password()

func _check_password() -> void:
	"""检查密码是否正确"""
	var input_password = password_input.text
	
	if input_password == "":
		DebugHelper.log("[MioExeWindow] 密码为空")
		return
	
	if input_password == correct_password:
		DebugHelper.log("[MioExeWindow] 密码正确！")
		_on_password_correct()
	else:
		DebugHelper.log("[MioExeWindow] 密码错误")
		_on_password_wrong()

func _on_password_correct() -> void:
	"""密码正确时的处理"""
	# 如果配置了成功窗口场景，打开它
	if success_window_scene:
		var window = success_window_scene.instantiate()
		
		# 注册到窗口管理器
		var mgr = get_tree().get_first_node_in_group("window_manager")
		if mgr != null and mgr.has_method("add_managed_window"):
			mgr.add_managed_window(window)
		else:
			get_tree().root.add_child(window)
		
		DebugHelper.log("[MioExeWindow] 已打开成功窗口")
	
	# 关闭当前窗口
	_close_window()

func _on_password_wrong() -> void:
	"""密码错误时的处理"""
	# 清空输入框
	password_input.text = ""
	
	# 可以添加错误提示动画
	var tween = create_tween()
	tween.tween_property(password_input, "modulate", Color.RED, 0.1)
	tween.tween_property(password_input, "modulate", Color.WHITE, 0.1)
	tween.tween_property(password_input, "modulate", Color.RED, 0.1)
	tween.tween_property(password_input, "modulate", Color.WHITE, 0.1)

func _close_window() -> void:
	"""关闭窗口"""
	var parent = get_parent()
	while parent:
		if parent is Window:
			parent.queue_free()
			return
		parent = parent.get_parent()

func _connect_to_parent_window() -> void:
	"""连接到父窗口的关闭信号"""
	var parent = get_parent()
	while parent:
		if parent is Window and parent.has_signal("close_requested"):
			if not parent.close_requested.is_connected(_on_window_close_requested):
				parent.close_requested.connect(_on_window_close_requested)
			DebugHelper.log("[MioExeWindow] 已连接到窗口关闭信号")
			return
		parent = parent.get_parent()
	
	DebugHelper.log("[MioExeWindow] 警告：未找到父窗口")

func _load_dialogue_for_current_language() -> void:
	"""根据当前语言加载对应的对话文件"""
	var current_locale = TranslationServer.get_locale()
	var dialogue_path = ""
	
	match current_locale:
		"zh_CN":
			dialogue_path = "res://dialogue/intro_zh_CN/intro.dialogue"
		"zh_HK":
			dialogue_path = "res://dialogue/intro_zh_HK/intro.dialogue"
		"ja":
			dialogue_path = "res://dialogue/intro_ja/intro.dialogue"
		"en":
			dialogue_path = "res://dialogue/intro_en/intro.dialogue"
		_:
			dialogue_path = "res://dialogue/intro_en/intro.dialogue"
	
	if ResourceLoader.exists(dialogue_path):
		dialogue_resource = load(dialogue_path)
		DebugHelper.log("[MioExeWindow] 已加载对话文件: %s" % dialogue_path)

func _on_window_close_requested() -> void:
	"""窗口关闭时触发mio_folder_end对话"""
	if not mio_folder_end_shown and dialogue_resource:
		mio_folder_end_shown = true
		SaveManager.update_save_field("mio_folder_end_shown", true)
		_trigger_mio_folder_end_dialogue()

func _trigger_mio_folder_end_dialogue() -> void:
	"""触发mio_folder_end对话"""
	var main_screen = get_tree().get_first_node_in_group("main_screen")
	if not main_screen or not Global.player:
		return
	
	DebugHelper.log("[MioExeWindow] 触发mio_folder_end对话")
	
	# 使用fake_screen的对话方法
	if main_screen.has_method("start_dialogue_multi_with_offsets"):
		main_screen.start_dialogue_multi_with_offsets(
			dialogue_resource,
			"mio_folder_end",
			{"Mio": Global.player},
			{"Mio": Vector2(0, -100)},
			Vector2(0, -100)
		)
	
	# 冻结玩家
	if Global.player and Global.player.has_method("freeze"):
		Global.player.freeze()

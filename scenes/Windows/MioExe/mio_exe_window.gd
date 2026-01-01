extends Control

## Mio.exe窗口 - 显示权限错误提示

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
	
	# 禁用输入和按钮
	password_input.editable = false
	ok_button.disabled = true
	cancel_button.disabled = true
	
	# 加载对话资源
	_load_dialogue_for_current_language()
	
	# 连接父窗口的关闭信号
	call_deferred("_connect_to_parent_window")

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

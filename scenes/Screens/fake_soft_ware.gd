@tool
extends Control

@export var opes_window:PackedScene
@export var icon:Texture2D
@export var text:String
@export var can_spawn_muti:bool
@export var start_in_recycle_bin: bool = false
@export var max_double_click_time: float = 300
@export var use_single_click: bool = false

@onready var color_rect: ColorRect = $ColorRect
@onready var label: Label = $VBoxContainer/Label
@onready var texture_rect: TextureRect = $VBoxContainer/TextureRect


var current_windows :Array[DefaultWindow]= []
var last_click_time: float = 0.0
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mouse_entered.connect(color_rect.show)
	mouse_exited.connect(color_rect.hide)
	if icon != null:
		texture_rect.texture = icon
	if text != "":
		label.text = text

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if icon != null:
			texture_rect.texture = icon
		if text != "":
			label.text = text

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT && event.is_pressed():
		if use_single_click:
			# 单击，生成窗口
			if can_spawn_muti or current_windows.is_empty():
				var window :DefaultWindow= opes_window.instantiate()
				window.spawner = self
				current_windows.append(window)
				window.close_requested.connect(current_windows.erase.bind(window))
				# 额外确保队列释放也能清空引用（例如达到进入次数限制由管理器直接销毁）
				window.tree_exited.connect(_on_window_freed.bind(window))
				# 注册到窗口管理器下
				var mgr = get_tree().get_first_node_in_group("window_manager")
				if mgr != null and mgr.has_method("add_managed_window"):
					mgr.add_managed_window(window)
				else:
					add_child(window)
				# 设置文件管理器初始状态（若是该类型）
				var ctrl: Control = window.get_node_or_null("Control")
				if ctrl != null and ctrl.has_method("set_recycle_bin_state"):
					ctrl.set_recycle_bin_state(start_in_recycle_bin)
				# 设置窗口图标和标题
				window.title = text
				window.icon = icon
		else:
			var current_time = Time.get_ticks_msec()
			if current_time - last_click_time < max_double_click_time:
				# 双击，生成窗口
				if can_spawn_muti or current_windows.is_empty():
					var window :DefaultWindow= opes_window.instantiate()
					window.spawner = self
					current_windows.append(window)
					window.close_requested.connect(current_windows.erase.bind(window))
					# 额外确保队列释放也能清空引用（例如达到进入次数限制由管理器直接销毁）
					window.tree_exited.connect(_on_window_freed.bind(window))
					# 注册到窗口管理器下
					var mgr = get_tree().get_first_node_in_group("window_manager")
					if mgr != null and mgr.has_method("add_managed_window"):
						mgr.add_managed_window(window)
					else:
						add_child(window)
					# 设置文件管理器初始状态（若是该类型）
					var ctrl: Control = window.get_node_or_null("Control")
					if ctrl != null and ctrl.has_method("set_recycle_bin_state"):
						ctrl.set_recycle_bin_state(start_in_recycle_bin)
					# 设置窗口图标和标题
					window.title = text
					window.icon = icon
				last_click_time = 0.0  # 重置
			else:
				last_click_time = current_time

func _on_window_freed(win: DefaultWindow) -> void:
	# 安全清理：若窗口已释放，确保不阻塞单实例再次生成
	if win in current_windows:
		current_windows.erase(win)

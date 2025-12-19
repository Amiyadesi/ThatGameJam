extends Control

@export var opes_window:PackedScene
@export var can_spawn_muti:bool
@export var start_in_recycle_bin: bool = false

@onready var color_rect: ColorRect = $ColorRect

var current_windows :Array[DefaultWindow]= []
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	mouse_entered.connect(color_rect.show)
	mouse_exited.connect(color_rect.hide)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT && event.is_pressed():
		if can_spawn_muti or current_windows.is_empty():
			var window :DefaultWindow= opes_window.instantiate()
			current_windows.append(window)
			window.close_requested.connect(current_windows.erase.bind(window))
			# 额外确保队列释放也能清空引用（例如达到进入次数限制由管理器直接销毁）
			window.tree_exited.connect(_on_window_freed.bind(window))
			window.initial_position = Window.WINDOW_INITIAL_POSITION_CENTER_MAIN_WINDOW_SCREEN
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

func _on_window_freed(win: DefaultWindow) -> void:
	# 安全清理：若窗口已释放，确保不阻塞单实例再次生成
	if win in current_windows:
		current_windows.erase(win)

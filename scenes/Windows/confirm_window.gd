extends DefaultWindow


# Called when the node enters the scene tree for the first time.
var window_manager: Node = null

func _ready() -> void:
	# 初始位置为编辑器场景坐标 + 主窗口屏幕位置
	minimize_disabled = true
	maximize_disabled = true
	_last_valid_pos = Vector2(position)
	# 若启用了移动限制，初始时将窗口夹取到限制矩形内
	_ensure_within_movement_bounds()
	# 默认固定
	pinned_to_screen = fixed_enabled
	_pin_locked_pos = position
	# 设置为无边框窗口（或原生窗口）
	if use_native_window:
		borderless = false
		unresizable = false  # 原生窗口允许拉伸
	else:
		borderless = true
		# 是否允许拉伸
		unresizable = lock_resize
		# 立即创建假标题，避免依赖外部 hide/show
		_setup_fake_title()
		_update_fake_title_layout()
		_update_fake_title_state()
		_init_resize_handles()
		_update_resize_handles_layout()
	min_size = Vector2(min_size_x,min_size_y)
	_inside_time_left = inside_time_limit
	# 可选：某些平台需要可见性稳定化，按照你的建议统一做一次
	_stabilize_visibility_deferred()
	# 轻量状态 UI
	if debug:
		_status_label = Label.new()
		_status_label.text = ""
		_status_label.z_index = 2000
		_status_label.add_theme_color_override("font_color", Color(1,1,1,0.9))
		_status_label.add_theme_font_size_override("font_size", 14)
		_status_label.position = Vector2(8, 8 + _content_offset)
		add_child(_status_label)
	# 监听窗口位置变化信号以在原生拖拽时即时夹取
	if has_signal("position_changed") and not is_connected("position_changed", Callable(self, "_on_window_position_changed")):
		connect("position_changed", Callable(self, "_on_window_position_changed"))
	# 监听尺寸变化以适配假标题
	if has_signal("size_changed") and not is_connected("size_changed", Callable(self, "_on_window_size_changed")):
		connect("size_changed", Callable(self, "_on_window_size_changed"))
	
	# 初始化时创建锚点节点
	_create_anchor_node()
	# 递归查找 transition_window_manager 并缓存
	window_manager = _find_transition_window_manager()
	if window_manager != null:
		# 让管理器能发现并管理本窗口
		if window_manager.has_method("add_managed_window"):
			window_manager.add_managed_window(self)

# 递归向上查找 transition_window_manager 节点
func _find_transition_window_manager() -> Node:
	var node = get_parent()
	while node != null:
		if node.get_script() != null and node.get_script().resource_path.ends_with("transition_window_manager.gd"):
			return node
		node = node.get_parent()
	return null

# 供管理器调用，兼容 DefaultWindow
func on_traveler_enter(traveler: Node = null) -> void:
	_register_traveler_enter(traveler)

func on_traveler_exit(traveler: Node = null) -> void:
	_register_traveler_exit(traveler)

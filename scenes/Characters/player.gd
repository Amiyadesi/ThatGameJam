extends Character
class_name Player

# 窗口穿越信号
signal entered_window(window: Window)
signal exited_window(window: Window)
signal in_close_window(window: Window)  # 窗口关闭且玩家在窗口内时发射

enum State {
	MOVE,
	JUMP,
	FALL,
	DASH,
}

# 控制模式枚举
enum ControlMode {
	PLATFORMER,  # 平台跳跃模式：朝向由移动方向决定
	SHOOTER      # 平台射击模式：朝向由鼠标位置决定
}

@export var state_machine:StateMachine
@export var max_dash_count:int
@export var dash_cooldown_time: float = 1.0
@export var control_mode: ControlMode = ControlMode.PLATFORMER
@export var test:DialogueResource

@onready var sprite_2d: Sprite2D = $Body/Sprite2D
@onready var input_handler: InputHandler = %InputHandler
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var interact_area: Area2D = $Body/InteractArea

var is_dead:bool
var is_in_dia:bool
var is_dying_in_window:bool = false  # 标记玩家是否因窗口关闭而死亡
var last_input_position:Vector2
var current_dash_count: int = 0
var dash_enabled: bool = true
var dash_cooldown_timer: Timer


var can_interact:bool
var current_npc:Character

# File bag system - stores collected files temporarily
var file_bag: Array[FileResource] = []

# Audio level variables
var last_y_position: float = 0.0
var speed_multiplier: float = 1.0

func _ready() -> void:
	super._ready()
	Global.player = self
	
	# 记录初始Y位置
	last_y_position = global_position.y

	interact_area.body_entered.connect(func(_body): 
		can_interact = true
		current_npc = _body
		)
	interact_area.body_exited.connect(func(_body): 
		can_interact = false
		current_npc = null
		)

	
	state_machine.add_state("move", PlayerStateMove.new())
	state_machine.add_state("jump", PlayerStateJump.new())
	state_machine.add_state("fall", PlayerStateFall.new())
	state_machine.add_state("dash", PlayerStateDash.new())

	
	state_machine.start("move")

	
	await get_parent().ready
	energy_change.emit(float(current_energy)/float(max_energy))
	
	current_dash_count = 1
	update_can_dash()

	# 设置 dash cooldown timer
	dash_cooldown_timer = Timer.new()
	dash_cooldown_timer.one_shot = true
	dash_cooldown_timer.timeout.connect(_on_dash_cooldown_timeout)
	add_child(dash_cooldown_timer)



func _process(delta: float) -> void:
	super._process(delta)
	if Engine.get_process_frames() % int(2.0/Engine.time_scale) == 0:
		create_canying()
	
	# 更新朝向
	_update_heading()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	#if is_on_floor_only():
		#if current_dash_count < 1:
			#restore_dash(1)

	
	#push_blocks()

func _update_heading() -> void:
	"""根据控制模式更新朝向"""
	match control_mode:
		ControlMode.PLATFORMER:
			# 平台跳跃模式：朝向由移动方向决定
			if abs(velocity.x) > 0.01:
				if velocity.x > 0:
					heading = Vector2.RIGHT
				else:
					heading = Vector2.LEFT
		ControlMode.SHOOTER:
			# 平台射击模式：朝向由鼠标位置决定
			# 使用屏幕空间坐标，因为玩家和鼠标可能在不同窗口中
			var player_screen_pos = _get_player_screen_position()
			var mouse_screen_pos = DisplayServer.mouse_get_position()
			var direction = (mouse_screen_pos - player_screen_pos).normalized()
			if abs(direction.x) > 0.01:
				if direction.x > 0:
					heading = Vector2.RIGHT
				else:
					heading = Vector2.LEFT
	
	# 根据朝向更新 Body 的 scale
	_update_body_scale()

func _get_player_screen_position() -> Vector2:
	"""获取玩家在 OS 屏幕坐标系中的位置"""
	# 查找宿主窗口和对应的 viewport
	var host_window: Window = get_window()
	var host_viewport: Viewport = get_viewport()
	var n: Node = self
	while n != null:
		if n is Window:
			host_window = n as Window
			# 获取窗口的 viewport
			if host_window.is_inside_tree() and host_window.has_method("get_viewport"):
				var vp = host_window.call("get_viewport")
				if vp is Viewport:
					host_viewport = vp
			break
		n = n.get_parent()
	
	# 获取该 viewport 的 canvas 变换（包含相机效果）
	var canvas_tf: Transform2D = Transform2D.IDENTITY
	if host_viewport != null:
		canvas_tf = host_viewport.get_canvas_transform()
	
	# 将玩家的全局位置通过 canvas 变换转换到屏幕坐标
	var screen_pos: Vector2 = canvas_tf * global_position
	
	# 加上宿主窗口的 OS 原点
	var host_origin_os: Vector2 = Vector2(host_window.position)
	return host_origin_os + screen_pos



func _update_body_scale() -> void:
	"""根据朝向更新 Body 的 scale 来实现翻转"""
	if body:
		if heading == Vector2.LEFT:
			body.scale.x = -abs(body.scale.x)
		else:
			body.scale.x = abs(body.scale.x)

			
func set_dash(bo: bool):
	dash_enabled = bo
	update_can_dash()

func update_can_dash():
	var can = dash_enabled and current_dash_count > 0
	can_dash = can
	input_handler.set_ability("dash", can)

func consume_dash():
	if current_dash_count > 0:
		current_dash_count -= 1
	update_can_dash()

func restore_dash(amount: int):
	current_dash_count = min(current_dash_count + amount, max_dash_count)
	update_can_dash()

func add_dash():
	restore_dash(1)

func on_interact_pressed() -> void:
	if can_interact && current_npc != null:
		current_npc.action()

func set_move(bo: bool):
	super.set_move(bo)
	input_handler.set_ability("move",bo)

func set_jump(bo: bool):
	super.set_jump(bo)
	input_handler.set_ability("jump",bo)

func set_speed_multiplier(multiplier: float) -> void:
	"""设置速度倍数（用于加速音轨）"""
	speed_multiplier = multiplier
	DebugHelper.log("[Player] 速度倍数设置为: %s" % multiplier)




		

func bounce(direction: Vector2) -> void:
	# 直接用传入方向作为反弹方向，实现任意方向反弹
	state_machine.change_state("dash", {"dash_direction": direction,"not_emit": false})
	set_dash(true)
	set_jump(true)

func set_paused(bo: bool):
	super.set_paused(bo)
	can_interact = !bo
	
	# 只有在死亡状态下才隐藏玩家
	if bo and is_dying_in_window:
		visible = false
		DebugHelper.log("[Player] 玩家因窗口关闭死亡，隐藏玩家")
	elif not bo and not is_dying_in_window:
		# 恢复可见性（但不在死亡状态下）
		visible = true
		DebugHelper.log("[Player] 取消暂停，显示玩家")

func _check_if_covered_by_window() -> bool:
	"""检查玩家是否被高优先级窗口覆盖"""
	# 获取玩家的屏幕位置
	var player_screen_pos = _get_player_screen_position()
	
	# 获取所有窗口
	var wm = get_tree().get_first_node_in_group("window_manager")
	if not wm or not "managed_windows" in wm:
		return false
	
	# 检查是否有窗口覆盖玩家
	for window in wm.managed_windows:
		if not is_instance_valid(window):
			continue
		
		var window_rect = Rect2(Vector2(window.position), Vector2(window.size))
		if window_rect.has_point(player_screen_pos):
			return true
	
	return false

func set_control_mode(mode: ControlMode) -> void:
	"""切换控制模式"""
	control_mode = mode
	DebugHelper.log("Player control mode changed to: %s" % ("PLATFORMER" if mode == ControlMode.PLATFORMER else "SHOOTER"))

func toggle_control_mode() -> void:
	"""切换控制模式（平台跳跃 <-> 平台射击）"""
	if control_mode == ControlMode.PLATFORMER:
		set_control_mode(ControlMode.SHOOTER)
	else:
		set_control_mode(ControlMode.PLATFORMER)

	

func create_canying() -> void:
	if is_dash:
		var c = Canying.instantiate()
		c.global_position = global_position
		var properties := [
			"texture",
			"hframes",
			"vframes",
			"frame",
		]
		
		for i in properties:
			c.set(i, sprite_2d.get(i))
		
		# 使用 Body 的 scale 来设置残影的朝向
		if body:
			c.scale = body.scale  
		
		get_parent().add_child(c)
	

func die() -> void:
	if !is_dead:
		#GameEvents.player_died.emit()
		MusicPlayer.play_sfx_fade_in("Die")
		is_dead = true
		freeze()
		health_component.damage(health_component.max_health)

func clear_file_bag() -> void:
	"""清除文件背包的通用函数"""
	file_bag.clear()
	DebugHelper.log("Player file bag cleared")

func reset_death_state() -> void:
	"""重置玩家的死亡状态（由回收站调用）"""
	is_dying_in_window = false
	is_dead = false
	DebugHelper.log("[Player] 死亡状态已重置")

func on_window_entered(_window: Window) -> void:
	"""窗口进入接口 - 当玩家进入窗口时调用"""
	# 发送进入窗口信号
	entered_window.emit(_window)
	
	# 暂停相机跟随
	var camera_out = get_tree().get_root().get_viewport().get_camera_2d()
	var camera_in = get_viewport().get_camera_2d()
	if camera_in != null:
		camera_in.resume_following()
	if camera_out != null and camera_out.has_method("pause_following"):
		camera_out.pause_following()
	
	DebugHelper.log("Player entered window, camera paused")

func on_window_exited(_window: Window, embedded: bool) -> void:
	"""窗口退出接口 - 当玩家退出窗口时调用"""
	# 发送退出窗口信号
	exited_window.emit(_window)
	
	# 恢复相机跟随
	var camera_out = get_viewport().get_camera_2d()
	var camera_in = _window.get_viewport().get_camera_2d()
	if camera_in != null:
		camera_in.pause_following()
	if camera_out != null:
		if embedded:
			# 嵌入窗口：立即恢复相机
			if camera_out.has_method("resume_following"):
				camera_out.resume_following()
		else:
			# 非嵌入窗口：延迟恢复相机
			var wm = get_tree().get_first_node_in_group("window_manager")
			var delay = 2.0
			if wm != null and wm.has_meta("camera_resume_delay"):
				delay = wm.get_meta("camera_resume_delay")
			
			if camera_out.has_method("resume_following_after"):
				camera_out.resume_following_after(delay)
			else:
				camera_out.resume_following()
	
	# 触发退出对话（使用fake_screen的方法）
	_trigger_window_exit_dialogue(_window)
	
	DebugHelper.log("Player exited window, camera resumed (embedded=%s)" % embedded)

func _trigger_window_exit_dialogue(_window: Window) -> void:
	"""触发窗口退出对话"""
	# 检查是否是杀毒软件窗口
	if not _window.has_meta("is_antivirus_window"):
		return
	
	# 获取fake_screen
	var main_screen = get_tree().get_first_node_in_group("main_screen")
	if not main_screen or not main_screen.has_method("start_dialogue"):
		return
	
	# 加载对话资源
	var dialogue_resource = _load_dialogue_for_current_language()
	if not dialogue_resource:
		return
	
	# 使用fake_screen的对话方法
	main_screen.start_dialogue(
		dialogue_resource,
		"antivirus_escape",  # 对话节点名称
		self,  # 使用玩家作为说话者
		Vector2(0, -50)  # 对话偏移
	)
	
	DebugHelper.log("[Player] 触发杀毒软件逃脱对话")

func _load_dialogue_for_current_language() -> DialogueResource:
	"""根据当前语言加载对话文件"""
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
		return load(dialogue_path)
	return null

func on_window_closed(_window: Window) -> void:
	"""窗口关闭接口 - 当玩家所在窗口被关闭时调用"""
	# 注意：in_close_window 信号已经在这个方法之前被发射了
	# 这里只需要处理玩家的死亡状态设置
	
	DebugHelper.log("[Player] 窗口关闭，设置死亡状态")
	
	# 标记为死亡状态
	is_dying_in_window = true
	
	# 清空文件背包
	clear_file_bag()
	MusicPlayer.stop_all_sfx()
	
	# 设置死亡状态（隐藏并禁用处理）
	# 回收站会在下一帧检测到这个状态变化并复活玩家
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	
	DebugHelper.log("[Player] 玩家死亡状态已设置，等待回收站复活")

func freeze() -> void:
	velocity = Vector2.ZERO
	set_paused(true)

func change_ani(ani_name:String) -> void:
	state_machine.animation_player.play(ani_name)

func on_dialogue_start(_id:String, bo: bool) -> void:
	if bo:
		is_in_dia = true
		freeze()

# Save/Load methods
func on_save_game(saved_data: Array[SavedData]) -> void:
	var data = SavedData.new()
	data.position = global_position
	data.file_bag = file_bag.duplicate()
	saved_data.append(data)
	DebugHelper.log("Player saved: pos=%s, files=%d" % [global_position, file_bag.size()])

func on_load_game(data: SavedData) -> void:
	global_position = data.position
	file_bag = data.file_bag.duplicate()
	DebugHelper.log("Player loaded: pos=%s, files=%d" % [global_position, file_bag.size()])

# File bag management methods
func add_file_to_bag(file_res: FileResource) -> void:
	"""Add a file to the player's bag"""
	file_bag.append(file_res)

func take_files_from_bag() -> Array[FileResource]:
	"""Get all files from the bag and clear it"""
	var files = file_bag.duplicate()
	file_bag.clear()
	return files

func has_files_in_bag() -> bool:
	"""Check if the bag has files"""
	return not file_bag.is_empty()

func _on_dash_cooldown_timeout():
	set_dash(true)

func start_dash_cooldown():
	set_dash(false)
	dash_cooldown_timer.start(dash_cooldown_time)

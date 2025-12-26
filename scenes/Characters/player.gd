extends Character
class_name Player

enum State {
	MOVE,
	JUMP,
	FALL,
	DASH,
}



@export var state_machine:StateMachine
@export var max_dash_count:int
@export var dash_cooldown_time: float = 1.0

@onready var sprite_2d: Sprite2D = $Body/Sprite2D
@onready var input_handler: InputHandler = %InputHandler
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var interact_area: Area2D = $Body/InteractArea

var is_dead:bool
var is_in_dia:bool
var last_input_position:Vector2
var current_dash_count: int = 0
var dash_enabled: bool = true
var dash_cooldown_timer: Timer



var can_interact:bool
var current_npc:Character

# File bag system - stores collected files temporarily
var file_bag: Array[FileResource] = []

func _ready() -> void:
	super._ready()
	Global.player = self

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
	energy_change.emit(current_energy/max_energy)
	
	current_dash_count = 1
	update_can_dash()

	# 设置 dash cooldown timer
	dash_cooldown_timer = Timer.new()
	dash_cooldown_timer.one_shot = true
	dash_cooldown_timer.timeout.connect(_on_dash_cooldown_timeout)
	add_child(dash_cooldown_timer)



func _process(delta: float) -> void:
	super._process(delta)
	if Engine.get_process_frames() % int(2/Engine.time_scale) == 0:
		create_canying()

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	
	#if is_on_floor_only():
		#if current_dash_count < 1:
			#restore_dash(1)

	
	#push_blocks()

			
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


		

func bounce(direction: Vector2) -> void:
	# 直接用传入方向作为反弹方向，实现任意方向反弹
	var dash_direction = direction.normalized()
	state_machine.change_state("dash", {"dash_direction": direction,"not_emit": false})
	set_dash(true)
	set_jump(true)

func set_paused(bo: bool):
	super.set_paused(bo)
	can_interact = !bo

	

func create_canying() -> void:
	if is_dash:
		var c = Canying.instantiate()
		c.global_position = global_position
		var properties := [
			"texture",
			"hframes",
			"vframes",
			"frame",
			"scale",
		]
		
		for i in properties:
			c.set(i, sprite_2d.get(i))
		if heading == Vector2.LEFT:
			c.scale.x *= -1  
		
		get_parent().add_child(c)

#func on_save_game(save_datas:Array[SavedData]) -> void:
	#var save_data = SavedData.new()
	#save_data.position = global_position
	#save_data.current_energy = current_energy
	#save_data.max_energy = max_energy
	#save_datas.append(save_data)
#
#func on_load_game(save_data:SavedData) -> void:
	#global_position = save_data.position
	#current_energy = save_data.current_energy
	#max_energy = save_data.max_energy
	

func die() -> void:
	if !is_dead:
		#GameEvents.player_died.emit()
		MusicPlayer.play_sfx("Die")
		is_dead = true
		freeze()
		health_component.damage(health_component.max_health)

func clear_file_bag() -> void:
	"""清除文件背包的通用函数"""
	file_bag.clear()
	DebugHelper.log("Player file bag cleared")

func on_window_entered(_window: Window) -> void:
	"""窗口进入接口 - 当玩家进入窗口时调用"""
	# 暂停相机跟随
	var camera = get_viewport().get_camera_2d()
	if camera != null and camera.has_method("pause_following"):
		camera.pause_following()
	
	DebugHelper.log("Player entered window, camera paused")

func on_window_exited(_window: Window, embedded: bool) -> void:
	"""窗口退出接口 - 当玩家退出窗口时调用"""
	# 恢复相机跟随
	var camera = get_viewport().get_camera_2d()
	if camera != null:
		if embedded:
			# 嵌入窗口：立即恢复相机
			if camera.has_method("resume_following"):
				camera.resume_following()
		else:
			# 非嵌入窗口：延迟恢复相机
			var wm = get_tree().get_first_node_in_group("window_manager")
			var delay = 2.0
			if wm != null and wm.has_meta("camera_resume_delay"):
				delay = wm.get_meta("camera_resume_delay")
			
			if camera.has_method("resume_following_after"):
				camera.resume_following_after(delay)
			else:
				camera.resume_following()
	
	DebugHelper.log("Player exited window, camera resumed (embedded=%s)" % embedded)

func on_window_closed(_window: Window) -> void:
	"""窗口关闭接口 - 当玩家所在窗口被关闭时调用"""
	# 清空文件背包
	clear_file_bag()
	
	# 标记玩家为"死亡"状态（等待回收站恢复）
	visible = false
	process_mode = Node.PROCESS_MODE_DISABLED
	
	DebugHelper.log("Player window closed: file bag cleared, marked as dead")

func freeze() -> void:
	velocity = Vector2.ZERO
	set_paused(true)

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

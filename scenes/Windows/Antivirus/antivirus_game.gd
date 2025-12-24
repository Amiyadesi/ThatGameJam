extends Node2D

const COLOR_FOLDER := preload("res://scenes/Windows/Antivirus/color_folder.tscn")

@onready var camera_2d: Camera2D = $Camera2D
@onready var enemy: CharacterBody2D = $Enemy
@onready var point_light_2d: PointLight2D = $PointLight2D
@onready var area_2d: Area2D = $PointLight2D/Area2D
@onready var death_area: Area2D = $Enemy/DeathArea

var is_player_in: bool = false
var win: DefaultWindow
var game_started: bool = false
var start_delay: float = 5.0  # 玩家进入后等待3秒开始
var start_timer: float = 0.0

# 敌人移动相关
var enemy_base_speed: float = 120.0  # 基础速度（缓慢向右）
var enemy_current_speed: float = 0.0
var enemy_accelerated: bool = false
var enemy_acceleration_timer: float = 0.0
var enemy_acceleration_duration: float = 4.0  # 加速持续4秒
var enemy_acceleration_multiplier: float = 10.0  # 5倍速

# 光源扫描相关
var light_scanning: bool = false
var light_pause_timer: float = 0.0
var light_pause_interval: float = 7.5  # 5-10秒的中间值
var light_scan_speed: float = 1500.0 # 光源扫描速度
var camera_right_limit: float = 0.0

# 文件夹生成相关
var folder_spawn_timer: float = 0.0
var folder_spawn_interval: float = 3.0
var active_folders: Array[Node] = []

# 玩家覆盖状态
var player_covered_by_green: bool = false
var player_covered_by_red: bool = false

func _ready() -> void:
	win = get_window()
	enemy_current_speed = 0.0
	
	# 获取相机右限制
	if camera_2d:
		camera_right_limit = camera_2d.limit_right
	
	# 连接死亡区域信号
	if death_area:
		death_area.body_entered.connect(_on_death_area_entered)
	
	# 连接光源扫描区域信号
	if area_2d:
		area_2d.body_entered.connect(_on_scan_area_entered)
		area_2d.body_exited.connect(_on_scan_area_exited)

func _process(delta: float) -> void:
	var player = get_window().get_node_or_null("Player")
	
	# 玩家进入检测
	if is_player_in == false && player != null:
		camera_2d.player = player
		is_player_in = true
		start_timer = 0.0
	
	# 游戏开始倒计时
	if is_player_in && !game_started:
		start_timer += delta
		if start_timer >= start_delay:
			game_started = true
			enemy_current_speed = enemy_base_speed
			print("Game started!")
	
	# 游戏逻辑
	if game_started:
		_update_enemy_movement(delta)
		_update_light_scanning(delta)
		_update_folder_spawning(delta)

func _update_enemy_movement(delta: float) -> void:
	if not enemy:
		return
	
	# 处理加速状态
	if enemy_accelerated:
		enemy_acceleration_timer += delta
		if enemy_acceleration_timer >= enemy_acceleration_duration:
			# 加速结束，恢复正常速度
			enemy_accelerated = false
			enemy_acceleration_timer = 0.0
			enemy_current_speed = enemy_base_speed
			print("Enemy decelerated")
	
	# 移动敌人
	if enemy_current_speed > 0:
		enemy.velocity.x = enemy_current_speed
		enemy.move_and_slide()

func _update_light_scanning(delta: float) -> void:
	if not point_light_2d:
		return
	
	if light_scanning:
		# 光源正在扫描，向右加速移动
		var light_local_pos = point_light_2d.position
		light_local_pos.x += light_scan_speed * delta
		
		# 检查是否到达相机右限制
		var light_global_x = point_light_2d.global_position.x
		if light_global_x >= camera_right_limit:
			# 到达右限制，停止扫描，重置位置
			light_scanning = false
			point_light_2d.position.x = enemy.position.x
			light_pause_timer = 0.0
			# 随机下次暂停时间（5-10秒）
			light_pause_interval = randf_range(5.0, 10.0)
			print("Light scan completed, next pause in ", light_pause_interval, "s")
		else:
			point_light_2d.position = light_local_pos
	else:
		# 光源暂停中，等待下次扫描
		light_pause_timer += delta
		if light_pause_timer >= light_pause_interval:
			# 开始新的扫描
			light_scanning = true
			point_light_2d.position.x = 0  # 重置光源位置
			print("Light scanning started")

func _update_folder_spawning(delta: float) -> void:
	var player = get_window().get_node_or_null("Player")
	if not player:
		return
	
	folder_spawn_timer += delta
	if folder_spawn_timer >= folder_spawn_interval:
		folder_spawn_timer = 0.0
		spawn_folder(player)

func spawn_folder(player: Node2D) -> void:
	var folder = COLOR_FOLDER.instantiate()
	
	# 66.7% 概率生成绿色，33.3% 概率生成红色
	var rand = randf()
	if rand < 0.667:
		folder.type = "Green"
	else:
		folder.type = "Red"
	
	# 在玩家上方随机位置生成（X轴偏移-100到100，Y轴偏移-150到-250）
	var offset_x = randf_range(-500.0, 500.0)
	var offset_y = randf_range(-550.0, -50.0)
	var offset = Vector2(offset_x, offset_y)
	folder.global_position = player.global_position + offset
	
	# 设置扫描区域引用
	folder.scan_area = area_2d
	
	# 连接信号
	folder.cover.connect(_on_folder_cover)
	folder.discover.connect(_on_folder_discover)
	folder.scanned.connect(_on_folder_scanned)
	
	# 添加到场景
	add_child(folder)
	active_folders.append(folder)
	
	print("Spawned ", folder.type, " folder at ", folder.global_position)

func _on_scan_area_entered(body: Node) -> void:
	if body is Player:
		print("Player entered scan area")
		# 检查玩家是否被绿色文件夹覆盖
		if player_covered_by_green:
			print("Player protected by green folder")
		elif player_covered_by_red:
			print("Player exposed by red folder - triggering acceleration!")
			_trigger_enemy_acceleration()
		else:
			print("Player detected - triggering acceleration!")
			_trigger_enemy_acceleration()

func _on_scan_area_exited(body: Node) -> void:
	if body is Player:
		print("Player exited scan area")

func _on_death_area_entered(body: Node) -> void:
	if body is Player:
		print("Player caught by enemy - closing window!")
		# 延迟触发关闭请求，避免在物理回调中直接操作节点树
		if win:
			# 使用 call_deferred 延迟到物理帧结束后再发出关闭请求
			call_deferred("_request_window_close")

func _request_window_close() -> void:
	"""延迟调用的窗口关闭请求函数"""
	if win and is_instance_valid(win):
		win.close_requested.emit()
	if death_area and is_instance_valid(death_area):
		death_area.queue_free()

func _on_folder_cover(type: String) -> void:
	print("Folder cover: ", type)
	if type == "Green":
		player_covered_by_green = true
	elif type == "Red":
		player_covered_by_red = true
		# 红色文件夹覆盖时立即触发加速
		if area_2d.overlaps_body(get_window().get_node_or_null("Player")):
			_trigger_enemy_acceleration()

func _on_folder_discover(type: String) -> void:
	print("Folder discover: ", type)
	if type == "Green":
		player_covered_by_green = false
	elif type == "Red":
		player_covered_by_red = false

func _trigger_enemy_acceleration() -> void:
	if not enemy_accelerated:
		enemy_accelerated = true
		enemy_acceleration_timer = 0.0
		enemy_current_speed = enemy_base_speed * enemy_acceleration_multiplier
		print("Enemy accelerated to ", enemy_current_speed)

# 文件夹扫描计数（每个文件夹被扫描2次后消失）
func _on_folder_scanned(folder: Node) -> void:
	if folder.has_meta("scan_count"):
		var count = folder.get_meta("scan_count") + 1
		folder.set_meta("scan_count", count)
		if count >= 1:
			print("Folder scanned twice, removing")
			active_folders.erase(folder)
			folder.queue_free()
	else:
		folder.set_meta("scan_count", 1)

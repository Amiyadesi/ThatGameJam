extends Node2D

const COLOR_FOLDER := preload("res://scenes/Windows/Antivirus/color_folder.tscn")

# 游戏状态枚举
enum GameState {
	NOT_STARTED,      # 显示主页
	QUICK_SCAN,       # 快速检查中
	QUARANTINE_VIEW,  # 查看隔离区
	GAME_RUNNING,     # 游戏进行中
	GAME_COMPLETED    # 游戏已通关
}

@onready var camera_2d: Camera2D = $"../Camera2D"
@onready var enemy: CharacterBody2D = $Enemy
@onready var point_light_2d: PointLight2D = $PointLight2D
@onready var area_2d: Area2D = $PointLight2D/Area2D
@onready var death_area: Area2D = $Enemy/DeathArea
@onready var fake_ui: Control = %FakeUI
@onready var prograss_window: Window = $"../PrograssWindow"
@onready var prograss_logic: Control = %PrograssLogic
@onready var home: Panel = %Home
@onready var quick_found: Button = %QuickFound
@onready var quarantine: Button = %Quarantine
@onready var quarantine_area: Panel = %QuarantineArea
@onready var password_file: ActFile = $"../PasswordFile"
@onready var half_area: Area2D = %HalfArea
@onready var bgm_player: AudioStreamPlayer = $"../BgmPlayer"
@onready var last_area: Area2D = %LastArea

# 状态管理
var current_state: GameState = GameState.NOT_STARTED
var is_completed: bool = false
var player_has_file: bool = false
var half_area_triggered: bool = false

# 对话状态
var dialogue_resource: DialogueResource
var antivirus_enter_shown: bool = false
var antivirus_alert_shown: bool = false
var antivirus_escape_shown: bool = false

# Monster点（用于antivirus_alert对话）

var is_player_in: bool = false
var win: DefaultWindow
var game_started: bool = false
var start_delay: float = 5.0  # 玩家进入后等待3秒开始
var start_timer: float = 0.0

# 敌人移动相关
var enemy_base_speed: float = 150.0  # 基础速度（缓慢向右）
var enemy_current_speed: float = 0.0
var enemy_accelerated: bool = false
var enemy_acceleration_timer: float = 0.0
var enemy_acceleration_duration: float = 4.0  # 加速持续4秒
var enemy_acceleration_multiplier: float = 5.0  # 5倍速

# 光源扫描相关
var light_scanning: bool = false
var light_pause_timer: float = 0.0
var light_pause_interval: float = 7.5  # 5-10秒的中间值
var light_scan_speed: float = 2000.0 # 光源扫描速度
var camera_right_limit: float = 0.0

# 文件夹生成相关
var folder_spawn_timer: float = 0.0
var folder_spawn_interval: float = 3.0
var active_folders: Array[Node] = []

# 玩家覆盖状态
var player_covered_by_green: bool = false
var player_covered_by_red: bool = false

# 自动查杀系统
var auto_scan_timer: Timer

var is_get_file:bool

func _ready() -> void:
	win = get_window()
	enemy_current_speed = 0.0
	
	# 标记这是杀毒软件窗口
	if win:
		win.set_meta("is_antivirus_window", true)
	
	# 加载对话资源
	_load_dialogue_for_current_language()
	
	# 获取相机右限制
	if camera_2d:
		camera_right_limit = camera_2d.limit_right
	
	# 从全局存档系统加载通关状态
	var saved_game = SaveManager.get_save_game()
	if saved_game:
		is_completed = saved_game.antivirus_completed
		DebugHelper.log("Loaded antivirus completion status: %s" % is_completed)
	
	# 根据通关状态初始化
	if is_completed:
		_setup_completed_mode()
	else:
		_setup_normal_mode()
	
	# 连接按钮信号
	if quick_found:
		quick_found.pressed.connect(_on_quick_found_pressed)
	if quarantine:
		quarantine.pressed.connect(_on_quarantine_pressed)
	
	# 连接进度窗口信号
	if prograss_window:
		prograss_window.close_requested.connect(_on_progress_window_closed)
	if prograss_logic:
		prograss_logic.scan_completed.connect(_on_scan_completed)
	
	# 连接密码文件信号
	if password_file:
		password_file.body_entered.connect(_on_password_file_obtained)
	
	# 创建自动查杀计时器
	_create_auto_scan_timer()
	
	# 连接中间区域信号
	if half_area:
		half_area.body_entered.connect(_on_half_area_entered)
	
	if last_area:
		last_area.body_entered.connect(func(_body):
			var tween = create_tween()
			tween.tween_property(camera_2d,"zoom",Vector2.ONE,.5)
			)
	
	# 连接死亡区域信号
	if death_area:
		death_area.body_entered.connect(_on_death_area_entered)
	
	# 连接光源扫描区域信号
	if area_2d:
		area_2d.body_entered.connect(_on_scan_area_entered)
		area_2d.body_exited.connect(_on_scan_area_exited)

# 设置通关模式
func _setup_completed_mode() -> void:
	# 删除密码文件
	if password_file and is_instance_valid(password_file):
		# 断开信号连接
		if password_file.body_entered.is_connected(_on_password_file_obtained):
			password_file.body_entered.disconnect(_on_password_file_obtained)
		password_file.queue_free()
		password_file = null
	
	# 只显示主页
	_show_home()
	
	DebugHelper.log("Antivirus in completed mode")

# 设置正常模式
func _setup_normal_mode() -> void:
	# 隐藏密码文件（只在查看隔离区时显示）
	if password_file and is_instance_valid(password_file):
		password_file.visible = false
		password_file.monitoring = false
	
	# 启用所有按钮
	if quarantine:
		quarantine.disabled = false
	
	# 设置中间区域
	_setup_half_area()
	
	# 显示主页
	_show_home()
	
	DebugHelper.log("Antivirus in normal mode")

# 设置中间区域位置
func _setup_half_area() -> void:
	if camera_2d and half_area:
		var target_x = camera_2d.limit_right / 2.0
		half_area.global_position.x = target_x
		last_area.global_position.x = target_x * 1.8
		DebugHelper.log("Half area positioned at x=%s" % target_x)

# 状态切换函数
func change_state(new_state: GameState) -> void:
	current_state = new_state
	DebugHelper.log("State changed to: %s" % GameState.keys()[new_state])
	
	match current_state:
		GameState.NOT_STARTED:
			_show_home()
		GameState.QUARANTINE_VIEW:
			_show_quarantine()
		GameState.GAME_RUNNING:
			_start_game()

# UI 显示函数
func _show_home() -> void:
	if home:
		home.visible = true
	if quarantine_area:
		quarantine_area.visible = false
	DebugHelper.log("Showing home page")

func _show_quarantine() -> void:
	if home:
		home.visible = false
	if quarantine_area:
		quarantine_area.visible = true
	# 只在未通关时显示密码文件
	if password_file and is_instance_valid(password_file):
		password_file.visible = true
		password_file.monitoring = true
	
	# 触发antivirus_enter对话（仅第一次）
	if not antivirus_enter_shown:
		antivirus_enter_shown = true
		_trigger_dialogue("antivirus_enter", true)
	
	DebugHelper.log("Showing quarantine area")

func _hide_all_ui() -> void:
	if home:
		home.visible = false
	if quarantine_area:
		quarantine_area.visible = false

# 按钮事件处理
func _on_quick_found_pressed() -> void:
	DebugHelper.log("Quick scan button pressed")
	change_state(GameState.QUICK_SCAN)
	_start_quick_scan()

func _on_quarantine_pressed() -> void:
	if is_completed:
		DebugHelper.log("Quarantine disabled - already completed")
		return
	DebugHelper.log("Quarantine button pressed")
	change_state(GameState.QUARANTINE_VIEW)

# 快速检查功能
func _start_quick_scan() -> void:
	_show_progress_window("quick")

func _show_progress_window(type: String) -> void:
	if not prograss_window or not prograss_logic:
		DebugHelper.log("Progress window or logic not found!")
		return
	
	# 设置位置
	if type == "auto":
		# 自动查杀：随机位置
		var pos = _get_random_screen_position()
		prograss_window.position = pos
		DebugHelper.log("Progress window shown at %s for auto scan" % pos)
	else:
		# 快速查杀：居中在杀毒软件窗口
		if win and is_instance_valid(win):
			var center_x = win.position.x + (win.size.x - prograss_window.size.x) / 2
			var center_y = win.position.y + (win.size.y - prograss_window.size.y) / 2
			prograss_window.position = Vector2i(center_x, center_y)
			DebugHelper.log("Progress window centered in antivirus window at %s" % prograss_window.position)
	
	# 显示窗口 - 使用show()方法而不是visible属性
	prograss_window.show()
	
	# 启动扫描
	prograss_logic.start_scan(type)

func _get_random_screen_position() -> Vector2:
	var screen_size = DisplayServer.screen_get_size()
	var window_size = prograss_window.size
	var margin = 50
	var x = randi_range(margin, int(screen_size.x - window_size.x - margin))
	var y = randi_range(margin, int(screen_size.y - window_size.y - margin))
	return Vector2(x, y)

# 进度窗口关闭处理
func _on_progress_window_closed() -> void:
	DebugHelper.log("Progress window closed")
	if current_state == GameState.QUICK_SCAN:
		# 快速检查完成，返回主页
		change_state(GameState.NOT_STARTED)
	elif current_state == GameState.GAME_RUNNING:
		# 自动查杀被关闭，重新计时
		DebugHelper.log("Auto scan cancelled, restarting countdown")
		_start_auto_scan_countdown()

func _on_scan_completed(type: String) -> void:
	DebugHelper.log("Scan completed: %s" % type)
	if type == "auto":
		# 自动查杀完成，关闭整个杀毒软件窗口
		call_deferred("_close_window")

# 关闭窗口函数
func _close_window() -> void:
	if win and is_instance_valid(win):
		win.close_requested.emit()
		DebugHelper.log("Antivirus window closing")

# 密码文件获取处理
func _on_password_file_obtained(body: Node2D) -> void:
	if body is Player:
		player_has_file = true
		DebugHelper.log("Player obtained password file")
		_start_game_sequence()

# 游戏开始序列
func _start_game_sequence() -> void:
	# 触发antivirus_alert对话（仅第一次）
	if not antivirus_alert_shown:
		antivirus_alert_shown = true
		_trigger_dialogue("antivirus_alert", true)
		# 等待对话结束后再继续
		await get_tree().create_timer(1.0).timeout
	
	# 窗口抖动
	if win:
		win.shake(20, 15.0, 0.5, true)  # amplitude, frequency, duration, damped
	bgm_player.play()
	
	# 切换状态
	change_state(GameState.GAME_RUNNING)

# 创建自动查杀计时器
func _create_auto_scan_timer() -> void:
	auto_scan_timer = Timer.new()
	auto_scan_timer.one_shot = true
	auto_scan_timer.timeout.connect(_trigger_auto_scan)
	add_child(auto_scan_timer)
	DebugHelper.log("Auto scan timer created")

# 中间区域触发处理
func _on_half_area_entered(body: Node2D) -> void:
	if body is Player and not half_area_triggered:
		half_area_triggered = true
		_start_auto_scan_countdown()
		DebugHelper.log("Player entered half area, auto scan countdown started")

# 开始自动查杀倒计时
func _start_auto_scan_countdown() -> void:
	var delay = randf_range(4.0, 8.0)
	auto_scan_timer.start(delay)
	DebugHelper.log("Auto scan will trigger in %.1f seconds" % delay)

# 触发自动查杀
func _trigger_auto_scan() -> void:
	if current_state != GameState.GAME_RUNNING:
		return
	DebugHelper.log("Auto scan triggered!")
	_show_progress_window("auto")

# 玩家逃脱检测
func _check_player_escape() -> void:
	var player = win.get_node_or_null("Player")
	if player == null and is_player_in and player_has_file:
		# 玩家带着文件离开了窗口
		call_deferred("_handle_player_escape")
		is_player_in = false  # 防止重复触发

# 玩家逃脱处理
func _handle_player_escape() -> void:
	DebugHelper.log("Player escaped with file!")
	
	# 不在这里触发对话，让player.gd在on_window_exited中触发
	
	# 标记通关
	_mark_completed()
	
	# 窗口抖动
	if win and is_instance_valid(win):
		win.shake(10, 15.0, 0.5, true)  # amplitude, frequency, duration, damped
	await get_tree().create_timer(0.5).timeout
	
	# 关闭窗口
	_close_window()

# 标记通关
func _mark_completed() -> void:
	is_completed = true
	# 使用全局存档系统保存通关状态
	SaveManager.update_save_field("antivirus_completed", true)
	DebugHelper.log("Antivirus game completed and saved!")

func _start_game() -> void:
	_hide_all_ui()
	game_started = true
	enemy_current_speed = enemy_base_speed
	
	# 启用相机跟随
	if camera_2d and Global.player:
		visible = true
		camera_2d.player = Global.player
		DebugHelper.log("Camera following player")
	var tween:Tween = create_tween()
	tween.tween_property(camera_2d,"zoom",Vector2.ONE*1.5,.5).set_delay(1)
	DebugHelper.log("Game started!")

func _process(delta: float) -> void:
	if not win or not is_instance_valid(win):
		return
		
	var player = win.get_node_or_null("Player")
	
	# 玩家进入检测
	if is_player_in == false && player != null:
		is_player_in = true
		DebugHelper.log("Player entered antivirus window")
	
	# 玩家逃脱检测
	if current_state == GameState.GAME_RUNNING:
		_check_player_escape()
	
	# 只在游戏运行状态更新游戏逻辑
	if current_state == GameState.GAME_RUNNING:
		_update_enemy_movement(delta)
		_update_light_scanning(delta)
		_update_folder_spawning(delta)

func _update_enemy_movement(delta: float) -> void:
	if not enemy or not is_instance_valid(enemy):
		return
	
	# 处理加速状态
	if enemy_accelerated:
		enemy_acceleration_timer += delta
		if enemy_acceleration_timer >= enemy_acceleration_duration:
			# 加速结束，恢复正常速度
			enemy_accelerated = false
			enemy_acceleration_timer = 0.0
			enemy_current_speed = enemy_base_speed
			DebugHelper.log("Enemy decelerated")
	
	# 移动敌人
	if enemy_current_speed > 0:
		enemy.velocity.x = enemy_current_speed
		enemy.move_and_slide()

func _update_light_scanning(delta: float) -> void:
	if not point_light_2d or not is_instance_valid(point_light_2d):
		return
	
	if light_scanning:
		# 光源正在扫描，向右加速移动
		bgm_player.stream_paused = true
		var light_local_pos = point_light_2d.position
		light_local_pos.x += light_scan_speed * delta
		
		# 检查是否到达相机右限制
		var light_global_x = point_light_2d.global_position.x
		if light_global_x >= camera_right_limit:
			# 到达右限制，停止扫描，重置位置
			light_scanning = false
			if enemy and is_instance_valid(enemy):
				point_light_2d.position.x = enemy.position.x
			light_pause_timer = 0.0
			# 随机下次暂停时间（5-10秒）
			light_pause_interval = randf_range(5.0, 10.0)
			DebugHelper.log("Light scan completed, next pause in %.1fs" % light_pause_interval)
		else:
			point_light_2d.position = light_local_pos
	else:
		# 光源暂停中，等待下次扫描
		bgm_player.stream_paused = false
		light_pause_timer += delta
		if light_pause_timer >= light_pause_interval:
			# 开始新的扫描
			light_scanning = true
			point_light_2d.position.x = 0  # 重置光源位置
			DebugHelper.log("Light scanning started")

func _update_folder_spawning(delta: float) -> void:
	if not win or not is_instance_valid(win):
		return
		
	var player = win.get_node_or_null("Player")
	if not player or not is_instance_valid(player):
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
	
	DebugHelper.log("Spawned %s folder at %s" % [folder.type, folder.global_position])

func _on_scan_area_entered(body: Node) -> void:
	if body is Player:
		DebugHelper.log("Player entered scan area")
		# 检查玩家是否被绿色文件夹覆盖
		if player_covered_by_green:
			DebugHelper.log("Player protected by green folder")
		elif player_covered_by_red:
			DebugHelper.log("Player exposed by red folder - triggering acceleration!")
			_trigger_enemy_acceleration()
		else:
			DebugHelper.log("Player detected - triggering acceleration!")
			_trigger_enemy_acceleration()

func _on_scan_area_exited(body: Node) -> void:
	if body is Player:
		DebugHelper.log("Player exited scan area")

func _on_death_area_entered(body: Node) -> void:
	if body is Player:
		DebugHelper.log("Player caught by enemy")
		call_deferred("_handle_player_death")

func _handle_player_death() -> void:
	# 清除玩家文件背包
	if Global.player and Global.player.has_method("clear_file_bag"):
		Global.player.clear_file_bag()
	
	# 关闭窗口
	_close_window()

func _request_window_close() -> void:
	"""延迟调用的窗口关闭请求函数"""
	if win and is_instance_valid(win):
		win.close_requested.emit()
	if death_area and is_instance_valid(death_area):
		death_area.queue_free()

func _on_folder_cover(type: String) -> void:
	DebugHelper.log("Folder cover: %s" % type)
	if type == "Green":
		player_covered_by_green = true
	elif type == "Red":
		player_covered_by_red = true
		# 红色文件夹覆盖时立即触发加速
		if win and is_instance_valid(win) and area_2d and is_instance_valid(area_2d):
			var player = win.get_node_or_null("Player")
			if player and area_2d.overlaps_body(player):
				_trigger_enemy_acceleration()

func _on_folder_discover(type: String) -> void:
	DebugHelper.log("Folder discover: %s" % type)
	if type == "Green":
		player_covered_by_green = false
	elif type == "Red":
		player_covered_by_red = false

func _trigger_enemy_acceleration() -> void:
	if not enemy_accelerated:
		enemy_accelerated = true
		enemy_acceleration_timer = 0.0
		enemy_current_speed = enemy_base_speed * enemy_acceleration_multiplier
		DebugHelper.log("Enemy accelerated to %s" % enemy_current_speed)

# 文件夹扫描计数（每个文件夹被扫描2次后消失）
func _on_folder_scanned(folder: Node) -> void:
	if not folder or not is_instance_valid(folder):
		return

	DebugHelper.log("Folder scanned twice, removing")
	active_folders.erase(folder)
	folder.queue_free()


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
		DebugHelper.log("[AntivirusGame] 已加载对话文件: %s" % dialogue_path)
	else:
		DebugHelper.log("[AntivirusGame] 对话文件不存在: %s" % dialogue_path)

func _trigger_dialogue(title: String, freeze_player: bool) -> void:
	"""触发对话"""
	if dialogue_resource == null:
		DebugHelper.log("[AntivirusGame] 对话资源为空，跳过对话: %s" % title)
		return
	
	var player = win.get_node_or_null("Player") if win else null
	if player == null or not is_instance_valid(player):
		player = Global.player
	
	if player == null or not is_instance_valid(player):
		DebugHelper.log("[AntivirusGame] 玩家不存在，跳过对话: %s" % title)
		return
	
	DebugHelper.log("[AntivirusGame] 触发对话: %s, 冻结玩家: %s" % [title, freeze_player])
	
	# 启动对话
	_start_dialogue(title, player, freeze_player)

func _start_dialogue(title: String, player: Node, freeze_player: bool) -> void:
	"""启动对话"""
	var balloon_scene = load("res://dialogue/balloon.tscn")
	var balloon = balloon_scene.instantiate()
	
	# 将气泡添加到场景树
	add_child(balloon)
	
	# 根据对话类型设置说话者
	if title == "antivirus_alert":
		# antivirus_alert需要Monster点
		# Monster点需要转换为屏幕坐标
		var monster_screen_pos = _get_monster_screen_position()
		
		# 创建临时节点作为Monster的说话位置
		var monster_speaker = Node2D.new()
		monster_speaker.name = "MonsterSpeaker"
		add_child(monster_speaker)
		monster_speaker.global_position = monster_screen_pos
		
		# 设置多说话者
		if balloon.has_method("set_speaker_map_with_offsets"):
			balloon.set_speaker_map_with_offsets(
				{
					"Mio": player,
					"Monster": monster_speaker
				},
				{
					"Mio": Vector2(0, -100),
					"Monster": Vector2(0, -100)
				},
				Vector2(0, -100)
			)
		
		# 对话结束后清理临时节点
		if balloon.has_signal("dialogue_ended"):
			balloon.dialogue_ended.connect(func(_res): 
				if is_instance_valid(monster_speaker):
					monster_speaker.queue_free()
				_on_dialogue_ended(_res, freeze_player, player)
			)
	else:
		# 其他对话只有Mio
		if balloon.has_method("set_speaker_map_with_offsets"):
			balloon.set_speaker_map_with_offsets(
				{"Mio": player},
				{"Mio": Vector2(0, -100)},
				Vector2(0, -100)
			)
		
		# 连接对话结束信号
		if balloon.has_signal("dialogue_ended"):
			balloon.dialogue_ended.connect(func(_res): _on_dialogue_ended(_res, freeze_player, player))
	
	# 启动对话
	if balloon.has_method("start"):
		balloon.start(dialogue_resource, title, [])
	
	# 如果需要冻结玩家
	if freeze_player and player and player.has_method("freeze"):
		player.freeze()

func _get_monster_screen_position() -> Vector2:
	"""获取Monster对话点位置（相对于玩家左侧540像素）"""
	var player = win.get_node_or_null("Player") if win else null
	if player == null or not is_instance_valid(player):
		player = Global.player
	
	if player and is_instance_valid(player):
		# Monster点在玩家左侧540像素
		return player.global_position + Vector2(-540, 0)
	
	# 如果没有玩家，返回默认位置
	return Vector2(0, 700)

func _on_dialogue_ended(_resource: DialogueResource, freeze_player: bool, player: Node) -> void:
	"""对话结束回调"""
	DebugHelper.log("[AntivirusGame] 对话结束")
	
	# 如果之前冻结了玩家，现在解冻
	if freeze_player and player and is_instance_valid(player) and player.has_method("set_paused"):
		player.set_paused(false)

extends Control
class_name Main

@onready var foreground: Node2D = %Foreground
@onready var soft_ware_container: VFlowContainer = %SoftWareContainer

func _ready() -> void:
	# 添加到 main_screen 组，供 explorer_state 查找
	add_to_group("main_screen")
	
	Global.main = self
	# 加载设置
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(Global.current_setting["MASTER"]))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("BGM"), linear_to_db(Global.current_setting["BGM"]))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(Global.current_setting["SFX"]))
	# 应用音频设置

func start_dialogue(
	dialogue_resource: DialogueResource,
	title: String,
	speaker: Node2D,
	anchor_offset: Vector2 = Vector2(0, -50),
	extra_game_states: Array = []
) -> void:
	"""
	启动对话，气泡会跟随说话者（单个说话者）
	
	参数:
	- dialogue_resource: 对话资源
	- title: 对话标题
	- speaker: 说话者节点（用于定位气泡）
	- anchor_offset: 相对于说话者的偏移量（默认在头顶上方50像素）
	- extra_game_states: 额外的游戏状态
	"""
	var balloon_scene = load("res://dialogue/balloon.tscn")
	var balloon = balloon_scene.instantiate()
	
	# 将气泡添加到场景树
	add_child(balloon)
	
	# 设置气泡跟随说话者
	if balloon.has_method("set_follow_target"):
		balloon.set_follow_target(speaker, anchor_offset)
	
	# 启动对话
	if balloon.has_method("start"):
		balloon.start(dialogue_resource, title, extra_game_states)
	
	var speaker_name = "无" if speaker == null else str(speaker.name)
	DebugHelper.log("[FakeScreen] 启动对话: %s, 说话者: %s" % [title, speaker_name])


func start_dialogue_multi(
	dialogue_resource: DialogueResource,
	title: String,
	speakers: Dictionary,
	anchor_offset: Vector2 = Vector2(0, -50),
	extra_game_states: Array = []
) -> void:
	"""
	启动对话，支持多个说话者（气泡会根据当前对话角色自动切换跟随目标）
	所有角色使用相同的偏移量
	
	参数:
	- dialogue_resource: 对话资源
	- title: 对话标题
	- speakers: 说话者映射 Dictionary，键为角色名，值为Node2D节点
	  例如: {"Anchor": player_node, "Lucien": npc1_node, "Creep": npc2_node}
	- anchor_offset: 相对于说话者的偏移量（默认在头顶上方50像素）
	- extra_game_states: 额外的游戏状态
	"""
	var balloon_scene = load("res://dialogue/balloon.tscn")
	var balloon = balloon_scene.instantiate()
	
	# 将气泡添加到场景树
	add_child(balloon)
	
	# 设置多说话者映射
	if balloon.has_method("set_speaker_map"):
		balloon.set_speaker_map(speakers, anchor_offset)
	
	# 启动对话
	if balloon.has_method("start"):
		balloon.start(dialogue_resource, title, extra_game_states)
	
	DebugHelper.log("[FakeScreen] 启动多人对话: %s, %d 个说话者" % [title, speakers.size()])


func start_dialogue_multi_with_offsets(
	dialogue_resource: DialogueResource,
	title: String,
	speakers: Dictionary,
	offsets: Dictionary,
	default_offset: Vector2 = Vector2(0, -50),
	extra_game_states: Array = []
) -> void:
	"""
	启动对话，支持多个说话者，每个角色可以有不同的偏移量
	
	参数:
	- dialogue_resource: 对话资源
	- title: 对话标题
	- speakers: 说话者映射 Dictionary，键为角色名，值为Node2D节点
	  例如: {"Anchor": player_node, "Lucien": npc1_node, "Creep": npc2_node}
	- offsets: 偏移量映射 Dictionary，键为角色名，值为Vector2偏移量
	  例如: {"Anchor": Vector2(0, -60), "Lucien": Vector2(20, -50), "Creep": Vector2(-20, -40)}
	- default_offset: 默认偏移量（如果某个角色没有指定偏移）
	- extra_game_states: 额外的游戏状态
	
	示例:
	fake_screen.start_dialogue_multi_with_offsets(
		dialogue_resource,
		"start",
		{
			"Anchor": player_node,
			"Lucien": npc1_node,
			"Creep": npc2_node
		},
		{
			"Anchor": Vector2(0, -60),    # 玩家气泡在头顶上方60像素
			"Lucien": Vector2(20, -50),   # Lucien气泡在右上方
			"Creep": Vector2(-20, -40)    # Creep气泡在左上方
		}
	)
	"""
	var balloon_scene = load("res://dialogue/balloon.tscn")
	var balloon = balloon_scene.instantiate()
	
	# 将气泡添加到场景树
	add_child(balloon)
	
	# 设置多说话者映射（带自定义偏移）
	if balloon.has_method("set_speaker_map_with_offsets"):
		balloon.set_speaker_map_with_offsets(speakers, offsets, default_offset)
	
	# 启动对话
	if balloon.has_method("start"):
		balloon.start(dialogue_resource, title, extra_game_states)
	
	DebugHelper.log("[FakeScreen] 启动多人对话（带自定义偏移）: %s, %d 个说话者, %d 个自定义偏移" % [title, speakers.size(), offsets.size()])

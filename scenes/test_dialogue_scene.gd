extends Node2D

# 测试动态对话气泡系统

@export var dialogue_resource: DialogueResource
@export var dialogue_title: String = "start"

@onready var player: CharacterBody2D = $Player
@onready var npc1: CharacterBody2D = $NPC1
@onready var npc2: CharacterBody2D = $NPC2
@onready var fake_screen: Control = $FakeScreen

var dialogue_started: bool = false

func _ready() -> void:
	DebugHelper.log("[TestDialogue] 测试场景已加载")
	
	# 设置玩家为全局引用
	if player:
		Global.player = player
	
	# 等待一帧确保所有节点准备就绪
	await get_tree().process_frame
	
	DebugHelper.log("[TestDialogue] 按 'T' 键启动对话测试")


func _unhandled_input(event: InputEvent) -> void:
	# 按 T 键启动对话
	if event.is_action_pressed("ui_text_completion_accept") or (event is InputEventKey and event.keycode == KEY_T and event.is_pressed()):
		if not dialogue_started:
			start_test_dialogue()
			get_viewport().set_input_as_handled()


func start_test_dialogue() -> void:
	"""启动测试对话"""
	if dialogue_started:
		return
	
	dialogue_started = true
	DebugHelper.log("[TestDialogue] 启动对话测试")
	
	if not dialogue_resource:
		DebugHelper.log("[TestDialogue] 错误: 未设置对话资源")
		return
	
	if not fake_screen:
		DebugHelper.log("[TestDialogue] 错误: 未找到 FakeScreen")
		return
	
	# 创建说话者映射
	var speakers = {}
	
	if player:
		speakers["Anchor"] = player
		speakers["旁白"] = player  # 旁白也跟随玩家
	
	if npc1:
		speakers["Lucien"] = npc1
	
	if npc2:
		speakers["Creep"] = npc2
	
	DebugHelper.log("[TestDialogue] 说话者映射: %s" % str(speakers.keys()))
	
	# 启动多人对话
	if fake_screen.has_method("start_dialogue_multi"):
		fake_screen.start_dialogue_multi(
			dialogue_resource,
			dialogue_title,
			speakers,
			Vector2(0, -60)  # 在头顶上方60像素
		)
	else:
		DebugHelper.log("[TestDialogue] 错误: FakeScreen 没有 start_dialogue_multi 方法")


func _on_dialogue_ended() -> void:
	"""对话结束回调"""
	dialogue_started = false
	DebugHelper.log("[TestDialogue] 对话已结束，可以再次按 'T' 重新开始")

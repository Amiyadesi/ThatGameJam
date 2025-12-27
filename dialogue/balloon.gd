extends CanvasLayer
class_name Balloon


const DIALOGUE_PITCHES = {
	Creep = 1.1,
	Anchor = 0.9, 
	Lucien = 0.8,
	旁白 = 1.0,
}

const DIALOGUE_HEAD_POS = {
	Anchor = Vector2(4,-1),
	旁白 = Vector2(4,-1)
}

const DIALOGUE_NAME_SCALE = {
	Creep = Vector2(.9,.7)
}

const DIALOGUE_NAME_POS = {
	Anchor = Vector2(16,9),
	Lucien = Vector2(-26,6),
	Creep = Vector2(-26,12),
	旁白 = Vector2(25,11),
	"？？？" = Vector2(-14,12),
}

const DIALOGUE_TEXTURE = {
	#Anchor = {
		#BS = preload("res://assets/dialogue/Anchor.png"),
		#JY = preload("res://assets/dialogue/Anchor/Anchor_jy.png"), ##坚毅,但感觉好像没差和BS比?
		#O = preload("res://assets/dialogue/Anchor/Anchor_O.png"), ##😮
		#Wink = preload("res://assets/dialogue/Anchor/Anchor_Wink.png") ##Wink~
		#},
	#Lucien = {
		#BS = preload("res://assets/dialogue/Lucien.png"),
		#JY = preload("res://assets/dialogue/L/L_jy.png"), ##惊讶
		#KZ = preload("res://assets/dialogue/L/L_kz.png"), ##狂躁
		#SW = preload("res://assets/dialogue/L/L_sw.png"), ##失望
		#ZM = preload("res://assets/dialogue/L/L_zm.png"), ##皱眉
		#SR = preload("res://assets/dialogue/L/L_sr.png") ##释然
		#},
	#Creep = {
		#BS = preload("res://assets/dialogue/C-basic.png"),
		#SR = preload("res://assets/dialogue/C/C_sr.png"), ##释然
		#HAN = preload("res://assets/dialogue/C/C_han.png"), ##汗😓
		#HJ = preload("res://assets/dialogue/C/C_hj.png"), ##幻觉
		#ZZ = preload("res://assets/dialogue/C/C_zz.png"), ##自责
		#KX = preload("res://assets/dialogue/C/C_kx.png") ##苦笑
	#},
	#"？？？" = {
		#BS = preload("res://assets/dialogue/B/black.png")
	#},
	#旁白 = {
		#BS = preload("res://assets/dialogue/pb.png")
	#}
}

const DIALOGUE_BG_TEXTURE = {}
	#Anchor = {
		#BG = preload("res://assets/dialogue/zhujue_duihua.png"),
		#NAME = preload("res://assets/dialogue/zhujue_mingzi.png"),
		#HEAD = preload("res://assets/dialogue/zhujue_touxiang.png")
		#},
	#旁白 = {
		#BG = preload("res://assets/dialogue/zhujue_duihua.png"),
		#NAME = preload("res://assets/dialogue/zhujue_mingzi.png"),
		#HEAD = preload("res://assets/dialogue/zhujue_touxiang.png")
	#},
	#Lucien = {
		#BG = preload("res://assets/dialogue/lucien_duihua.png"),
		#NAME = preload("res://assets/dialogue/L_mingzi.png"),
		#HEAD = preload("res://assets/dialogue/L_touxiang.png")
		#},
	#Creep = {
		#BG = preload("res://assets/dialogue/C/C_bg.png"),
		#NAME = preload("res://assets/dialogue/C/C_name.png"),
		#HEAD = preload("res://assets/dialogue/C/C_head.png")
	#},
	#"？？？" = {
		#BG = preload("res://assets/dialogue/B/B_duihua.png"),
		#NAME = preload("res://assets/dialogue/B/B_xingming.png"),
		#HEAD = preload("res://assets/dialogue/B/B_touxiang.png")
		#
	#}
#}


@export var response_template: Node
@export var file_suffix: String = ""

@onready var talk_sound: AudioStreamPlayer = $TalkSound
@onready var balloon: ColorRect = $Balloon
@onready var margin: MarginContainer = $Balloon / Margin
@onready var character_portrait: TextureRect = $Balloon / Margin / HBox / Portrait / TextureRect
@onready var character_label: RichTextLabel = $Balloon/Margin/HBox/VBox/Control/CharacterLabel
@onready var dialogue_label: DialogueLabel = $Balloon / Margin / HBox / VBox / DialogueLabel
@onready var responses_menu: VBoxContainer = $Balloon / Margin / HBox / VBox / Responses
@onready var portrait: Control = $Balloon/Margin/HBox/Portrait
@onready var h_box: HBoxContainer = $Balloon/Margin/HBox
@onready var v_box: VBoxContainer = $Balloon/Margin/HBox/VBox
@onready var temp: Control = $Balloon/Margin/HBox/Temp
@onready var bg_texture: TextureRect = $Balloon/BGtexture
@onready var head_texture: TextureRect = $Balloon/Margin/HBox/Portrait/HeadTexture
@onready var name_texture: TextureRect = $Balloon/Margin/HBox/Portrait/NameTexture


var resource: DialogueResource


var temporary_game_states: Array = []


var is_waiting_for_input: bool = false

var current_str:String

# 跟随目标相关变量
var follow_target: Node2D = null
var follow_offset: Vector2 = Vector2(0, -50)
var is_following: bool = false
var speaker_map: Dictionary = {}  # 存储角色名到Node2D的映射

var dialogue_line: DialogueLine:
	set(next_dialogue_line):
		if not next_dialogue_line:
			queue_free()
			return

		is_waiting_for_input = false

		for child in responses_menu.get_children():
			responses_menu.remove_child(child)
			child.queue_free()

		dialogue_line = next_dialogue_line
		
		# 根据当前对话角色切换跟随目标
		if is_following and not dialogue_line.character.is_empty():
			_update_follow_target_for_character(dialogue_line.character)

		character_label.visible = not dialogue_line.character.is_empty()
		character_label.text = tr(dialogue_line.character, "dialogue")
		if dialogue_line.character.is_empty():
			character_portrait.texture = null
		else:
			var current_character_texture:Dictionary = DIALOGUE_TEXTURE.get(dialogue_line.character, {})
			if current_str == "":
				character_portrait.texture = current_character_texture.get("BS",null)
			else:
				character_portrait.texture = current_character_texture.get(current_str,current_character_texture.get("BS",null))

		dialogue_label.modulate.a = 0
		dialogue_label.custom_minimum_size.x = dialogue_label.get_parent().size.x - 1
		dialogue_label.dialogue_line = dialogue_line


		responses_menu.modulate.a = 0
		if dialogue_line.responses.size() > 0:
			for response in dialogue_line.responses:

				var item: RichTextLabel = response_template.duplicate(0)
				item.name = "Response%d" % responses_menu.get_child_count()
				if not response.is_allowed:
					item.name = String(item.name) + "Disallowed"
					item.modulate.a = 0.4
				item.text = response.text
				item.show()
				responses_menu.add_child(item)


		balloon.show()

		dialogue_label.modulate.a = 1
		dialogue_label.type_out()
		await dialogue_label.finished_typing


		if dialogue_line.responses.size() > 0:
			responses_menu.modulate.a = 1
			configure_menu()
		elif dialogue_line.time != "":
			var time = dialogue_line.text.length() * 0.02 if dialogue_line.time == "auto" else dialogue_line.time.to_float()
			await get_tree().create_timer(time).timeout
			next(dialogue_line.next_id)
		else:
			is_waiting_for_input = true
			balloon.focus_mode = Control.FOCUS_ALL
			balloon.grab_focus()
	get:
		return dialogue_line


func _ready() -> void :
	response_template.hide()
	balloon.hide()
	dialogue_label.meta_clicked.connect( func(meta): OS.shell_open(str(meta)))
	Engine.get_singleton("DialogueManager").mutated.connect(_on_mutated)


func _process(delta: float) -> void:
	if is_following and follow_target != null and is_instance_valid(follow_target):
		_update_balloon_position()


func set_follow_target(target: Node2D, offset: Vector2 = Vector2(0, -50)) -> void:
	"""设置气泡跟随的目标（单个目标模式）"""
	follow_target = target
	follow_offset = offset
	is_following = true
	speaker_map.clear()  # 清空多说话者映射
	DebugHelper.log("[Balloon] 设置跟随目标: %s, 偏移: %s" % [target.name if target else "无", offset])


func set_speaker_map(speakers: Dictionary, offset: Vector2 = Vector2(0, -50)) -> void:
	"""
	设置多个说话者的映射
	
	参数:
	- speakers: Dictionary，键为角色名（字符串），值为Node2D节点
	- offset: 相对于说话者的偏移量
	
	示例:
	balloon.set_speaker_map({
		"Anchor": player_node,
		"Lucien": npc1_node,
		"Creep": npc2_node
	})
	"""
	speaker_map = speakers
	follow_offset = offset
	is_following = true
	follow_target = null  # 清空单一目标
	DebugHelper.log("[Balloon] 设置多说话者映射: %d 个角色" % speakers.size())


func _update_follow_target_for_character(character_name: String) -> void:
	"""根据当前对话角色更新跟随目标"""
	if speaker_map.has(character_name):
		var new_target = speaker_map[character_name]
		if new_target != null and is_instance_valid(new_target):
			follow_target = new_target
			DebugHelper.log("[Balloon] 切换跟随目标到: %s (%s)" % [character_name, new_target.name])
		else:
			DebugHelper.log("[Balloon] 警告: 角色 %s 的节点无效" % character_name)
	else:
		# 如果没有找到对应的说话者，保持当前目标或使用默认
		DebugHelper.log("[Balloon] 未找到角色 %s 的映射，保持当前目标" % character_name)


func _update_balloon_position() -> void:
	"""更新气泡位置以跟随目标"""
	if not follow_target or not is_instance_valid(follow_target):
		is_following = false
		return
	
	# 获取目标在屏幕上的位置
	var target_screen_pos = _get_target_screen_position()
	
	# 应用偏移
	var balloon_pos = target_screen_pos + follow_offset
	
	# 获取屏幕尺寸
	var viewport_size = get_viewport().get_visible_rect().size
	var balloon_size = balloon.size
	
	# 检测说话者的朝向（如果有body或sprite）
	var speaker_facing_right = true
	if "body" in follow_target and follow_target.body != null:
		speaker_facing_right = follow_target.body.scale.x > 0
	elif follow_target is Sprite2D:
		speaker_facing_right = not follow_target.flip_h
	elif "heading" in follow_target:
		speaker_facing_right = follow_target.heading.x >= 0
	
	# 根据朝向调整水平位置
	if speaker_facing_right:
		# 朝右，气泡在右侧
		balloon_pos.x += 50
	else:
		# 朝左，气泡在左侧
		balloon_pos.x -= balloon_size.x + 50
	
	# 边界检测 - 水平方向
	if balloon_pos.x < 20:
		# 太靠左，移到右侧
		balloon_pos.x = target_screen_pos.x + 50
	elif balloon_pos.x + balloon_size.x > viewport_size.x - 20:
		# 太靠右，移到左侧
		balloon_pos.x = target_screen_pos.x - balloon_size.x - 50
	
	# 边界检测 - 垂直方向（默认向下延展）
	if balloon_pos.y + balloon_size.y > viewport_size.y - 20:
		# 超出底部，向上延展
		balloon_pos.y = target_screen_pos.y - balloon_size.y + follow_offset.y
	
	# 确保不超出顶部
	if balloon_pos.y < 20:
		balloon_pos.y = 20
	
	# 设置气泡位置
	balloon.global_position = balloon_pos


func _get_target_screen_position() -> Vector2:
	"""获取目标在屏幕坐标系中的位置"""
	if not follow_target or not is_instance_valid(follow_target):
		return Vector2.ZERO
	
	# 查找目标所在的窗口和viewport
	var target_window: Window = follow_target.get_window()
	var target_viewport: Viewport = follow_target.get_viewport()
	
	# 获取canvas变换（包含相机效果）
	var canvas_tf: Transform2D = Transform2D.IDENTITY
	if target_viewport != null:
		canvas_tf = target_viewport.get_canvas_transform()
	
	# 将目标的全局位置通过canvas变换转换到屏幕坐标
	var screen_pos: Vector2 = canvas_tf * follow_target.global_position
	
	# 如果目标在子窗口中，需要加上窗口的OS位置
	if target_window != null and target_window != get_window():
		var window_origin_os: Vector2 = Vector2(target_window.position)
		screen_pos += window_origin_os
	
	return screen_pos


func _unhandled_input(_event: InputEvent) -> void :

	get_viewport().set_input_as_handled()



func start(dialogue_resource: DialogueResource, title: String, extra_game_states: Array = []) -> void :
	temporary_game_states = extra_game_states
	is_waiting_for_input = false
	resource = dialogue_resource
	self.dialogue_line = await resource.get_next_dialogue_line(title, temporary_game_states)
	if dialogue_line != null:
		change_balloon_visual()

func change_texture(_str:String) -> void:
	current_str = _str
	var current_character_texture :Dictionary = DIALOGUE_TEXTURE.get(dialogue_line.character,{}) 
	if !current_character_texture.is_empty():
		var texture = current_character_texture.get(_str,null)
		if texture != null:
			character_portrait.texture = texture


func change_balloon_visual() -> void:
	if dialogue_line.character in ["Anchor","旁白"]:
		change_haeding(Vector2.RIGHT)
	else:
		change_haeding(Vector2.LEFT)
	var dic :Dictionary = DIALOGUE_BG_TEXTURE.get(dialogue_line.character,{})
	if !dic.is_empty():
		bg_texture.texture = dic.get("BG",null)
		name_texture.texture = dic.get("NAME",null)
		head_texture.texture = dic.get("HEAD",null)
	character_label.position = DIALOGUE_NAME_POS.get(dialogue_line.character, Vector2.ZERO)
	#name_texture.scale = DIALOGUE_NAME_SCALE.get(dialogue_line.character,Vector2(1.28,1.2))
	head_texture.position = DIALOGUE_HEAD_POS.get(dialogue_line.character, Vector2.ZERO)



func next(next_id: String) -> void :
	self.dialogue_line = await resource.get_next_dialogue_line(next_id, temporary_game_states)
	change_balloon_visual()
	


func change_haeding(heading: Vector2) -> void:
	if heading == Vector2.RIGHT:
		character_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		#dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		# 这段代码示例要求当前脚本扩展的是 MarginContainer。
		margin.add_theme_constant_override("margin_left", 0)
		margin.add_theme_constant_override("margin_right", 40)
		if name_texture.scale.x < 0:
			name_texture.scale.x = -name_texture.scale.x
			name_texture.position.x += 150
		responses_menu.alignment = BoxContainer.ALIGNMENT_BEGIN
		v_box.reparent(temp)
		v_box.reparent(h_box,false)
	elif heading == Vector2.LEFT:
		character_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		#dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		margin.add_theme_constant_override("margin_left", 40)
		margin.add_theme_constant_override("margin_right", 0)
		if name_texture.scale.x > 0:
			name_texture.scale.x = -name_texture.scale.x
			name_texture.position.x -= 150
		responses_menu.alignment = BoxContainer.ALIGNMENT_END
		portrait.reparent(temp)
		portrait.reparent(h_box,false)



func configure_menu() -> void :
	balloon.focus_mode = Control.FOCUS_NONE

	var items = get_responses()
	for i in items.size():
		var item: Control = items[i]

		item.focus_mode = Control.FOCUS_ALL

		item.focus_neighbor_left = item.get_path()
		item.focus_neighbor_right = item.get_path()

		if i == 0:
			item.focus_neighbor_top = item.get_path()
			item.focus_previous = item.get_path()
		else:
			item.focus_neighbor_top = items[i - 1].get_path()
			item.focus_previous = items[i - 1].get_path()

		if i == items.size() - 1:
			item.focus_neighbor_bottom = item.get_path()
			item.focus_next = item.get_path()
		else:
			item.focus_neighbor_bottom = items[i + 1].get_path()
			item.focus_next = items[i + 1].get_path()

		item.mouse_entered.connect(_on_response_mouse_entered.bind(item))
		item.gui_input.connect(_on_response_gui_input.bind(item))

	items[0].grab_focus()



func get_responses() -> Array:
	var items: Array = []
	for child in responses_menu.get_children():
		if "Disallowed" in child.name: continue
		items.append(child)

	return items


func handle_resize() -> void :
	if not is_instance_valid(margin):
		call_deferred("handle_resize")
		return

	# 等待内容布局完成
	await get_tree().process_frame
	
	# 计算所需的最小尺寸
	var content_size = Vector2.ZERO
	
	# 对话标签的尺寸
	if dialogue_label and is_instance_valid(dialogue_label):
		content_size.y += dialogue_label.size.y
	
	# 响应菜单的尺寸
	if responses_menu and is_instance_valid(responses_menu) and responses_menu.get_child_count() > 0:
		content_size.y += responses_menu.size.y
	
	# 添加边距
	var margin_top = margin.get_theme_constant("margin_top")
	var margin_bottom = margin.get_theme_constant("margin_bottom")
	var margin_left = margin.get_theme_constant("margin_left")
	var margin_right = margin.get_theme_constant("margin_right")
	
	content_size.y += margin_top + margin_bottom + 20  # 额外间距
	content_size.x = margin.size.x
	
	# 设置气泡的最小尺寸
	balloon.custom_minimum_size = content_size
	balloon.size = content_size
	
	# 更新背景纹理尺寸以匹配气泡
	if bg_texture and is_instance_valid(bg_texture):
		bg_texture.size = balloon.size
	
	# 如果正在跟随目标，更新位置
	if is_following:
		_update_balloon_position()
	else:
		# 默认居中底部
		var viewport_size = balloon.get_viewport_rect().size
		balloon.global_position = Vector2((viewport_size.x - balloon.size.x) * 0.5, viewport_size.y - balloon.size.y)





func _on_mutated(_mutation: Dictionary) -> void :
	is_waiting_for_input = false
	balloon.hide()


func _on_response_mouse_entered(item: Control) -> void :
	if "Disallowed" in item.name: return

	item.grab_focus()


func _on_response_gui_input(event: InputEvent, item: Control) -> void :
	if "Disallowed" in item.name: return

	get_viewport().set_input_as_handled()

	if event is InputEventMouseButton and event.is_pressed() and event.button_index == 1:
		next(dialogue_line.responses[item.get_index()].next_id)
	elif event.is_action_pressed("interact") and item in get_responses():
		next(dialogue_line.responses[item.get_index()].next_id)


func _on_balloon_gui_input(event: InputEvent) -> void :
	if not is_waiting_for_input: return
	if dialogue_line.responses.size() > 0: return


	get_viewport().set_input_as_handled()

	if event is InputEventMouseButton and event.is_pressed() and event.button_index == 1:
		next(dialogue_line.next_id)
	elif event.is_action_pressed("interact") and get_viewport().gui_get_focus_owner() == balloon:
		next(dialogue_line.next_id)


func _on_margin_resized() -> void :
	handle_resize()


func _on_dialogue_label_spoke(letter: String, letter_index: int, speed: float) -> void :
	if not letter in [" ", "."]:
		var actual_speed: int = 4 if speed >= 1 else 2
		if letter_index % actual_speed == 0:
			talk_sound.play()
			var pitch = DIALOGUE_PITCHES.get(dialogue_line.character, 1)
			talk_sound.pitch_scale = randf_range(pitch - 0.1, pitch + 0.1)

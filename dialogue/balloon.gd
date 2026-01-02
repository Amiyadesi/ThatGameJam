extends CanvasLayer
class_name Balloon

# 对话结束信号
signal dialogue_ended(resource: DialogueResource)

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
@export var response_theme: Theme  # 响应按钮主题

@onready var talk_sound: AudioStreamPlayer = $TalkSound
@onready var balloon: ColorRect = $Balloon
@onready var margin: MarginContainer = $Balloon/Margin
@onready var character_label: RichTextLabel = %CharacterLabel
@onready var dialogue_label: DialogueLabel = %DialogueLabel
@onready var responses_menu: VBoxContainer = $Balloon/Margin/HBox/VBox/Responses
# 以下节点在当前balloon.tscn中不存在，已注释
#@onready var portrait: Control = $Balloon/Margin/HBox/Portrait
@onready var h_box: HBoxContainer = $Balloon/Margin/HBox
@onready var v_box: VBoxContainer = $Balloon/Margin/HBox/VBox
#@onready var temp: Control = $Balloon/Margin/HBox/Temp
@onready var bg_texture: Panel = $Balloon/BGtexture
#@onready var head_texture: TextureRect = $Balloon/Margin/HBox/Portrait/HeadTexture
#@onready var name_texture: TextureRect = $Balloon/Margin/HBox/Portrait/NameTexture


var resource: DialogueResource


var temporary_game_states: Array = []


var is_waiting_for_input: bool = false

var current_str:String

# 跟随目标相关变量
var follow_target: Node2D = null
var follow_offset: Vector2 = Vector2(0, -50)  # 默认偏移
var is_following: bool = false
var speaker_map: Dictionary = {}  # 存储角色名到Node2D的映射
var offset_map: Dictionary = {}  # 存储角色名到偏移量的映射

# 伪气球系统
var proxy_balloons: Dictionary = {}  # Window -> ProxyBalloon
var _last_state_hash: int = 0

var dialogue_line: DialogueLine:
	set(next_dialogue_line):
		if not next_dialogue_line:
			_cleanup_all_proxies()  # 清理伪气球
			# 发出对话结束信号
			dialogue_ended.emit(resource)
			
			# 解冻玩家（除了特定对话）
			if Global.player and Global.player.has_method("set_paused"):
				# 检查是否是需要保持冻结的对话
				var freeze_dialogues = ["awakening", "mio_folder_open", "mio_folder_end", "first_die"]
				var should_unfreeze = true
				
				# 如果当前对话在冻结列表中，不解冻
				if dialogue_line and dialogue_line.id in freeze_dialogues:
					should_unfreeze = false
				
				if should_unfreeze:
					Global.player.set_paused(false)
					DebugHelper.log("[Balloon] 对话结束，解冻玩家")
			
			queue_free()
			return

		is_waiting_for_input = false

		for child in responses_menu.get_children():
			responses_menu.remove_child(child)
			child.queue_free()

		dialogue_line = next_dialogue_line
		
		# 重置背景大小到默认状态（修复延迟问题）
		_reset_balloon_size()
		
		# 根据当前对话角色切换跟随目标
		if is_following and not dialogue_line.character.is_empty():
			_update_follow_target_for_character(dialogue_line.character)
			# 切换目标后，立即根据新目标的朝向设置背景翻转
			_update_background_flip_for_current_target()

		#character_label.visible = not dialogue_line.character.is_empty()
		character_label.text = tr(dialogue_line.character, "dialogue")
		#if dialogue_line.character.is_empty():
			#character_portrait.texture = null
		#else:
			#var current_character_texture:Dictionary = DIALOGUE_TEXTURE.get(dialogue_line.character, {})
			#if current_str == "":
				#character_portrait.texture = current_character_texture.get("BS",null)
			#else:
				#character_portrait.texture = current_character_texture.get(current_str,current_character_texture.get("BS",null))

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
				
				# 应用响应主题
				if response_theme:
					item.theme = response_theme
				item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				item.show()
				responses_menu.add_child(item)


		balloon.show()

		dialogue_label.modulate.a = 1
		dialogue_label.type_out()
		await dialogue_label.finished_typing
		
		# 对话文本打字完成后，调整气泡大小
		handle_resize()

		if dialogue_line.responses.size() > 0:
			responses_menu.modulate.a = 1
			configure_menu()
			# 添加响应选项后，再次调整气泡大小以适应选项
			handle_resize()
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


func _reset_balloon_size() -> void:
	"""重置气球大小到默认状态（修复延迟问题）"""
	if balloon and is_instance_valid(balloon):
		# 重置气球到最小尺寸
		balloon.custom_minimum_size = Vector2(574.72, 222.48)  # 默认最小尺寸
		balloon.size = balloon.custom_minimum_size
		
		# 重置背景纹理尺寸和pivot
		if bg_texture and is_instance_valid(bg_texture):
			bg_texture.size = balloon.size
			bg_texture.pivot_offset = balloon.size / 2.0
		
		DebugHelper.log("[Balloon] 重置气球大小到默认状态: %s" % balloon.size)


func _process(_delta: float) -> void:
	if is_following and follow_target != null and is_instance_valid(follow_target):
		_update_balloon_position()
		_update_proxy_balloons()  # 更新伪气球


func set_follow_target(target: Node2D, balloon_offset: Vector2 = Vector2(0, -50)) -> void:
	"""设置气泡跟随的目标（单个目标模式）"""
	follow_target = target
	follow_offset = balloon_offset
	is_following = true
	speaker_map.clear()  # 清空多说话者映射
	var target_name = "无" if target == null else str(target.name)
	DebugHelper.log("[Balloon] 设置跟随目标: %s, 偏移: %s" % [target_name, balloon_offset])


func set_speaker_map(speakers: Dictionary, balloon_offset: Vector2 = Vector2(0, -50)) -> void:
	"""
	设置多个说话者的映射
	
	参数:
	- speakers: Dictionary，键为角色名（字符串），值为Node2D节点
	- balloon_offset: 默认偏移量（如果没有为角色指定特定偏移）
	
	示例:
	balloon.set_speaker_map({
		"Anchor": player_node,
		"Lucien": npc1_node,
		"Creep": npc2_node
	})
	"""
	speaker_map = speakers
	follow_offset = balloon_offset
	is_following = true
	follow_target = null  # 清空单一目标
	DebugHelper.log("[Balloon] 设置多说话者映射: %d 个角色" % speakers.size())


func set_speaker_map_with_offsets(speakers: Dictionary, offsets: Dictionary, default_offset: Vector2 = Vector2(0, -50)) -> void:
	"""
	设置多个说话者的映射，并为每个角色指定不同的偏移量
	
	参数:
	- speakers: Dictionary，键为角色名（字符串），值为Node2D节点
	- offsets: Dictionary，键为角色名（字符串），值为Vector2偏移量
	- default_offset: 默认偏移量（如果某个角色没有指定偏移）
	
	示例:
	balloon.set_speaker_map_with_offsets(
		{
			"Anchor": player_node,
			"Lucien": npc1_node,
			"Creep": npc2_node
		},
		{
			"Anchor": Vector2(0, -60),
			"Lucien": Vector2(20, -50),
			"Creep": Vector2(-20, -40)
		}
	)
	"""
	speaker_map = speakers
	offset_map = offsets
	follow_offset = default_offset
	is_following = true
	follow_target = null
	DebugHelper.log("[Balloon] 设置多说话者映射（带偏移）: %d 个角色, %d 个自定义偏移" % [speakers.size(), offsets.size()])


func _update_follow_target_for_character(character_name: String) -> void:
	"""根据当前对话角色更新跟随目标"""
	if speaker_map.has(character_name):
		var new_target = speaker_map[character_name]
		if new_target != null and is_instance_valid(new_target):
			follow_target = new_target
			
			# 更新偏移量：如果有为该角色指定的偏移，使用它；否则使用默认偏移
			if offset_map.has(character_name):
				follow_offset = offset_map[character_name]
				DebugHelper.log("[Balloon] 切换跟随目标到: %s (%s), 偏移: %s" % [character_name, new_target.name, follow_offset])
			else:
				# 使用默认偏移（在set_speaker_map或set_speaker_map_with_offsets中设置）
				DebugHelper.log("[Balloon] 切换跟随目标到: %s (%s), 使用默认偏移: %s" % [character_name, new_target.name, follow_offset])
		else:
			DebugHelper.log("[Balloon] 警告: 角色 %s 的节点无效" % character_name)
	else:
		# 如果没有找到对应的说话者，保持当前目标或使用默认
		DebugHelper.log("[Balloon] 未找到角色 %s 的映射，保持当前目标" % character_name)


func _update_background_flip_for_current_target() -> void:
	"""根据当前跟随目标的朝向更新背景翻转（仅在切换目标时调用一次）"""
	if not follow_target or not is_instance_valid(follow_target):
		return
	
	# 检测说话者的朝向（优先检查scale.x）
	var speaker_facing_right = true
	
	# 首先检查scale.x（对于固定对话点）
	if follow_target.scale.x < 0:
		speaker_facing_right = false
	elif follow_target.scale.x > 0:
		speaker_facing_right = true
	# 如果scale.x为0或接近0，检查其他属性
	if "body" in follow_target and follow_target.body != null:
		speaker_facing_right = follow_target.body.scale.x > 0
	elif follow_target is Sprite2D:
		speaker_facing_right = not follow_target.flip_h
	elif "heading" in follow_target:
		speaker_facing_right = follow_target.heading.x >= 0
	
	# 根据朝向更新对话背景的翻转
	if speaker_facing_right:
		change_haeding(Vector2.RIGHT)
	else:
		change_haeding(Vector2.LEFT)
	
	DebugHelper.log("[Balloon] 设置背景朝向: %s (scale.x=%s)" % ["右" if speaker_facing_right else "左", follow_target.scale.x])


func _update_balloon_position() -> void:
	"""更新气泡位置以跟随目标"""
	if not follow_target or not is_instance_valid(follow_target):
		is_following = false
		return
	
	# 获取目标在屏幕上的位置
	var target_screen_pos = _get_target_screen_position()
	
	DebugHelper.log("[Balloon] 目标世界位置: %s, 屏幕位置: %s" % [follow_target.global_position, target_screen_pos])
	
	# 先应用Y偏移
	var balloon_pos = target_screen_pos + Vector2(0, follow_offset.y)
	
	# 获取屏幕尺寸
	var viewport_size = get_viewport().get_visible_rect().size
	var balloon_size = balloon.size
	
	# 检测当前跟随目标的朝向（优先检查scale.x）
	var speaker_facing_right = true
	
	# 首先检查scale.x（对于固定对话点）
	if follow_target.scale.x < 0:
		speaker_facing_right = false
	elif follow_target.scale.x > 0:
		speaker_facing_right = true
	# 如果scale.x为0或接近0，检查其他属性
	if "body" in follow_target and follow_target.body != null:
		speaker_facing_right = follow_target.body.scale.x > 0
	elif follow_target is Sprite2D:
		speaker_facing_right = not follow_target.flip_h
	elif "heading" in follow_target:
		speaker_facing_right = follow_target.heading.x >= 0
	
	# 根据朝向调整水平位置（优先位置）
	# 关键修复：围绕target_screen_pos旋转，X偏移在确定方向后应用
	var preferred_pos_x = target_screen_pos.x  # 从说话者屏幕坐标开始（不含X偏移）
	if speaker_facing_right:
		# 朝右，气泡优先在右侧
		preferred_pos_x += 50  # 只加基础偏移
	else:
		# 朝左，气泡优先在左侧
		preferred_pos_x -= balloon_size.x + 50  # 只加基础偏移
	
	# 边界检测 - 水平方向
	# 最终的气球朝向由边界检测决定（优先级高于角色朝向）
	var final_balloon_facing_right = speaker_facing_right  # 默认跟随角色朝向
	
	if preferred_pos_x < 20:
		# 太靠左，强制移到右侧
		balloon_pos.x = target_screen_pos.x + 50 + follow_offset.x
		final_balloon_facing_right = true  # 边界强制：气球在右侧，背景朝右
	elif preferred_pos_x + balloon_size.x > viewport_size.x - 20:
		# 太靠右，强制移到左侧
		balloon_pos.x = target_screen_pos.x - balloon_size.x - 50 - follow_offset.x
		final_balloon_facing_right = false  # 边界强制：气球在左侧，背景朝左
	else:
		# 在边界内，使用优先位置，然后根据方向应用X偏移
		if speaker_facing_right:
			balloon_pos.x = preferred_pos_x + follow_offset.x  # 右侧：正向应用X偏移
		else:
			balloon_pos.x = preferred_pos_x - follow_offset.x  # 左侧：反向应用X偏移（镜像）
	
	# 根据最终朝向设置背景翻转（边界检测优先级高于角色朝向）
	if final_balloon_facing_right:
		change_haeding(Vector2.RIGHT)
	else:
		change_haeding(Vector2.LEFT)
	
	# 边界检测 - 垂直方向（默认向下延展）
	if balloon_pos.y + balloon_size.y > viewport_size.y - 20:
		# 超出底部，向上延展
		balloon_pos.y = target_screen_pos.y - balloon_size.y + follow_offset.y
	
	# 确保不超出顶部
	if balloon_pos.y < 20:
		balloon_pos.y = 20
	
	# 设置气泡位置
	balloon.position = balloon_pos
	DebugHelper.log("[Balloon] 设置气泡位置: %s" % balloon_pos)


func _get_target_screen_position() -> Vector2:
	"""获取目标在屏幕坐标系中的位置（支持多窗口）"""
	if not follow_target or not is_instance_valid(follow_target):
		return Vector2.ZERO
	
	# 查找目标所在的窗口和viewport
	var target_window: Window = follow_target.get_window()
	var target_viewport: Viewport = follow_target.get_viewport()
	var balloon_window: Window = get_window()
	
	# 获取canvas变换（包含相机效果）
	var canvas_tf: Transform2D = Transform2D.IDENTITY
	if target_viewport != null:
		canvas_tf = target_viewport.get_canvas_transform()
	
	# 将目标的全局位置通过canvas变换转换到viewport坐标
	var viewport_pos: Vector2 = canvas_tf * follow_target.global_position
	
	# 如果目标在子窗口中，需要转换到屏幕坐标系
	var screen_pos: Vector2 = viewport_pos
	
	if target_window != null:
		if target_window != balloon_window:
			# 目标在不同的窗口中
			# 获取目标窗口在屏幕上的位置
			var target_window_pos: Vector2i = target_window.position
			# 将viewport坐标转换为屏幕坐标
			screen_pos = viewport_pos + Vector2(target_window_pos)
			
			# 如果气球也在一个窗口中（不是主窗口），需要减去气球窗口的偏移
			if balloon_window != null and balloon_window != target_window:
				var balloon_window_pos: Vector2i = balloon_window.position
				screen_pos -= Vector2(balloon_window_pos)
			
			DebugHelper.log("[Balloon] 多窗口转换: 目标窗口位置=%s, 气球窗口位置=%s" % [
				target_window_pos,
				balloon_window.position if balloon_window else Vector2i.ZERO
			])
	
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
		var _texture = current_character_texture.get(_str,null)
		#if _texture != null:
			#character_portrait.texture = _texture


func change_balloon_visual() -> void:
	# 根据角色名设置气球朝向
	# Mio朝右（气球在右侧），Ichika朝左（气球在左侧）
	if dialogue_line.character in ["Anchor", "旁白", "Mio"]:
		change_haeding(Vector2.RIGHT)
	else:
		change_haeding(Vector2.LEFT)
	
	var dic :Dictionary = DIALOGUE_BG_TEXTURE.get(dialogue_line.character,{})
	if !dic.is_empty():
		if bg_texture:
			bg_texture.texture = dic.get("BG",null)
		# 以下节点不存在，已注释
		#name_texture.texture = dic.get("NAME",null)
		#head_texture.texture = dic.get("HEAD",null)
	character_label.position = DIALOGUE_NAME_POS.get(dialogue_line.character, Vector2.ZERO)
	#name_texture.scale = DIALOGUE_NAME_SCALE.get(dialogue_line.character,Vector2(1.28,1.2))
	#head_texture.position = DIALOGUE_HEAD_POS.get(dialogue_line.character, Vector2.ZERO)



func next(next_id: String) -> void :
	self.dialogue_line = await resource.get_next_dialogue_line(next_id, temporary_game_states)
	change_balloon_visual()
	


func change_haeding(heading: Vector2) -> void:
	if heading == Vector2.RIGHT:
		character_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if bg_texture:
			bg_texture.scale.x = 1
		#dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		# 这段代码示例要求当前脚本扩展的是 MarginContainer。
		#margin.add_theme_constant_override("margin_left", 0)
		#margin.add_theme_constant_override("margin_right", 40)
		#if name_texture.scale.x < 0:
			#name_texture.scale.x = -name_texture.scale.x
			#name_texture.position.x += 150
		#responses_menu.alignment = BoxContainer.ALIGNMENT_BEGIN
		#v_box.reparent(temp)
		#v_box.reparent(h_box,false)
	elif heading == Vector2.LEFT:
		character_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if bg_texture:
			bg_texture.scale.x = -1
		#dialogue_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		#margin.add_theme_constant_override("margin_left", 40)
		#margin.add_theme_constant_override("margin_right", 0)
		#if name_texture.scale.x > 0:
			#name_texture.scale.x = -name_texture.scale.x
			#name_texture.position.x -= 150
		#responses_menu.alignment = BoxContainer.ALIGNMENT_END
		#portrait.reparent(temp)
		#portrait.reparent(h_box,false)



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
		DebugHelper.log("[Balloon] 对话标签尺寸: %s" % dialogue_label.size)
	
	# 响应菜单的尺寸
	if responses_menu and is_instance_valid(responses_menu):
		var response_count = 0
		for child in responses_menu.get_children():
			if child.visible and not "Disallowed" in child.name:
				response_count += 1
		
		if response_count > 0:
			# 等待响应菜单布局更新
			await get_tree().process_frame
			content_size.y += responses_menu.size.y
			DebugHelper.log("[Balloon] 响应菜单尺寸: %s (选项数: %d)" % [responses_menu.size, response_count])
	
	# 添加边距
	var margin_top = margin.get_theme_constant("margin_top")
	var margin_bottom = margin.get_theme_constant("margin_bottom")
	var _margin_left = margin.get_theme_constant("margin_left")
	var _margin_right = margin.get_theme_constant("margin_right")
	
	content_size.y += margin_top + margin_bottom + 20  # 额外间距
	content_size.x = margin.size.x
	
	DebugHelper.log("[Balloon] 计算内容尺寸: %s" % content_size)
	
	# 设置气泡的最小尺寸
	balloon.custom_minimum_size = content_size
	balloon.size = content_size
	
	# 更新背景纹理尺寸以匹配气泡，并设置pivot_offset为中心点
	if bg_texture and is_instance_valid(bg_texture):
		bg_texture.size = balloon.size
		# 设置pivot_offset为背景的中心点，这样scale.x翻转时会围绕中心旋转
		bg_texture.pivot_offset = balloon.size / 2.0
		DebugHelper.log("[Balloon] 更新背景纹理尺寸: %s, pivot_offset: %s" % [bg_texture.size, bg_texture.pivot_offset])
	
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



# ============================================================================
# 伪气球系统 (Proxy Balloon System)
# ============================================================================

func _update_proxy_balloons():
	"""更新伪气球：检测重叠并创建/删除伪气球"""
	var sub_windows = _get_all_sub_windows()
	var balloon_rect = _get_balloon_screen_rect()
	
	DebugHelper.log("[Balloon] 检测伪气球: 找到 %d 个子窗口, 气球矩形: %s" % [sub_windows.size(), balloon_rect])
	
	# 检查每个子窗口
	for window in sub_windows:
		var window_rect = _get_window_screen_rect(window)
		var overlaps = balloon_rect.intersects(window_rect)
		
		DebugHelper.log("[Balloon] 窗口 %s: 矩形=%s, 重叠=%s" % [window.title, window_rect, overlaps])
		
		if overlaps:
			_ensure_proxy_in_window(window)
		else:
			_remove_proxy_from_window(window)
	
	# 同步状态到所有伪气球
	if proxy_balloons.size() > 0:
		_sync_state_to_proxies()

func _get_all_sub_windows() -> Array:
	"""获取所有子窗口（包括嵌入和非嵌入的窗口）"""
	var windows: Array = []
	var main_window = get_window()
	
	# 方法1：遍历 SceneTree 的所有窗口
	var root = get_tree().root
	_collect_windows_recursive(root, windows, main_window)
	
	# 方法2：查找 transition_window_manager 管理的窗口
	var wm = _find_window_manager()
	if wm != null and "managed_windows" in wm:
		for win in wm.managed_windows:
			if win is Window and is_instance_valid(win) and win != main_window:
				if not windows.has(win):
					windows.append(win)
					DebugHelper.log("[Balloon] 从窗口管理器找到窗口: %s" % win.title)
	
	# 方法3：直接从引擎获取所有窗口
	var engine_windows = Engine.get_singleton("DisplayServer").get_window_list() if Engine.has_singleton("DisplayServer") else []
	for window_id in engine_windows:
		# 这个方法可能需要额外的处理来获取 Window 对象
		pass
	
	DebugHelper.log("[Balloon] 总共找到子窗口: %d 个" % windows.size())
	for i in range(windows.size()):
		var win = windows[i]
		DebugHelper.log("[Balloon] 窗口 %d: %s (位置: %s, 尺寸: %s)" % [i, win.title, win.position, win.size])
	
	return windows

func _collect_windows_recursive(node: Node, windows: Array, main_window: Window) -> void:
	"""递归收集所有窗口节点"""
	if node is Window and node != main_window and is_instance_valid(node):
		if not windows.has(node):
			windows.append(node)
	
	for child in node.get_children():
		_collect_windows_recursive(child, windows, main_window)

func _find_window_manager() -> Node:
	"""查找 transition_window_manager 节点"""
	# 尝试从 Global 获取
	if Global != null and "main" in Global and Global.main != null:
		var main = Global.main
		# 在 main 的子节点中查找
		for child in main.get_children():
			if child.get_script() != null and child.get_script().resource_path.ends_with("transition_window_manager.gd"):
				return child
	
	# 递归查找
	var root = get_tree().root
	return _find_node_by_script(root, "transition_window_manager.gd")

func _find_node_by_script(node: Node, script_name: String) -> Node:
	"""递归查找具有指定脚本的节点"""
	if node.get_script() != null and node.get_script().resource_path.ends_with(script_name):
		return node
	
	for child in node.get_children():
		var result = _find_node_by_script(child, script_name)
		if result != null:
			return result
	
	return null

func _get_balloon_screen_rect() -> Rect2:
	"""获取气球在屏幕坐标系中的矩形"""
	if not balloon or not is_instance_valid(balloon):
		DebugHelper.log("[Balloon] _get_balloon_screen_rect: 气球无效")
		return Rect2()
	
	var main_window = get_window()
	var window_pos = Vector2.ZERO
	if main_window:
		window_pos = Vector2(main_window.position)
	
	# 气球在主窗口中的位置 + 主窗口的屏幕位置 = 屏幕绝对位置
	var screen_pos = balloon.position + window_pos
	var size = balloon.size
	
	DebugHelper.log("[Balloon] _get_balloon_screen_rect: 气球位置=%s, 主窗口位置=%s, 屏幕位置=%s, 尺寸=%s" % [balloon.position, window_pos, screen_pos, size])
	
	return Rect2(screen_pos, size)

func _get_window_screen_rect(window: Window) -> Rect2:
	"""获取窗口在屏幕坐标系中的矩形"""
	if not window or not is_instance_valid(window):
		return Rect2()
	
	var pos = Vector2(window.position)
	var size = Vector2(window.size)
	
	return Rect2(pos, size)

func _ensure_proxy_in_window(window: Window):
	"""确保指定窗口中存在伪气球"""
	if not window or not is_instance_valid(window):
		DebugHelper.log("[Balloon] _ensure_proxy_in_window: 窗口无效")
		return
	
	if not proxy_balloons.has(window):
		# 使用场景文件创建新的伪气球（确保100%视觉一致性）
		DebugHelper.log("[Balloon] 正在创建伪气球在窗口: %s" % window.title)
		var proxy_scene = load("res://dialogue/proxy_balloon.tscn")
		var proxy = proxy_scene.instantiate()
		
		# 在添加到场景树之前设置引用
		window.add_child(proxy)
		
		# 通过方法设置引用（而不是直接赋值属性）
		proxy.setup_proxy(self, window)
		
		proxy_balloons[window] = proxy
		DebugHelper.log("[Balloon] 成功在窗口中创建伪气球: %s" % window.title)
	else:
		DebugHelper.log("[Balloon] 窗口中已存在伪气球: %s" % window.title)

func _remove_proxy_from_window(window: Window):
	"""从指定窗口移除伪气球"""
	if proxy_balloons.has(window):
		var proxy = proxy_balloons[window]
		if is_instance_valid(proxy):
			proxy.cleanup()
		proxy_balloons.erase(window)
		DebugHelper.log("[Balloon] 从窗口移除伪气球: %s" % (window.title if is_instance_valid(window) else "已销毁"))

func _sync_state_to_proxies():
	"""同步状态到所有伪气球"""
	var state = _get_current_state()
	var state_hash = state.hash()
	
	# 只在状态改变时同步
	if state_hash == _last_state_hash:
		return
	
	_last_state_hash = state_hash
	DebugHelper.log("[Balloon] 同步状态到伪气球，状态哈希: %d" % state_hash)
	
	# 清理无效的伪气球
	var invalid_windows = []
	for window in proxy_balloons.keys():
		if not is_instance_valid(window):
			invalid_windows.append(window)
	
	for window in invalid_windows:
		_remove_proxy_from_window(window)
	
	# 同步到所有有效的伪气球
	var sync_count = 0
	for proxy in proxy_balloons.values():
		if is_instance_valid(proxy):
			proxy.sync_from_state(state)
			sync_count += 1
	
	DebugHelper.log("[Balloon] 已同步状态到 %d 个伪气球" % sync_count)

func _get_current_state() -> Dictionary:
	"""获取当前气球状态"""
	return {
		"position": balloon.position if balloon else Vector2.ZERO,
		"size": balloon.size if balloon else Vector2.ZERO,
		"visible": balloon.visible if balloon else false,
		"dialogue_text": dialogue_label.text if dialogue_label else "",
		"dialogue_visible_ratio": dialogue_label.visible_ratio if dialogue_label else 0.0,
		"dialogue_visible_characters": dialogue_label.visible_characters if dialogue_label else 0,
		"character": character_label.text if character_label else "",
		"character_visible": character_label.visible if character_label else false,
		"character_position": character_label.position if character_label else Vector2.ZERO,
		"responses": _get_response_data(),
		"heading": Vector2.RIGHT if (bg_texture and bg_texture.scale.x > 0) else Vector2.LEFT,
		"bg_size": bg_texture.size if bg_texture else Vector2.ZERO,
		"bg_pivot": bg_texture.pivot_offset if bg_texture else Vector2.ZERO,
		"response_theme": response_theme  # 添加主题信息
	}

func _get_response_data() -> Array:
	"""获取响应选项数据"""
	var data = []
	if responses_menu and is_instance_valid(responses_menu):
		for child in responses_menu.get_children():
			if child is RichTextLabel and child.visible and child != response_template:
				data.append({
					"text": child.text,
					"enabled": not ("Disallowed" in child.name)
				})
	return data

func _handle_proxy_click(_proxy: ProxyBalloon):
	"""处理伪气球的点击事件"""
	DebugHelper.log("[Balloon] 伪气球点击事件")
	
	# 模拟主气球的点击处理
	if not is_waiting_for_input:
		return
	if dialogue_line and dialogue_line.responses.size() > 0:
		return
	
	# 继续到下一行对话
	next(dialogue_line.next_id)

func _handle_proxy_response(index: int, _proxy: ProxyBalloon):
	"""处理伪气球的响应选择"""
	DebugHelper.log("[Balloon] 伪气球响应选择: %d" % index)
	
	# 模拟主气球的响应处理
	if dialogue_line and index < dialogue_line.responses.size():
		var response = dialogue_line.responses[index]
		if response.is_allowed:
			next(response.next_id)

func _cleanup_all_proxies():
	"""清理所有伪气球"""
	for window in proxy_balloons.keys():
		_remove_proxy_from_window(window)
	proxy_balloons.clear()

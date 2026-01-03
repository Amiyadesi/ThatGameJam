extends Area2D

signal cover(type:String)
signal discover(type:String)
signal scanned(folder:Node)


var player:Player
@export var type:String
@export var scan_area: Area2D  # 扫描区域，用于检测覆盖
@export_range(0,1,.1) var proportion:float

var dragging = false
var drag_offset = Vector2()
var is_covered = false
var was_in_scan_area = false  # 用于检测光源是否经过

func _ready() -> void:
	input_pickable = true
	if type == "Green":
		modulate = Color.GREEN
	else:
		modulate = Color.RED
	body_entered.connect(func(body: Node) -> void:
		if body is Player:
			player = body
		)

func _process(_delta: float) -> void:
	check_scan()
	check_cover()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and get_rect().has_point(get_global_mouse_position()):
			dragging = true
			drag_offset = global_position - get_global_mouse_position()
		elif not event.pressed:
			dragging = false
	elif event is InputEventMouseMotion and dragging:
		global_position = get_global_mouse_position() + drag_offset
		

func check_cover() -> void:
	if not player:
		return
	
	# 获取文件夹和玩家的矩形
	var my_rect = get_rect()
	var player_rect = get_player_rect(player)
	
	# 计算交集
	var overlap = my_rect.intersection(player_rect)
	var overlap_area = overlap.size.x * overlap.size.y
	var my_area = my_rect.size.x * my_rect.size.y
	
	# 判断是否被玩家覆盖
	var covered = overlap_area > my_area * proportion
	if covered and not is_covered:
		emit_signal("cover", type)
		is_covered = true
		Global.player.freeze()
	elif not covered and is_covered:
		emit_signal("discover", type)
		is_covered = false
		Global.player.set_paused(false)

func get_player_rect(p: Player) -> Rect2:
	"""获取玩家的碰撞矩形"""
	if not p:
		return Rect2()
	
	# 查找玩家的 CollisionShape2D
	for child in p.get_children():
		if child is CollisionShape2D:
			var shape = (child as CollisionShape2D).shape
			if shape is RectangleShape2D:
				var size = (shape as RectangleShape2D).size
				var pos = p.global_position + (child as CollisionShape2D).position
				return Rect2(pos - size / 2.0, size)
			elif shape is CircleShape2D:
				var radius = (shape as CircleShape2D).radius
				var pos = p.global_position + (child as CollisionShape2D).position
				return Rect2(pos - Vector2(radius, radius), Vector2(radius * 2, radius * 2))
			elif shape is CapsuleShape2D:
				var size = Vector2((shape as CapsuleShape2D).radius * 2, (shape as CapsuleShape2D).height)
				var pos = p.global_position + (child as CollisionShape2D).position
				return Rect2(pos - size/2, size)
	
	return Rect2()

func get_rect() -> Rect2:
	var shape = $CollisionShape2D.shape as RectangleShape2D
	if shape:
		return Rect2(global_position - shape.size / 2.0, shape.size)
	return Rect2()

func get_area_rect(area: Area2D) -> Rect2:
	"""获取 Area2D 的碰撞矩形"""
	if not area:
		return Rect2()
	
	# 查找 Area2D 的 CollisionShape2D
	for child in area.get_children():
		if child is CollisionShape2D:
			var shape = (child as CollisionShape2D).shape
			if shape is CircleShape2D:
				var radius = (shape as CircleShape2D).radius
				var pos = area.global_position + (child as CollisionShape2D).position
				return Rect2(pos - Vector2(radius, radius), Vector2(radius * 2, radius * 2))
			elif shape is RectangleShape2D:
				var size = (shape as RectangleShape2D).size
				var pos = area.global_position + (child as CollisionShape2D).position
				return Rect2(pos - size / 2.0, size)
	
	return Rect2()

func _exit_tree() -> void:
	Global.player.set_paused(false)

func check_scan() -> void:
	if not scan_area:
		return
	
	# 检查文件夹是否在扫描区域内
	var in_scan_area = scan_area.overlaps_area(self)
	
	# 检测光源从文件夹上经过（从不在区域内变为在区域内）
	if in_scan_area and not was_in_scan_area:
		print("Folder ", type, " scanned!")
		emit_signal("scanned", self)
	
	was_in_scan_area = in_scan_area

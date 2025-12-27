@tool
extends Area2D
class_name ActFile

@export var icon:Texture2D
@export var file_name:String
@export_group("Contents")
@export_multiline var text:String
@export var texture:Texture2D
@export var stream:AudioStream

@onready var fileicon: Sprite2D = $FileIcon
@onready var filename: Label = $FileName

func _ready() -> void:
	# 根据文件扩展名自动设置图标
	_update_icon_by_extension()
	filename.text = file_name
	body_entered.connect(on_player_entered)

func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		# 根据文件扩展名自动设置图标
		_update_icon_by_extension()
		filename.text = file_name

func _update_icon_by_extension() -> void:
	"""根据文件扩展名自动设置图标"""
	# 如果已经手动设置了图标，则不自动更新
	if icon != null:
		fileicon.texture = icon
		return
	
	# 根据扩展名选择图标
	var ext = file_name.get_extension().to_lower()
	var icon_path = ""
	
	match ext:
		"txt":
			icon_path = "res://assets/icon/text_file.png"
		"mp3":
			icon_path = "res://assets/icon/music_file.png"
		"png":
			icon_path = "res://assets/icon/picture_file.png"
		_:
			icon_path = "res://assets/icon/webicon.png"
	
	# 加载并设置图标
	if ResourceLoader.exists(icon_path):
		var loaded_icon = load(icon_path)
		if loaded_icon:
			fileicon.texture = loaded_icon


func on_player_entered(_body: Player) -> void:
	set_deferred("monitoring", false)
	MusicPlayer.play_sfx_fade_in("PickFile")
	_add_file_to_player_bag(_body)
	die()

func _add_file_to_player_bag(player: Player) -> void:
	# Create FileResource with all properties from ActFile
	var file_res = FileResource.new()
	file_res.file_name = file_name
	file_res.file_type = _determine_file_type()
	file_res.icon = icon if icon != null else fileicon.texture  # 使用当前显示的图标
	file_res.text = text
	file_res.texture = texture
	file_res.stream = stream
	file_res.created_time = int(Time.get_unix_time_from_system())
	file_res.modified_time = file_res.created_time
	
	# Add to player's bag
	player.add_file_to_bag(file_res)

func _determine_file_type() -> String:
	"""Determine file type based on content"""
	if text != "":
		return "txt"
	elif texture != null:
		return "png"
	elif stream != null:
		return "mp3"
	else:
		return "err"

func die() -> void:
	var tween := create_tween()
	tween.tween_property(self,"modulate:a",0,.3)
	tween.tween_callback(queue_free)

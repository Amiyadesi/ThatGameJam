@tool
extends Control
class_name File

@export var icon:Texture2D
@export var file_name:String
@export_group("Contents")
@export_multiline var text:String
@export var texture:Texture2D
@export var stream:AudioStream
@export_group("Windows")
@export var txt_window: PackedScene
@export var mp3_window: PackedScene
@export var png_window: PackedScene
@export var max_double_click_time: float = 300
@export var use_single_click: bool = false

var last_click_time: float = 0.0
@onready var fileicon: TextureRect = $VBoxContainer/FileIcon
@onready var filename: Label = $VBoxContainer/FileName

func _ready() -> void:
	if icon != null:
		fileicon.texture = icon
	filename.text = file_name

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		if icon != null:
			fileicon.texture = icon
		filename.text = file_name

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton && event.button_index == MOUSE_BUTTON_LEFT && event.is_pressed():
		if use_single_click:
			_open_file()
		else:
			var current_time = Time.get_ticks_msec()
			if current_time - last_click_time < max_double_click_time:
				_open_file()
				last_click_time = 0.0
			else:
				last_click_time = current_time

func _open_file():
	var ext = file_name.get_extension().to_lower()
	var window_scene: PackedScene
	if ext == "txt":
		window_scene = txt_window
	elif ext == "mp3":
		window_scene = mp3_window
	elif ext == "png":
		window_scene = png_window
	else:
		return
	
	if window_scene:
		var window = window_scene.instantiate()
		window.spawner = self
		var mgr = get_tree().get_first_node_in_group("window_manager")
		if mgr != null:
			window.position = mgr._get_node_screen_origin_os(self)
			# 调整位置使其在屏幕内
			var screen_size = DisplayServer.screen_get_size()
			if window.position.x < 0:
				window.position.x = 0
			elif window.position.x + window.size.x > screen_size.x:
				window.position.x = screen_size.x - window.size.x
			if window.position.y < 0:
				window.position.y = 0
			elif window.position.y + window.size.y > screen_size.y:
				window.position.y = screen_size.y - window.size.y
			mgr.add_managed_window(window)
		else:
			add_child(window)
		
		# 设置内容
		if ext == "txt":
			var reader = window.get_node("TetReader")
			if reader and reader.has_method("set_content"):
				reader.set_content(file_name, icon, text)
		elif ext == "mp3":
			var player = window.get_node("AudioPlayer")
			if player and player.has_method("set_content"):
				player.set_content(file_name, icon, stream)
		# png 暂时空着

# 加载 FileResource 资源到 File
func load_from_resource(res: FileResource) -> void:
	if res == null:
		return
	icon = res.icon
	file_name = res.file_name
	text = res.text
	texture = res.texture
	stream = res.stream
	

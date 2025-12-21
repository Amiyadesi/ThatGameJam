extends Control

const PAUSE := "▶"
const PLAYING := "‖"

@onready var audio_stream_player: AudioStreamPlayer = %AudioStreamPlayer
@onready var button: Button = $HBoxContainer3/Button
@onready var name_label: Label = $VBoxContainer/HBoxContainer/NameLabel
@onready var start_time: Label = %StartTime
@onready var music_slider: HSlider = %MusicSlider
@onready var end_time: Label = %EndTime
@onready var music_text: Label = $VBoxContainer/MusicText

var current_stream:AudioStream
var is_dragging: bool = false
var paused_time: float = 0.0

func _ready() -> void:
	button.pressed.connect(_on_button_pressed)
	music_slider.value_changed.connect(_on_slider_changed)
	music_slider.drag_started.connect(_on_drag_started)
	music_slider.drag_ended.connect(_on_drag_ended)
	audio_stream_player.finished.connect(_on_finished)
	await get_parent().ready
	position = Vector2.ZERO

func set_content(file_name: String, file_icon: Texture2D, stream: AudioStream):
	name_label.text = file_name
	audio_stream_player.stream = stream
	current_stream = stream
	var window = get_parent() as Window
	if window:
		window.title = file_name
		window.icon = file_icon
	
	# 设置音频相关参数
	if stream:
		var length = stream.get_length()
		end_time.text = format_time(length)
		music_slider.max_value = length
		music_slider.value = 0
		start_time.text = "0:00"

func _process(delta: float) -> void:
	if audio_stream_player.playing and not is_dragging:
		var pos = audio_stream_player.get_playback_position()
		music_slider.value = pos
		start_time.text = format_time(pos)

func _on_button_pressed() -> void:
	if audio_stream_player.playing:
		paused_time = audio_stream_player.get_playback_position()
		audio_stream_player.stop()
		button.text = PAUSE
	else:
		audio_stream_player.play()
		if paused_time > 0.0:
			audio_stream_player.seek(paused_time)
		button.text = PLAYING

func _on_slider_changed(value: float) -> void:
	if is_dragging:
		start_time.text = format_time(value)
	else:
		start_time.text = format_time(value)

func _on_drag_started() -> void:
	is_dragging = true

func _on_drag_ended(changed: bool) -> void:
	is_dragging = false
	audio_stream_player.seek(music_slider.value)

func _on_finished() -> void:
	button.text = PAUSE
	music_slider.value = 0
	start_time.text = "0:00"

func format_time(seconds: float) -> String:
	var mins = int(seconds / 60)
	var secs = int(seconds) % 60
	var ms = int((seconds - int(seconds)) * 100)
	return "%d:%02d.%02d" % [mins, secs, ms]


func _on_music_slider_mouse_entered() -> void:
	print("666")

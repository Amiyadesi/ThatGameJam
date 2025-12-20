extends Control

@onready var slider_master: HSlider = $VBox/RowMaster/SliderMaster
@onready var slider_music: HSlider = $VBox/RowMusic/SliderMusic
@onready var slider_sfx: HSlider = $VBox/RowSFX/SliderSFX

func _ready() -> void:
	# 初始化滑块值
	slider_master.value = Global.current_setting["MASTER"]
	slider_music.value = Global.current_setting["BGM"]
	slider_sfx.value = Global.current_setting["SFX"]
	
	# 连接信号
	slider_master.value_changed.connect(_on_slider_master_value_changed)
	slider_music.value_changed.connect(_on_slider_music_value_changed)
	slider_sfx.value_changed.connect(_on_slider_sfx_value_changed)

func _on_slider_master_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(value))
	Global.current_setting["MASTER"] = value
	SaveManager.save_set()

func _on_slider_music_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("BGM"), linear_to_db(value))
	Global.current_setting["BGM"] = value
	SaveManager.save_set()

func _on_slider_sfx_value_changed(value: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(value))
	Global.current_setting["SFX"] = value
	SaveManager.save_set()

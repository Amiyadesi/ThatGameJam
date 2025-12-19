extends Control
class_name Main

@onready var foreground: Node2D = $Foreground

func _ready() -> void:
	Global.main = self
	# 加载设置
	
	# 应用音频设置
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(Global.current_setting["MASTER"]))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("BGM"), linear_to_db(Global.current_setting["BGM"]))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(Global.current_setting["SFX"]))

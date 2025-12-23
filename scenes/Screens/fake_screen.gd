extends Control
class_name Main

@onready var foreground: Node2D = $Foreground
@onready var soft_ware_container: VFlowContainer = $VBoxContainer/SoftWareContainer

func _ready() -> void:
	# 添加到 main_screen 组，供 explorer_state 查找
	add_to_group("main_screen")
	
	Global.main = self
	# 加载设置
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(Global.current_setting["MASTER"]))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("BGM"), linear_to_db(Global.current_setting["BGM"]))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(Global.current_setting["SFX"]))
	# 应用音频设置
	

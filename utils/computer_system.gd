extends Node

## 全局电脑系统
## 管理文件系统状态和其他电脑相关的全局状态

var explorer_state: ExplorerState = null

func _ready() -> void:
	# 直接创建文件系统
	_create_file_system()
	DebugHelper.log("ComputerSystem: File system created")

func _create_file_system() -> void:
	"""创建文件系统状态管理器"""
	# 加载 ExplorerState 脚本
	var explorer_state_script = load("res://scenes/Windows/FileExplorer/explorer_state.gd")
	if explorer_state_script:
		explorer_state = explorer_state_script.new()
		explorer_state.name = "ExplorerState"
		add_child(explorer_state)
		DebugHelper.log("ComputerSystem: ExplorerState created successfully")
	else:
		DebugHelper.error("ComputerSystem: Failed to load ExplorerState script!")

func get_file_system() -> ExplorerState:
	"""获取文件系统状态管理器"""
	return explorer_state

func has_file_system() -> bool:
	"""检查文件系统是否可用"""
	return explorer_state != null and is_instance_valid(explorer_state)

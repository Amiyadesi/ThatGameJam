extends Node

## 全局电脑系统
## 管理文件系统状态和其他电脑相关的全局状态

var explorer_state: Node = null

func _ready() -> void:
	# 查找或等待 ExplorerState
	_find_explorer_state()
	
	if explorer_state:
		DebugHelper.log("ComputerSystem: ExplorerState found and registered")
	else:
		DebugHelper.warning("ComputerSystem: ExplorerState not found, will retry on access")

func _find_explorer_state() -> void:
	"""查找场景树中的 ExplorerState"""
	explorer_state = get_tree().get_first_node_in_group("explorer_state")

func get_file_system() -> Node:
	"""获取文件系统状态管理器"""
	if not explorer_state or not is_instance_valid(explorer_state):
		_find_explorer_state()
	return explorer_state

func has_file_system() -> bool:
	"""检查文件系统是否可用"""
	if not explorer_state or not is_instance_valid(explorer_state):
		_find_explorer_state()
	return explorer_state != null and is_instance_valid(explorer_state)

func register_explorer_state(state: Node) -> void:
	"""手动注册 ExplorerState（如果自动查找失败）"""
	explorer_state = state
	DebugHelper.log("ComputerSystem: ExplorerState manually registered")

class_name SaveGame
extends Resource

@export var saved_data: Array[SavedData] = []
@export var file_system_root: FolderResource  # 文件系统根文件夹
@export var recycle_bin_data: Array = []  # 回收站数据（序列化后的 DeletedItem）
@export var antivirus_completed: bool = false  # 杀毒软件是否已通关
@export var intro_completed: bool = false  # 开场对话是否已完成
@export var current_stage_name: String = ""  # 当前关卡名称
@export var awakening_shown: bool = false  # awakening对话是否已显示
@export var mio_folder_shown: bool = false  # mio_folder对话是否已显示

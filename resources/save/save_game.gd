class_name SaveGame
extends Resource

@export var saved_data: Array[SavedData] = []
@export var file_system_root: FolderResource  # 文件系统根文件夹
@export var recycle_bin_data: Array = []  # 回收站数据（序列化后的 DeletedItem）
@export var antivirus_completed: bool = false  # 杀毒软件是否已通关

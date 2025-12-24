class_name SaveGame
extends Resource

@export var current_stage_name: String
@export var saved_data: Array = []
@export var file_system_root: FolderResource  # 文件系统根文件夹
@export var recycle_bin_data: Array = []  # 回收站数据（序列化后的 DeletedItem）

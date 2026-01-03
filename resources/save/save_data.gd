class_name SavedData
extends Resource

@export var position: Vector2
@export var file_bag:Array[FileResource]
@export var audio_game_completed: bool = false  # 音频游戏完成标记
@export var password_fragments: Array[String] = []  # 收集到的密码片段

extends Node

var set_dic: Dictionary = {}

signal is_load_over






func save_set() -> void :
	set_dic = Global.current_setting
	var file = FileAccess.open("user://saveset.data", FileAccess.WRITE)
	file.store_var(set_dic)
	file.close()

func save_game():
	MusicPlayer.play_sfx_fade_in("Save")
	var file_path = "user://savegame.tres"
	
	# 加载或创建存档
	var saved_game: SaveGame = load(file_path)
	if not saved_game:
		DebugHelper.log("No save file found, creating new save game")
		saved_game = SaveGame.new()

	saved_game.current_stage_name = Global.current_stage_name

	var saved_data: Array[SavedData] = []
	get_tree().call_group("Can_Save", "on_save_game", saved_data)
	saved_game.saved_data = saved_data
	
	# 保存文件系统状态
	if ComputerSystem.has_file_system():
		var explorer_state = ComputerSystem.get_file_system()
		if explorer_state and explorer_state.has_method("save_file_system"):
			var fs_data = explorer_state.save_file_system()
			saved_game.file_system_root = fs_data["root_folder"]
			saved_game.recycle_bin_data = fs_data["recycle_bin"]
			DebugHelper.log("File system state saved")

	ResourceSaver.save(saved_game, file_path)
	DebugHelper.log("Game saved successfully")

# 获取当前存档（如果不存在则返回null）
func get_save_game() -> SaveGame:
	var file_path = "user://savegame.tres"
	if ResourceLoader.exists("user://savegame.tres"):
		var saved_game: SaveGame = load(file_path)
		return saved_game
	return null

# 更新存档中的特定字段（用于单独保存某些状态）
func update_save_field(field_name: String, value) -> void:
	var file_path = "user://savegame.tres"
	var saved_game: SaveGame 
	if ResourceLoader.exists("user://savegame.tres"):
		saved_game = load(file_path)
	if not saved_game:
		DebugHelper.log("No save file found, creating new save game")
		saved_game = SaveGame.new()
	
	# 使用反射设置字段
	saved_game.set(field_name, value)
	ResourceSaver.save(saved_game, file_path)
	DebugHelper.log("Save field '%s' updated" % field_name)



func load_set() -> void :
	var file = FileAccess.open("user://saveset.data", FileAccess.READ)
	if file != null:
		Global.current_setting = file.get_var()
	else:
		Global.current_setting = {
			"MASTER": 0.5,
			"BGM": 0.5, 
			"SFX": 0.5, 
			"Language": "en",
			"LanguageDetected": false,
		}




func load_game() -> bool :
	var saved_game: SaveGame = load("user://savegame.tres")
	if saved_game != null:
		
		# 加载文件系统状态
		if ComputerSystem.has_file_system():
			var explorer_state = ComputerSystem.get_file_system()
			if explorer_state and explorer_state.has_method("load_file_system"):
				if saved_game.file_system_root != null:
					explorer_state.load_file_system(saved_game.file_system_root, saved_game.recycle_bin_data)
					print("已加载文件系统状态")
		
		# 加载玩家状态
		if saved_game.saved_data.size() > 0:
			var player_data = saved_game.saved_data[0]  # 假设第一个是玩家数据
			if Global.player and Global.player.has_method("on_load_game"):
				Global.player.on_load_game(player_data)
		
		return true
	else:
		return false

func delete_save() -> void:
	"""删除存档文件"""
	var save_file_path = "user://savegame.tres"
	var settings_file_path = "user://saveset.data"
	
	# 删除存档文件
	if FileAccess.file_exists(save_file_path):
		DirAccess.remove_absolute(save_file_path)
		DebugHelper.log("[SaveManager] 存档文件已删除: %s" % save_file_path)
	
	# 删除设置文件
	if FileAccess.file_exists(settings_file_path):
		DirAccess.remove_absolute(settings_file_path)
		DebugHelper.log("[SaveManager] 设置文件已删除: %s" % settings_file_path)
	
	DebugHelper.log("[SaveManager] 所有存档已删除")

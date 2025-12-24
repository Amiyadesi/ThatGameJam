extends Node

var set_dic: Dictionary = {}

signal is_load_over






func save_set() -> void :
	set_dic = Global.current_setting
	var file = FileAccess.open("user://saveset.data", FileAccess.WRITE)
	file.store_var(set_dic)
	file.close()

func save_game():
	MusicPlayer.play_sfx("Save")
	var file_path = "user://savegame.tres"
	var dir = DirAccess.open("user://")
	if dir.file_exists(file_path):
		dir.remove(file_path)
		print("已删除")
	var saved_game: SaveGame = SaveGame.new()

	saved_game.current_stage_name = Global.current_stage_name

	var saved_data: Array[SavedData] = []
	get_tree().call_group("Can_Save", "on_save_game", saved_data)
	saved_game.saved_data = saved_data
	
	# 保存文件系统状态
	var explorer_state = get_tree().get_first_node_in_group("explorer_state")
	if explorer_state and explorer_state.has_method("save_file_system"):
		var fs_data = explorer_state.save_file_system()
		saved_game.file_system_root = fs_data["root_folder"]
		saved_game.recycle_bin_data = fs_data["recycle_bin"]
		print("已保存文件系统状态")

	ResourceSaver.save(saved_game, "user://savegame.tres")
	print("已存档")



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
		Global.current_stage_name = saved_game.current_stage_name
		
		# 加载文件系统状态
		var explorer_state = get_tree().get_first_node_in_group("explorer_state")
		if explorer_state and explorer_state.has_method("load_file_system"):
			if saved_game.file_system_root != null:
				explorer_state.load_file_system(saved_game.file_system_root, saved_game.recycle_bin_data)
				print("已加载文件系统状态")
		
		await GameEvents.stage_entered
		return true
	else:
		return false

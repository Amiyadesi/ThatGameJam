extends Node
# 简单的 ExplorerState 测试脚本
# 在 Godot 编辑器中运行此场景以测试功能

var state: ExplorerState

func _ready():
	print("=== ExplorerState 测试开始 ===")
	
	# 获取或创建 ExplorerState
	state = ExplorerState.new()
	state._ready()
	add_child(state)
	
	# 测试路径解析
	test_path_parsing()
	
	# 测试文件夹创建
	test_folder_creation()
	
	# 测试文件删除和恢复
	test_delete_and_restore()
	
	# 测试重命名
	test_rename()
	
	# 测试移动
	test_move()
	
	print("=== 所有测试完成 ===")

func test_path_parsing():
	print("\n--- 测试路径解析 ---")
	
	var parts1 = state.parse_path("root/Documents/file.txt")
	assert(parts1.size() == 2, "路径解析失败")
	assert(parts1[0] == "Documents", "路径组件错误")
	assert(parts1[1] == "file.txt", "路径组件错误")
	
	var parts2 = state.parse_path("root")
	assert(parts2.size() == 0, "根路径解析失败")
	
	print("✓ 路径解析测试通过")

func test_folder_creation():
	print("\n--- 测试文件夹创建 ---")
	
	# 创建新文件夹
	var success = state.create_folder("root", "TestFolder")
	assert(success, "文件夹创建失败")
	
	# 验证文件夹存在
	var exists = state.path_exists("root/TestFolder")
	assert(exists, "创建的文件夹不存在")
	
	# 测试重复创建
	var duplicate = state.create_folder("root", "TestFolder")
	assert(not duplicate, "应该拒绝重复名称")
	
	# 测试非法名称
	var invalid = state.create_folder("root", "Test/Folder")
	assert(not invalid, "应该拒绝非法名称")
	
	print("✓ 文件夹创建测试通过")

func test_delete_and_restore():
	print("\n--- 测试删除和恢复 ---")
	
	# 创建测试文件夹
	state.create_folder("root", "ToDelete")
	
	# 删除文件夹
	var deleted = state.delete_item("root/ToDelete")
	assert(deleted, "删除失败")
	
	# 验证不再存在
	var exists = state.path_exists("root/ToDelete")
	assert(not exists, "删除后仍然存在")
	
	# 验证在回收站中
	assert(state.recycle_bin.size() > 0, "回收站为空")
	
	# 恢复文件夹
	var restored = state.restore_from_bin(state.recycle_bin[0])
	assert(restored, "恢复失败")
	
	# 验证已恢复
	exists = state.path_exists("root/ToDelete")
	assert(exists, "恢复后不存在")
	
	print("✓ 删除和恢复测试通过")

func test_rename():
	print("\n--- 测试重命名 ---")
	
	# 创建测试文件夹
	state.create_folder("root", "OldName")
	
	# 重命名
	var renamed = state.rename_item("root/OldName", "NewName")
	assert(renamed, "重命名失败")
	
	# 验证新名称存在
	var new_exists = state.path_exists("root/NewName")
	assert(new_exists, "新名称不存在")
	
	# 验证旧名称不存在
	var old_exists = state.path_exists("root/OldName")
	assert(not old_exists, "旧名称仍然存在")
	
	print("✓ 重命名测试通过")

func test_move():
	print("\n--- 测试移动 ---")
	
	# 创建源和目标文件夹
	state.create_folder("root", "Source")
	state.create_folder("root", "Target")
	state.create_folder("root/Source", "ToMove")
	
	# 移动文件夹
	var moved = state.move_item("root/Source/ToMove", "root/Target")
	assert(moved, "移动失败")
	
	# 验证新位置存在
	var new_exists = state.path_exists("root/Target/ToMove")
	assert(new_exists, "移动后在新位置不存在")
	
	# 验证旧位置不存在
	var old_exists = state.path_exists("root/Source/ToMove")
	assert(not old_exists, "移动后在旧位置仍然存在")
	
	print("✓ 移动测试通过")

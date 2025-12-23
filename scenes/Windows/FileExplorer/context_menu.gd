extends PopupMenu
class_name ContextMenu

## 选中菜单动作时触发
## @param action: 动作名称 (open, rename, delete, properties, new_folder, paste, refresh, copy, cut)
## @param target_path: 操作的目标路径，如果是空白区域则为空字符串
signal action_selected(action: String, target_path: String)

# 目标项路径
var target_item_path: String = ""
# 标记当前是否是在具体项目上点击
var is_on_item: bool = false

# 菜单项 ID 枚举
enum MenuAction {
	OPEN = 0,
	RENAME = 1,
	DELETE = 2,
	PROPERTIES = 3,
	COPY = 4,
	CUT = 5,
	NEW_FOLDER = 10,
	PASTE = 11,
	REFRESH = 12,
	NEW_FILE = 13
}

func _ready() -> void:
	# 连接点击信号
	id_pressed.connect(_on_id_pressed)

## 显示文件项的右键菜单
## @param item_path: 文件项的完整路径
## @param screen_position: 鼠标在屏幕上的位置
## @param is_protected: 如果为 true，将禁用删除和重命名选项（用于特殊文件夹如 Screen）
func show_for_item(item_path: String, screen_position: Vector2, is_protected: bool = false) -> void:
	clear()
	target_item_path = item_path
	is_on_item = true
	
	# 1. 打开操作
	add_item(tr("FileExplorer_Open"), MenuAction.OPEN)
	add_separator()
	
	# 2. 剪切、复制操作
	add_item(tr("FileExplorer_Cut"), MenuAction.CUT)
	add_item(tr("FileExplorer_Copy"), MenuAction.COPY)
	add_separator()
	
	# 3. 修改操作 (重命名、删除)
	add_item(tr("FileExplorer_Rename"), MenuAction.RENAME)
	add_item(tr("FileExplorer_Delete"), MenuAction.DELETE)
	
	# 如果是受保护的项目（如系统文件夹、屏幕文件夹），禁用修改操作
	if is_protected:
		var rename_idx = get_item_index(MenuAction.RENAME)
		var delete_idx = get_item_index(MenuAction.DELETE)
		var cut_idx = get_item_index(MenuAction.CUT)
		set_item_disabled(rename_idx, true)
		set_item_disabled(delete_idx, true)
		set_item_disabled(cut_idx, true)
	
	add_separator()
	
	# 4. 属性（暂时注释掉）
	# add_item(tr("FileExplorer_Properties"), MenuAction.PROPERTIES)
	
	# 弹出菜单
	popup(Rect2(screen_position, Vector2.ZERO))

## 显示空白区域的右键菜单
## @param screen_position: 鼠标在屏幕上的位置
## @param can_paste: 是否允许粘贴（可选，根据剪贴板状态传入）
func show_for_empty_space(screen_position: Vector2, can_paste: bool = true) -> void:
	clear()
	target_item_path = ""
	is_on_item = false
	
	# 1. 新建操作
	add_item(tr("FileExplorer_NewFolder"), MenuAction.NEW_FOLDER)
	add_item(tr("FileExplorer_NewFile"), MenuAction.NEW_FILE)
	add_separator()
	
	# 2. 粘贴
	add_item(tr("FileExplorer_Paste"), MenuAction.PASTE)
	
	if not can_paste:
		set_item_disabled(get_item_index(MenuAction.PASTE), true)
	
	add_separator()
	
	# 3. 刷新
	add_item(tr("FileExplorer_Refresh"), MenuAction.REFRESH)
	
	# 弹出菜单
	popup(Rect2(screen_position, Vector2.ZERO))

## 处理菜单项点击
func _on_id_pressed(id: int) -> void:
	var action_name = ""
	
	match id:
		MenuAction.OPEN:
			action_name = "open"
		MenuAction.RENAME:
			action_name = "rename"
		MenuAction.DELETE:
			action_name = "delete"
		MenuAction.PROPERTIES:
			action_name = "properties"
		MenuAction.COPY:
			action_name = "copy"
		MenuAction.CUT:
			action_name = "cut"
		MenuAction.NEW_FOLDER:
			action_name = "new_folder"
		MenuAction.NEW_FILE:
			action_name = "new_file"
		MenuAction.PASTE:
			action_name = "paste"
		MenuAction.REFRESH:
			action_name = "refresh"
	
	if action_name != "":
		# 如果是在具体项目上点击，传递其路径，否则传空字符串
		var target := target_item_path if is_on_item else ""
		action_selected.emit(action_name, target)
	hide()

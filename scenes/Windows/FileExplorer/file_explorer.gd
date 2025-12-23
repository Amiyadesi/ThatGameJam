extends Control

@export var icon_explorer: Texture2D
@export var icon_recycle_bin: Texture2D
@export var start_in_recycle_bin: bool = false

@onready var _tabs: TabContainer = $Tabs
@onready var _confirm: ConfirmationDialog = $Confirm


func _ready() -> void:
	if is_instance_valid(_tabs):
		_tabs.tab_changed.connect(_on_tab_changed)

	if is_instance_valid(_confirm):
		_confirm.confirmed.connect(_on_confirm_empty)
	# 初始状态
	set_recycle_bin_state(start_in_recycle_bin)
	await get_parent().ready
	position = Vector2.ZERO + Vector2(0,10)
	var title := _tabs.current_tab
	var win := get_parent()
	if win != null and win is DefaultWindow:
		var tex: Texture2D = null
		if title == 1:
			tex = icon_recycle_bin
		else:
			tex = icon_explorer
		if win.has_method("set_window_icon"):
			win.set_window_icon(tex)
		else:
			win.icon = tex

func set_recycle_bin_state(is_bin: bool) -> void:
	if not is_instance_valid(_tabs):
		return
	var target_idx := 1 if is_bin else 0
	if _tabs.current_tab != target_idx:
		_tabs.current_tab = target_idx
	_on_tab_changed(_tabs.current_tab)

func _on_tab_changed(tab: int) -> void:
	var title := _tabs.get_tab_title(tab)
	var win := get_parent()
	# 切换图标
	if win != null and win is DefaultWindow:
		var tex: Texture2D = null
		if title.find("回收站") != -1:
			tex = icon_recycle_bin
		else:
			tex = icon_explorer
		if win.has_method("set_window_icon"):
			win.set_window_icon(tex)
		else:
			win.icon = tex
	# 切到回收站页时通知管理器安置“死亡玩家”
	if title.find("回收站") != -1:
		var mgr := get_tree().get_first_node_in_group("window_manager")
		if mgr != null and mgr.has_method("notify_recyclebin_open") and win is Window:
			mgr.notify_recyclebin_open(win)

func _on_confirm_empty() -> void:
	# 将“玩家在回收站中则退出游戏”的判定交给管理器，传入当前窗口
	var win := get_parent()
	var mgr := get_tree().get_first_node_in_group("window_manager")
	if mgr != null and mgr.has_method("clear_recyclebin") and win is Window:
		mgr.clear_recyclebin(win)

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
	# RecycleBin now handles player state autonomously via _process() polling
	# No need to notify WindowManager

func _on_confirm_empty() -> void:
	# RecycleBin handles player deletion directly in its _on_confirm_empty() method
	# No need to call WindowManager
	pass

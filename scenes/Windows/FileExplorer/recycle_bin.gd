extends Control

var _state: ExplorerState
@onready var _list: ItemList = $VBox/BinList
@onready var _restore_btn: Button = $VBox/RestoreBtn
@onready var _empty_btn: Button = $VBox/EmptyBtn
@onready var _recover_btn: Button = $BinVBox/HBoxContainer/RecoverBtn
@onready var _confirm: ConfirmationDialog = $Confirm

func _ready() -> void:
	_state = get_tree().get_first_node_in_group("explorer_state")
	if _state == null:
		print("[RecycleBin] ExplorerState not found")
		return
	_state.bin_changed.connect(_refresh)
	_state.files_changed.connect(_refresh)
	_restore_btn.pressed.connect(_on_restore)
	_empty_btn.pressed.connect(func(): _confirm.popup_centered())
	_confirm.confirmed.connect(_on_confirm_empty)
	# 当窗口显示时，通知管理器处理玩家“死亡”显示
	get_parent().visibility_changed.connect(_on_visibility_changed)
	_refresh()

func _on_visibility_changed() -> void:
	if get_parent().visible:
		var mgr = get_tree().get_first_node_in_group("window_manager")
		if mgr != null and mgr.has_method("notify_recyclebin_open"):
			mgr.notify_recyclebin_open(get_parent())

func _refresh() -> void:
	if _state == null:
		return
	_list.clear()
	for f in _state.bin:
		_list.add_item(f)

func _on_restore() -> void:
	if _state == null:
		return
	var sel := _list.get_selected_items()
	for idx in sel:
		var name := _list.get_item_text(idx)
		_state.restore_file(name)

func _on_confirm_empty() -> void:
	if _state == null:
		return
	_state.empty_bin()
	# 通知管理器判定是否需要退出游戏（若玩家在回收站内）
	var mgr = get_tree().get_first_node_in_group("window_manager")
	if mgr != null and mgr.has_method("clear_recyclebin"):
		mgr.clear_recyclebin(get_window())

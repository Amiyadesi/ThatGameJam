extends Control

@onready var progress_bar: ProgressBar = $Panel2/ProgressBar
@onready var result_label: Label = $Panel2/ResultLabel
@onready var label: Label = $Panel2/Label
@onready var prograss_window: Window = $".."

signal scan_completed(type: String)

var scan_type: String = ""  # "quick" 或 "auto"
var scan_duration: float = 3.0
var scan_progress: float = 0.0
var is_scanning: bool = false
var result_display_timer: float = 0.0
var auto_close_delay: float = 1.0

func _ready() -> void:
	prograss_window.visibility_changed.connect(on_visible_changed)

func start_scan(type: String) -> void:
	scan_type = type
	scan_progress = 0.0
	is_scanning = true
	result_display_timer = 0.0
	
	# 重置UI
	progress_bar.value = 0
	result_label.visible = false
	result_label.text = ""
	
	DebugHelper.log("Starting %s scan" % type)

func _process(delta: float) -> void:
	if is_scanning:
		_update_scan_progress(delta)
	elif result_display_timer > 0:
		_update_result_display(delta)

func _update_scan_progress(delta: float) -> void:
	scan_progress += delta / scan_duration
	progress_bar.value = scan_progress * 100.0
	
	if scan_progress >= 1.0:
		is_scanning = false
		_on_scan_complete()

func _on_scan_complete() -> void:
	if scan_type == "auto":
		result_label.text = "找到错误正在清理"
		result_label.visible = true
		await get_tree().create_timer(0.5).timeout
		scan_completed.emit("auto")  # 发送信号给 antivirus_game
	elif scan_type == "quick":
		result_label.text = "无结果"
		result_label.visible = true
		result_display_timer = auto_close_delay
		DebugHelper.log("Quick scan completed, will auto-close in %.1fs" % auto_close_delay)

func _update_result_display(delta: float) -> void:
	result_display_timer -= delta
	if result_display_timer <= 0:
		result_display_timer = 0
		# 快速检查完成，隐藏窗口
		get_parent().close_requested.emit()
		DebugHelper.log("Quick scan window auto-closing")

func on_visible_changed() -> void:
	if prograss_window.visible == false:
		# 窗口隐藏时，停止所有操作并重置状态
		is_scanning = false
		result_display_timer = 0.0
		scan_progress = 0.0
		progress_bar.value = 0
		result_label.visible = false
		result_label.text = ""
		DebugHelper.log("Progress window hidden, state reset")

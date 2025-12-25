extends Control

@onready var reason: Label = $Reason



func _ready() -> void:
	await get_parent().ready
	var text = get_parent().get_meta("text", "null value")
	reason.text += text


func _on_error_window_focus_exited() -> void:
	if get_window() != null:
		get_window().close_requested.emit()

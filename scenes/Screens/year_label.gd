extends Label

func _ready() -> void:
	GameEvents.true_end.connect(func():
		text = "2026/1/1"
		)

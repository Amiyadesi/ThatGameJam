extends PanelContainer

@onready var label: Label = $ScrollContainer/vb/Label

func set_content(file_name: String, file_icon: Texture2D, content: String):
	label.text = content
	var window = get_parent() as Window
	if window:
		window.title = file_name
		window.icon = file_icon

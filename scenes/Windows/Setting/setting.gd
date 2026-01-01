extends Control


@onready var chinese: Button = $HBoxContainer/Chinese
@onready var chinese_hk: Button = $HBoxContainer/ChineseHk
@onready var english: Button = $HBoxContainer/English
@onready var japeness: Button = $HBoxContainer/Japeness

func _ready() -> void:
	chinese.pressed.connect(_on_chinese_pressed)
	chinese_hk.pressed.connect(_on_chinese_hk_pressed)
	english.pressed.connect(_on_english_pressed)
	japeness.pressed.connect(_on_japeness_pressed)

func _on_chinese_pressed() -> void:
	TranslationServer.set_locale("zh_CN")
	Global.current_setting["Language"] = "zh_CN"
	SaveManager.save_set()

func _on_chinese_hk_pressed() -> void:
	TranslationServer.set_locale("zh_HK")
	Global.current_setting["Language"] = "zh_HK"
	SaveManager.save_set()

func _on_english_pressed() -> void:
	TranslationServer.set_locale("en")
	Global.current_setting["Language"] = "en"
	SaveManager.save_set()

func _on_japeness_pressed() -> void:
	TranslationServer.set_locale("ja")
	Global.current_setting["Language"] = "ja"
	SaveManager.save_set()

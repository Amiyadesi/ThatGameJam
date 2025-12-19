extends Node


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# 如果还未检测过系统语言，进行检测
	SaveManager.load_set()
	if not Global.current_setting.get("LanguageDetected", false):
		var system_locale = OS.get_locale()
		var supported = ["zh_CN", "zh_HK", "en", "ja", "ko"]
		var selected = "en"
		if system_locale in supported:
			selected = system_locale
		Global.current_setting["Language"] = selected
		Global.current_setting["LanguageDetected"] = true
		SaveManager.save_set()
	
	# 设置翻译服务器的语言
	TranslationServer.set_locale(Global.current_setting["Language"])
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

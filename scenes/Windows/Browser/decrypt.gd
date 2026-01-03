extends Control

@onready var unicode: Button = %Unicode
@onready var caesar: Button = %Caesar
@onready var railfence: Button = %Railfence

@onready var decryption: TextEdit = %Decryption
@onready var decryption_result: TextEdit = %DecryptionResult

func _ready() -> void:
	# 连接按钮信号
	if unicode:
		unicode.pressed.connect(_on_unicode_pressed)
	if caesar:
		caesar.pressed.connect(_on_caesar_pressed)
	if railfence:
		railfence.pressed.connect(_on_railfence_pressed)

func _on_unicode_pressed() -> void:
	"""Unicode 解密：从 Unicode 编码转换成对应的字母和数字"""
	var input_text = decryption.text.strip_edges()
	if input_text.is_empty():
		decryption_result.text = "请输入要解密的文本"
		return
	
	var result = _decrypt_unicode(input_text)
	decryption_result.text = result

func _on_caesar_pressed() -> void:
	"""凯撒解密：把数字和大小写字母向左移动一位"""
	var input_text = decryption.text.strip_edges()
	if input_text.is_empty():
		decryption_result.text = "请输入要解密的文本"
		return
	
	var result = _decrypt_caesar(input_text)
	decryption_result.text = result

func _on_railfence_pressed() -> void:
	"""栅栏密码解密：将密文分成两半，交替取字符"""
	var input_text = decryption.text.strip_edges()
	if input_text.is_empty():
		decryption_result.text = "请输入要解密的文本"
		return
	
	var result = _decrypt_railfence(input_text)
	decryption_result.text = result

func _decrypt_unicode(text: String) -> String:
	"""
	Unicode 解密
	将 Unicode 编码（如 "65 66 67"）转换成对应的字符
	只处理大小写字母、数字和空格
	"""
	var parts = text.split(" ")
	var result = ""
	
	for part in parts:
		part = part.strip_edges()
		if part.is_empty():
			continue
		
		# 尝试将字符串转换为数字
		if part.is_valid_int():
			var code = part.to_int()
			var character = char(code)
			
			# 只接受大小写字母和数字
			if _is_valid_char(character):
				result += character
			else:
				result += "?"  # 无效字符用 ? 表示
		else:
			result += "?"  # 无法解析的部分用 ? 表示
	
	if result.is_empty():
		return "解密失败：未找到有效的 Unicode 编码"
	
	return result

func _decrypt_caesar(text: String) -> String:
	"""
	凯撒解密（左移一位）
	- 数字：0-9 向左移动一位（0 -> 9, 1 -> 0, 2 -> 1, ...）
	- 大写字母：A-Z 向左移动一位（A -> Z, B -> A, C -> B, ...）
	- 小写字母：a-z 向左移动一位（a -> z, b -> a, c -> b, ...）
	"""
	var result = ""
	
	for i in range(text.length()):
		var character = text[i]
		var code = character.unicode_at(0)
		
		# 数字 0-9 (ASCII 48-57)
		if code >= 48 and code <= 57:
			if code == 48:  # '0' -> '9'
				result += "9"
			else:
				result += char(code - 1)
		
		# 大写字母 A-Z (ASCII 65-90)
		elif code >= 65 and code <= 90:
			if code == 65:  # 'A' -> 'Z'
				result += "Z"
			else:
				result += char(code - 1)
		
		# 小写字母 a-z (ASCII 97-122)
		elif code >= 97 and code <= 122:
			if code == 97:  # 'a' -> 'z'
				result += "z"
			else:
				result += char(code - 1)
		
		# 其他字符保持不变
		else:
			result += character
	
	return result

func _decrypt_railfence(text: String) -> String:
	"""
	栅栏密码解密（2栏）
	加密时：将明文交替放入两行，然后拼接
	例如：HELLO -> H L O (第一行) + E L (第二行) -> HLOЕЛ
	解密时：将密文分成两半，然后交替取字符
	"""
	var length = text.length()
	if length == 0:
		return ""
	
	# 计算两行的长度
	var first_row_length = int(ceil(float(length) / 2.0))  # 向上取整
	var second_row_length = int(floor(float(length) / 2.0))  # 向下取整
	
	# 分割成两行
	var first_row = text.substr(0, first_row_length)
	var second_row = text.substr(first_row_length, second_row_length)
	
	# 交替取字符重建明文
	var result = ""
	for i in range(second_row_length):
		result += first_row[i]
		result += second_row[i]
	
	# 如果第一行比第二行长（奇数长度），添加最后一个字符
	if first_row_length > second_row_length:
		result += first_row[first_row_length - 1]
	
	return result

func _is_valid_char(character: String) -> bool:
	"""检查字符是否是有效的字母、数字或空格"""
	if character.length() != 1:
		return false
	
	var code = character.unicode_at(0)
	
	# 空格
	if code == 32:
		return true
	
	# 数字 0-9
	if code >= 48 and code <= 57:
		return true
	
	# 大写字母 A-Z
	if code >= 65 and code <= 90:
		return true
	
	# 小写字母 a-z
	if code >= 97 and code <= 122:
		return true
	
	return false

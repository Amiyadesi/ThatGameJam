extends Node
# 解密功能测试脚本
# 在 Godot 编辑器中运行此脚本以测试解密功能

func _ready():
	print("=== 解密功能测试开始 ===\n")
	
	test_unicode_decrypt()
	test_caesar_decrypt()
	test_railfence_decrypt()
	
	print("\n=== 所有测试完成 ===")

func test_unicode_decrypt():
	print("--- Unicode 解密测试 ---")
	
	var test_cases = [
		{"input": "72 101 108 108 111", "expected": "Hello"},
		{"input": "65 66 67", "expected": "ABC"},
		{"input": "48 49 50", "expected": "012"},
		{"input": "97 98 99", "expected": "abc"},
		{"input": "65 66 67 49 50 51", "expected": "ABC123"},
	]
	
	for test in test_cases:
		var result = _decrypt_unicode(test.input)
		var passed = result == test.expected
		print("  输入: '%s' → 输出: '%s' (期望: '%s') %s" % [
			test.input, 
			result, 
			test.expected, 
			"✓" if passed else "✗"
		])
		assert(passed, "Unicode 解密测试失败")
	
	print("✓ Unicode 解密测试通过\n")

func test_caesar_decrypt():
	print("--- 凯撒解密测试 ---")
	
	var test_cases = [
		{"input": "Ifmmp", "expected": "Hello"},
		{"input": "BCD", "expected": "ZAB"},
		{"input": "123", "expected": "012"},
		{"input": "bcd", "expected": "zab"},
		{"input": "A1a", "expected": "Z0z"},
		{"input": "0", "expected": "9"},
		{"input": "Z", "expected": "Y"},
		{"input": "z", "expected": "y"},
	]
	
	for test in test_cases:
		var result = _decrypt_caesar(test.input)
		var passed = result == test.expected
		print("  输入: '%s' → 输出: '%s' (期望: '%s') %s" % [
			test.input, 
			result, 
			test.expected, 
			"✓" if passed else "✗"
		])
		assert(passed, "凯撒解密测试失败")
	
	print("✓ 凯撒解密测试通过\n")

func test_railfence_decrypt():
	print("--- 栅栏密码解密测试 ---")
	
	var test_cases = [
		{"input": "HLOЕЛ", "expected": "HELLO"},
		{"input": "ABCD", "expected": "ACBD"},
		{"input": "ABC", "expected": "ABC"},
		{"input": "13579246８", "expected": "123456789"},
		{"input": "WROLDLО", "expected": "WORLDО"},
	]
	
	for test in test_cases:
		var result = _decrypt_railfence(test.input)
		var passed = result == test.expected
		print("  输入: '%s' → 输出: '%s' (期望: '%s') %s" % [
			test.input, 
			result, 
			test.expected, 
			"✓" if passed else "✗"
		])
		assert(passed, "栅栏密码解密测试失败")
	
	print("✓ 栅栏密码解密测试通过\n")

# 复制解密函数用于测试
func _decrypt_unicode(text: String) -> String:
	var parts = text.split(" ")
	var result = ""
	
	for part in parts:
		part = part.strip_edges()
		if part.is_empty():
			continue
		
		if part.is_valid_int():
			var code = part.to_int()
			var character = char(code)
			
			if _is_valid_char(character):
				result += character
			else:
				result += "?"
		else:
			result += "?"
	
	if result.is_empty():
		return "解密失败：未找到有效的 Unicode 编码"
	
	return result

func _decrypt_caesar(text: String) -> String:
	var result = ""
	
	for i in range(text.length()):
		var character = text[i]
		var code = character.unicode_at(0)
		
		if code >= 48 and code <= 57:
			if code == 48:
				result += "9"
			else:
				result += char(code - 1)
		elif code >= 65 and code <= 90:
			if code == 65:
				result += "Z"
			else:
				result += char(code - 1)
		elif code >= 97 and code <= 122:
			if code == 97:
				result += "z"
			else:
				result += char(code - 1)
		else:
			result += character
	
	return result

func _decrypt_railfence(text: String) -> String:
	var length = text.length()
	if length == 0:
		return ""
	
	var first_row_length = int(ceil(float(length) / 2.0))
	var second_row_length = int(floor(float(length) / 2.0))
	
	var first_row = text.substr(0, first_row_length)
	var second_row = text.substr(first_row_length, second_row_length)
	
	var result = ""
	for i in range(second_row_length):
		result += first_row[i]
		result += second_row[i]
	
	if first_row_length > second_row_length:
		result += first_row[first_row_length - 1]
	
	return result

func _is_valid_char(character: String) -> bool:
	if character.length() != 1:
		return false
	
	var code = character.unicode_at(0)
	
	if code >= 48 and code <= 57:
		return true
	if code >= 65 and code <= 90:
		return true
	if code >= 97 and code <= 122:
		return true
	
	return false

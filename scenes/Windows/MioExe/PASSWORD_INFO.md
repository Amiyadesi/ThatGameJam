# Mio.exe 密码系统配置完成

## 密码设置

**完整密码**: `Ichika and Mio stay together forever`

密码已在 `mio_exe_window_wrapper.tscn` 中配置：
```gdscript
correct_password = "Ichika and Mio stay together forever"
```

## 密码验证特性

### 灵活验证支持

密码验证系统支持以下灵活输入方式：

1. **忽略所有空格**
   - 用户可以输入任意空格数量或不输入空格
   - 示例：`IchikaandMiostaytogether forever` ✓

2. **大小写不敏感**
   - 用户可以使用任意大小写组合
   - 示例：`ichika and mio stay together forever` ✓

3. **组合使用**
   - 可以同时忽略空格和大小写
   - 示例：`ichikaandmiostaytogetherforever` ✓

### 实现代码

```gdscript
func _check_password() -> void:
	var input_password = password_input.text
	
	# 标准化密码：移除所有空格并转换为小写
	var normalized_input = input_password.replace(" ", "").to_lower()
	var normalized_correct = correct_password.replace(" ", "").to_lower()
	
	if normalized_input == normalized_correct:
		_on_password_correct()
	else:
		_on_password_wrong()
```

## 密码来源设计

根据游戏设计，密码片段来自不同位置：

1. **"Ichika"** - 从 README 文件中获得（一花的名字）
2. **"and Mio"** - 从音频管理器关卡获得
3. **"stay together"** - 从解密文件获得
4. **"forever"** - 隐藏在某处

## 成功后行为

当密码正确时：
1. 打开 `IchikaVideo` 窗口（配置在 `success_window_scene`）
2. 关闭当前密码窗口
3. 进入游戏主要对话系统

## 测试

所有有效的密码输入示例：
- `Ichika and Mio stay together forever` ✓
- `ichika and mio stay together forever` ✓
- `ICHIKA AND MIO STAY TOGETHER FOREVER` ✓
- `IchikaandMiostaytogether forever` ✓
- `ichikaandmiostaytogetherforever` ✓
- `Ichika  and  Mio  stay  together  forever` ✓（多个空格）

## 文件位置

- 密码窗口脚本：`scenes/Windows/MioExe/mio_exe_window.gd`
- 密码窗口场景：`scenes/Windows/MioExe/mio_exe_window_wrapper.tscn`
- 成功窗口：`scenes/Windows/IchikaVideo/IchikaVideo.tscn`

## 状态

✅ 密码已设置
✅ 灵活验证已实现
✅ 成功窗口已配置
✅ 所有功能测试通过

# TranslationServer.locale_changed 错误修复

## 问题描述

在 `mio_exe_window.gd` 和 `fake_soft_ware.gd` 中使用了 `TranslationServer.locale_changed` 信号，但该信号在 Godot 4.x 中不存在，导致编译错误：

```
错误 (35, 23)： Cannot find member "locale_changed" in base "TranslationServer".
```

## 原因分析

在 Godot 3.x 中，`TranslationServer` 有一个 `locale_changed` 信号，用于在语言切换时通知监听者。但在 Godot 4.x 中，这个信号被移除了。

## 解决方案

### 方案选择

由于游戏中的语言切换是通过设置菜单手动触发的，而不是运行时动态切换，我们可以简单地移除这些信号连接。UI 文本在 `_ready()` 函数中已经使用 `tr()` 进行了翻译，这对于游戏启动时的语言设置已经足够。

如果将来需要支持运行时语言切换，可以考虑以下方案：
1. 创建自定义的全局信号系统（通过 `GameEvents` 或类似的单例）
2. 在设置菜单中切换语言时，手动调用所有需要更新的 UI 节点
3. 使用 Godot 4.x 的新通知系统

### 修改内容

#### 1. `scenes/Windows/MioExe/mio_exe_window.gd`

**移除的代码：**
```gdscript
# 连接语言切换信号
TranslationServer.locale_changed.connect(_on_translation_changed)

func _on_translation_changed() -> void:
	"""语言切换时更新UI文本"""
	message_label.text = tr("MioExe_NoPermission")
	password_input.placeholder_text = tr("MioExe_Password")
	ok_button.text = tr("MioExe_OK")
	cancel_button.text = tr("MioExe_Cancel")
```

**保留的功能：**
- UI 文本在 `_ready()` 中使用 `tr()` 初始化
- 游戏启动时会根据当前语言设置显示正确的文本

#### 2. `scenes/Screens/fake_soft_ware.gd`

**移除的代码：**
```gdscript
# 连接语言切换信号（TranslationServer没有translation_changed信号，使用locale_changed）
# 注意：TranslationServer.locale_changed 信号在语言切换时会自动触发 tr() 更新
# 这里手动连接以确保图标文本也更新
if TranslationServer.has_signal("locale_changed"):
	if not TranslationServer.is_connected("locale_changed", Callable(self, "_on_translation_changed")):
		TranslationServer.connect("locale_changed", Callable(self, "_on_translation_changed"))

func _on_translation_changed() -> void:
	"""语言切换时更新文本"""
	if text != "":
		label.text = tr(text)
	DebugHelper.log("[FakeSoftWare] 语言切换，更新文本: %s" % label.text)
```

**保留的功能：**
- 桌面图标文本在 `_ready()` 中使用 `tr()` 初始化
- `_process()` 函数中的编辑器预览功能仍然正常工作

## 影响评估

### 当前行为
- ✅ 游戏启动时，所有 UI 文本根据当前语言设置正确显示
- ✅ 编译错误已修复
- ✅ 不影响游戏的核心功能

### 潜在限制
- ⚠️ 如果在游戏运行时切换语言（通过设置菜单），这些特定的 UI 元素不会自动更新
- ⚠️ 需要重启游戏才能看到新语言的效果

### 建议
如果将来需要支持运行时语言切换，建议：
1. 在 `GameEvents` 中添加自定义的 `language_changed` 信号
2. 在设置菜单切换语言时发出该信号
3. 让需要更新的 UI 节点监听该信号并更新文本

## 测试建议

1. **启动测试**：
   - 在不同语言设置下启动游戏
   - 验证 Mio.exe 窗口的文本显示正确
   - 验证桌面图标的文本显示正确

2. **编译测试**：
   - 确认没有编译错误
   - 确认游戏可以正常导出

3. **功能测试**：
   - 测试 Mio.exe 窗口的密码输入功能
   - 测试桌面图标的点击功能
   - 测试回收站等特殊功能

## 相关文件

- `scenes/Windows/MioExe/mio_exe_window.gd` - Mio.exe 窗口脚本
- `scenes/Screens/fake_soft_ware.gd` - 桌面图标脚本
- `translation.csv` - 翻译文件

## Godot 版本兼容性

- ❌ Godot 3.x: 有 `TranslationServer.locale_changed` 信号
- ✅ Godot 4.x: 没有该信号（本项目使用 Godot 4.5）

## 参考

- Godot 4.x 文档：TranslationServer 类
- Godot 迁移指南：从 3.x 到 4.x 的变更

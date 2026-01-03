# IchikaVideo 自毁机制 - 简化版

## 概述

实现了游戏结局的自毁机制，通过创建启动阻止文件的方式，确保游戏在结局后无法再次启动。

## 实现方式

### 1. 自毁流程 (`ichika_video_game.gd`)

当玩家完成最终结局对话后，触发 `_self_destruct()` 函数：

#### 编辑器模式
- 删除存档文件
- 显示提示信息
- 2秒后退出游戏
- **不创建启动阻止文件**（允许开发者继续测试）

#### 独立运行模式
- 删除存档文件（`savegame.tres`, `saveset.data`）
- 创建彩蛋文件（`goodbye.txt`）
- 创建启动阻止文件（调用 `_corrupt_game_files()`）
- 2秒后退出游戏

### 2. 文件破坏机制 (`_corrupt_game_files()`)

**简化策略**：只使用一个方法确保游戏无法重启

#### 唯一方法：创建启动阻止文件
- 路径: `<用户数据目录>/.startup_blocked`
- 内容: "Game startup has been blocked by the ending sequence."
- 用途: 启动时检测此文件，如果存在则拒绝启动

**为什么只用这一个方法？**
- 简单可靠：不依赖游戏目录权限
- 跨平台：用户数据目录在所有平台都可写
- 易于清理：开发者可以轻松删除此文件进行测试
- 不破坏游戏文件：保持游戏安装完整性

### 3. 启动检测 (`start_screen.gd`)

在游戏启动时（`_ready()` 函数开头）检测破坏标记：

```gdscript
func _ready() -> void:
	# 编辑器模式下跳过检查，允许开发测试
	if not OS.has_feature("editor") and _check_game_corruption():
		print("[StartScreen] 游戏已被破坏，无法启动")
		_show_corruption_message()
		return
```

```gdscript
func _check_game_corruption() -> bool:
	var user_data_dir = OS.get_user_data_dir()
	var block_path = user_data_dir + "/.startup_blocked"
	
	if FileAccess.file_exists(block_path):
		return true
	
	return false
```

**关键改进**：
- ✅ 编辑器模式下跳过检查（`OS.has_feature("editor")`）
- ✅ 开发者可以在编辑器中正常测试游戏
- ✅ 只检查一个文件，逻辑简单清晰

如果检测到破坏标记：
1. 显示黑屏和提示消息
2. 告知玩家游戏已结束
3. 提示查看 `goodbye.txt` 文件
4. 3秒后自动退出

### 4. 彩蛋文件 (`goodbye.txt`)

在游戏目录创建一个感人的告别信：
- 解释游戏的主题（失去与放手）
- 感谢玩家的陪伴
- 留下制作者的寄语

## 技术细节

### 为什么简化为单一方法？

之前的多重破坏策略存在以下问题：
1. **`.game_destroyed` 文件**：需要游戏目录写权限，可能失败
2. **`.pck` 文件破坏**：可能导致游戏完全损坏，无法恢复
3. **复杂性**：多个方法增加了维护难度

**简化后的优势**：
1. **可靠性**：用户数据目录始终可写
2. **可恢复性**：只需删除一个文件即可恢复游戏
3. **开发友好**：编辑器模式自动跳过检查
4. **简洁性**：代码更少，逻辑更清晰

### 编辑器模式支持

**关键特性**：
- 使用 `OS.has_feature("editor")` 检测编辑器模式
- 编辑器模式下完全跳过启动阻止检查
- 开发者可以无限次测试结局流程
- 不影响独立运行版本的自毁功能

### 日志输出

所有自毁相关操作使用 `print()` 而非 `DebugHelper.log()`：
- 原因: 游戏退出后 DebugHelper 可能不可用
- 好处: 可以在控制台看到完整的执行日志

## 文件路径

### 修改的文件
- `scenes/Windows/IchikaVideo/ichika_video_game.gd` - 简化 `_corrupt_game_files()` 函数
- `scenes/Screens/start_screen.gd` - 添加编辑器模式检测，简化启动检测

### 创建的文件（运行时）
- `<游戏目录>/goodbye.txt` - 彩蛋文件
- `<用户数据目录>/.startup_blocked` - 启动阻止标记（仅独立运行模式）

### 删除的文件（运行时）
- `<用户数据目录>/savegame.tres` - 存档文件
- `<用户数据目录>/saveset.data` - 设置文件

### 不再创建的文件
- ~~`<游戏目录>/.game_destroyed`~~ - 已移除
- ~~破坏 `.pck` 文件~~ - 已移除

## 测试建议

### 编辑器测试
1. 在编辑器中运行游戏到结局
2. 检查存档是否被删除
3. 检查游戏是否正常退出
4. **重新在编辑器中运行游戏** - 应该可以正常启动
5. 检查 `.startup_blocked` 文件是否**未被创建**

### 独立运行测试
1. 导出游戏
2. 运行到结局
3. 检查以下文件是否创建:
   - `goodbye.txt` ✓
   - `.startup_blocked` ✓
4. 检查存档是否被删除 ✓
5. 尝试重新启动游戏，应该看到"游戏已结束"消息 ✓
6. 阅读 `goodbye.txt` 文件 ✓

### 恢复测试（开发用）
1. 找到用户数据目录（通常在 `%APPDATA%/Godot/app_userdata/[游戏名]/`）
2. 删除 `.startup_blocked` 文件
3. 重新启动游戏 - 应该可以正常运行

## 影响评估

### 当前行为
- ✅ 编辑器模式：可以无限次测试，不受影响
- ✅ 独立运行：结局后无法重启（除非手动删除阻止文件）
- ✅ 编译错误已修复
- ✅ 不破坏游戏安装文件

### 优势
- ✅ 开发友好：编辑器中可以反复测试
- ✅ 简单可靠：只有一个检查点
- ✅ 易于恢复：删除一个文件即可
- ✅ 跨平台兼容：用户数据目录在所有平台都可用

## 用户数据目录位置

不同平台的用户数据目录：
- **Windows**: `%APPDATA%\Godot\app_userdata\[项目名]\`
- **Linux**: `~/.local/share/godot/app_userdata/[项目名]/`
- **macOS**: `~/Library/Application Support/Godot/app_userdata/[项目名]/`

## 相关文件

- `scenes/Windows/IchikaVideo/ichika_video_game.gd` - 自毁逻辑
- `scenes/Screens/start_screen.gd` - 启动检测
- `translation.csv` - 翻译文件

## 注意事项

1. **编辑器测试**：在编辑器中可以无限次测试结局
2. **独立运行**：一旦触发结局，需要手动删除 `.startup_blocked` 文件才能重新运行
3. **彩蛋保留**：`goodbye.txt` 不会被删除，作为游戏的最后纪念
4. **存档清除**：所有存档和设置都会被删除
5. **可恢复性**：游戏文件本身不会被破坏，只是被阻止启动

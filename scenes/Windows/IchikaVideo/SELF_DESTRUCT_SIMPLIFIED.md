# Self-Destruct Mechanism - Simplified Implementation

## 问题

之前的实现使用外部脚本（批处理文件/shell脚本）来删除游戏文件，但这种方式：
1. 需要创建临时文件
2. 依赖外部进程
3. 可能因为权限问题失败
4. 代码复杂

## 新的简化实现

### 核心思路

直接在代码中删除文件，不再依赖外部脚本。

### 实现细节

#### 1. 编辑器模式
```gdscript
if OS.has_feature("editor"):
    # 删除存档文件
    _delete_save_files()
    # 显示提示
    _show_center_text("存档已删除 / Save Deleted", Color.RED)
    # 退出游戏
    get_tree().quit()
```

#### 2. 独立运行模式
```gdscript
else:
    # 显示提示
    _show_center_text("游戏即将自毁 / Game Self-Destructing", Color.RED)
    # 删除存档
    _delete_save_files()
    # 尝试删除可执行文件（可能失败，但没关系）
    _delete_game_executable()
    # 退出游戏
    get_tree().quit()
```

### 删除存档文件

```gdscript
func _delete_save_files() -> void:
    var save_file_path = "user://savegame.tres"
    var settings_file_path = "user://saveset.data"
    
    # 删除存档文件
    if FileAccess.file_exists(save_file_path):
        DirAccess.remove_absolute(save_file_path)
    
    # 删除设置文件
    if FileAccess.file_exists(settings_file_path):
        DirAccess.remove_absolute(settings_file_path)
```

### 删除可执行文件

```gdscript
func _delete_game_executable() -> void:
    var executable_path = OS.get_executable_path()
    
    # 尝试删除可执行文件
    if FileAccess.file_exists(executable_path):
        var err = DirAccess.remove_absolute(executable_path)
        # 注意：在 Windows 上，正在运行的程序无法删除自己
        # 但我们尝试了，如果失败也没关系
```

## 重要说明

### Windows 限制

在 Windows 上，**正在运行的程序无法删除自己**。这是操作系统的限制。

因此：
- ✅ 存档文件会被成功删除
- ❌ 可执行文件可能无法删除（程序正在运行）
- ✅ 但这不影响游戏体验，因为存档已经删除了

### 实际效果

1. **编辑器模式**：
   - 存档被删除 ✅
   - 游戏退出 ✅
   - 下次运行时是全新开始 ✅

2. **独立运行模式**：
   - 存档被删除 ✅
   - 游戏退出 ✅
   - 可执行文件可能保留（操作系统限制）⚠️
   - 但下次运行时是全新开始（因为存档已删除）✅

### 为什么这样就够了

游戏的"自毁"效果主要体现在：
1. **存档被删除** - 玩家的进度消失
2. **无法继续游戏** - 必须重新开始

即使可执行文件保留，玩家重新运行游戏时也会是全新开始，因为存档已经被删除了。这已经达到了"自毁"的叙事效果。

## 优势

1. **简单可靠**：不依赖外部脚本
2. **跨平台**：使用 Godot 的 API，自动适配不同平台
3. **易于调试**：所有逻辑都在代码中
4. **足够有效**：存档删除已经达到"自毁"效果

## 测试

### 编辑器测试
1. 运行游戏到结局
2. 观察 "存档已删除" 提示
3. 游戏退出
4. 重新运行，确认是全新开始

### 独立版本测试
1. 导出游戏
2. 运行到结局
3. 观察 "游戏即将自毁" 提示
4. 游戏退出
5. 重新运行，确认是全新开始（存档已删除）
6. 可执行文件可能仍然存在（这是正常的）

## 代码位置

- `scenes/Windows/IchikaVideo/ichika_video_game.gd`
  - `_self_destruct()` - 主函数
  - `_delete_save_files()` - 删除存档
  - `_delete_game_executable()` - 尝试删除可执行文件

# 文件图标系统

## 自动图标映射

文件图标会根据文件扩展名自动设置：

| 扩展名 | 图标文件 | 说明 |
|--------|----------|------|
| `.txt` | `text_file.png` | 文本文件 |
| `.mp3` | `music_file.png` | 音频文件 |
| `.png` | `picture_file.png` | 图片文件 |
| 其他 | `webicon.png` | 默认图标 |

## 使用方法

### 自动模式（推荐）
不设置 `icon` 属性，系统会根据 `file_name` 的扩展名自动选择图标。

```gdscript
var file = File.new()
file.file_name = "document.txt"  # 自动使用 text_file.png
```

### 手动模式
如果设置了 `icon` 属性，则使用指定的图标，不会自动更新。

```gdscript
var file = File.new()
file.file_name = "document.txt"
file.icon = load("res://assets/icon/custom_icon.png")  # 使用自定义图标
```

## 拖拽预览

拖拽文件时，预览图标使用当前显示的图标（自动或手动设置的）。

## 添加新的文件类型

要支持新的文件类型，在 `_update_icon_by_extension()` 函数的 `match` 语句中添加：

```gdscript
match ext:
    "txt":
        icon_path = "res://assets/icon/text_file.png"
    "mp3":
        icon_path = "res://assets/icon/music_file.png"
    "png":
        icon_path = "res://assets/icon/picture_file.png"
    "pdf":  # 新增
        icon_path = "res://assets/icon/pdf_file.png"
    _:
        icon_path = "res://assets/icon/webicon.png"
```

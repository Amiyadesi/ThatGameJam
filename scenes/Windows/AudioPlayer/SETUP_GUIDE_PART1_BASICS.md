# Audio Manager Level 搭建指南 - 第1部分：基础场景

## 目录

- [color_static.tscn](#1-color_statictscn-地形块基础场景)
- [NoteProjectile.tscn](#2-noteprojectiletscn-音符投射物)
- [DecibelRedLine.tscn](#3-decibelredlinetscn-分贝红线ui)

---

## 1. color_static.tscn (地形块基础场景)

这是所有地形的基础场景，通过实例化并调整位置、缩放、旋转和颜色来构建关卡。

### 创建步骤：

1. **新建场景**：Scene → New Scene
2. **选择根节点**：Other Node → 搜索 `StaticBody2D`
3. **重命名根节点**：`ColorStatic3`
4. **附加脚本**：
   - 点击根节点
   - 点击 Attach Script 图标
   - 选择已存在的脚本：`res://scenes/Windows/AudioPlayer/color_static.gd`

5. **添加 CollisionShape2D 子节点**：
   - 右键 `ColorStatic3` → Add Child Node
   - 搜索 `CollisionShape2D`，添加
   - 在 Inspector 中设置：
	 - Position: `X: 70.5, Y: 20`
	 - Shape: 点击 `<empty>` → New RectangleShape2D
	 - 点击新创建的 RectangleShape2D，设置 Size: `X: 141, Y: 40`

6. **添加 ColorRect 子节点**：
   - 右键 `ColorStatic3` → Add Child Node
   - 搜索 `ColorRect`，添加
   - 在 Inspector 中设置：
	 - Offset Right: `141`
	 - Offset Bottom: `40`
	 - Color: `Color(0, 0, 0, 1)` (黑色，可以在实例中修改)

7. **保存场景**：
   - Scene → Save Scene
   - 路径：`res://scenes/Windows/AudioPlayer/color_static.tscn`

---

## 2. NoteProjectile.tscn (音符投射物)

玩家射击的音符弹丸。

### 创建步骤：

1. **新建场景**，根节点选择 `RigidBody2D`，命名为 `NoteProjectile`

2. **设置根节点属性**：
   - Collision Layer: 勾选第 3 层 (Layer 3，值为 4)
   - Collision Mask: 勾选第 1 层 (Layer 1，值为 1)
   - Gravity Scale: `0.5`
   - Script: 附加 `res://scenes/Windows/AudioPlayer/NoteProjectile.gd`

3. **添加 Sprite2D 子节点**：
   - Modulate: `Color(1, 1, 0, 1)` (黄色)
   - Scale: `Vector2(16, 16)`
   - Texture: 拖入 `res://icon.svg`

4. **添加 CollisionShape2D 子节点**：
   - Shape: 新建 `CircleShape2D`，Radius: `8.0`

5. **添加 Area2D 子节点**，命名为 `AreaDetector`：
   - Collision Layer: `0` (不勾选任何层)
   - Collision Mask: 勾选第 1、2、3 层 (值为 7)

6. **在 AreaDetector 下添加 CollisionShape2D**：
   - Shape: 新建 `CircleShape2D`，Radius: `12.0`

7. **添加 Timer 子节点**，命名为 `PlatformTimer`：
   - One Shot: 勾选

8. **保存**：`res://scenes/Windows/AudioPlayer/NoteProjectile.tscn`

---

## 3. DecibelRedLine.tscn (分贝红线UI)

显示在屏幕顶部的分贝红线进度条。

### 创建步骤：

1. **新建场景**，根节点选择 `Control`，命名为 `DecibelRedLine`

2. **设置根节点属性**：
   - Layout Mode: `3` (Anchors)
   - Anchors Preset: 选择 Top Wide (顶部宽度填充)
   - Anchor Right: `1.0`
   - Offset Bottom: `40`
   - Script: 附加 `res://scenes/Windows/AudioPlayer/DecibelRedLine.gd`

3. **添加 ColorRect 子节点**，命名为 `Background`：
   - Layout Mode: `1`
   - Anchors Preset: Full Rect (填充整个父节点)
   - Anchor Right: `1.0`
   - Anchor Bottom: `1.0`
   - Color: `Color(0, 0, 0, 0.7)` (半透明黑色)

4. **添加 ProgressBar 子节点**：
   - Layout Mode: `1`
   - Anchors Preset: Full Rect
   - Anchor Right: `1.0`
   - Anchor Bottom: `1.0`
   - Offset Left: `10`
   - Offset Top: `5`
   - Offset Right: `-10`
   - Offset Bottom: `-5`
   - Max Value: `100.0`
   - Value: `100.0`
   - Show Percentage: 取消勾选

5. **添加 Label 子节点**，命名为 `WarningLabel`：
   - Layout Mode: `1`
   - Anchors Preset: Center (居中)
   - Anchor Left: `0.5`
   - Anchor Top: `0.5`
   - Anchor Right: `0.5`
   - Anchor Bottom: `0.5`
   - Offset Left: `-50`
   - Offset Top: `-10`
   - Offset Right: `50`
   - Offset Bottom: `10`
   - Text: `分贝红线`
   - Horizontal Alignment: Center
   - Vertical Alignment: Center

6. **保存**：`res://scenes/Windows/AudioPlayer/DecibelRedLine.tscn`

---

**下一步**：继续阅读 `SETUP_GUIDE_PART2_MECHANISMS.md` 了解如何创建机制场景。

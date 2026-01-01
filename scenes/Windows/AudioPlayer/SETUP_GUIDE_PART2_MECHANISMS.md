# Audio Manager Level 搭建指南 - 第2部分：机制场景

## 目录

- [UnstableAudioBridge.tscn](#4-unstableaudiobridgetscn-不稳定音频桥)
- [PianoKey.tscn](#5-pianokeytscn-钢琴键)
- [SpeedTrack.tscn](#6-speedtracktscn-加速轨道)
- [SilentBubble.tscn](#7-silentbubbletscn-静音气泡)
- [ScaleElevator.tscn](#8-scaleelevator tscn-音阶电梯)
- [AudioSample.tscn](#9-audiosampletscn-音频采样收集品)

---

## 4. UnstableAudioBridge.tscn (不稳定音频桥)

踩上去会晃动并最终掉落的桥梁。

### 创建步骤：

1. **新建场景**，根节点选择 `AnimatableBody2D`，命名为 `UnstableAudioBridge`

2. **设置根节点属性**：
   - Collision Layer: 勾选第 1 层
   - Collision Mask: `0`
   - Script: 附加 `res://scenes/Windows/AudioPlayer/Mechanisms/UnstableAudioBridge.gd`

3. **添加 Sprite2D 子节点**：
   - Modulate: `Color(0.8, 0.6, 0.4, 1)` (木色)
   - Scale: `Vector2(200, 20)`
   - Texture: `res://icon.svg`

4. **添加 CollisionShape2D 子节点**：
   - Shape: 新建 `RectangleShape2D`，Size: `Vector2(200, 20)`

5. **添加 Area2D 子节点**，命名为 `DetectionArea`：
   - Position: `Vector2(0, -15)`
   - Collision Layer: `0`
   - Collision Mask: 勾选第 2 层 (玩家)

6. **在 DetectionArea 下添加 CollisionShape2D**：
   - Shape: 新建 `RectangleShape2D`，Size: `Vector2(200, 10)`

7. **添加 3 个 Timer 子节点**：
   - `ShakeTimer`: Wait Time `1.0`, One Shot 勾选
   - `FallTimer`: Wait Time `0.5`, One Shot 勾选
   - `RespawnTimer`: Wait Time `3.0`, One Shot 勾选

8. **保存**：`res://scenes/Windows/AudioPlayer/Mechanisms/UnstableAudioBridge.tscn`

---

## 5. PianoKey.tscn (钢琴键)

踩上去会触发分贝红线下降的危险区域。

### 创建步骤：

1. **新建场景**，根节点选择 `StaticBody2D`，命名为 `PianoKey`

2. **设置根节点属性**：
   - Collision Layer: 勾选第 1 层
   - Collision Mask: `0`
   - Script: 附加 `res://scenes/Windows/AudioPlayer/Mechanisms/PianoKey.gd`

3. **添加 Sprite2D 子节点**：
   - Modulate: `Color(1, 0, 0, 1)` (红色)
   - Scale: `Vector2(80, 20)`
   - Texture: `res://icon.svg`

4. **添加 CollisionShape2D 子节点**：
   - Shape: 新建 `RectangleShape2D`，Size: `Vector2(80, 20)`

5. **添加 Area2D 子节点**，命名为 `TriggerArea`：
   - Position: `Vector2(0, -15)`
   - Collision Layer: `0`
   - Collision Mask: 勾选第 2 层

6. **在 TriggerArea 下添加 CollisionShape2D**：
   - Shape: 新建 `RectangleShape2D`，Size: `Vector2(80, 10)`

7. **添加 Timer 子节点**，命名为 `CooldownTimer`：
   - Wait Time: `2.0`
   - One Shot: 勾选

8. **保存**：`res://scenes/Windows/AudioPlayer/Mechanisms/PianoKey.tscn`

---

## 6. SpeedTrack.tscn (加速轨道)

踩上去会加速玩家移动的轨道。

### 创建步骤：

1. **新建场景**，根节点选择 `Area2D`，命名为 `SpeedTrack`

2. **设置根节点属性**：
   - Collision Layer: `0`
   - Collision Mask: 勾选第 2 层
   - Script: 附加 `res://scenes/Windows/AudioPlayer/Mechanisms/SpeedTrack.gd`

3. **添加 Sprite2D 子节点**：
   - Modulate: `Color(0, 1, 0, 0.5)` (半透明绿色)
   - Scale: `Vector2(200, 30)`
   - Texture: `res://icon.svg`

4. **添加 CollisionShape2D 子节点**：
   - Shape: 新建 `RectangleShape2D`，Size: `Vector2(200, 30)`

5. **保存**：`res://scenes/Windows/AudioPlayer/Mechanisms/SpeedTrack.tscn`

---

## 7. SilentBubble.tscn (静音气泡)

射击后可以恢复分贝红线的气泡。

### 创建步骤：

1. **新建场景**，根节点选择 `Area2D`，命名为 `SilentBubble`

2. **设置根节点属性**：
   - Collision Layer: `0`
   - Collision Mask: 勾选第 3 层 (音符)
   - Script: 附加 `res://scenes/Windows/AudioPlayer/Mechanisms/SilentBubble.gd`

3. **添加 Sprite2D 子节点**：
   - Modulate: `Color(0.5, 0.8, 1, 0.7)` (半透明蓝色)
   - Scale: `Vector2(60, 60)`
   - Texture: `res://icon.svg`

4. **添加 CollisionShape2D 子节点**：
   - Shape: 新建 `CircleShape2D`，Radius: `30.0`

5. **添加 Timer 子节点**，命名为 `RespawnTimer`：
   - Wait Time: `5.0`
   - One Shot: 勾选

6. **保存**：`res://scenes/Windows/AudioPlayer/Mechanisms/SilentBubble.tscn`

---

## 8. ScaleElevator.tscn (音阶电梯)

射击目标后会上升的电梯平台。

### 创建步骤：

1. **新建场景**，根节点选择 `Node2D`，命名为 `ScaleElevator`

2. **附加脚本**：`res://scenes/Windows/AudioPlayer/Mechanisms/ScaleElevator.gd`

3. **添加 StaticBody2D 子节点**，命名为 `Platform`：
   - Collision Layer: 勾选第 1 层
   - Collision Mask: `0`

4. **在 Platform 下添加 Sprite2D**：
   - Modulate: `Color(0.6, 0.8, 1, 1)` (蓝色)
   - Scale: `Vector2(150, 20)`
   - Texture: `res://icon.svg`

5. **在 Platform 下添加 CollisionShape2D**：
   - Shape: 新建 `RectangleShape2D`，Size: `Vector2(150, 20)`

6. **添加 Area2D 子节点**，命名为 `NoteTarget`：
   - Position: `Vector2(0, -50)`
   - Collision Layer: `0`
   - Collision Mask: 勾选第 3 层 (音符)

7. **在 NoteTarget 下添加 CollisionShape2D**：
   - Shape: 新建 `CircleShape2D`，Radius: `25.0`

8. **在 NoteTarget 下添加 Sprite2D**，命名为 `TargetSprite`：
   - Modulate: `Color(1, 1, 0, 0.8)` (半透明黄色)
   - Scale: `Vector2(50, 50)`
   - Texture: `res://icon.svg`

9. **保存**：`res://scenes/Windows/AudioPlayer/Mechanisms/ScaleElevator.tscn`

---

## 9. AudioSample.tscn (音频采样收集品)

玩家需要收集的音频采样，收集3个完成关卡。

### 创建步骤：

1. **新建场景**，根节点选择 `Area2D`，命名为 `AudioSample`

2. **设置根节点属性**：
   - Collision Layer: `0`
   - Collision Mask: 勾选第 2 层 (玩家)
   - Script: 附加 `res://scenes/Windows/AudioPlayer/Mechanisms/AudioSample.gd`

3. **添加 Sprite2D 子节点**：
   - Modulate: `Color(1, 0.8, 0, 1)` (金黄色)
   - Scale: `Vector2(50, 50)`
   - Texture: `res://icon.svg`

4. **添加 CollisionShape2D 子节点**：
   - Shape: 新建 `CircleShape2D`，Radius: `25.0`

5. **保存**：`res://scenes/Windows/AudioPlayer/Mechanisms/AudioSample.tscn`

---

**下一步**：继续阅读 `SETUP_GUIDE_PART3_LEVEL.md` 了解如何搭建完整关卡。

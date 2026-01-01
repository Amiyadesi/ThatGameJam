# Audio Manager Level 搭建指南 - 第3部分：关卡布局

## 10. Level_AudioManager.tscn (关卡主场景)

这是关卡的主场景，包含所有地形、机制和收集品。

### 10.1 创建根节点和基础结构

1. **新建场景**，根节点选择 `Node2D`，命名为 `LevelAudioManager`
2. 添加 4 个 `Node2D` 子节点作为容器：
   - `Boundaries` (边界容器)
   - `Terrain` (地形容器)
   - `Mechanisms` (机制容器)
   - `Collectibles` (收集品容器)

---

### 10.2 添加边界墙 (在 Boundaries 节点下)

#### BottomWall (底部墙)
1. 右键 `Boundaries` → Instantiate Child Scene
2. 选择 `color_static.tscn`
3. 重命名为 `BottomWall`
4. 设置属性：
   - Position: `X: 7200, Y: 10000`
   - Scale: `X: 102.13, Y: 2.5`
5. 展开 `BottomWall`，选择其中的 `ColorRect` 子节点
6. 修改 Color: `Color(0.5, 0.5, 0.5, 1)` (灰色)

#### LeftWall (左墙)
1. 实例化 `color_static.tscn`，重命名为 `LeftWall`
2. Position: `X: 0, Y: 5000`
3. Scale: `X: 0.71, Y: 250`
4. ColorRect 颜色改为灰色

#### RightWall (右墙)
1. 实例化 `color_static.tscn`，重命名为 `RightWall`
2. Position: `X: 14400, Y: 5000`
3. Scale: `X: 0.71, Y: 250`
4. ColorRect 颜色改为灰色

#### TopWall (顶部墙)
1. 实例化 `color_static.tscn`，重命名为 `TopWall`
2. Position: `X: 7200, Y: 0`
3. Scale: `X: 102.13, Y: 2.5`
4. ColorRect 颜色改为灰色

---

### 10.3 添加地形平台 (在 Terrain 节点下)

#### StartPlatform (起始平台)
1. 在 `Terrain` 下实例化 `color_static.tscn`
2. 重命名为 `StartPlatform`
3. Position: `X: 200, Y: 9000`
4. Scale: `X: 1.42, Y: 1.25`
5. ColorRect 颜色: `Color(0.4, 0.8, 0.4, 1)` (绿色)

#### UpperSlope (上层阶梯区)
1. 在 `Terrain` 下添加 `Node2D` 子节点，命名为 `UpperSlope`
2. 在 `UpperSlope` 下实例化 3 个 `color_static.tscn`：

**Step1**：
- Position: `X: 800, Y: 8800`
- Scale: `X: 1.42, Y: 1.25`
- ColorRect 颜色: `Color(0.6, 0.6, 0.8, 1)` (淡蓝色)

**Step2**：
- Position: `X: 1200, Y: 8600`
- Scale: `X: 1.42, Y: 1.25`
- ColorRect 颜色: `Color(0.6, 0.6, 0.8, 1)`

**Step3**：
- Position: `X: 1600, Y: 8400`
- Scale: `X: 1.42, Y: 1.25`
- ColorRect 颜色: `Color(0.6, 0.6, 0.8, 1)`

#### MiddlePlatform (中层平台)
1. 在 `Terrain` 下实例化 `color_static.tscn`
2. 重命名为 `MiddlePlatform`
3. Position: `X: 3000, Y: 7000`
4. Scale: `X: 2.84, Y: 1.25`
5. ColorRect 颜色: `Color(0.8, 0.8, 0.6, 1)` (黄褐色)

#### BottomPassage (底部通道)
1. 在 `Terrain` 下实例化 `color_static.tscn`
2. 重命名为 `BottomPassage`
3. Position: `X: 8000, Y: 9500`
4. Scale: `X: 4.26, Y: 1.25`
5. ColorRect 颜色: `Color(0.7, 0.5, 0.8, 1)` (紫色)

---

### 10.4 添加机制 (在 Mechanisms 节点下)

按照以下顺序实例化机制场景并设置位置：

1. **UnstableAudioBridge**
   - 实例化 `UnstableAudioBridge.tscn`
   - Position: `X: 1000, Y: 8500`

2. **PianoKey1**
   - 实例化 `PianoKey.tscn`，重命名为 `PianoKey1`
   - Position: `X: 1400, Y: 8570`

3. **PianoKey2**
   - 实例化 `PianoKey.tscn`，重命名为 `PianoKey2`
   - Position: `X: 2800, Y: 6970`

4. **SpeedTrack1**
   - 实例化 `SpeedTrack.tscn`，重命名为 `SpeedTrack1`
   - Position: `X: 500, Y: 8900`
   - Rotation: `1.5708` (90度，垂直)

5. **SpeedTrack2**
   - 实例化 `SpeedTrack.tscn`，重命名为 `SpeedTrack2`
   - Position: `X: 10000, Y: 9400`

6. **SpeedTrack3**
   - 实例化 `SpeedTrack.tscn`，重命名为 `SpeedTrack3`
   - Position: `X: 12000, Y: 9400`

7. **SilentBubble1**
   - 实例化 `SilentBubble.tscn`，重命名为 `SilentBubble1`
   - Position: `X: 2000, Y: 8200`

8. **SilentBubble2**
   - 实例化 `SilentBubble.tscn`，重命名为 `SilentBubble2`
   - Position: `X: 3200, Y: 6800`

9. **ScaleElevator**
   - 实例化 `ScaleElevator.tscn`
   - Position: `X: 13000, Y: 9400`

---

### 10.5 添加收集品 (在 Collectibles 节点下)

1. **AudioSample1**
   - 实例化 `AudioSample.tscn`，重命名为 `AudioSample1`
   - Position: `X: 1800, Y: 8300`
   - 在 Inspector 中设置 **sample_id**: `1`

2. **AudioSample2**
   - 实例化 `AudioSample.tscn`，重命名为 `AudioSample2`
   - Position: `X: 3100, Y: 6900`
   - 设置 **sample_id**: `2`

3. **AudioSample3**
   - 实例化 `AudioSample.tscn`，重命名为 `AudioSample3`
   - Position: `X: 13100, Y: 9200`
   - 设置 **sample_id**: `3`

---

### 10.6 保存场景

保存为 `res://scenes/Windows/AudioPlayer/Level_AudioManager.tscn`

---

**下一步**：继续阅读 `SETUP_GUIDE_PART4_MAIN_GAME.md` 了解如何创建主游戏场景。

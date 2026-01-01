# Audio Manager Level 搭建指南 - 第4部分：主游戏场景

## 11. audio_player_game.tscn (主游戏场景)

这是整个关卡的入口场景，包含相机、UI和关卡实例。

### 11.1 创建根节点

1. **新建场景**，根节点选择 `Node2D`，命名为 `AudioPlayerGame`
2. **附加脚本**：`res://scenes/Windows/AudioPlayer/audio_player_game.gd`

---

### 11.2 添加相机

1. 添加 `Camera2D` 子节点
2. 设置属性：
   - **Enabled**: 勾选
   - **Zoom**: `X: 0.5, Y: 0.5`

---

### 11.3 添加 UI 层

1. 添加 `CanvasLayer` 子节点，命名为 `UI`
2. 设置属性：
   - **Layer**: `100`

---

### 11.4 在 UI 下添加 UI 元素

#### DecibelRedLine (分贝红线)
1. 在 `UI` 下实例化 `DecibelRedLine.tscn`
2. 设置属性：
   - **Visible**: 取消勾选 (初始隐藏)

#### SampleCounter (采样计数器)
1. 在 `UI` 下添加 `Label` 子节点，命名为 `SampleCounter`
2. 设置属性：
   - **Visible**: 取消勾选 (初始隐藏)
   - **Anchors Preset**: Bottom Left (左下角)
   - **Anchor Top**: `1.0`
   - **Anchor Bottom**: `1.0`
   - **Offset Left**: `20`
   - **Offset Top**: `-60`
   - **Offset Right**: `200`
   - **Offset Bottom**: `-20`
   - **Text**: `采样: 0/3`
   - **Theme Overrides → Font Sizes → Font Size**: `24`

#### Instructions (操作说明)
1. 在 `UI` 下添加 `Label` 子节点，命名为 `Instructions`
2. 设置属性：
   - **Visible**: 取消勾选 (初始隐藏)
   - **Anchors Preset**: Top Right (右上角)
   - **Anchor Left**: `1.0`
   - **Anchor Right**: `1.0`
   - **Offset Left**: `-400`
   - **Offset Top**: `60`
   - **Offset Right**: `-20`
   - **Offset Bottom**: `200`
   - **Text**: (多行文本，见下方)
   - **Theme Overrides → Font Sizes → Font Size**: `16`
   - **Horizontal Alignment**: Right

**Instructions 文本内容**：
```
左键/空格: 射击音符
WASD: 移动
收集所有音频采样完成关卡
避免踩到红色钢琴键
射击静音气泡恢复红线
```

---

### 11.5 添加关卡实例

1. 在根节点 `AudioPlayerGame` 下实例化 `Level_AudioManager.tscn`
2. 保持默认位置 `(0, 0)`

---

### 11.6 保存场景

保存为 `res://scenes/Windows/AudioPlayer/audio_player_game.tscn`

---

## 测试与调试

### 测试步骤

1. **打开场景**：在 Godot 中打开 `audio_player_game.tscn`
2. **运行场景**：按 `F6` 或点击 "Run Current Scene"
3. **检查项目**：
   - 关卡地形是否正确显示
   - 所有机制是否在正确位置
   - 收集品是否可见
   - 控制台是否有错误输出

### 常见问题排查

#### 问题1：场景无法打开
- 检查所有依赖的场景是否都已创建
- 确认脚本文件路径正确

#### 问题2：碰撞不工作
- 检查碰撞层和碰撞掩码设置：
  - Layer 1: 世界/地形
  - Layer 2: 玩家
  - Layer 3: 音符投射物
- 确认 CollisionShape2D 的 Shape 已正确设置

#### 问题3：脚本报错
- 确认所有脚本文件存在
- 检查脚本中的节点路径是否正确
- 查看 Output 面板的错误信息

#### 问题4：UI 不显示
- 检查 CanvasLayer 的 Layer 值
- 确认 UI 元素的 Visible 属性
- 检查 Anchors 和 Offsets 设置

---

## 游戏逻辑说明

### 玩家进入检测
- 当玩家进入 AudioPlayer 窗口时，`audio_player_game.gd` 会自动检测
- 检测到玩家后会显示 UI 并激活射击功能

### 射击机制
- 按左键或空格键射击音符
- 音符会受重力影响飞行
- 音符可以击中静音气泡和音阶电梯目标

### 分贝红线
- 初始值为 100
- 踩到红色钢琴键会下降
- 降到 0 时玩家死亡
- 射击静音气泡可以恢复

### 关卡完成
- 收集所有 3 个音频采样
- 自动生成密码文件到桌面
- 保存进度，避免重复触发

---

## 碰撞层配置参考

| 层级 | 名称 | 用途 |
|------|------|------|
| Layer 1 | World | 地形、平台、墙壁 |
| Layer 2 | Player | 玩家角色 |
| Layer 3 | Projectile | 音符投射物 |

### 碰撞掩码设置

- **地形 (StaticBody2D)**: Layer 1, Mask 0
- **玩家**: Layer 2, Mask 1
- **音符**: Layer 3, Mask 1
- **检测区域 (Area2D)**: Layer 0, Mask 根据需要检测的对象

---

## 完成！

恭喜！你已经完成了 Audio Manager Level 的所有场景搭建。

### 下一步

1. 在 Godot 中测试关卡
2. 根据需要调整平台位置和机制参数
3. 测试所有机制是否正常工作
4. 确认关卡可以完成

### 需要帮助？

如果遇到问题，请检查：
1. 所有场景文件是否都已创建
2. 脚本文件是否正确附加
3. 节点名称是否与脚本中的引用匹配
4. 碰撞层和碰撞掩码是否正确设置

---

**相关文档**：
- `SETUP_GUIDE_PART1_BASICS.md` - 基础场景
- `SETUP_GUIDE_PART2_MECHANISMS.md` - 机制场景
- `SETUP_GUIDE_PART3_LEVEL.md` - 关卡布局
- `AUDIO_LEVEL_SETUP_GUIDE.md` - 原始设计文档

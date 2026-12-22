# Dialogue System Test Scene

## 文件位置
`scenes/test_dialogue_scene.tscn`

## 功能说明

这是一个测试动态对话气泡系统的场景，展示了多说话者对话功能。

## 场景组成

### 角色
1. **Player (Anchor)** - 玩家角色，蓝色方块
2. **NPC1 (Lucien)** - NPC角色1，青色方块
3. **NPC2 (Creep)** - NPC角色2，红色方块

### 系统
- **FakeScreen** - 对话系统管理器
- **Camera2D** - 场景相机
- **Ground** - 地面平台

## 使用方法

### 启动测试
1. 在 Godot 编辑器中打开 `scenes/test_dialogue_scene.tscn`
2. 按 **F6**（运行当前场景）启动这个测试场景；F5 会启动项目主场景。
3. 按 **T** 键启动对话

### 控制
- **T 键** - 启动/重启对话
- **WASD** - 移动玩家
- **鼠标点击** 或 **E键** - 推进对话/选择选项

## 测试功能

### 1. 多说话者切换
- 对话会在 Anchor、Lucien、Creep 和旁白之间切换
- 气泡会自动跟随当前说话者

### 2. 动态跟随
- 在对话过程中移动玩家（WASD）
- 气泡会实时跟随移动的角色

### 3. 边界检测
- 将角色移动到屏幕边缘
- 气泡会自动调整位置避开边界

### 4. 朝向检测
- 气泡会根据角色朝向显示在合适的一侧
- 支持 body.scale.x 检测

### 5. 响应选项
- 对话中包含选择分支
- 测试响应菜单功能

## 对话文件

### 使用的对话
- **默认**: `dialogue/stage0.dialogue`
- **测试专用**: `dialogue/test_multi_speaker.dialogue`

### 修改对话
在场景的根节点属性中可以修改：
- `Dialogue Resource` - 选择不同的对话文件
- `Dialogue Title` - 设置对话入口点

## 调试信息

### 控制台输出
测试场景会输出详细的调试信息：
```
[TestDialogue] 测试场景已加载
[TestDialogue] 按 'T' 键启动对话测试
[TestDialogue] 启动对话测试
[TestDialogue] 说话者映射: ["Anchor", "Lucien", "Creep", "旁白"]
[FakeScreen] 启动多人对话: start, 3 个说话者
[Balloon] 设置多说话者映射: 3 个角色
[Balloon] 切换跟随目标到: Anchor (Player)
[Balloon] 切换跟随目标到: Lucien (NPC1)
...
```

## 自定义测试

### 添加更多角色
1. 在场景中添加新的 CharacterBody2D 节点
2. 给它添加 Body 子节点和 Sprite2D
3. 在 `test_dialogue_scene.gd` 的 `start_test_dialogue()` 中添加映射：
```gdscript
speakers["NewCharacter"] = $NewNPC
```

### 使用自己的对话
1. 创建新的 .dialogue 文件
2. 在场景根节点设置 `Dialogue Resource`
3. 确保对话中的角色名与 speakers 映射匹配

### 测试不同偏移
修改 `start_test_dialogue()` 中的偏移值：
```gdscript
fake_screen.start_dialogue_multi(
    dialogue_resource,
    dialogue_title,
    speakers,
    Vector2(0, -100)  # 更高的偏移
)
```

## 常见问题

### Q: 气泡不跟随角色？
A: 检查：
1. 角色名是否与对话文件中的名字完全匹配（区分大小写）
2. 角色节点是否有效
3. 查看控制台是否有警告信息

### Q: 气泡位置不对？
A: 检查：
1. 角色是否有 Body 子节点
2. Body 的 scale 是否正确
3. 调整 anchor_offset 参数

### Q: 对话不启动？
A: 检查：
1. 是否设置了 Dialogue Resource
2. Dialogue Title 是否存在于对话文件中
3. 查看控制台错误信息

### Q: 角色切换不工作？
A: 检查：
1. speaker_map 中是否包含所有对话角色
2. 角色名拼写是否正确
3. 节点引用是否有效

## 扩展示例

### 示例1：四人对话
```gdscript
var speakers = {
    "Hero": $Player,
    "Mage": $Mage,
    "Warrior": $Warrior,
    "Rogue": $Rogue
}
fake_screen.start_dialogue_multi(dialogue, "party_meeting", speakers)
```

### 示例2：动态角色
```gdscript
# 根据游戏状态动态添加角色
var speakers = {"Player": $Player}

if quest_completed:
    speakers["QuestGiver"] = $QuestNPC

if has_companion:
    speakers["Companion"] = $CompanionNPC

fake_screen.start_dialogue_multi(dialogue, "dynamic", speakers)
```

### 示例3：不同偏移
```gdscript
# 为高个子角色使用更高的偏移
fake_screen.start_dialogue_multi(
    dialogue,
    "tall_character",
    {"Giant": $GiantNPC},
    Vector2(0, -120)  # 更高
)
```

## 性能提示

- 对话系统每帧更新位置，性能开销很小
- 支持同时多个角色，无明显性能影响
- 建议不要同时运行多个对话（当前不支持）

## 下一步

测试完成后，可以：
1. 在实际游戏场景中使用 `start_dialogue_multi()`
2. 创建自己的对话文件
3. 自定义气泡外观和动画
4. 添加更多对话功能

## 相关文档

- `DYNAMIC_DIALOGUE_BALLOON.md` - 动态气泡系统文档
- `MULTI_SPEAKER_DIALOGUE_SYSTEM.md` - 多说话者系统文档
- Dialogue Manager 插件文档

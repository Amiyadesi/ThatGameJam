# 快速设置指南

## 需要手动完成的步骤

### 1. 添加MonsterPoint节点

在Godot编辑器中：

1. 打开场景：`scenes/Windows/Antivirus/antivirus_game.tscn`
2. 选择根节点`AntivirusGame`
3. 添加子节点：`Node2D`
4. 重命名为：`MonsterPoint`
5. 将节点放置在Monster（敌人）应该出现的位置
   - 建议位置：在Enemy节点附近，或者屏幕右侧
6. 保存场景

### 2. 测试对话触发

运行游戏并测试以下场景：

#### 回收站对话（first_die）
1. 让玩家死亡（关闭玩家所在的窗口）
2. 打开回收站窗口
3. 应该看到Mio说："好黑...这里是哪里啊？"
4. 玩家应该被冻结，无法移动
5. 对话结束后玩家自动解冻

#### 杀毒游戏对话1（antivirus_enter）
1. 打开杀毒软件窗口
2. 点击"Quarantine"按钮
3. 应该看到Mio说："好安静啊……一点声音都没有。"等
4. 玩家应该被冻结
5. 对话结束后玩家自动解冻

#### 杀毒游戏对话2（antivirus_alert）
1. 在隔离区拾取密码文件
2. 应该看到对话：
   - Mio: "哇啊……！耳朵好痛！"
   - Monster: "检测到恶意程序，开始全盘扫描"
   - 等等...
3. 玩家应该被冻结
4. Monster的对话气泡应该出现在MonsterPoint位置
5. 对话结束后玩家自动解冻，游戏开始

#### 杀毒游戏对话3（antivirus_escape）
1. 带着密码文件逃出杀毒游戏
2. 应该看到Mio说："哈啊……哈啊……甩、甩掉了吧？"等
3. **玩家不会被冻结**，可以继续移动
4. 对话在背景播放

### 3. 调整Monster位置（如果需要）

如果Monster对话气泡位置不理想：

1. 打开`antivirus_game.tscn`
2. 选择`MonsterPoint`节点
3. 在场景视图中拖动到合适的位置
4. 保存场景
5. 重新测试

## 常见问题

### Q: 对话没有触发？
A: 检查：
- 对话文件是否存在（`dialogue/intro_*/intro.dialogue`）
- 是否是第一次触发（对话只触发一次）
- 查看控制台日志，搜索"[RecycleBin]"或"[AntivirusGame]"

### Q: 玩家被冻结后无法解冻？
A: 检查：
- 对话是否正常结束
- `_on_dialogue_ended`回调是否被调用
- 查看控制台日志

### Q: Monster对话气泡位置不对？
A: 调整`MonsterPoint`节点的位置，或者检查坐标转换逻辑

### Q: AudioPlayer游戏不自动开始？
A: 检查：
- 玩家是否在窗口中（检查窗口子节点）
- 音频是否是`StartGameStream`
- 查看控制台日志，搜索"[AudioPlayerGame]"

## 完成！

所有代码修改已完成，只需要添加MonsterPoint节点并测试即可。

# Manual Dialogue Control Implementation

## 问题描述

之前的实现中，对话文件使用了自动跳转（`=> testimony_1`, `=> testimony_2` 等），导致：
1. 选错证据后对话卡住
2. 证言1经历两遍后，证言2直接跳到证言3
3. 对话流程混乱，难以控制

## 解决方案

### 1. 移除对话文件中的自动跳转

**修改前**：
```
~ opening
...
=> testimony_1

~ testimony_1
...
=> END

~ testimony_1_refute
...
=> testimony_2
```

**修改后**：
```
~ opening
...
=> END

~ testimony_1
...
=> END

~ testimony_1_refute
...
=> END
```

**唯一保留的自动跳转**：
- `ending => final_ending`（因为这是最后的流程，不会有问题）

### 2. 在代码中手动控制所有对话跳转

在 `ichika_video_game.gd` 的 `_handle_dialogue_ended()` 函数中，为每个对话节点添加手动跳转逻辑：

```gdscript
match dialogue_title:
	"opening":
		# 手动播放 testimony_1
		await get_tree().process_frame
		play_dialogue("testimony_1")
	
	"testimony_1", "testimony_2", "testimony_3":
		# 显示证言面板
		await get_tree().process_frame
		show_testimony(dialogue_title)
	
	"testimony_1_refute":
		# 手动播放 testimony_2
		await get_tree().process_frame
		play_dialogue("testimony_2")
	
	"testimony_2_refute":
		# 手动播放 testimony_3
		await get_tree().process_frame
		play_dialogue("testimony_3")
	
	"testimony_3_refute":
		# 手动播放 ending
		await get_tree().process_frame
		play_dialogue("ending")
	
	"loop_dialogue":
		# 手动播放 loop_transition
		await get_tree().process_frame
		play_dialogue("loop_transition")
	
	"loop_transition":
		# 重新显示当前证言
		await get_tree().process_frame
		show_testimony(current_testimony)
	
	"ending":
		# 等待自动跳转到 final_ending（对话文件中有）
		pass
	
	"final_ending":
		# 播放最终结局
		play_final_ending()
```

## 对话流程图

```
opening
  ↓ (手动)
testimony_1
  ↓ (显示证言面板)
  ↓ (选择正确证据)
testimony_1_refute
  ↓ (手动)
testimony_2
  ↓ (显示证言面板)
  ↓ (选择正确证据)
testimony_2_refute
  ↓ (手动)
testimony_3
  ↓ (显示证言面板)
  ↓ (选择正确证据)
testimony_3_refute
  ↓ (手动)
ending
  ↓ (自动，对话文件中)
final_ending
  ↓
自毁游戏
```

**循环流程（选错证据）**：
```
testimony_X
  ↓ (显示证言面板)
  ↓ (选择错误证据)
loop_dialogue
  ↓ (手动)
loop_transition
  ↓ (手动)
testimony_X (重新显示证言面板)
```

## 修改的文件

### 对话文件（4个语言）：
1. `dialogue/ichika_video_zh_CN/ichika_video.dialogue`
2. `dialogue/ichika_video_en/ichika_video.dialogue`
3. `dialogue/ichika_video_ja/ichika_video.dialogue`
4. `dialogue/ichika_video_zh_HK/ichika_video.dialogue`

**修改内容**：
- 移除所有 `=> testimony_X` 自动跳转
- 改为 `=> END`
- 保留 `ending => final_ending` 跳转

### 代码文件：
1. `scenes/Windows/IchikaVideo/ichika_video_game.gd`

**修改内容**：
- 重写 `_handle_dialogue_ended()` 函数
- 为每个对话节点添加手动跳转逻辑
- 废弃 `advance_to_next_testimony()` 函数

## 优势

1. **完全控制**：所有对话跳转都在代码中明确控制
2. **易于调试**：可以清楚地看到每个对话节点结束后会发生什么
3. **避免重复**：不会因为对话文件的自动跳转导致证言重复播放
4. **状态清晰**：每次对话结束后，状态都是明确的

## 测试要点

1. ✅ 开场对话 → testimony_1
2. ✅ testimony_1 正确反驳 → testimony_2
3. ✅ testimony_2 正确反驳 → testimony_3
4. ✅ testimony_3 正确反驳 → ending → final_ending
5. ✅ 任何证言选错证据 → loop_dialogue → loop_transition → 重新显示证言
6. ✅ 不会出现证言重复播放
7. ✅ 不会出现证言跳过

## 注意事项

- 所有 `await get_tree().process_frame` 都是必要的，确保前一个对话完全清理后再播放下一个
- `current_testimony` 变量会在 `set_testimony_data()` 中更新，用于循环时重新显示正确的证言
- 对话文件中的 `do` 语句会在对话播放时执行，设置证言数据

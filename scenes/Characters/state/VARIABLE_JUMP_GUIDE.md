# 可变高度跳跃系统使用指南

## 功能概述

玩家跳跃系统现在支持根据按键时间长短控制跳跃高度，提供更精确的跳跃控制。

### 核心特性

1. **短按跳跃** - 轻按跳跃键，角色进行小跳
2. **长按跳跃** - 按住跳跃键，角色跳得更高
3. **提前释放** - 跳跃过程中释放按键，角色更快下落
4. **平滑过渡** - 跳跃高度根据按键时间线性变化

## 跳跃参数

### PlayerStateJump 参数

```gdscript
@export var min_jump_speed: float = 300.0  # 最小跳跃速度（轻按）
@export var max_jump_speed: float = 600.0  # 最大跳跃速度（长按）
@export var jump_hold_time_max: float = 0.3  # 达到最大跳跃高度所需的按键时间
@export var early_release_gravity_multiplier: float = 2.0  # 提前释放按键时的重力倍数
```

### 参数说明

| 参数 | 默认值 | 说明 |
|------|--------|------|
| `min_jump_speed` | 300.0 | 最小跳跃速度，瞬间按下时的跳跃高度 |
| `max_jump_speed` | 600.0 | 最大跳跃速度，按住足够时间后的跳跃高度 |
| `jump_hold_time_max` | 0.3秒 | 达到最大跳跃高度所需的按键时间 |
| `early_release_gravity_multiplier` | 2.0 | 提前释放时的重力倍数（未使用，通过速度减半实现） |

## 工作原理

### 1. 跳跃力度计算

跳跃力度根据按键时间线性插值：

```gdscript
func _calculate_jump_power(hold_time: float) -> float:
    var t = clamp(hold_time / jump_hold_time_max, 0.0, 1.0)
    return lerp(min_jump_speed, max_jump_speed, t)
```

**示例**：
- 按键时间 0.0秒 → 跳跃力度 300.0
- 按键时间 0.15秒 → 跳跃力度 450.0
- 按键时间 0.3秒+ → 跳跃力度 600.0

### 2. 跳跃流程

#### 从地面起跳

```
玩家按下跳跃键
  ↓
InputHandler 记录按键时间
  ↓
PlayerStateMove._on_jump_pressed()
  ↓
计算跳跃力度 = _calculate_jump_power(hold_time)
  ↓
应用向上速度 = -jump_power
  ↓
切换到 PlayerStateJump
  ↓
持续监听按键释放
```

#### 空中控制

```
玩家在空中
  ↓
按住跳跃键 → 继续上升（直到达到最大高度）
  ↓
释放跳跃键 → 速度减半，更快下落
  ↓
velocity.y > 0 → 切换到 Fall 状态
```

### 3. 提前释放机制

当玩家在上升过程中释放跳跃键：

```gdscript
func _on_jump_released() -> void:
    is_jump_released = true
    
    if character.velocity.y < 0:  # 正在上升
        character.velocity.y *= 0.5  # 速度减半
```

这使得角色更快地开始下落，实现精确的跳跃控制。

## 使用示例

### 场景 1: 跳过低矮障碍

```
操作：轻按跳跃键（< 0.1秒）
结果：小跳，高度约为最大跳跃的 33%
用途：跳过低矮的障碍物或平台
```

### 场景 2: 跳上高平台

```
操作：按住跳跃键（0.3秒+）
结果：大跳，达到最大跳跃高度
用途：跳上高平台或越过大障碍
```

### 场景 3: 精确落点控制

```
操作：按住跳跃键 → 到达目标高度 → 释放按键
结果：角色在达到目标高度后快速下落
用途：精确控制落点，避免撞到天花板
```

### 场景 4: 中等高度跳跃

```
操作：按住跳跃键约 0.15秒
结果：中等高度跳跃，约为最大高度的 50%
用途：跳上中等高度的平台
```

## 调试信息

启用调试模式后，可以看到以下信息：

```
Jump State - Velocity: -450.0, Released: false, HoldTime: 0.15s, Power: 450.0
```

- **Velocity**: 当前垂直速度
- **Released**: 跳跃键是否已释放
- **HoldTime**: 按键持续时间
- **Power**: 计算出的跳跃力度

## 调整建议

### 增加跳跃高度差异

```gdscript
min_jump_speed = 200.0  # 降低最小跳跃
max_jump_speed = 800.0  # 提高最大跳跃
```

### 更快达到最大跳跃

```gdscript
jump_hold_time_max = 0.2  # 减少所需时间
```

### 更慢达到最大跳跃

```gdscript
jump_hold_time_max = 0.5  # 增加所需时间
```

### 更强的提前释放效果

```gdscript
func _on_jump_released() -> void:
    is_jump_released = true
    if character.velocity.y < 0:
        character.velocity.y *= 0.3  # 改为 0.3，更快下落
```

## 与其他系统的集成

### 二段跳

二段跳也支持可变高度：

```gdscript
func _on_jump_pressed() -> void:
    if _can_jump():
        var hold_time = input_handler.get_jump_hold_time()
        var jump_power = _calculate_jump_power(hold_time)
        character.velocity.y = -jump_power
        # ...
```

### 冲刺跳

从冲刺状态跳跃时，跳跃高度仍然可变：

```gdscript
# 在冲刺状态中按跳跃键
# 跳跃力度根据按键时间计算
# 保持水平冲刺速度
```

## 性能考虑

- 跳跃力度计算非常轻量（简单的线性插值）
- 每帧只在跳跃状态时更新
- 不会影响游戏性能

## 常见问题

### Q: 为什么我的跳跃总是最大高度？

A: 检查 `jump_hold_time_max` 是否设置得太小。如果设置为 0.1秒，玩家很容易达到最大跳跃。

### Q: 如何禁用可变高度跳跃？

A: 将 `min_jump_speed` 和 `max_jump_speed` 设置为相同值：

```gdscript
min_jump_speed = 500.0
max_jump_speed = 500.0
```

### Q: 提前释放效果不明显？

A: 调整速度减半的倍数：

```gdscript
character.velocity.y *= 0.3  # 更强的效果
```

### Q: 跳跃感觉太"飘"？

A: 增加重力或减少最大跳跃速度：

```gdscript
# 在 Character 中
gravity = 2000.0  # 增加重力

# 或在 PlayerStateJump 中
max_jump_speed = 500.0  # 减少最大跳跃
```

## 测试清单

- [ ] 轻按跳跃键，角色进行小跳
- [ ] 按住跳跃键 0.3秒，角色跳到最大高度
- [ ] 按住跳跃键 0.15秒，角色跳到中等高度
- [ ] 跳跃过程中释放按键，角色更快下落
- [ ] 二段跳也支持可变高度
- [ ] 从移动状态跳跃正常工作
- [ ] 从静止状态跳跃正常工作
- [ ] 跳跃高度变化平滑自然

## 扩展建议

### 1. 蓄力跳跃

添加蓄力机制，按住更久跳得更高：

```gdscript
@export var charge_jump_enabled: bool = true
@export var charge_time_max: float = 1.0
@export var charge_jump_multiplier: float = 1.5

func _calculate_jump_power(hold_time: float) -> float:
    var base_power = lerp(min_jump_speed, max_jump_speed, 
                          clamp(hold_time / jump_hold_time_max, 0.0, 1.0))
    
    if charge_jump_enabled and hold_time > jump_hold_time_max:
        var charge_t = clamp((hold_time - jump_hold_time_max) / charge_time_max, 0.0, 1.0)
        base_power *= lerp(1.0, charge_jump_multiplier, charge_t)
    
    return base_power
```

### 2. 跳跃粒子效果

根据跳跃高度显示不同的粒子效果：

```gdscript
func _on_jump_pressed() -> void:
    var jump_power = _calculate_jump_power(hold_time)
    
    # 根据跳跃力度显示粒子
    if jump_power > max_jump_speed * 0.8:
        _spawn_jump_particles("large")
    elif jump_power > max_jump_speed * 0.5:
        _spawn_jump_particles("medium")
    else:
        _spawn_jump_particles("small")
```

### 3. 跳跃音效变化

根据跳跃高度播放不同音调的音效：

```gdscript
func _on_jump_pressed() -> void:
    var jump_power = _calculate_jump_power(hold_time)
    var pitch = remap(jump_power, min_jump_speed, max_jump_speed, 0.8, 1.2)
    MusicPlayer.play_sfx("Jump", pitch)
```

## 技术细节

### 状态数据

```gdscript
func get_state_data() -> Dictionary:
    return {
        "velocity": character.velocity,
        "is_ascending": character.velocity.y < 0,
        "jump_released": is_jump_released,
        "jump_time": jump_start_time
    }
```

### 信号连接

```gdscript
# 跳跃状态连接的信号
input_handler.jump_pressed.connect(_on_jump_pressed)
input_handler.jump_released.connect(_on_jump_released)
input_handler.movement_input.connect(_on_movement_input)
input_handler.dash_pressed.connect(_on_dash_pressed)
```

## 参考资料

- **Super Mario Bros**: 经典的可变高度跳跃实现
- **Celeste**: 精确的跳跃控制和手感
- **Hollow Knight**: 流畅的跳跃和空中控制

## 版本历史

- **v1.0** - 初始实现，支持基本的可变高度跳跃
- **v1.1** - 添加提前释放机制
- **v1.2** - 优化跳跃力度计算，添加调试信息

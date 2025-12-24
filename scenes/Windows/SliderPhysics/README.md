# 滑块物理交互系统

## 概述
允许玩家通过物理碰撞推动和阻挡滑块控件。

## 核心组件

### SliderPhysicsHandle
基础类，处理单个滑块的物理交互。

**功能**：
- 碰撞检测（使用 `body_entered` 信号检测 CharacterBody2D）
- 推动机制（根据玩家速度移动滑块）
- 阻挡机制（玩家静止时阻止滑块移动）
- 视觉反馈（绿色=碰撞，红色=阻挡）

### VolumeSliderPhysicsHandle
继承自 SliderPhysicsHandle，专门处理音量滑块。

**额外功能**：
- 自动映射到音频总线（Master/BGM/SFX）
- 保存音量设置到全局配置

### AudioSliderPhysicsHandle
继承自 SliderPhysicsHandle，专门处理音频播放进度滑块。

**额外功能**：
- 推动时更新音频播放位置
- 阻止自动进度更新

### SliderPhysicsManager
管理窗口内所有滑块的物理交互。

**功能**：
- 自动扫描窗口内的滑块
- 根据滑块名称创建对应的 Handle
- 管理玩家进入/退出窗口时的启用/禁用

## 使用方法

### 自动集成
所有继承自 `DefaultWindow` 的窗口自动支持滑块物理交互。

### 滑块命名规则
- `SliderMaster` → VolumeSliderPhysicsHandle（主音量）
- `SliderMusic` → VolumeSliderPhysicsHandle（音乐音量）
- `SliderSFX` → VolumeSliderPhysicsHandle（音效音量）
- `MusicSlider` → AudioSliderPhysicsHandle（音频进度）
- 其他滑块 → SliderPhysicsHandle（标准物理交互）

## 碰撞配置

### 碰撞层设置
- 滑块碰撞区域：`collision_layer = 0`, `collision_mask = 2`
- 玩家：应在第2层（player layer）

### 信号使用
使用 `body_entered` 和 `body_exited` 信号检测 CharacterBody2D（玩家）。

## 调试

重新加载项目后，使用 `DebugHelper` 查看调试信息：
```gdscript
DebugHelper.log("消息")
DebugHelper.error("错误")
DebugHelper.warning("警告")
DebugHelper.info("信息")
DebugHelper.success("成功")
```

所有消息显示在游戏内的调试控制台窗口。

## 参数调整

在 `SliderPhysicsManager` 中：
- `push_sensitivity`: 推动灵敏度（默认 1.0）
  - 值越大，滑块跟随玩家越快
  - 值越小，滑块跟随玩家越慢
- `block_threshold`: 阻挡阈值（默认 2.0 像素/帧）
  - 玩家速度低于此值时会阻挡滑块

## 推动机制

滑块使用**平滑跟随**机制：
- **位置跟随**：滑块平滑跟随玩家位置
- **渐进式移动**：每帧移动差距的 15%，距离远时快，距离近时慢
- **自然停止**：到达玩家位置后自然停止
- **碰撞触发**：只在玩家与手柄碰撞时生效

### 特点
- 简单可靠，无复杂的方向判断
- 玩家移动时滑块会跟随
- 玩家停止时滑块也会停止
- 离开碰撞区域后立即停止跟随

# Mio系统实现计划

## 需要实现的功能

### 1. 对话系统重构
- ✅ 使用fake_screen的对话方法（start_dialogue_multi_with_offsets）
- ⚠️ 移除recycle_bin.gd中的对话代码
- ⚠️ 在fake_screen.gd中添加对话触发逻辑

### 2. 新增对话触发点
- ⚠️ awakening对话：玩家第一次进入主屏幕时触发
- ⚠️ mio_folder对话：玩家第一次打开Mio文件夹时触发
- ⚠️ mio_folder_end对话：玩家第一次关闭Mio.exe窗口时触发
- ⚠️ first_die对话：在回收站图标上显示（不是在回收站窗口内）

### 3. Mio文件夹和文件系统
- ⚠️ 在根目录创建Mio文件夹
- ⚠️ 在Mio文件夹中创建Mio.exe文件
- ⚠️ 扩展FileResource支持exe类型
- ⚠️ 扩展fake_file支持exe文件打开

### 4. Mio.exe窗口
- ⚠️ 创建密码输入窗口场景
- ⚠️ 显示"您没有管理员权限，请输入密码"
- ⚠️ 窗口关闭时触发mio_folder_end对话

### 5. 回收站图标效果
- ⚠️ first_die对话显示在回收站图标上
- ⚠️ 每次玩家死亡后，回收站图标左右振动

## 实现步骤

### 步骤1：创建Mio.exe窗口场景
文件：`scenes/Windows/MioExe/mio_exe_window.tscn`
- 小窗口（300x200）
- 显示文本："您没有管理员权限，请输入密码"
- 密码输入框（禁用）
- 确定/取消按钮（禁用）
- 关闭时触发对话

### 步骤2：修改FileResource支持exe
文件：`resources/file/file_resource.gd`
- 添加exe_window_path字段
- 添加is_recycle_bin标记

### 步骤3：修改fake_file支持exe
文件：`scenes/Windows/FileExplorer/fake_file.gd`
- 已支持exe，需要确认逻辑正确

### 步骤4：创建Mio文件夹资源
文件：`resources/file/folders/mio_folder.tres`
- 包含Mio.exe文件

### 步骤5：修改fake_screen添加对话触发
文件：`scenes/Screens/fake_screen.gd`
- 添加对话资源加载
- 添加awakening对话触发（_ready中）
- 添加对话状态管理
- 监听文件夹打开事件（mio_folder）
- 监听窗口关闭事件（mio_folder_end）

### 步骤6：修改fake_soft_ware添加振动效果
文件：`scenes/Screens/fake_soft_ware.gd`
- 添加振动动画
- 监听玩家死亡事件
- first_die对话显示在图标上

### 步骤7：移除recycle_bin中的对话代码
文件：`scenes/Windows/FileExplorer/recycle_bin.gd`
- 移除对话相关代码
- 保持玩家恢复逻辑

### 步骤8：更新对话文件
文件：`dialogue/intro_*/intro.dialogue`
- 确认所有对话节点存在
- 添加mio_folder_end节点（如果缺失）

## 文件清单

### 新建文件
1. `scenes/Windows/MioExe/mio_exe_window.tscn` - Mio.exe窗口场景
2. `scenes/Windows/MioExe/mio_exe_window.gd` - Mio.exe窗口脚本
3. `resources/file/folders/mio_folder.tres` - Mio文件夹资源
4. `resources/file/mio_exe.tres` - Mio.exe文件资源

### 修改文件
1. `scenes/Screens/fake_screen.gd` - 添加对话触发逻辑
2. `scenes/Screens/fake_soft_ware.gd` - 添加振动效果和first_die对话
3. `scenes/Windows/FileExplorer/recycle_bin.gd` - 移除对话代码
4. `resources/file/file_resource.gd` - 添加exe支持（可选，已有text字段）
5. `dialogue/intro_zh_CN/intro.dialogue` - 添加mio_folder_end节点

## 注意事项

1. **对话触发时机**：
   - awakening：fake_screen._ready()中，检查是否首次进入
   - mio_folder：监听文件夹打开事件
   - mio_folder_end：监听Mio.exe窗口关闭事件
   - first_die：在回收站图标上，玩家死亡后触发

2. **玩家冻结**：
   - 所有对话都应该冻结玩家（除了antivirus_escape）
   - 使用Global.player.freeze()

3. **对话位置**：
   - awakening：玩家位置
   - mio_folder：玩家位置
   - mio_folder_end：玩家位置
   - first_die：回收站图标位置

4. **文件系统集成**：
   - Mio文件夹应该在根目录
   - 使用ExplorerState系统管理
   - 需要在初始化时创建

5. **振动效果**：
   - 使用Tween动画
   - 左右振动，持续1-2秒
   - 每次玩家死亡后触发

## 实现优先级

1. 高优先级：
   - 创建Mio.exe窗口
   - 修改fake_screen添加对话触发
   - 创建Mio文件夹和文件

2. 中优先级：
   - 添加振动效果
   - first_die对话显示在图标上

3. 低优先级：
   - 优化对话体验
   - 添加更多视觉效果

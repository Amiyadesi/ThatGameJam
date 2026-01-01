# Mio.exe窗口场景设置指南

## 场景结构

在Godot编辑器中创建以下场景结构：

```
Control (mio_exe_window.gd)
└── Panel
    └── VBoxContainer
        ├── MessageLabel (Label)
        ├── PasswordInput (LineEdit)
        └── HBoxContainer
            ├── OkButton (Button)
            └── CancelButton (Button)
```

## 节点配置

### Control (根节点)
- **Script**: `mio_exe_window.gd`
- **Custom Minimum Size**: (300, 200)
- **Layout**: Center

### Panel
- **Anchors**: Full Rect
- **Theme**: 使用默认或自定义主题

### VBoxContainer
- **Anchors**: Full Rect
- **Margins**: (20, 20, 20, 20)
- **Separation**: 10
- **Alignment**: Center

### MessageLabel
- **Text**: "您没有管理员权限\n请输入密码"
- **Horizontal Alignment**: Center
- **Vertical Alignment**: Center
- **Autowrap Mode**: Word Smart

### PasswordInput
- **Placeholder Text**: "密码"
- **Secret**: true (显示为密码)
- **Editable**: false (禁用)
- **Custom Minimum Size**: (200, 30)

### HBoxContainer
- **Alignment**: Center
- **Separation**: 10

### OkButton
- **Text**: "确定"
- **Disabled**: true
- **Custom Minimum Size**: (80, 30)

### CancelButton
- **Text**: "取消"
- **Disabled**: true
- **Custom Minimum Size**: (80, 30)

## 窗口配置

将此场景保存为：`scenes/Windows/MioExe/mio_exe_window.tscn`

然后创建一个DefaultWindow场景来包装它：

```
DefaultWindow (mio_exe_window_wrapper.tscn)
└── Control (实例化 mio_exe_window.tscn)
```

### DefaultWindow配置
- **Title**: "Mio.exe"
- **Size**: (300, 200)
- **Priority**: 5
- **Lock Resize**: true (不可调整大小)

## 使用方法

在FileResource中设置：
- **file_name**: "Mio.exe"
- **file_type**: "exe"
- **text**: "res://scenes/Windows/MioExe/mio_exe_window_wrapper.tscn"

或者在fake_file中直接使用：
- **exe_window**: 指向 `mio_exe_window_wrapper.tscn`

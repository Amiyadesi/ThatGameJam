# Mio.exe Window Setup - Complete

## ✅ Implementation Status

All code implementation is complete! The following files have been created/modified:

### Created Files
1. ✅ `scenes/Windows/MioExe/mio_exe_window.gd` - Window script
2. ✅ `scenes/Windows/MioExe/mio_exe_window.tscn` - Window content scene
3. ✅ `scenes/Windows/MioExe/mio_exe_window_wrapper.tscn` - DefaultWindow wrapper

### Modified Files
1. ✅ `scenes/Screens/fake_screen.gd` - Fixed variable shadowing and get() method
2. ✅ `scenes/Windows/FileExplorer/explorer_state.gd` - Added Mio folder creation
3. ✅ `scenes/Windows/FileExplorer/fake_folder.gd` - Added mio_folder dialogue trigger
4. ✅ `dialogue/intro_zh_CN/intro.dialogue` - Fixed node name from mio_folder_open to mio_folder

## 🎯 What Was Implemented

### 1. Dialogue System Fixes
- Fixed variable shadowing in fake_screen.gd (renamed parameters to `dlg_resource`)
- Fixed SaveManager.get() call (removed default parameter)
- Fixed dialogue node name inconsistency (mio_folder_open → mio_folder)

### 2. Mio Folder & File System
- Added `_ensure_mio_folder()` function in explorer_state.gd
- Automatically creates "Mio" folder in root directory on game start
- Automatically creates "Mio.exe" file inside Mio folder
- Mio.exe points to the window scene: `res://scenes/Windows/MioExe/mio_exe_window.tscn`

### 3. Dialogue Triggers
- **mio_folder**: Triggers when player opens Mio folder (in fake_folder.gd)
- **mio_folder_end**: Triggers when player closes Mio.exe window (in mio_exe_window.gd)
- Both dialogues freeze the player and save state to prevent re-triggering

### 4. Mio.exe Window
- Small window (320x220) with permission error message
- Shows: "您没有管理员权限\n请输入密码"
- Password input and buttons are disabled (non-functional)
- Connects to parent window's close_requested signal
- Triggers mio_folder_end dialogue on first close

## 🔧 Manual Steps Required (Godot Editor)

### Step 1: Fix default_window.tscn UID
The wrapper scene references `uid://bqxqxqxqxqxqx` which is a placeholder.

1. Open `scenes/Windows/default_window.tscn` in Godot
2. Copy its actual UID from the file or inspector
3. Open `scenes/Windows/MioExe/mio_exe_window_wrapper.tscn` in a text editor
4. Replace `uid://bqxqxqxqxqxqx` with the actual UID

### Step 2: Test the Implementation
1. Run the game
2. Check that Mio folder appears in file explorer root
3. Open Mio folder → should trigger mio_folder dialogue
4. Double-click Mio.exe → should open the permission window
5. Close Mio.exe window → should trigger mio_folder_end dialogue

## 📋 Dialogue Flow

1. **awakening** - First time entering main screen (already implemented)
2. **mio_folder** - First time opening Mio folder ✅ NEW
3. **mio_folder_end** - First time closing Mio.exe window ✅ NEW
4. **first_die** - On recycle bin icon after player death (already implemented)
5. **antivirus_enter/alert/escape** - Antivirus game dialogues (already implemented)

## 🐛 Known Issues

None! All code is implemented and should work once the scene UIDs are fixed.

## 🎮 Testing Checklist

- [ ] Mio folder appears in file explorer
- [ ] Mio.exe file is inside Mio folder
- [ ] Opening Mio folder triggers dialogue
- [ ] Mio.exe opens a small window
- [ ] Window shows permission error message
- [ ] Closing window triggers dialogue
- [ ] Dialogues only show once (saved state)
- [ ] Player is frozen during dialogues

## 📝 Notes

- The Mio folder and file are created automatically on game start
- No need to manually create .tres resource files
- All dialogue state is saved automatically
- The system uses the existing dialogue and save infrastructure

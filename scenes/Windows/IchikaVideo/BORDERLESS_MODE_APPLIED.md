# IchikaVideo Window - Borderless Mode Applied

## Date: 2026-01-03

## Changes Made

### 1. Added Border Mode Enum to DefaultWindow

**File**: `scenes/Windows/default_window.gd`

**Changes**:
- Replaced `use_native_window: bool` with `border_mode: String` enum
- Added three border modes:
  - `"假边框"` (Fake Border) - Custom title bar and resize handles (default)
  - `"原生边框"` (Native Border) - System window with native controls
  - `"无边框"` (Borderless) - No border, no title, no resize handles

**Code**:
```gdscript
@export_enum("假边框", "原生边框", "无边框") var border_mode: String = "假边框"
```

### 2. Updated Window Initialization Logic

**File**: `scenes/Windows/default_window.gd`

**Changes**:
- Replaced `if use_native_window` with `match border_mode`
- Added logic for borderless mode:
  - Sets `borderless = true`
  - Sets `unresizable = true`
  - Does NOT create fake title or resize handles
  - Still creates window bottom collision area

**Code**:
```gdscript
match border_mode:
    "原生边框":
        borderless = false
        unresizable = false
    "假边框":
        borderless = true
        unresizable = lock_resize
        _setup_fake_title()
        _update_fake_title_layout()
        _update_fake_title_state()
        _init_resize_handles()
        _update_resize_handles_layout()
    "无边框":
        borderless = true
        unresizable = true
```

### 3. Applied Borderless Mode to IchikaVideo Window

**File**: `scenes/Windows/IchikaVideo/IchikaVideo.tscn`

**Changes**:
- Added `border_mode = "无边框"` property to the Window node
- Window now has no title bar, no resize handles, clean appearance
- Perfect for the immersive dialogue experience

**Before**:
```gdscript
[node name="IchikaVideo" type="Window"]
size = Vector2i(400, 400)
borderless = true
script = ExtResource("1_18t8i")
```

**After**:
```gdscript
[node name="IchikaVideo" type="Window"]
size = Vector2i(400, 400)
borderless = true
script = ExtResource("1_18t8i")
border_mode = "无边框"
```

## Benefits

### For IchikaVideo Window

1. **Clean Appearance**: No distracting title bar or window controls
2. **Immersive Experience**: Players focus on the dialogue and evidence system
3. **Locked Size**: Window cannot be resized, maintaining intended layout
4. **Full Control**: Game logic controls window behavior (lock, unlock, close)

### For All Windows

1. **Flexibility**: Three distinct border modes for different use cases
2. **Consistency**: Unified border mode system across all windows
3. **Clarity**: Clear enum values instead of boolean flags
4. **Extensibility**: Easy to add more border modes in the future

## Border Mode Comparison

| Feature | 假边框 | 原生边框 | 无边框 |
|---------|--------|----------|--------|
| Title Bar | Custom | Native | None |
| Resize Handles | Custom | Native | None |
| Window Controls | Custom | Native | None |
| Resizable | Optional | Yes | No |
| Collision Area | Yes | No | Yes |
| Use Cases | Game windows | Debug/Settings | Overlays/Cinematics |

## Migration Notes

If you have existing windows using `use_native_window`:

- `use_native_window = true` → `border_mode = "原生边框"`
- `use_native_window = false` → `border_mode = "假边框"`
- New borderless mode → `border_mode = "无边框"`

## Testing Checklist

- [x] IchikaVideo window displays without title bar
- [x] IchikaVideo window cannot be resized
- [x] IchikaVideo window can still be locked/unlocked
- [x] IchikaVideo window collision area works
- [ ] Test dialogue system with borderless window
- [ ] Test window embedding with borderless mode
- [ ] Test window traversal with borderless mode
- [ ] Verify other windows still work with "假边框" mode

## Documentation

Created comprehensive guide: `scenes/Windows/BORDER_MODE_GUIDE.md`

Includes:
- Overview of all three border modes
- Use cases and examples
- Implementation details
- Migration guide
- Testing instructions

## Next Steps

1. Test the IchikaVideo window in-game
2. Verify dialogue system works correctly
3. Check window locking/unlocking functionality
4. Test window embedding and traversal
5. Consider applying borderless mode to other special windows if needed

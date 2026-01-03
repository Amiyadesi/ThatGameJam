# Window Border Mode Guide

## Overview

The `DefaultWindow` class now supports three border modes through the `border_mode` export variable:

1. **假边框 (Fake Border)** - Default mode with custom title bar and resize handles
2. **原生边框 (Native Border)** - System window with native title bar
3. **无边框 (Borderless)** - No border, no title bar, no resize handles

## Border Modes

### 1. 假边框 (Fake Border)

**Characteristics:**
- Custom fake title bar with close/minimize buttons
- Custom resize handles on edges and corners
- Fully customizable appearance
- Supports drag and resize
- Window bottom collision area enabled

**Use Cases:**
- Most game windows (File Explorer, Browser, etc.)
- Windows that need custom styling
- Windows that need collision detection

**Configuration:**
```gdscript
border_mode = "假边框"
lock_resize = false  # Allow resizing
```

### 2. 原生边框 (Native Border)

**Characteristics:**
- System-provided title bar
- System-provided resize handles
- Native window controls
- Standard OS window appearance
- No fake title or custom handles

**Use Cases:**
- Debug windows
- Settings windows
- Windows that should look like native OS windows

**Configuration:**
```gdscript
border_mode = "原生边框"
```

### 3. 无边框 (Borderless)

**Characteristics:**
- No title bar (fake or native)
- No resize handles
- No window controls
- Clean, minimal appearance
- Window bottom collision area enabled
- Cannot be resized by user

**Use Cases:**
- Full-screen overlays
- Cinematic sequences
- Special effect windows
- IchikaVideo window (dialogue system)

**Configuration:**
```gdscript
border_mode = "无边框"
```

## Implementation Details

### Code Changes

The `use_native_window` boolean has been replaced with the `border_mode` enum:

**Old:**
```gdscript
@export var use_native_window: bool = false
```

**New:**
```gdscript
@export_enum("假边框", "原生边框", "无边框") var border_mode: String = "假边框"
```

### Initialization Logic

The window initialization now uses a match statement:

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

## Example: IchikaVideo Window

The IchikaVideo window uses borderless mode for a clean, immersive dialogue experience:

```gdscript
# In IchikaVideo.tscn
[node name="IchikaVideo" type="Window"]
size = Vector2i(400, 400)
borderless = true
script = ExtResource("1_18t8i")
border_mode = "无边框"
```

## Migration Guide

If you have existing windows using `use_native_window`:

**Before:**
```gdscript
use_native_window = true   # Native window
use_native_window = false  # Fake border window
```

**After:**
```gdscript
border_mode = "原生边框"  # Native window
border_mode = "假边框"    # Fake border window
border_mode = "无边框"    # Borderless window (new!)
```

## Notes

- The `lock_resize` property only affects "假边框" mode
- "无边框" mode always has `unresizable = true`
- "原生边框" mode always has `unresizable = false`
- Window bottom collision area is created for both "假边框" and "无边框" modes
- Side boundaries (left, right, top) can be enabled separately using `set_side_boundaries_enabled()`

## Testing

To test the different border modes:

1. Open the window scene in the editor
2. Select the root Window node
3. Change the `border_mode` property in the Inspector
4. Run the game to see the effect

## Future Enhancements

Possible future additions:
- Custom border styles (rounded corners, shadows, etc.)
- Animated border transitions
- Per-edge border control
- Transparent borders

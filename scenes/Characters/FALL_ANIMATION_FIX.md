# Fall Animation Fix Guide

## Problem

The fall animation is not displaying correctly because the animation only changes the sprite scale, but doesn't change the texture to `fall.png`.

## Root Cause

In `scenes/Characters/player.tscn`, the "fall" animation (SubResource "Animation_7xbc7") only has a scale track:

```gdscript
[sub_resource type="Animation" id="Animation_7xbc7"]
resource_name = "fall"
loop_mode = 1
tracks/0/type = "value"
tracks/0/imported = false
tracks/0/enabled = true
tracks/0/path = NodePath("Body/Sprite2D:scale")
# ... only scale, NO texture track!
```

Compare this to the "jump" animation which correctly sets both texture AND scale:

```gdscript
[sub_resource type="Animation" id="Animation_8iw34"]
resource_name = "jump"
loop_mode = 1
tracks/0/type = "value"
tracks/0/path = NodePath("Body/Sprite2D:texture")  # <-- Has texture track
# ...
tracks/1/type = "value"
tracks/1/path = NodePath("Body/Sprite2D:scale")    # <-- And scale track
```

## Solution

You need to add a texture track to the fall animation in the Godot editor.

### Steps to Fix:

1. **Open the scene**: Open `scenes/Characters/player.tscn` in Godot

2. **Open Animation panel**: 
   - Select the `AnimationPlayer` node
   - Open the Animation panel (usually at the bottom)

3. **Select fall animation**:
   - In the Animation dropdown, select "fall"

4. **Add texture track**:
   - Click the "Add Track" button
   - Select "Property Track"
   - Navigate to: `Body/Sprite2D` → `texture`
   - Click "OK"

5. **Set the fall texture**:
   - Make sure the playhead is at time 0.0
   - Click the key icon next to the texture track
   - In the file browser, select `res://assets/player/fall.png`
   - Click "OK"

6. **Verify the animation**:
   - The fall animation should now have 2 tracks:
     - Track 0: `Body/Sprite2D:texture` → `fall.png`
     - Track 1: `Body/Sprite2D:scale` → `Vector2(0.7, 0.7)`

7. **Test**: Run the game and verify the fall animation now displays correctly

## Alternative: Quick Fix via Animation Editor

If you prefer, you can also:

1. Select the AnimationPlayer node
2. Select the "fall" animation
3. In the inspector, find the Sprite2D node
4. With the animation recording enabled (red button), change the texture to `fall.png`
5. This will automatically create the texture track

## Expected Result

After this fix:
- When the player is falling, the sprite will show `fall.png`
- The animation will loop correctly
- The scale will remain at 0.7x0.7

## Technical Details

The state machine code is working correctly:
- `player_state_fall.gd` calls `animation.play("fall")` ✅
- The AnimationPlayer is properly connected ✅
- The animation exists in the AnimationLibrary ✅
- **The animation just needs the texture track** ❌

The texture `assets/player/fall.png` exists and is ready to use.

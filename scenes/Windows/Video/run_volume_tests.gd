extends SceneTree

## Script to run volume slider integration tests from command line.
##
## Usage: godot --script scenes/Windows/Video/run_volume_tests.gd

func _init() -> void:
	# Load the test scene
	var test_scene = load("res://scenes/Windows/Video/test_volume_slider_scene.tscn")
	var test_instance = test_scene.instantiate()
	
	# Add to scene tree
	root.add_child(test_instance)
	
	# Run tests
	test_instance.run_tests()
	
	# Exit
	await get_tree().create_timer(0.5).timeout
	quit()


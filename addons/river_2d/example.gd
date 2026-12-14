extends Node2D

# A host project decides which gameplay events disturb the water.
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        for river in [$Stream,$River]:
            river.splash(get_global_mouse_position())

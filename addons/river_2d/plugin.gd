@tool
extends EditorPlugin

func _enter_tree() -> void:
	# The editor initializes enabled plugins before it imports new textures.
	var icon := Image.new()
	var svg: String = get_script().resource_path.get_base_dir().path_join("river.svg")
	icon.load_svg_from_string(FileAccess.get_file_as_string(svg))
	add_custom_type("River2D","Path2D",preload("river_2d.gd"),ImageTexture.create_from_image(icon))


func _exit_tree() -> void:
	remove_custom_type("River2D")

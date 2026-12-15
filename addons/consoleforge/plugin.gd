@tool
extends EditorPlugin

func _enter_tree() -> void:
	add_custom_type(
		"ArtifactCanvas2D",
		"Control",
		preload("res://addons/consoleforge/nodes/artifact_canvas_2d.gd"),
		null
	)
	add_custom_type(
		"ArtifactSurface3D",
		"MeshInstance3D",
		preload("res://addons/consoleforge/nodes/artifact_surface_3d.gd"),
		null
	)

func _exit_tree() -> void:
	remove_custom_type("ArtifactCanvas2D")
	remove_custom_type("ArtifactSurface3D")

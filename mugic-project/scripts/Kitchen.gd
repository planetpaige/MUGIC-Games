extends Node3D
## Build static collisions from the current kitchen layout when the scene starts.

signal back_requested


func _ready() -> void:
	$KitchenPlayer.back_requested.connect(func(): back_requested.emit())
	if back_requested.get_connections().is_empty():
		$KitchenPlayer/Controls/Panel/VBox/Buttons/Back.hide()
	for group_name in ["Ground", "Walls", "Props"]:
		var group := get_node(group_name)
		var meshes := group.find_children("*", "MeshInstance3D", true, false)
		if group is MeshInstance3D:
			meshes.append(group)
		for mesh: MeshInstance3D in meshes:
			if mesh.mesh != null:
				mesh.create_trimesh_collision()


func apply_motion(data: Dictionary) -> void:
	$KitchenPlayer.apply_motion(data)


func clear_motion() -> void:
	$KitchenPlayer/MugicInput.disconnect_motion()

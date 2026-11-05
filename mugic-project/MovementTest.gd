extends Node3D

@onready var device_model: MeshInstance3D = $Object

func apply_motion(data: Dictionary) -> void:
	var pitch: float = data.get("pitch", 0.0)
	var yaw: float = data.get("yaw", 0.0)
	var roll: float = data.get("roll", 0.0)

	device_model.rotation_degrees = Vector3(pitch, yaw, roll)

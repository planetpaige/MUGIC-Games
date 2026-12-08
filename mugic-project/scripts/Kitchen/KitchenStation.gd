extends Marker3D
## The marker's transform is the center of this station's camera view.

@export var display_name := ""
@export var activity_name := ""
## Optional activity scene root, inside its own SubViewportContainer.
@export var minigame: Node3D

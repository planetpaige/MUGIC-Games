extends Node2D

func _enter_tree():
	# binds multiplayer authority to peer id, so each player only controls their own test_player
	set_multiplayer_authority(str(name).to_int())

func _ready():
	if not is_multiplayer_authority(): return

func _process(delta):
	if not is_multiplayer_authority(): return
	if Input.is_action_just_pressed("Esc"):
		position = position + Vector2(10, 0)
	if Input.is_action_just_pressed("Enter"):
		position = position + Vector2(-10, 0)

func moveX(distance: float):
	if not is_multiplayer_authority(): return
	position = position + Vector2(distance, 0)

@rpc("call_local")
func assign_role_one():
	$Label.text = "one"

@rpc("call_local")
func assign_role_two():
	$Label.text = "two"

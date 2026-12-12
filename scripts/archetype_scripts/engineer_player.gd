# medic archetype abilities code

extends BasePlayer

func _ready():
	super._ready()
	health = max_health

func _physics_process(delta):
	super._physics_process(delta)
	if not is_multiplayer_authority():
		return
	
	move_and_slide()

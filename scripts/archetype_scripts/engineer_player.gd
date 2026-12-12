# medic archetype abilities code

extends BasePlayer

var max_health = 100.0 # initial health of the archetype

func ready():
	super._ready()
	health = max_health

func _physics_process(delta):
	super._physics_process(delta)
	if not is_multiplayer_authority():
		return
	
	move_and_slide()

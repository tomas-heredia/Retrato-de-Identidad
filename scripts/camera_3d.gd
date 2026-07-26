extends Camera3D

@export var spring_arm: SpringArm3D
@export var lerp_power: float = 8.0  # valores más altos = sigue más rápido

func _ready():
	top_level = true  # ignora el transform forzado del padre

func _physics_process(delta):
	var largo_actual = spring_arm.spring_length
	# Si el spring arm está tocando algo, usa la distancia recortada por colisión
	if spring_arm.get_hit_length() > 0.0:
		largo_actual = spring_arm.get_hit_length()

	var punta_objetivo = spring_arm.global_transform.origin - spring_arm.global_transform.basis.z * largo_actual

	global_position = lerp(global_position, punta_objetivo, 1.0 - exp(-lerp_power * delta))
	global_transform.basis = spring_arm.global_transform.basis

extends Node3D

@export var sensibilidad_mouse: float = 0.005
@export var sensibilidad_joy: float = 2.0  # Sensibilidad joystick
@export_range(-90.0,0.0,0.1, "radians_as_degreea") var min_vbertical_angle: float = - PI/2
@export_range(0.0,90.0,0.1, "radians_as_degreea") var max_vbertical_angle: float = PI/4

@export_group("Recentrado automatico")
@export var tiempo_muerto: float = 0.6        
@export var duracion_recentrado: float = 0.8  
@export var curva_recentrado: float = -2.0    
@export_group("Cambio de hombro")
@export var offset_hombro: float = 0.6        

const ACCIONES_MANTENIDAS := ["Left", "Right", "Up", "Down"]

const ACCIONES_INSTANTANEAS := ["Jump", "Interact", "pausa", "CambiarHombro"]

@onready var spring_arm = $SpringArm3D
@onready var tukuy = $"../tukuy_2"  

var offset_y_inicial: float          
var angulo_vertical_inicial: float   

var rotacion_al_iniciar_recentrado: Vector2
var tiempo_sin_input := 0.0
var recentrando := false
var progreso_recentrado := 0.0

@export_group("Cambio de hombro")
@export var velocidad_cambio_hombro: float = 4.0  # unidades/seg de la transicion lateral

var offset_x_derecho: float
var offset_x_izquierdo: float
var hombro_derecho := true
var offset_objetivo_x: float

func _ready():
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	angulo_vertical_inicial = rotation.x
	offset_y_inicial = rotation.y - tukuy.rotation.y


	offset_x_derecho = spring_arm.position.x
	offset_x_izquierdo = -offset_x_derecho
	offset_objetivo_x = offset_x_derecho


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and !Global.interactuando:
		_registrar_input_camara()

		rotation.y -= event.relative.x * sensibilidad_mouse
		rotation.y = wrapf(rotation.y, 0.0, TAU)

		rotation.x -= event.relative.y * sensibilidad_mouse
		rotation.x = clamp(rotation.x, min_vbertical_angle, max_vbertical_angle)

	if event.is_action_pressed("CambiarHombro") and !Global.interactuando:
		_alternar_hombro()


func _process(delta: float) -> void:
	# Estos inputs resetean el tiempo muerto siempre, incluso si este
	# mismo frame Global.interactuando pasa a true (ej: al pausar).
	if _hay_input_relevante():
		_registrar_input_camara()

	if Global.interactuando:
		return

	# ----------------------------------
	#   JOYSTICK (Right Stick)
	# ----------------------------------
	var joy_x := Input.get_action_strength("look_right") - Input.get_action_strength("look_left")
	var joy_y := Input.get_action_strength("look_down") - Input.get_action_strength("look_up")
	# Zona muerta para evitar drift
	if abs(joy_x) > 0.05 or abs(joy_y) > 0.05:
		_registrar_input_camara()
		rotation.y -= joy_x * sensibilidad_joy * delta
		rotation.y = wrapf(rotation.y, 0.0, TAU)
		rotation.x -= joy_y * sensibilidad_joy * delta
		rotation.x = clamp(rotation.x, min_vbertical_angle, max_vbertical_angle)

	_actualizar_recentrado(delta)
	_actualizar_cambio_hombro(delta)


func _hay_input_relevante() -> bool:
	for accion in ACCIONES_MANTENIDAS:
		if Input.is_action_pressed(accion):
			return true
	for accion in ACCIONES_INSTANTANEAS:
		if Input.is_action_just_pressed(accion):
			return true
	return false


func _registrar_input_camara() -> void:
	tiempo_sin_input = 0.0
	recentrando = false


func _actualizar_recentrado(delta: float) -> void:
	if recentrando:
		progreso_recentrado += delta / duracion_recentrado
		var t = clamp(progreso_recentrado, 0.0, 1.0)
		var peso = ease(t, curva_recentrado)

		# El objetivo horizontal se recalcula cada frame en base a hacia
		# donde mira el personaje AHORA MISMO, no a un angulo fijo del inicio.
		var objetivo_y = tukuy.rotation.y + offset_y_inicial

		rotation.x = lerp_angle(rotacion_al_iniciar_recentrado.x, angulo_vertical_inicial, peso)
		rotation.y = lerp_angle(rotation.y, objetivo_y, peso)

		if t >= 1.0:
			recentrando = false
		return

	tiempo_sin_input += delta
	if tiempo_sin_input >= tiempo_muerto:
		recentrando = true
		progreso_recentrado = 0.0
		rotacion_al_iniciar_recentrado = Vector2(rotation.x, rotation.y)


func _alternar_hombro() -> void:
	hombro_derecho = !hombro_derecho
	offset_objetivo_x = offset_x_derecho if hombro_derecho else offset_x_izquierdo


func _actualizar_cambio_hombro(delta: float) -> void:
	spring_arm.position.x = move_toward(spring_arm.position.x, offset_objetivo_x, velocidad_cambio_hombro * delta)

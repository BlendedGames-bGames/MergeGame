extends ScrollContainer

var dragging := false
var scrolling := false

var start_y := 0.0
var last_y := 0.0
var velocity := 0.0

@export var friction := 10.0
@export var sensitivity := 1.2
@export var edge_resistance := 0.35
@export var click_threshold := 10.0

# Guarda el estado original de los botones hijos.
var child_buttons_state: Dictionary = {}

func _ready() -> void:
	var bar := get_v_scroll_bar()
	bar.modulate.a = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event: InputEvent) -> void:
	
	if (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		if event.pressed:

			# Solo empieza si el clic ocurrió dentro de ESTE scroll.
			if get_global_rect().has_point(event.position):
				dragging = true
				scrolling = false

				start_y = event.position.y
				last_y = event.position.y

				velocity = 0.0

		else:
			if dragging:
				dragging = false

				# Si realmente hubo scroll, los botones hijos
				# se restauran después de finalizar este evento.
				if scrolling:
					call_deferred("_restore_child_buttons")

				scrolling = false

		return

	# SCROLL VERTICAL
	if event is InputEventMouseMotion and dragging:
		var distance : float = abs(event.position.y - start_y)

		# Mientras no supere el umbral sigue siendo un posible clic.
		if not scrolling:
			if distance <= click_threshold:
				return

			# Ya se considera scroll.
			scrolling = true
			_disable_child_buttons()

		var dy : float = (event.position.y - last_y) * sensitivity
		last_y = event.position.y
		var new_scroll := scroll_vertical - dy
		var min_scroll := 0.0
		var max_scroll := get_v_scroll_bar().max_value

		# Resistencia al llegar a los extremos.
		if (new_scroll < min_scroll or new_scroll > max_scroll):
			dy *= edge_resistance

		scroll_vertical -= dy

		# Guarda velocidad para generar inercia al soltar.
		velocity = lerp(velocity, dy * 8.0, 0.5)


func _process(delta: float) -> void:

	# Mientras el usuario arrastra, no aplicar inercia.
	if dragging:
		return

	# Movimiento por inercia.
	scroll_vertical -= velocity

	# Frenado progresivo.
	velocity = lerp(velocity, 0.0, clamp(friction * delta, 0.0, 1.0))

	var min_scroll := 0.0
	var max_scroll := get_v_scroll_bar().max_value

	# RETORNO SUAVE EN LOS BORDES
	if scroll_vertical < min_scroll:
		scroll_vertical = lerp(
			float(scroll_vertical),
			min_scroll,
			clamp(delta * 5.0, 0.0, 1.0)
		)

		velocity *= edge_resistance

	elif scroll_vertical > max_scroll:
		scroll_vertical = lerp(
			float(scroll_vertical),
			max_scroll,
			clamp(delta * 5.0, 0.0, 1.0)
		)

		velocity *= edge_resistance

'''Método que desactiva los click en hijos del scroll cuando se esta moviendo'''
func _disable_child_buttons() -> void:
	child_buttons_state.clear()
	var nodes := find_children("*", "BaseButton", true, false)

	for node in nodes:
		if node is BaseButton:
			# Guardamos si originalmente estaba deshabilitado.
			child_buttons_state[node] = node.disabled
			# Lo deshabilitamos para que el movimiento de scroll
			# no termine ejecutando un click.
			node.disabled = true

'''Método para restaurar los clicks'''
func _restore_child_buttons() -> void:
	for node in child_buttons_state:
		if is_instance_valid(node):
			node.disabled = child_buttons_state[node]

	child_buttons_state.clear()

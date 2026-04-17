extends ScrollContainer

var dragging := false
var last_x := 0.0
var velocity := 0.0
var total_drag := 0.0

@export var friction := 10.0
@export var sensitivity := 1.2
@export var edge_resistance := 0.35
@export var click_threshold := 10.0

func _ready():
	var bar = get_h_scroll_bar()
	bar.modulate.a = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _input(event):
	# 👇 SOLO si el mouse está dentro del scroll
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if get_global_rect().has_point(event.position):
				dragging = true
				last_x = event.position.x
				total_drag = 0.0
				velocity = 0.0
		else:
			dragging = false

	elif event is InputEventMouseMotion and dragging:
		var dx = (event.position.x - last_x) * sensitivity
		last_x = event.position.x
		
		total_drag += abs(dx)

		var new_scroll = scroll_horizontal - dx
		
		var min_scroll = 0
		var max_scroll = get_h_scroll_bar().max_value
		
		# resistencia en bordes
		if new_scroll < min_scroll or new_scroll > max_scroll:
			dx *= edge_resistance
		
		scroll_horizontal -= dx
		
		# suavizar velocidad (clave)
		velocity = lerp(velocity, dx * 8.0, 0.5)

func _process(delta):
	if dragging:
		return
	
	scroll_horizontal -= velocity
	velocity = lerp(velocity, 0.0, friction * delta)

	var min_scroll = 0
	var max_scroll = get_h_scroll_bar().max_value
	
	if scroll_horizontal < min_scroll:
		scroll_horizontal = lerp(scroll_horizontal, min_scroll, delta * 5.0)
		velocity *= edge_resistance
		
	elif scroll_horizontal > max_scroll:
		scroll_horizontal = lerp(scroll_horizontal, max_scroll, delta * 5.0)
		velocity *= edge_resistance

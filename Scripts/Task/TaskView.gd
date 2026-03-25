extends Control
class_name TaskView

# Señales
signal task_complete()
signal remove_task_items_to_grid(list_items : Array)

# Variables de editor
@export var scroll_speed : float = 1.0
@export var friction : float = 8.0              # qué tan rápido se frena la inercia
@export var edge_resistance : float = 0.4       # rebote en bordes
@export var click_threshold : float = 10.0      # px máx para considerar click

# Otras variables
var dragging : bool = false
var last_x : float = 0.0
var start_x : float = 0.0
var dragged_distance : float = 0.0
var velocity : float = 0.0

# Lista de todas las tareas
var main_task : Resource = preload("res://Resouces/main-task.tres")
var list_taskview : Array = main_task.get_list_task()

# Referencias a nodos
@onready var drag_area: Control = $DragArea
@onready var content: Control = $DragArea/Content 
@onready var hboxcontainer : HBoxContainer = $DragArea/Content/ColorRect/MarginContainer/HBoxContainer
@onready var background: ColorRect = $DragArea/Content/ColorRect
var TaskScene := preload("res://Scenes/Task.tscn")

func _ready():
	# Para captar el movimiento
	drag_area.mouse_filter = Control.MOUSE_FILTER_PASS
	_update_background_size()
	
	if has_node("MergeGrid"):
		$MergeGrid.mouse_filter = Control.MOUSE_FILTER_STOP
		
func _process(delta):
	if dragging:
		return
		
	# INERCIA
	content.position.x += velocity * delta
	velocity = lerp(velocity, 0.0, friction * delta)

	# LÍMITES DINÁMICOS
	var viewport_width := drag_area.size.x
	var content_width := hboxcontainer.get_combined_minimum_size().x
	
	# Si el contenido es más chico que la franja, no scrollea
	if content_width <= viewport_width:
		content.position.x = 0.0
		velocity = 0.0
		return
		
	var min_x := viewport_width - content_width
	var max_x := 0.0
	
	if content.position.x < min_x:
		content.position.x = lerp(content.position.x, min_x, delta * 6.0)
		velocity *= edge_resistance
		
	elif content.position.x > max_x:
		content.position.x = lerp(content.position.x, max_x, delta * 6.0)
		velocity *= edge_resistance
		
		
'''Método para agregar una tarea'''
func add_task() -> void:
	var list_items = main_task.create_task(ManagerGrids.GridType.MAIN)
	var new_task = TaskScene.instantiate() 
	
	# agregar new_task como hijo de HBoxContainer
	hboxcontainer.add_child(new_task)
	new_task.init_icon_task(list_items)
	new_task.label_precio.text = str(main_task.precio) + " +"
	
	new_task.task_complete.connect(to_task_complete)
	
	_update_background_size()
	
'''Método para mandar señal cuando una tarea se completa'''
func to_task_complete(list_items : Array):
	emit_signal("task_complete") # para actualizar coin
	emit_signal("remove_task_items_to_grid", list_items)
	
	var is_task = 0
	# reviso si aún hay tareas para poder agregarlas en caso de que no
	for child in hboxcontainer.get_children():
		if child is Task:
			is_task += 1
			
	if is_task == 1: # cuando llega a esta función con solo una tarea, es que esa es la última
		add_tasks(6)
		_on_grid_updated()
	
'''Método para agregar varias tareas'''
func add_tasks(num: int) -> void:
	for i in range(num):
		add_task()

'''Método para marcar los items'''
func _on_grid_updated() -> void:
	var current_items = Managergrids.get_grid(ManagerGrids.GridType.MAIN).gridItems
	for task in hboxcontainer.get_children():
		if task is Task:
			task.update_state(current_items)

'''Método para el arrastre de Content'''
func _input(event):
	# INICIO / FIN DRAG
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _is_inside_drag_area(event.position):
				_start_drag(event.position.x)
			else:
				dragging = false
		else:
			_end_drag()
			
	elif event is InputEventScreenTouch:
		if event.pressed:
			if _is_inside_drag_area(event.position):
				_start_drag(event.position.x)
			else:
				dragging = false
		else:
			_end_drag()
			
	# MOVIMIENTO
	elif dragging and (event is InputEventMouseMotion or event is InputEventScreenDrag):
		var dx = event.position.x - last_x
		last_x = event.position.x
		
		dragged_distance += abs(dx)
		content.position.x += dx * scroll_speed
		velocity = dx * 60.0   # velocidad inicial para inercia
		
'''Métoodo que inicia el arrastre'''
func _start_drag(x: float) -> void:
	dragging = true
	start_x = x
	last_x = x
	dragged_distance = 0.0
	velocity = 0.0
	
'''Método que finaliza el arrastre'''
func _end_drag() -> void:
	dragging = false
	
'''Método que verifica si una posición dada está dentro del área de arrastre'''
func _is_inside_drag_area(pos: Vector2) -> bool:
	return drag_area.get_global_rect().has_point(pos)
	
'''Método para alargar el fondo en caso de más tareas'''
func _update_background_size():
	var content_width = hboxcontainer.get_combined_minimum_size().x + 300
	background.custom_minimum_size.x = content_width
	#print("ancho: ", content_width)

extends Control
class_name ContentScrollView

'''Maneja todo el contenido con pedidos, eventos, etc'''

# Señales
signal task_complete()
signal remove_task_items_to_grid(slot_index : int)
signal add_element_to_grid(id_item : String)

var TaskScene := preload("res://UI/Tasks/TaskView.tscn")

# referencias a otros nodos
@onready var hboxcontainer = $ScrollContainer/HBoxContainer
@onready var buttonstack : Button = $ScrollContainer/HBoxContainer/ButtonStack
@onready var bookview : Control = $ScrollContainer/HBoxContainer/Book
	
	
func _ready():
	buttonstack.pressed.connect(extractTop)
	
	#var buttonbook = bookview.get_node("ButtonBook")
	#buttonbook.pressed.connect(_on_button_book)
	
'''Método para agregar una tarea'''
func add_task() -> void:
	var task_data = Taskmanager.create_task(Managergrids.GridType.MAIN) # {array : int}
	Taskmanager.add_task_list(task_data)
	_create_task_view(task_data)
	
	
	
func _create_task_view(task_data: Dictionary) -> void:
	var task = TaskScene.instantiate()
	hboxcontainer.add_child(task)
	
	task.load_from_data(task_data)
	task.task_complete.connect(to_task_complete)
	
	
'''Método para cargar las tareas guardadas'''
func load_task():
	if not FileAccess.file_exists("user://savegame.tres"):
		print("NO HAY SAVE, creando tareas")
		add_tasks(6)
		return
	
	var save = load("user://savegame.tres")
	var list_tasks = save.task_data
	if list_tasks.size() == 0: # si no hay tareas se crean
		add_tasks(6)
	else:
		Taskmanager.deserialize(list_tasks)
		rebuild_tasks()
			
'''Método para reconstruir las tareas'''
func rebuild_tasks():
	for child in hboxcontainer.get_children():
		if child is TaskView:
			child.queue_free()
	
	for task_data in Taskmanager.get_list_task():
		_create_task_view(task_data)
	
'''Método para mandar señal cuando una tarea se completa'''
func to_task_complete(list_items : Array):
	emit_signal("task_complete") # para actualizar coin
	var current_items = Managergrids.get_grid(ManagerGrids.GridType.MAIN)
	for id in list_items:
		var item = current_items.get_item_by_id(id)
		emit_signal("remove_task_items_to_grid", item.get_item_slot_index())
		
	for task in Taskmanager.list_task:
		if task["items"] == list_items:
			Taskmanager.remove_task_list(task)
			break
	
	var is_task = 0
	# reviso si aún hay tareas para poder agregarlas en caso de que no
	for child in hboxcontainer.get_children():
		if child is TaskView:
			is_task += 1
			
	if is_task == 1: # cuando llega a esta función con solo una tarea, es que esa es la última
		add_tasks(6)
		_on_grid_updated()
		
	Managergrids.request_save()
	
'''Método para agregar varias tareas'''
func add_tasks(num: int) -> void:
	for i in range(num):
		add_task()

'''Método para marcar los items'''
func _on_grid_updated() -> void:
	for task in hboxcontainer.get_children():
		if task is TaskView:
			task.update_state(ManagerGrids.GridType.MAIN)

'''Método para extraer el primer item del stack de items acumulados'''
func extractTop():
	if not Managerstack.is_stack_empty(): # si no esta vacio
		var id_item = Managerstack.get_top_stack()
		if id_item != "":
			emit_signal("add_element_to_grid", id_item)
		

func change_icon_stack(is_change : bool):
	if is_change:
		# elimino el task
		Managerstack.remove_top_stack()
		update_change_icon()
		
	
func update_change_icon():
	if not Managerstack.is_stack_empty(): # si no esta vacio, saco nuevo icono
		var id_item = Managerstack.get_top_stack()
		if id_item != "":
			var item = Managergrids.get_item_from_config(id_item)
			var icono = item.get_item_icono()
			buttonstack.icon = icono
	else:
			buttonstack.icon = null

func _on_button_book():
	print("presionado libro!")

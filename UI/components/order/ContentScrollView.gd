extends Control
class_name ContentScrollView

'''Maneja todo el contenido con pedidos, eventos, etc'''

# Señales
signal task_complete()
signal remove_task_items_to_grid(slot_index : int)
signal add_element_to_grid(id_item : String)
signal remove_element_to_grid(slot_index: int)

var OrderCardScene := preload("res://UI/components/order/OrderCard.tscn")

# referencias a otros nodos
@onready var hboxcontainer = $MarginContainer/ScrollContainer/HBoxContainer
@onready var btn_stack : Button = %ButtonStack
	
	
func _ready():
	btn_stack.pressed.connect(extractTop)
	Managerorder.order_created.connect(_on_order_created)
	
# Cuando el manager crea una orden (por carga o por nueva tarea)
func _on_order_created(order_data: OrderData) -> void:
	var card = OrderCardScene.instantiate()
	hboxcontainer.add_child(card)
	
	card.load_order(order_data)
	# Conectamos la señal de la tarjeta al completar
	card.order_completed.connect(_on_order_completed)

# Para cargar o reiniciar la UI
func rebuild_orders():
	# Limpiar hijos existentes
	for child in hboxcontainer.get_children():
		child.queue_free()
	
	# Pedir al manager sus órdenes activas y dibujarlas
	for order_data in Managerorder.list_order:
		_on_order_created(order_data)
	
'''Método para mandar señal cuando una tarea se completa'''
func _on_order_completed(order_data: OrderData):
	# Borrar los ítems del tablero uno por uno
	for id in order_data.items_required:
		var success = Managergrids.get_index_by_item(Managergrids.GridType.MAIN, id)
		if not success:
			push_warning("Error: No se encontró el ítem " + id + " para completar la orden.")
		else:
			emit_signal("remove_element_to_grid", success)
			
	# dar premios y limpiar de datos en el Manager
	Managerorder.complete_order(order_data)
	
	# borrar la tarjeta visual del Scroll
	_remove_card_visual(order_data)

	# reponer órdenes si es necesario
	if Managerorder.list_order.size() < 3:
		Managerorder.create_order(Managergrids.GridType.MAIN)
	
	Managergrids.request_save()

func _remove_card_visual(order_data: OrderData):
	for child in hboxcontainer.get_children():
		if child is OrderCard and child.current_data == order_data:
			child.queue_free()
			break

'''Método para marcar los items'''
func _on_grid_updated() -> void:
	for card in hboxcontainer.get_children():
		if card is OrderCard:
			card.check_availability() 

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
			btn_stack.icon = icono
	else:
			btn_stack.icon = null

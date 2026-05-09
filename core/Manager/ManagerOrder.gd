extends Node
# Autoload: Managerorder

signal order_created(data: OrderData)

var list_order : Array[OrderData] = []
const MAX_ORDERS = 6

func create_order(_tipo) -> void:
	if list_order.size() >= MAX_ORDERS:
		return
		
	print("Se CREA ORDEN")

	# Obtenemos los objetos ItemBase que el jugador puede generar actualmente
	var possible_items : Array[ItemBase] = Managergrids.get_item_order(_tipo)

	if possible_items.is_empty():
		push_warning("No hay ítems disponibles para crear una orden. ¿Hay generadores en el tablero?")
		return

	# Construir la orden
	var num_items = randi_range(1, 3)
	var selected_ids : Array[String] = []
	var total_price = 0
	
	# Mezclamos la lista para no elegir siempre los mismos si el num_items es bajo
	possible_items.shuffle()

	for i in range(num_items):
		var item_data = possible_items.pick_random()
		
		# Guardamos el ID para el Resource y sumamos el precio
		selected_ids.append(item_data.get_item_id())
		total_price += item_data.get_item_precio()

	# Crear el Resource OrderData
	var new_order = OrderData.new()
	new_order.items_required = selected_ids
	new_order.reward_coins = total_price
	
	# Asignar textura de personaje aleatorio
	if not Managergrids.world_config.list_characters.is_empty():
		var random_character : CharacterData = Managergrids.world_config.list_characters.pick_random()
		new_order.customer_texture = random_character.portrait
	else:
		new_order.customer_texture = null
		
	print("SE CONSTRUYE ORDEN")
	
	# Guardar y notificar
	list_order.append(new_order)
	emit_signal("order_created", new_order)

func remove_order(order: OrderData) -> void:
	list_order.erase(order)
	
# En Managerorder.gd

func complete_order(order: OrderData) -> void:
	#  Dar la recompensa
	if Manageruser:
		Manageruser.add_coin(order.reward_coins)
	remove_order(order)

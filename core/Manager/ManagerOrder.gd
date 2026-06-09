extends Node
# Autoload: Managerorder

signal order_created(data: OrderData)

var list_order : Array[OrderData] = []
const MAX_ORDERS = 6
const REFILL_THRESHOLD = 1

func create_order(_tipo) -> void:
	if ManagerConfig.world_config == null:
		push_error("World config no cargado")
		return
	
	if list_order.size() >= MAX_ORDERS:
		return
	# Obtenemos los objetos ItemBase que el jugador puede generar actualmente
	var possible_items : Array[ItemBase] = ManagerGrids.get_item_order(_tipo)
	if possible_items.is_empty():
		push_warning("No hay ítems disponibles para crear una orden. ¿Hay generadores en el tablero?")
		return
	# Construir la orden
	var num_items = min(randi_range(1, 3), possible_items.size())
	var selected_ids : Array[String] = []
	var total_price = 0
	# Mezclar lista
	possible_items.shuffle()
	# Tomar items únicos
	for i in range(num_items):
		var item_data = possible_items[i]
		selected_ids.append(item_data.get_item_id())
		total_price += item_data.get_item_precio()
	# Crear el resource
	var new_order = OrderData.new()
	new_order.items_required = selected_ids
	new_order.reward_coins = total_price
	# Asignar textura de personaje aleatorio
	if not ManagerConfig.world_config.list_characters.is_empty():
		var random_character : CharacterData = ManagerConfig.world_config.list_characters.pick_random()
		new_order.customer_texture = random_character.portrait
		new_order.customer_id = random_character.character_id
	else:
		new_order.customer_texture = null
		new_order.customer_id = ""
	# Guardar y notificar
	list_order.append(new_order)
	emit_signal("order_created", new_order)

func remove_order(order: OrderData) -> void:
	list_order.erase(order)

func reset() -> void:
	list_order.clear()

func complete_order(order: OrderData) -> void:
	#  Dar la recompensa
	if Manageruser:
		Manageruser.add_coin(order.reward_coins)
	remove_order(order)
	if list_order.size() <= REFILL_THRESHOLD:
		refill_orders()
	ManagerGrids.save_game() # guardar estado de grilla
	Manageruser.save_global() # guardar monedas ganadas
	
func refill_orders() -> void:
	var attempts := 0
	var max_attempts := MAX_ORDERS * 3
	while list_order.size() < MAX_ORDERS and attempts < max_attempts:
		var before = list_order.size()
		create_order(ManagerGrids.GridType.MAIN)
		# Si no se creó nada, contar intento
		if list_order.size() == before:
			attempts += 1
		else:
			attempts = 0
	ManagerGrids.save_game()
	
func serialize() -> Array:
	var data : Array = []
	for order in list_order:
		var dict = {
			"items_required": order.items_required,
			"reward_coins": order.reward_coins,
			"customer_id": order.customer_id
		}
		data.append(dict)
	return data

func deserialize(data: Array) -> void:
	list_order.clear()
	for dict in data:
		var new_order = OrderData.new()
		new_order.items_required = dict.get("items_required", [])
		new_order.reward_coins = dict.get("reward_coins", 0)
		
		# obtener el personaje
		var id = dict.get("customer_id", null)
		if id != "":
			var character = ManagerConfig.world_config.get_character_by_id(id)
			if character != null:
				new_order.customer_texture = character.portrait
				new_order.customer_id = id
			else:
				new_order.customer_texture = null
				new_order.customer_id = ""

		list_order.append(new_order)

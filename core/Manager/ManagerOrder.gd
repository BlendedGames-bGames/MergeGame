extends Node
# Autoload: Managerorder

signal order_created(data: OrderData)

var list_order : Array[OrderData] = []
const MAX_ORDERS = 6
const REFILL_THRESHOLD = 1

'''Rango de niveles de tareas'''
const MAX_HARD_ORDERS = 1

enum OrderDifficulty {
	EASY,
	MEDIUM,
	HARD
}


func create_order(_tipo) -> void:
	print("ENTRAR A CREAR TAREA")
	if ManagerConfig.world_config == null:
		push_error("World config no cargado")
		return

	if list_order.size() >= MAX_ORDERS:
		return

	var possible_items : Array[ItemBase] = ManagerGrids.get_item_order(_tipo)
	if possible_items.is_empty():
		push_warning("No hay ítems disponibles para crear una orden.")
		return

	var difficulty := get_random_difficulty()
	var candidates := get_candidates(possible_items, difficulty)

	# Si no hay candidatos para esa dificultad se usan todos los disponibles.
	if candidates.is_empty():
		candidates = possible_items.duplicate()
		
	candidates.shuffle()
	
	# Más ítems en fácil, menos en difícil.
	var num_items := 1
	match difficulty:
		OrderDifficulty.EASY:
			num_items = min(randi_range(2, 3), candidates.size())
			
		OrderDifficulty.MEDIUM:
			num_items = min(randi_range(1, 2), candidates.size())

		OrderDifficulty.HARD:
			num_items = 1

	var selected_ids : Array[String] = []
	var total_price := 0

	for i in range(num_items):
		var item_data : ItemBase = candidates[i]
		selected_ids.append(item_data.get_item_id())
		total_price += item_data.get_item_precio()

	# Bonus de recompensa por dificultad
	match difficulty:
		OrderDifficulty.EASY:
			total_price *= 1.0
		OrderDifficulty.MEDIUM:
			total_price *= 1.15
		OrderDifficulty.HARD:
			total_price *= 1.30

	var new_order := OrderData.new()

	new_order.items_required = selected_ids
	new_order.reward_coins = roundi(total_price)

	# Se guarda la dificultad
	new_order.set_meta("difficulty", difficulty)

	print("ENTRAR A ASIGNAR PERSONAJE")
	if not ManagerConfig.world_config.list_characters.is_empty():
		print("LA LISTA DE PERSONAJES NO ESTA VACIO")
		var random_character : CharacterData = \
			ManagerConfig.world_config.list_characters.pick_random()
			
		if random_character.portrait == null:
			push_error("El retrato no se cargó para: " + random_character.name)
		else:
			print("Hay retrato de: ", random_character.name)


		new_order.customer_texture = random_character.portrait
		new_order.customer_id = random_character.character_id

	else:
		new_order.customer_texture = null
		new_order.customer_id = ""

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
			"customer_id": order.customer_id,
			"difficulty": order.difficulty
		}
		data.append(dict)
	return data

func deserialize(data: Array) -> void:
	list_order.clear()
	for dict in data:
		var new_order = OrderData.new()
		new_order.items_required = dict.get("items_required", [])
		new_order.reward_coins = dict.get("reward_coins", 0)
		new_order.difficulty = dict.get("difficulty", OrderDifficulty.EASY)
		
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


'''Funciones auxiliares para generar lista de items'''

'''Método que cuenta la cantidad de ordendes dificiles de la lista'''
func count_hard_orders() -> int:
	var count := 0
	for order in list_order:
		if order.has_meta("difficulty"):
			if order.get_meta("difficulty") == OrderDifficulty.HARD:
				count += 1
	return count

'''Método que elige la dificultad según valor aleatorio'''
func get_random_difficulty() -> int:
	var hard_orders := count_hard_orders()
	# Si ya hay un pedido difícil activo no se genera otro.
	if hard_orders >= MAX_HARD_ORDERS:
		var roll = randf()
		if roll < 0.75:
			return OrderDifficulty.EASY
		return OrderDifficulty.MEDIUM
	# Distribución normal
	var roll = randf()
	if roll < 0.70:
		return OrderDifficulty.EASY
	elif roll < 0.95:
		return OrderDifficulty.MEDIUM
	return OrderDifficulty.HARD

'''Método que consigue los candidatos de la tarea según la lista de items,
Esto se hace según el precio'''
func get_candidates(items:Array[ItemBase],difficulty:int) -> Array[ItemBase]:
	var result:Array[ItemBase] = []
	for item in items:
		match difficulty:
			OrderDifficulty.EASY:
				if item.precio <= 11: # hasta nivel 5
					result.append(item)
			OrderDifficulty.MEDIUM:
				if item.precio > 11 and item.precio <= 36: # entre 6 y 8
					result.append(item)
			OrderDifficulty.HARD:
				if item.precio > 36: # más de 8
					result.append(item)
	return result

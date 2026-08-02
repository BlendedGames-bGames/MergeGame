extends Node
# Autoload: Managerorder

signal order_created(data: OrderData)

var list_order: Array[OrderData] = []

const MAX_ORDERS := 6

# Se conserva por compatibilidad con otros scripts que pudieran consultarlo.
const REFILL_THRESHOLD := 1

# Máximo de órdenes difíciles simultáneas.
const MAX_HARD_ORDERS := 1

# Evitan ciclos infinitos cuando no existen suficientes combinaciones.
const MAX_CREATE_ATTEMPTS := 30
const MAX_REFILL_ATTEMPTS := 12


enum OrderDifficulty {
	EASY,
	MEDIUM,
	HARD
}


# ============================================================
# CREACIÓN DE ÓRDENES
# ============================================================

func create_order(_tipo) -> void:
	if ManagerConfig.world_config == null:
		push_error("World config no cargado.")
		return

	if list_order.size() >= MAX_ORDERS:
		return

	var raw_items: Array = ManagerGrids.get_item_order(_tipo)
	var possible_items := _get_valid_unique_items(raw_items)

	if possible_items.is_empty():
		push_warning(
			"No hay ítems válidos de nivel 3 o superior para crear una orden."
		)
		return

	# Se realizan varios intentos para encontrar una combinación
	# que todavía no se encuentre activa.
	for attempt in range(MAX_CREATE_ATTEMPTS):
		var difficulty := _get_available_random_difficulty(
			possible_items
		)

		if difficulty < 0:
			push_warning(
				"No existen categorías de dificultad disponibles."
			)
			return

		var candidates := get_candidates(
			possible_items,
			difficulty
		)

		if candidates.is_empty():
			continue

		candidates.shuffle()

		var num_items := _get_order_item_count(
			difficulty,
			candidates.size()
		)

		if num_items <= 0:
			continue

		var selected_ids: Array[String] = []
		var total_price := 0

		for index in range(num_items):
			var item_data: ItemBase = candidates[index]
			var item_id := String(item_data.get_item_id())

			# Los candidatos ya son únicos, pero se mantiene
			# esta validación defensiva.
			if selected_ids.has(item_id):
				continue

			selected_ids.append(item_id)
			total_price += int(item_data.get_item_precio())

		if selected_ids.is_empty():
			continue

		if is_duplicate_order(selected_ids):
			continue

		var new_order := OrderData.new()

		new_order.items_required = selected_ids
		new_order.difficulty = difficulty
		new_order.reward_coins = _calculate_reward(
			total_price,
			difficulty
		)

		_assign_random_character(new_order)

		list_order.append(new_order)
		order_created.emit(new_order)
		return

	push_warning(
		"No fue posible crear una orden diferente después de %d intentos."
		% MAX_CREATE_ATTEMPTS
	)


# ============================================================
# DUPLICADOS
# ============================================================

func is_duplicate_order(selected_ids: Array[String]) -> bool:
	var normalized_selected := _normalize_order_ids(
		selected_ids
	)

	for order in list_order:
		if order == null:
			continue

		var normalized_existing := _normalize_order_ids(
			order.items_required
		)

		if normalized_existing == normalized_selected:
			return true

	return false


func _normalize_order_ids(ids: Array[String]) -> Array[String]:
	var normalized: Array[String] = []

	for item_id in ids:
		normalized.append(String(item_id))

	# De esta forma:
	# ["item_a", "item_b"] y ["item_b", "item_a"]
	# se consideran la misma orden.
	normalized.sort()

	return normalized


# ============================================================
# DIFICULTAD
# ============================================================

func count_hard_orders() -> int:
	var count := 0

	for order in list_order:
		if (
			order != null
			and order.difficulty == OrderDifficulty.HARD
		):
			count += 1

	return count


# Se conserva el método público anterior.
# Puede utilizarse desde otros scripts sin pasar parámetros.
func get_random_difficulty() -> int:
	var available: Array[int] = [
		OrderDifficulty.EASY,
		OrderDifficulty.MEDIUM
	]

	if count_hard_orders() < MAX_HARD_ORDERS:
		available.append(OrderDifficulty.HARD)

	return _pick_weighted_difficulty(available)


func _get_available_random_difficulty(
	items: Array[ItemBase]
) -> int:
	var available: Array[int] = []

	if not get_candidates(
		items,
		OrderDifficulty.EASY
	).is_empty():
		available.append(OrderDifficulty.EASY)

	if not get_candidates(
		items,
		OrderDifficulty.MEDIUM
	).is_empty():
		available.append(OrderDifficulty.MEDIUM)

	# La dificultad difícil solamente se incluye cuando todavía
	# no existe otra orden difícil activa.
	if (
		count_hard_orders() < MAX_HARD_ORDERS
		and not get_candidates(
			items,
			OrderDifficulty.HARD
		).is_empty()
	):
		available.append(OrderDifficulty.HARD)

	if available.is_empty():
		return -1

	return _pick_weighted_difficulty(available)


func _pick_weighted_difficulty(
	available: Array[int]
) -> int:
	if available.is_empty():
		return -1

	if available.size() == 1:
		return available[0]

	var total_weight := 0.0

	for difficulty in available:
		total_weight += _get_difficulty_weight(difficulty)

	var roll := randf() * total_weight
	var accumulated := 0.0

	for difficulty in available:
		accumulated += _get_difficulty_weight(difficulty)

		if roll <= accumulated:
			return difficulty

	return available.back()


func _get_difficulty_weight(difficulty: int) -> float:
	match difficulty:
		OrderDifficulty.EASY:
			return 0.70

		OrderDifficulty.MEDIUM:
			return 0.25

		OrderDifficulty.HARD:
			return 0.05

	return 0.0


# ============================================================
# CANDIDATOS E ÍTEMS
# ============================================================

func get_candidates(
	items: Array[ItemBase],
	difficulty: int
) -> Array[ItemBase]:
	var result: Array[ItemBase] = []

	for item in items:
		if item == null:
			continue

		# Las órdenes no solicitan ítems de nivel 1 o 2.
		if item.nivel < 3:
			continue

		match difficulty:
			OrderDifficulty.EASY:
				if item.precio <= 11:
					result.append(item)

			OrderDifficulty.MEDIUM:
				if item.precio > 11 and item.precio <= 29:
					result.append(item)

			OrderDifficulty.HARD:
				if item.precio > 29:
					result.append(item)

	return result


func _get_valid_unique_items(raw_items: Array) -> Array[ItemBase]:
	var result: Array[ItemBase] = []
	var registered_ids: Dictionary = {}

	for value in raw_items:
		if not value is ItemBase:
			continue

		var item: ItemBase = value

		if item.nivel < 3:
			continue

		var item_id := String(item.get_item_id())

		if item_id.is_empty():
			continue

		if registered_ids.has(item_id):
			continue

		registered_ids[item_id] = true
		result.append(item)

	return result


func _get_order_item_count(
	difficulty: int,
	candidate_count: int
) -> int:
	if candidate_count <= 0:
		return 0

	var requested_items := 1

	match difficulty:
		OrderDifficulty.EASY:
			# Las órdenes fáciles pueden contener entre uno
			# y tres ítems de menor nivel.
			requested_items = randi_range(1, 3)

		OrderDifficulty.MEDIUM:
			requested_items = randi_range(1, 2)

		OrderDifficulty.HARD:
			# Se solicita un solo ítem porque su nivel y precio
			# ya representan una dificultad mayor.
			requested_items = 1

	return mini(requested_items, candidate_count)


func _calculate_reward(
	total_price: int,
	difficulty: int
) -> int:
	var multiplier := 1.0

	match difficulty:
		OrderDifficulty.EASY:
			multiplier = 1.0

		OrderDifficulty.MEDIUM:
			multiplier = 1.15

		OrderDifficulty.HARD:
			multiplier = 1.30

	return roundi(float(total_price) * multiplier)


func _assign_random_character(order: OrderData) -> void:
	order.customer_texture = null
	order.customer_id = ""

	if ManagerConfig.world_config == null:
		return

	if ManagerConfig.world_config.list_characters.is_empty():
		return

	var random_character: CharacterData = (
		ManagerConfig.world_config
		.list_characters
		.pick_random()
	)

	if random_character == null:
		return

	order.customer_texture = random_character.portrait
	order.customer_id = random_character.character_id


# ============================================================
# FINALIZACIÓN Y REPOSICIÓN
# ============================================================

func remove_order(order: OrderData) -> void:
	if order == null:
		return

	list_order.erase(order)


func reset() -> void:
	list_order.clear()


func complete_order(order: OrderData) -> void:
	if order == null:
		return

	# Evita recompensar dos veces una orden ya eliminada.
	if not list_order.has(order):
		push_warning(
			"Se intentó completar una orden que ya no está activa."
		)
		return

	if Manageruser != null:
		Manageruser.add_coin(order.reward_coins)

	remove_order(order)

	# La reposición se administra solamente desde este manager.
	# Se intenta recuperar el máximo de órdenes activas.
	refill_orders(false)

	ManagerGrids.save_game()

	if Manageruser != null:
		Manageruser.save_global()


func refill_orders(save_after: bool = true) -> void:
	var failed_attempts := 0

	while (
		list_order.size() < MAX_ORDERS
		and failed_attempts < MAX_REFILL_ATTEMPTS
	):
		var previous_size := list_order.size()

		create_order(ManagerGrids.GridType.MAIN)

		if list_order.size() == previous_size:
			failed_attempts += 1
		else:
			failed_attempts = 0

	if (
		list_order.size() < MAX_ORDERS
		and failed_attempts >= MAX_REFILL_ATTEMPTS
	):
		push_warning(
			"No existen suficientes combinaciones diferentes "
			+ "para completar las %d órdenes."
			% MAX_ORDERS
		)

	if save_after:
		ManagerGrids.save_game()


# ============================================================
# GUARDADO Y CARGA
# ============================================================

func serialize() -> Array:
	var data: Array = []

	for order in list_order:
		if order == null:
			continue

		var order_dict := {
			"items_required": order.items_required,
			"reward_coins": order.reward_coins,
			"customer_id": order.customer_id,
			"difficulty": order.difficulty
		}

		data.append(order_dict)

	return data


func deserialize(data: Array) -> void:
	list_order.clear()

	for entry in data:
		if list_order.size() >= MAX_ORDERS:
			break

		if not (entry is Dictionary):
			continue

		var order_dict: Dictionary = entry
		var required_items: Array[String] = []

		for raw_id in order_dict.get("items_required", []):
			if required_items.size() >= 3:
				break

			var item_id := String(raw_id)

			if item_id.is_empty():
				continue

			# Evita repetir un mismo identificador dentro de
			# una orden cargada.
			if required_items.has(item_id):
				continue

			required_items.append(item_id)

		if required_items.is_empty():
			continue

		# También evita cargar órdenes repetidas de partidas antiguas.
		if is_duplicate_order(required_items):
			continue

		var difficulty := int(
			order_dict.get(
				"difficulty",
				OrderDifficulty.EASY
			)
		)

		match difficulty:
			OrderDifficulty.EASY:
				pass

			OrderDifficulty.MEDIUM:
				pass

			OrderDifficulty.HARD:
				# Si una partida antigua contiene varias órdenes
				# difíciles, las adicionales pasan a dificultad media.
				if count_hard_orders() >= MAX_HARD_ORDERS:
					difficulty = OrderDifficulty.MEDIUM

			_:
				difficulty = OrderDifficulty.EASY

		var new_order := OrderData.new()

		new_order.items_required = required_items
		new_order.reward_coins = int(
			order_dict.get("reward_coins", 0)
		)
		new_order.difficulty = difficulty
		new_order.customer_texture = null
		new_order.customer_id = ""

		var customer_id := String(
			order_dict.get("customer_id", "")
		)

		if (
			not customer_id.is_empty()
			and ManagerConfig.world_config != null
		):
			var character = (
				ManagerConfig.world_config
				.get_character_by_id(customer_id)
			)

			if character != null:
				new_order.customer_texture = character.portrait
				new_order.customer_id = customer_id

		list_order.append(new_order)

extends Node
class_name StressTest

@export var enabled: bool = false
@export var grid: Grid

@export var addition_operations: int = 300
@export var requested_merges: int = 150
@export var requested_generator_uses: int = 50
@export var requested_inventory_moves: int = 100
@export var world_test : WorldConfig

'''


'''

@export var random_seed: int = 20260719

# Deben ser IDs reales existentes en ManagerGrids.
@export var items_ids: Array[String] = [
	"item_a",
	"item_b",
	"item_c",
	"item_generator",
	"item_limited"
]

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	if not enabled:
		return

	# Esperar a que Grid ejecute _ready() y cargue sus slots.
	await get_tree().process_frame

	if not _validate_grid():
		return

	rng.seed = random_seed

	print("===== INICIO DE PRUEBAS DE ESTRÉS =====")

	await run_mass_addition(addition_operations)
	await run_mass_merges(requested_merges)
	await run_generators(requested_generator_uses)
	await run_inventory_moves(requested_inventory_moves)

	grid.selected_slot = null

	print("===== PRUEBAS DE ESTRÉS FINALIZADAS =====")
	print("Ítems restantes: ", _occupied_slots().size())
	print("Slots totales: ", grid.slots.size())


func _validate_grid() -> bool:
	if not is_instance_valid(grid):
		push_error(
			"StressTest: grid no está asignado. " +
			"Arrastra el nodo MainGrid a la propiedad Grid del Inspector."
		)
		return false

	if grid.gridItems == null:
		push_error("StressTest: grid.gridItems es null")
		return false

	if grid.slots.is_empty():
		push_error(
			"StressTest: Grid no tiene slots. " +
			"Revisa gridContainer o el orden de inicialización."
		)
		return false

	var dims = ManagerGrids.get_dimensions(grid.tipo)
	var expected_slots: int = (
		int(dims["ancho"]) *
		int(dims["largo"])
	)

	if grid.slots.size() != expected_slots:
		push_error(
			"StressTest: se esperaban %d slots, pero Grid tiene %d"
			% [expected_slots, grid.slots.size()]
		)
		return false

	if grid.gridItems.get_griditems().size() != expected_slots:
		push_error(
			"StressTest: GridItems tiene %d posiciones; se esperaban %d"
			% [
				grid.gridItems.get_griditems().size(),
				expected_slots
			]
		)
		return false

	if _get_valid_item_ids().is_empty():
		push_error(
			"StressTest: ninguno de los IDs configurados existe " +
			"en ManagerGrids"
		)
		return false

	print(
		"Grid válida: %d × %d = %d slots"
		% [
			int(dims["ancho"]),
			int(dims["largo"]),
			expected_slots
		]
	)

	return true


# ------------------------------------------------------------------
# PRUEBA 1: operaciones masivas de inserción
# ------------------------------------------------------------------

func run_mass_addition(count: int) -> void:
	print("Ejecutando %d operaciones de inserción..." % count)

	var valid_ids := _get_valid_item_ids()
	var additions_done := 0

	for operation in range(count):
		# Una grilla de 63 posiciones no puede almacenar 300 ítems
		# simultáneamente. Cuando está llena, se libera una posición
		# para seguir probando operaciones de inserción.
		if grid.gridItems.is_full():
			var removable_slots := _removable_slots()

			if removable_slots.is_empty():
				push_warning(
					"Inserción detenida: todos los slots están bloqueados"
				)
				break

			var slot_to_clear := _random_slot(removable_slots)
			grid.delete_item_to_grid(slot_to_clear.get_index())

		var random_id: String = valid_ids[
			rng.randi_range(0, valid_ids.size() - 1)
		]

		var count_before := _occupied_slots().size()
		grid.stack_add_item(random_id)
		var count_after := _occupied_slots().size()

		if count_after > count_before:
			additions_done += 1

		if operation % 25 == 0:
			await get_tree().process_frame

	print(
		"Inserciones realizadas: %d/%d"
		% [additions_done, count]
	)


# ------------------------------------------------------------------
# PRUEBA 2: fusiones reales
# ------------------------------------------------------------------

func run_mass_merges(count: int) -> void:
	print("Intentando realizar %d fusiones reales..." % count)

	var merges_done := 0

	while merges_done < count:
		var pair := _find_fusion_pair()

		if pair.is_empty():
			push_warning(
				"No quedan parejas compatibles para fusionar. " +
				"Fusiones realizadas: %d/%d"
				% [merges_done, count]
			)
			break

		var from_slot: Slot = pair[0]
		var to_slot: Slot = pair[1]

		# _on_item_drop contiene await para las animaciones.
		await grid._on_item_drop(from_slot, to_slot)

		merges_done += 1

		if merges_done % 10 == 0:
			await get_tree().process_frame

	print(
		"Fusiones reales completadas: %d/%d"
		% [merges_done, count]
	)


func _find_fusion_pair() -> Array[Slot]:
	var occupied := _occupied_slots()

	for from_index in range(occupied.size()):
		for to_index in range(occupied.size()):
			if from_index == to_index:
				continue

			var from_slot: Slot = occupied[from_index]
			var to_slot: Slot = occupied[to_index]

			var action: Dictionary = grid.gridLogic.resolve_drop(
				from_slot.get_slot_item(),
				to_slot.get_slot_item(),
				to_slot.get_slot_bloqueo() != null,
				to_slot.get_slot_bloqueo_completo() != null
			)

			if action.get("type", "none") == "fusion":
				var result: Array[Slot] = [
					from_slot,
					to_slot
				]
				return result

	var empty_result: Array[Slot] = []
	return empty_result


# ------------------------------------------------------------------
# PRUEBA 3: generadores
# ------------------------------------------------------------------

func run_generators(count: int) -> void:
	print("Intentando %d generaciones..." % count)

	var activations_done := 0
	var attempts := 0
	var max_attempts: int = max(count * 20, 100)

	while activations_done < count and attempts < max_attempts:
		attempts += 1

		var generators := _generator_slots()

		if generators.is_empty():
			push_warning(
				"Prueba de generadores detenida: " +
				"no existen generadores en la grilla"
			)
			break

		# Los generadores necesitan al menos una posición disponible.
		if grid.gridItems.is_full():
			var removable := _non_generator_removable_slots()

			if removable.is_empty():
				push_warning(
					"No hay posiciones que puedan liberarse " +
					"para probar generadores"
				)
				break

			grid.delete_item_to_grid(
				_random_slot(removable).get_index()
			)

		var slot := _random_slot(generators)
		var item := slot.get_slot_item()

		if item == null:
			continue

		var occupied_before := _occupied_slots().size()
		var original_slot_item: ItemBase = (
			grid.gridItems.get_item_by_index(slot.get_index())
		)
		var uses_before := _get_generator_uses(item)

		# _can_generate exige que el slot sea el seleccionado.
		grid.selected_slot = slot

		grid.add_item_to_grid(
			item,
			slot,
			false,
			true
		)

		var occupied_after := _occupied_slots().size()
		var current_slot_item: ItemBase = (
			grid.gridItems.get_item_by_index(slot.get_index())
		)
		var uses_after := _get_generator_uses(original_slot_item)

		var generated := (
			occupied_after > occupied_before
			or current_slot_item != original_slot_item
			or uses_after != uses_before
		)

		if generated:
			activations_done += 1

		if attempts % 10 == 0:
			await get_tree().process_frame

	print(
		"Generaciones reales completadas: %d/%d; intentos: %d"
		% [activations_done, count, attempts]
	)


func _get_generator_uses(item: ItemBase) -> int:
	if item == null:
		return -1

	if item is ItemGenerator or item is LimitedGenerator:
		return int(item.uses_current)

	return -1


# ------------------------------------------------------------------
# PRUEBA 4: movimientos al inventario
# ------------------------------------------------------------------

func run_inventory_moves(count: int) -> void:
	print("Intentando mover %d ítems al inventario..." % count)

	var moves_done := 0

	while moves_done < count:
		var occupied := _occupied_slots()

		# Evita el ciclo infinito cuando la grilla queda vacía.
		if occupied.is_empty():
			break

		var slot := _random_slot(occupied)
		var item := slot.get_slot_item()

		if item == null:
			continue

		grid.add_item_to_inventory(item)
		moves_done += 1

		if moves_done % 20 == 0:
			await get_tree().process_frame

	print(
		"Movimientos realizados: %d/%d"
		% [moves_done, count]
	)


# ------------------------------------------------------------------
# UTILIDADES
# ------------------------------------------------------------------

func _get_valid_item_ids() -> Array[String]:
	var valid_ids: Array[String] = []

	for id in items_ids:
		var sample = ManagerGrids.get_item_from_config(id)

		if sample == null:
			push_warning(
				"StressTest: el ID '%s' no existe en la configuración"
				% id
			)
			continue

		valid_ids.append(id)

	return valid_ids


func _occupied_slots() -> Array[Slot]:
	var result: Array[Slot] = []

	for slot in grid.slots:
		if slot.get_slot_item() != null:
			result.append(slot)

	return result


func _removable_slots() -> Array[Slot]:
	var result: Array[Slot] = []

	for slot in grid.slots:
		var item := slot.get_slot_item()

		if item == null:
			continue

		if item.get_item_bloqueado():
			continue

		if item.get_item_bloqueado_completo():
			continue

		result.append(slot)

	return result


func _non_generator_removable_slots() -> Array[Slot]:
	var result: Array[Slot] = []

	for slot in _removable_slots():
		var item := slot.get_slot_item()

		if item == null:
			continue

		if item.is_item_generator() or item is LimitedGenerator:
			continue

		result.append(slot)

	return result


func _generator_slots() -> Array[Slot]:
	var result: Array[Slot] = []

	for slot in grid.slots:
		var item := slot.get_slot_item()

		if item == null:
			continue

		if item.is_item_generator() or item is LimitedGenerator:
			result.append(slot)

	return result


func _random_slot(source: Array[Slot]) -> Slot:
	if source.is_empty():
		return null

	return source[
		rng.randi_range(0, source.size() - 1)
	]

extends Node
class_name StressTest

@export var grid : Grid

var items_ids = ["item_a", "item_b", "item_c", "item_generator", "item_limited"]

func _ready():
	# Lanzar pruebas en orden
	run_mass_addition(300)
	run_mass_merges(150)
	run_generators(50)
	run_inventory_moves(100)

	print("Pruebas de estrés completadas!!!!")

# --- PRUEBA 1: Carga masiva ---
func run_mass_addition(count: int):
	print("Añadiendo %s ítems..." % count)
	for i in range(count):
		var id = items_ids[randi() % items_ids.size()]
		grid.stack_add_item(id)

# --- PRUEBA 2: Merges automáticos ---
func run_mass_merges(count: int):
	print("Ejecutando %s merges automáticos..." % count)
	var merges_done = 0
	while merges_done < count:
		var from_idx = randi() % grid.slots.size()
		var to_idx = (from_idx + 1) % grid.slots.size()
		var from_slot = grid.slots[from_idx]
		var to_slot = grid.slots[to_idx]
		if from_slot.get_slot_item() != null and to_slot.get_slot_item() != null:
			grid._on_item_drop(from_slot, to_slot)
			merges_done += 1

# --- PRUEBA 3: Generadores intensivos ---
func run_generators(count: int):
	print("Activando %s generadores..." % count)
	var activations = 0
	while activations < count:
		for slot in grid.slots:
			var item = slot.get_slot_item()
			if item != null and (item.is_item_generator() or item is LimitedGenerator):
				grid.add_item_to_grid(item, slot, false, true)
				activations += 1
				if activations >= count:
					return

# --- PRUEBA 4: Movimientos al inventario ---
func run_inventory_moves(count: int):
	print("Moviendo %s ítems al inventario..." % count)
	var moves = 0
	while moves < count:
		var idx = randi() % grid.slots.size()
		var slot = grid.slots[idx]
		var item = slot.get_slot_item()
		if item != null:
			grid.add_item_to_inventory(item)
			moves += 1

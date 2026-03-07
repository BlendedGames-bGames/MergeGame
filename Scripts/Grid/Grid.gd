extends PanelContainer
class_name Grid

# Señales
signal grid_updated
signal item_selected(item: ItemBase, slot: Slot) # señal para el item seleccionado enviarlo a UIBarInfoItem
signal item_to_inventory(item: ItemBase)

# Variables de editor
@export var tipo : String = "main" # 6x9

# Otras variables
var ancho : int 
var largo : int
var gridItems : GridItems # contenedor para la lista de items lógico asociado, contiene gridItems y limite

# Referencias a otros nodos
@export var gridContainer : GridContainer # contenedor de Slot's

func _ready() -> void: # se ejecuta cuando se instancia la escena
	_init_grid(tipo)
	
'''Método para inicializar una Grid según su tipo'''
func _init_grid(tipo : String) -> void:
	
	# traer información lógica
	gridItems = Managergrids.get_grid(tipo)
	var dims = Managergrids.get_dimensions(tipo)
	ancho = dims.ancho
	largo = dims.largo
		
	# conectar señales a slots de UI
	for slot in gridContainer.get_children():
		if slot is Slot:
			slot.item_add_generator.connect(add_item_to_grid)
			slot.item_clicked.connect(_on_slot_item_clicked)
			slot.item_drop.connect(_on_item_drop)
			slot.item_to_inventory.connect(add_item_to_inventory)
	
	# Crear el array
	var area : int = ancho * largo
	if gridItems.gridItems.size() == 0:
		gridItems.create_items_array(area)
		print("_init_grid: listo conexión grid container con slots de dimensiones: " + str(ancho) + "x" + str(largo));
	
	sync_grid_ui()
	
'''Método para actualizar según índice'''
func update_slot_ui(index: int) -> void:
	var slot = gridContainer.get_child(index)
	var item = gridItems.gridItems[index]
	
	if item != null:
		slot.assign_slot(item)
		if item.bloqueado:
			slot.assign_slot_bloqueo()
		else:
			slot.empty_slot_bloqueo()
	else:
		slot.empty_slot()
		
	emit_signal("grid_updated")
	
'''Método para sincronizar datos de todos los slots'''
func sync_grid_ui():
	var slots = gridContainer.get_children()
	
	for i in range(slots.size()):
		var slot = slots[i]
		var item = gridItems.gridItems[i]
		
		if item != null:
			slot.assign_slot(item)
			
			if item.bloqueado:
				slot.assign_slot_bloqueo()
			else:
				slot.empty_slot_bloqueo()
		else:
			slot.empty_slot()
			
	emit_signal("grid_updated")
	
'''Método para obtener el slot vacio'''
func _get_empty_slot_index() -> int:
	return gridItems.get_empty_index()
	
'''Método para añadir un item'''
func add_item_to_grid(item: ItemBase, slot: Slot, bloqueo: bool, is_generated : bool) -> void:
	
	if gridItems.is_full():
		print("Grid lleno")
		return
		
	# inicializar si es generador
	if item is ItemGenerator and not is_generated:
		item.initialize_runtime()
	
	# Si es un item agregado de un generador
	if item is ItemGenerator and is_generated:
		var new_item = item.generate_item()
		
		if new_item != null:
			Manageruser.subtract_energy(1)
			item = new_item
			
			# inicializar si es item generado es generador XD
			if item is ItemGenerator and not is_generated:
				item.initialize_runtime()
				
		else:
			return
	
	var slot_index = -1
	
	# Si no se especifica slot, buscar vacío
	if slot == null:
		slot_index = _get_empty_slot_index()
		
	else: # en caso contrario se añade en la posición especifica, en caso de que esa posición no tenga datos
		slot_index = slot.get_index()
		
	if slot_index == -1:
		return
	
	gridItems.add_item(item, slot_index)
	item.slot_index = slot_index
	item.bloqueado = bloqueo
	update_slot_ui(slot_index)
	Managergrids.request_save()
	
	
'''Método que maneja la mécanica de merge'''
func _on_item_drop(from_slot: Slot, to_slot: Slot) -> void:
	var from_idx = from_slot.get_index()
	var to_idx = to_slot.get_index()

	var from_item = from_slot.slot_item
	var to_item = to_slot.slot_item
	
	# Si arrastre algo vació
	if from_item == null:
		return
		
	# Caso 1: destino vacío
	if to_item == null:
		print("CASO 1")
		gridItems.gridItems[to_idx] = from_item
		gridItems.gridItems[from_idx] = null
		from_item.slot_index = to_idx

		update_slot_ui(from_idx)
		update_slot_ui(to_idx)
		Managergrids.request_save()
		return

	# Caso 2: fusión
	if Systemfusion.is_fusion(from_item, to_item):
		print("CASO 2")
		var new_item = Systemfusion.get_fusion_result(from_item.tipo, from_item.nivel)
		
		if new_item == null:
			return
		
		gridItems.gridItems[from_idx] = null
		gridItems.gridItems[to_idx] = new_item
		new_item.slot_index = to_idx
		
		update_slot_ui(from_idx)
		update_slot_ui(to_idx)
		Managergrids.request_save()
		
		return
		
	# Si hay un bloqueo en el destino no deberían de intercambiarse
	if to_slot.bloqueo_item.texture != null:
		print("HAY BLOQUEO")
		return
		
	# Caso 3: intercambio
	print("CASO 3")
	gridItems.gridItems[from_idx] = to_item
	gridItems.gridItems[to_idx] = from_item

	from_item.slot_index = to_idx
	to_item.slot_index = from_idx

	update_slot_ui(from_idx)
	update_slot_ui(to_idx)
	Managergrids.request_save()
	
'''Método para enviar item a inventario'''
func add_item_to_inventory(item: ItemBase) -> void:
	delete_item_to_grid(item.slot_index)
	emit_signal("item_to_inventory", item)
	Managergrids.request_save()
		
'''Método para eliminar un item''' # tengo que ver la lógica cuando el item es un generador
func delete_item_to_grid(slot_index: int) -> void:
	gridItems.delete_item(slot_index)
	update_slot_ui(slot_index)
	Managergrids.request_save()
		
'''Método para enviar la información del item a UIBarInfoItem'''	
func _on_slot_item_clicked(item: ItemBase, slot: Slot) -> void:
	if item is ItemBase:
		emit_signal("item_selected", item, slot)
	else:
		emit_signal("item_selected", null, null)
		

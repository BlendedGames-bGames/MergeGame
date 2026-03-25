extends PanelContainer
class_name Grid

# Señales
signal grid_updated
signal item_selected(item: ItemBase, slot: Slot) # señal para el item seleccionado enviarlo a UIBarInfoItem
signal item_to_inventory(item: ItemBase)

# Otras variables
var ancho : int 
var largo : int
var gridItems : GridItems # contenedor para la lista de items
var slots: Array[Slot] = []
var selected_slot: Slot = null

@export var tipo: ManagerGrids.GridType = ManagerGrids.GridType.MAIN # 6x9

# Referencias a otros nodos
@export var gridContainer : GridContainer # contenedor de Slot's


func _ready() -> void: # se ejecuta cuando se instancia la escena
	for child in gridContainer.get_children():
		if child is Slot:
			slots.append(child)
	_init_grid()
	
'''Método para inicializar una Grid según su tipo'''
func _init_grid() -> void:
	
	# traer información lógica
	gridItems = Managergrids.get_grid(tipo)
	var dims = Managergrids.get_dimensions(tipo)
	ancho = dims.ancho
	largo = dims.largo
		
	# conectar señales a slots de UI
	for slot in slots:
		if slot is Slot:
			slot.item_add_generator.connect(add_item_to_grid)
			slot.item_clicked.connect(_on_slot_item_clicked)
			slot.item_drop.connect(_on_item_drop)
			slot.item_to_inventory.connect(add_item_to_inventory)
	
	# Crear el array
	var area : int = ancho * largo
	if gridItems.gridItems.size() == 0:
		gridItems.create_items_array(area)
	
	_sync_ui()
	
	
'''Método para actualizar según índice'''
func update_slot_ui(index: int) -> void:
	var slot = slots[index]
	var item = gridItems.get_item_by_index(index)
	if item != null:
		slot.assign_slot(item)
		if item.bloqueado:
			slot.assign_slot_bloqueo()
		else:
			slot.empty_slot_bloqueo()
	else:
		slot.empty_slot()
	
'''Método para sincronizar datos de todos los slots'''
func _sync_ui():
	for i in range(slots.size()):
		var item = gridItems.get_item_by_index(i)
		var slot = slots[i]
		
		update_slot_ui(i)
		
		if item is ItemGenerator:
			item.update_state_from_time()
	
'''Método para obtener slot vacio'''
func _get_empty_slot_index() -> int:
	return gridItems.get_empty_index()
	
'''Método para añadir un item'''
func add_item_to_grid(item: ItemBase, slot: Slot, bloqueo: bool, is_generated: bool) -> void:

	if gridItems.is_full():
		return
		
	# Si es un generador y se quiere generar, debe estar seleccionado
	if item is ItemGenerator and is_generated:
		if selected_slot == null:
			return
		
		# Validar que el slot seleccionado corresponde al item
		if selected_slot != slot:
			return
			
		if not item.can_generate():
			return
			
	item = _handle_generator(item, is_generated)
	if item == null:
		return

	var slot_index : int

	if is_generated:
		slot_index = gridItems.get_empty_index()
	else:
		slot_index = _resolve_slot(slot)
		
	if slot_index == -1:
		return

	if not gridItems.add_item(item, slot_index):
		return

	item.bloqueado = bloqueo
	update_slot_ui(slot_index)
	emit_signal("grid_updated")
	Managergrids.request_save()
	
func _handle_generator(item: ItemBase, is_generated: bool) -> ItemBase:
	if item is ItemGenerator:
		if is_generated:

			var new_item = item.generate_item()
			if new_item == null:
				return null
			
			Manageruser.subtract_energy(1)
			item = new_item
			
			if item is ItemGenerator:
				item.initialize_runtime()
		else:
			item.initialize_runtime()
			
	return item
	
func _resolve_slot(slot: Slot) -> int:
	if slot == null:
		return gridItems.get_empty_index()
	
	var idx = slot.get_index()
	if gridItems.get_item_by_index(idx) == null:
		return idx
		
	return -1
	
	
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
		print("CASO VACIO")
		
		gridItems.delete_item(from_idx)
		gridItems.add_item(from_item, to_idx)
		from_item.slot_index = to_idx
		
		update_slot_ui(from_idx)
		update_slot_ui(to_idx)
		Managergrids.request_save()
		return
		
	# Caso 2: fusión
	var result = Systemfusion.is_fusion(from_item, to_item)

	if result.size() > 0: # Tiene un resultado de la fusión
		if result["type"] == "power":
			print("CASO FUSION / POWER UP")
			var items = result["items"]

			# eliminar originales
			gridItems.gridItems[from_idx] = null
			gridItems.gridItems[to_idx] = null

			update_slot_ui(from_idx)
			update_slot_ui(to_idx)
			
			# hacer que el primer item de items esté en la posición de to_idx
			add_item_to_grid(items[0], to_slot, false, false)

			# agregar los demás resultados
			for i in range(1, items.size()):
				add_item_to_grid(items[i], null, false, false)

			emit_signal("grid_updated")
			Managergrids.request_save()
			return
			
		elif result["type"] == "fusion":
			print("CASO FUSION")
			var new_item = result["items"][0]
			
			gridItems.gridItems[from_idx] = null  # REVISAR
			gridItems.gridItems[to_idx] = new_item
			new_item.slot_index = to_idx
			
			update_slot_ui(from_idx)
			update_slot_ui(to_idx)
			emit_signal("grid_updated")
			Managergrids.request_save()
			return
		
	# Si hay un bloqueo en el destino no deberían de intercambiarse
	if to_slot.bloqueo_item.texture != null:
		print("HAY BLOQUEO")
		return
		
	# Caso 3: intercambio
	print("CASO INTERCAMBIO")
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
		
'''Método para eliminar un item''' 
func delete_item_to_grid(slot_index: int) -> void:
	if gridContainer.get_child(slot_index).slot_item is ItemGenerator: # no se puede eliminar item generador
		return
	else:
		gridItems.delete_item(slot_index)
		update_slot_ui(slot_index)
	
	emit_signal("grid_updated")
	Managergrids.request_save()
	
'''Método para eliminar una lista de items'''
func delete_items_to_grid(items : Array):
	for item in items:
		var it = gridItems.get_item_by_id(item.item_id)
		if it != null:
			delete_item_to_grid(it.slot_index)
		
		
'''Método que recibe un click de un item, la información del item se envia a UIBarInfoItem'''	
func _on_slot_item_clicked(item: ItemBase, slot: Slot) -> void:
	# Caso: ya estaba seleccionado y se vuelve a hacer click
	if selected_slot == slot and item is ItemGenerator:
		# intentar generar directamente
		add_item_to_grid(item, slot, false, true)
		return
		
	# Caso normal: cambiar selección, se limpia referencia anterior para colocar la nueva
	if selected_slot != null:
		selected_slot.set_selected(false)
	
	selected_slot = slot
	selected_slot.set_selected(true)
	
	# emitir señal con el item
	if item != null:
		emit_signal("item_selected", item, slot)
	else:
		emit_signal("item_selected", null, null)
		

extends PanelContainer
class_name Grid

# Señales
signal grid_updated # para avisar a TaskView que revise los items de la grills
signal item_selected(item: ItemBase, slot: Slot) # señal para el item seleccionado enviarlo a UIBarInfoItem
signal item_to_inventory(item: ItemBase) # señal para enviar el item al inventario
signal stack_complete(bandera :bool) # verdadero si se logro, falso si no
signal update_icon_stack()

# Otras variables
var ancho : int 
var largo : int
var gridItems : GridItems # contenedor para la lista de items
var slots: Array[Slot] = []
var selected_slot: Slot = null # slot seleccionado
var tipo: ManagerGrids.GridType # tipo de grilla MAIN o INVENTORY

# Referencias a otros nodos
@export var gridContainer : GridContainer # contenedor de Slot's de UI

func _ready() -> void: 
	for child in gridContainer.get_children():
		if child is Slot:
			slots.append(child)
	_init_grid()
	
'''Método para inicializar una Grid según su tipo'''
func _init_grid() -> void:
	
	var dims = Managergrids.get_dimensions(tipo)
	ancho = dims.ancho
	largo = dims.largo
		
	# conectar señales
	for slot in slots:
		if slot is Slot:
			slot.item_add_generator.connect(add_item_to_grid)
			slot.item_clicked.connect(_on_slot_item_clicked)
			slot.item_drop.connect(_on_item_drop)
			slot.item_to_inventory.connect(add_item_to_inventory)
	
	# Asegurar estructura mínima
	if gridItems != null:
		var area = ancho * largo
		
		if gridItems.gridItems.size() == 0:
			gridItems.create_items_array(area)
	
'''Método que asigna una lista de items'''
func set_grid_items(data: GridItems):
	gridItems = data
	
'''Método que asigna un tipo a la grilla'''
func set_tipo_grid(data : ManagerGrids.GridType):
	tipo = data
	
'''Método para actualizar slot's de UI según índice'''
func _update_slot_ui(index: int) -> void:
	if index < 0 or index >= slots.size():
		print("Índice fuera de rango: %s" % index)
		return
	
	var slot = slots[index]
	var item = gridItems.get_item_by_index(index)
	if item != null:
		slot.set_slot(item)
		
		if item.get_item_bloqueado(): # si esta bloqueado
			slot.set_slot_bloqueo()
		else:
			slot.empty_slot_bloqueo()
	else:
		slot.empty_slot()
	
'''Método para sincronizar datos de todos los slots'''
func sync_ui():
	for i in range(slots.size()):
		var item = gridItems.get_item_by_index(i)
		var slot = slots[i]
		
		_update_slot_ui(i)
		
		if item is ItemGenerator: # a los generadores se ve su tiempo
			item.update_state_from_time()
	
'''Método para obtener slot vacio'''
func _get_empty_slot_index() -> int:
	return gridItems.get_empty_index()
	
'''Método para obtener un item según su ID'''
func get_item_to_grid(id : String):
	return gridItems.get_item_by_id(id)
	
func stack_add_item(id_item : String):
	if gridItems.is_full():
		emit_signal("stack_complete", false)
		return
	
	var item = Managergrids.get_item_from_config(id_item)
	add_item_to_grid(item, null, false, false)
	print("Se coloco en la grilla")
	emit_signal("stack_complete", true)
	
	
'''Método para añadir un item'''
func add_item_to_grid(item: ItemBase, slot: Slot, bloqueo: bool, is_generated: bool) -> void:

	# Si se está lleno se envie el item al stack
	if gridItems.is_full():
		
		if not is_generated:  # son cosas que pongo al stack a proposito, no de cosas generadas
			Managerstack.add_item_stack(item.get_item_id())
			emit_signal("update_icon_stack")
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

	item.set_item_bloqueado(bloqueo)
	_update_slot_ui(slot_index)
	emit_signal("grid_updated")
	Managergrids.request_save()
	
'''Método que maneja la lógica de los items generados por generadores'''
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
	
'''Mpetodo que busca el indice para colocar el item'''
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

	var from_item = from_slot.get_slot_item()
	var to_item = to_slot.get_slot_item()
	
	# Si arrastre algo vació
	if from_item == null:
		return
		
	# Caso 1: destino vacío
	if to_item == null:
		print("CASO VACIO")
		
		gridItems.delete_item(from_idx)
		gridItems.add_item(from_item, to_idx)
		
		_update_slot_ui(from_idx)
		_update_slot_ui(to_idx)
		Managergrids.request_save()
		return
		
	# Caso 2: fusión
	var result = Systemfusion.is_fusion(from_item, to_item)

	if result.size() > 0: # Tiene un resultado de la fusión
		if result["type"] == "power":
			print("CASO FUSION / POWER UP")
			var items = result["items"]

			# eliminar originales
			gridItems.delete_item(from_idx)
			gridItems.delete_item(to_idx)
			
			_update_slot_ui(from_idx)
			_update_slot_ui(to_idx)
			
			# hacer que el primer item de items esté en la posición de to_idx
			add_item_to_grid(items[0], to_slot, false, false)

			# agregar los demás resultados en la grilla
			for i in range(1, items.size()):
				add_item_to_grid(items[i], null, false, false)

			emit_signal("grid_updated")
			Managergrids.request_save()
			return
			
		elif result["type"] == "fusion":
			print("CASO FUSION")
			var new_item = result["items"][0]
			
			gridItems.delete_item(from_idx)		
			gridItems.delete_item(to_idx)	
			gridItems.add_item(new_item, to_idx)
			
			_update_slot_ui(from_idx)
			_update_slot_ui(to_idx)
			emit_signal("grid_updated")
			Managergrids.request_save()
			return
		
	# Si hay un bloqueo en el destino no deberían de intercambiarse
	if to_slot.get_slot_bloqueo() != null:
		print("HAY BLOQUEO")
		return
		
	# Caso 3: intercambio
	print("CASO INTERCAMBIO")
	gridItems.set_item_array(from_idx, to_item)
	gridItems.set_item_array(to_idx, from_item)
	
	_update_slot_ui(from_idx)
	_update_slot_ui(to_idx)
	Managergrids.request_save()
	
'''Método para enviar item a inventario'''
func add_item_to_inventory(item: ItemBase) -> void:
	
	delete_item_to_grid(item.get_item_slot_index()) #no funciona en power ups
	emit_signal("item_to_inventory", item)
	Managergrids.request_save()
		
'''Método para eliminar un item''' 
func delete_item_to_grid(slot_index: int) -> void:
	if slots[slot_index].get_slot_item().is_item_generator(): # no se puede eliminar item generador
		return
	else:
		gridItems.delete_item(slot_index)
		_update_slot_ui(slot_index)
	
	emit_signal("grid_updated")
	Managergrids.request_save()
		
		
'''Método que recibe un click de un item, la información del item se envia a UIBarInfoItem'''	
func _on_slot_item_clicked(item: ItemBase, slot: Slot) -> void:
	# Caso: ya estaba seleccionado y se vuelve a hacer click
	if selected_slot == slot and item.is_item_generator():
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
		

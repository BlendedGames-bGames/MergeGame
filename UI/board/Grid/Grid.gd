extends PanelContainer
class_name Grid

# Señales
signal grid_updated # para avisar a TaskView que revise los items de la grills
signal item_selected(item: ItemBase, slot: Slot) # señal para el item seleccionado enviarlo a UIBarInfoItem
signal item_to_inventory(item: ItemBase) # señal para enviar el item al inventario
signal stack_complete(bandera :bool) # verdadero si se logro, falso si no

# Otras variables
var gridItems : GridItems # contenedor para la lista de items
var slots: Array[Slot] = []
var selected_slot: Slot = null # slot seleccionado
var tipo: ManagerGrids.GridType # tipo de grilla MAIN o INVENTORY
var gridLogic := GridLogic.new()

# Referencias a otros nodos
@export var gridContainer : GridContainer # contenedor de Slot's de UI
@onready var label_aviso: Label = %LabelAviso

var inventory_button: Control

func _ready() -> void: 
	for child in gridContainer.get_children():
		if child is Slot:
			slots.append(child)
	_init_grid()
	
'''Método para inicializar una Grid según su tipo'''
func _init_grid() -> void:
	# conectar señales
	for slot in slots:
		slot.item_clicked.connect(_on_slot_item_clicked)
		slot.item_drop_attempt.connect(on_item_drop_attempt)
		slot.add_to_group("ui_slots")
	
	# Asegurar estructura mínima en caso de fallo
	if gridItems != null:
		var dims = ManagerGrids.get_dimensions(tipo)
		var area = dims.ancho * dims.largo
		if gridItems.gridItems.size() == 0:
			gridItems.create_items_array(area)
	
func set_inventory_button(node: Control):
	inventory_button = node
	
func set_grid_items(data: GridItems):
	gridItems = data
	
func set_tipo_grid(data: ManagerGrids.GridType):
	tipo = data
	
'''Método para actualizar slot's de UI según índice'''
func _update_slot_ui(index: int) -> void:
	if index < 0 or index >= slots.size():
		print("Índice fuera de rango: %s" % index)
		return
	var slot = slots[index]
	var item = gridItems.get_item_by_index(index)
	# limpiar
	slot.crown_overlay.visible = false
	slot.empty_slot()
	slot.empty_slot_bloqueo()
	slot.empty_slot_bloqueo_completo()
	slot.glow_overlay.visible = false
	
	if item != null:
		slot.set_slot(item)
		# bloqueo parcial
		if item.get_item_bloqueado():
			slot.set_slot_bloqueo()
		# bloqueo completo
		if item.get_item_bloqueado_completo():
			slot.set_slot_bloqueo_completo()
			
		# corona
		if not item.get_item_is_fusion(): # se alcanzó máximo
			slot.crown_overlay.visible = true
		else:
			slot.crown_overlay.visible = false
	
'''Método para sincronizar UI y guardar'''
func _commit(indices: Array):
	for i in indices:
		if typeof(i) == TYPE_INT:
			_update_slot_ui(i)
		elif i is Slot:
			_update_slot_ui(i.get_index())

	emit_signal("grid_updated")
	ManagerGrids.request_save()
	
'''Método para sincronizar datos de todos los slots al comenzar'''
func sync_ui() -> void:
	_commit(slots)
	_sync_generators()
	
'''Actualiza estado de los generadores según tiempo'''
func _sync_generators() -> void:
	for i in range(slots.size()):
		var item = gridItems.get_item_by_index(i)
		if item != null and item.is_item_generator(): # a los generadores se ve su tiempo
			item.update_state_from_time()
	
'''Método para obtener slot vacio'''
func _get_empty_slot_index() -> int:
	return gridItems.get_empty_index()
	
'''Método para obtener un item según su ID'''
func get_item_to_grid(id : String):
	return gridItems.get_item_by_id(id)
	
'''Método para enviar un item de la pila stack a grid'''
func stack_add_item(id_item : String):
	if gridItems.is_full():
		_show_grid_full_message()
		emit_signal("stack_complete", false)
		return
	
	var item = ManagerGrids.get_item_from_config(id_item)
	add_item_to_grid(item, null, false, false)
	emit_signal("stack_complete", true)
	
'''Método que recibe la señal de slot. Identifica en donde termino el arrastre'''
func on_item_drop_attempt(from_slot: Slot, mouse_pos: Vector2) -> void:
	# Si termino en un inventario se envia el item allá
	if _is_mouse_over_inventory(mouse_pos):
		var item = from_slot.get_slot_item()
		add_item_to_inventory(item)
		return
	
	var target_slot := _get_slot_under_mouse(mouse_pos)
	if target_slot == null or target_slot == from_slot:
		return
		
	_on_item_drop(from_slot, target_slot)
	
'''Método que verifica cual fue el slot destino del arrastre'''
func _get_slot_under_mouse(mouse_pos: Vector2) -> Slot:
	for i in range(slots.size()):
		var rect = slots[i].get_global_rect()
		if rect.has_point(mouse_pos):
			return slots[i]
	return null
	
'''Método que verifica si se envio algo al inventario'''
func _is_mouse_over_inventory(mouse_pos: Vector2) -> bool:
	if inventory_button == null:
		return false
		
	return inventory_button.get_global_rect().has_point(mouse_pos)

'''Método para enviar item a inventario'''
func add_item_to_inventory(item: ItemBase) -> void:
	delete_item_to_grid(item.get_item_slot_index()) 
	emit_signal("item_to_inventory", item)
	ManagerGrids.request_save()
		
'''Método para eliminar un item de la grilla''' 
func delete_item_to_grid(slot_index: int) -> void:
	gridItems.delete_item(slot_index)
	_commit([slot_index]) # como la posición ya es null cuando se actualiza se quita el icono

'''Método que maneja la mécanica de merge'''
func _on_item_drop(from_slot: Slot, to_slot: Slot) -> void:

	var from_idx = from_slot.get_index()
	var to_idx = to_slot.get_index()

	var from_item = from_slot.get_slot_item()
	var to_item = to_slot.get_slot_item()

	var action = gridLogic.resolve_drop(
		from_item,
		to_item,
		to_slot.get_slot_bloqueo() != null,             # bloqueo parcial
		to_slot.get_slot_bloqueo_completo() != null # bloqueo completo
	)

	match action["type"]:
		"none":
			return
			
		"move":
			#print("CASO VACIO")
			gridItems.delete_item(from_idx)
			gridItems.add_item(from_item, to_idx)
			_commit([from_idx, to_idx])
			to_slot.on_slot_clicked()
			
		"fusion":
			var new_item = action["items"][0]

			# Vaciar primero el slot de inicio
			gridItems.delete_item(from_idx)
			_commit([from_idx])

			# Desaparecer (fade-out)
			var tween = to_slot.create_tween()
			tween.set_trans(Tween.TRANS_SINE)
			tween.set_ease(Tween.EASE_IN)

			tween.tween_property(
				to_slot.icono_item,
				"modulate",
				Color(1, 1, 1, 0),
				0.18 
			)

			await tween.finished

			# Cambiar el ítem en el destino
			gridItems.delete_item(to_idx)
			gridItems.add_item(new_item, to_idx)
			_commit([to_idx])
			to_slot.set_slot(new_item)

			# Aparecer (fade-in)
			var tween2 = to_slot.create_tween()
			tween2.set_trans(Tween.TRANS_SINE)
			tween2.set_ease(Tween.EASE_OUT)

			tween2.tween_property(
				to_slot.icono_item,
				"modulate",
				Color(1,1,1,1),
				0.15   # un poco más largo para que se note la entrada
			)

			await tween2.finished

			# Desbloquear vecinos si corresponde
			var update = gridItems.desbloquear_bloqueos_completos(to_idx)
			if not update.is_empty():
				_commit(update)
			to_slot.on_slot_clicked()

			# Inicializar si es generador
			if new_item != null and new_item.is_item_generator():
				new_item.initialize_runtime()

			ManagerAudio.play_sfx(preload("res://assets/sound/sfx/floraphonic-marimba-bloop-3-188151.ogg"))
			
			
		"power":
			#print("CASO POWER")
			var items = action["items"]
			gridItems.delete_item(from_idx)
			gridItems.delete_item(to_idx)
			_commit([from_idx, to_idx])
			add_item_to_grid(items[0], to_slot, false, false) # el primer item va en el slot de destino
			to_slot.on_slot_clicked()
			for i in range(1, items.size()):
				add_item_to_grid(items[i], null, false, false) 
			emit_signal("grid_updated")
			ManagerGrids.request_save()
			
		"blocked":
			#print("HAY BLOQUEO")
			return
			
		"swap":
			#print("CASO INTERCAMBIO")
			gridItems.set_item_array(from_idx, to_item)
			gridItems.set_item_array(to_idx, from_item)
			_commit([from_idx, to_idx])
			to_slot.on_slot_clicked()
	
'''Método para añadir un item'''
func add_item_to_grid(item: ItemBase, slot: Slot, bloqueo: bool, is_generated: bool) -> void:
	if gridItems.is_full():
		_show_grid_full_message()
		
	if gridItems.is_full() and not is_generated:
		ManagerStack.add_item_stack(item.get_item_id()) # el item es de stack
		ManagerStack.emit_signal("update_icon_stack")
		return
		
	# Validaciones de generador
	if not _can_generate(item, slot, is_generated):
		return
		
	# Procesar generador (puede cambiar el item)
	item = _handle_generator(item, is_generated)
	if item == null:
		return
		
	# Resolver slot
	var slot_index := _resolve_slot(slot, is_generated, item)
	if slot_index == -1:
		return
		
	if not gridItems.add_item(item, slot_index):
		return
		
	item.set_item_bloqueado(bloqueo)
	_commit([slot_index])
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/floraphonic-multi-pop-2-188167.ogg"))
	
func _can_generate(item: ItemBase, slot: Slot, is_generated: bool) -> bool:
	if not (item.is_item_generator() and is_generated): return true
	if selected_slot == null: return false
	if selected_slot != slot: return false
	if not item.can_generate(): return false
	return true
	
'''Método que maneja la lógica de los items generados por generadores'''
func _handle_generator(item: ItemBase, is_generated: bool) -> ItemBase:
	if not (item.is_item_generator() or item is LimitedGenerator):
		return item

	if is_generated and gridItems.is_full() != true:
		var new_item = item.generate_item()
		if new_item == null:
			return null

		if item is LimitedGenerator:
			# Caso: ya no puede generar más → reemplazar en el mismo slot
			if not item.can_generate():
				var idx = item.get_item_slot_index()
				delete_item_to_grid(idx)
				gridItems.add_item(new_item, idx)
				Manageruser.subtract_energy(1)
				Manageruser.save_global()
				if new_item is ItemGenerator or new_item is LimitedGenerator:
					new_item.initialize_runtime()
				return new_item

		# Caso normal: generador o LimitedGenerator con usos restantes
		Manageruser.subtract_energy(1)
		Manageruser.save_global()
		item = new_item

	# inicialización SIEMPRE que sea un tipo de generator
	if item is ItemGenerator or item is LimitedGenerator:
		item.initialize_runtime()

	return item
	
'''Mpetodo que busca el indice para colocar el item'''
func _resolve_slot(slot: Slot, is_generated: bool, item: ItemBase) -> int:
	if slot == null:
		return gridItems.get_empty_index()

	# Caso: ítem generado por LimitedGenerator en su último uso
	if is_generated and item is LimitedGenerator and not item.can_generate():
		return slot.get_index()

	# Caso general: ítem generado por cualquier generador
	if is_generated:
		return gridItems.get_empty_index()

	# Caso normal: mantener índice si está libre
	var idx = slot.get_index()
	return idx if gridItems.get_item_by_index(idx) == null else -1

	
'''Método que recibe un click de un item, la información del item se envia a UIBarInfoItem'''	
func _on_slot_item_clicked(item: ItemBase, slot: Slot) -> void:
	# Caso: ya estaba seleccionado y se vuelve a hacer click
	if selected_slot == slot:
		# Generadores (normal o limitado)
		if item.is_item_generator() or item is LimitedGenerator:
			add_item_to_grid(item, slot, false, true)

			# Revisar qué quedó en el slot después de generar
			if slot.is_slot_empty():
				print("Generador se vacio")
				# El generador desapareció y no hay nada en su lugar
				slot.set_selected(false)
				selected_slot = null
				emit_signal("item_selected", null, null)
			else:
				# El generador fue reemplazado por otro ítem
				print("Generador se reemplazo")
				selected_slot = slot
				selected_slot.set_selected(true)
				emit_signal("item_selected", slot.slot_item, slot)
			
			return

		# Objetos de energía (caso particular)
		if item != null and item.get_item_tipo() == "energy":
			print("Cayo un objeto energy!")
			Manageruser.add_energy(item.precio, true)
			ManagerAudio.play_sfx(preload("res://assets/sound/sfx/latent-rick-achievement-badge-pop-sound-2-547865.ogg"))
			Manageruser.save_global()
			delete_item_to_grid(item.slot_index)

			# limpiar selección porque el ítem se consumió
			slot.set_selected(false)
			selected_slot = null
			emit_signal("item_selected", null, null)
			return

	else:
		# Caso normal: cambiar selección
		if selected_slot != null:
			selected_slot.set_selected(false)

		selected_slot = slot
		selected_slot.set_selected(true)
		selected_slot.play_select_feedback()

	# Emitir señal con el estado real del slot
	if not slot.is_slot_empty():
		emit_signal("item_selected", slot.slot_item, slot)
	else:
		emit_signal("item_selected", null, null)

		
func _show_grid_full_message():
	label_aviso.text = "¡La grilla está llena!"
	label_aviso.visible = true
	label_aviso.modulate.a = 1.0
	label_aviso.position.y = 200  # posición inicial
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	# Animación de salto hacia arriba
	tween.tween_property(label_aviso, "position:y", 160, 0.4)
	# Espera un poco arriba
	tween.tween_interval(0.8)
	# Fade out mientras baja un poco
	tween.tween_property(label_aviso, "modulate:a", 0.0, 0.6)
	tween.tween_property(label_aviso, "position:y", 180, 0.6)
	tween.finished.connect(func():
		label_aviso.visible = false
	)

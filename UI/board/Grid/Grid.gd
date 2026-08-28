extends PanelContainer
class_name Grid

# Señales
signal grid_updated # para avisar a TaskView que revise los items de la grills
signal item_selected(item: ItemBase, slot: Slot) # señal para el item seleccionado enviarlo a UIBarInfoItem
signal item_to_inventory(item: ItemBase) # señal para enviar el item al inventario
signal stack_complete(bandera :bool) # verdadero si se logro, falso si no
signal item_about_to_be_deleted(slot_index: int)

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
		if gridItems.get_griditems().is_empty():
			gridItems.create_items_array(area)
	
func set_inventory_button(node: Control):
	inventory_button = node
	
func set_grid_items(data: GridItems):
	gridItems = data
	
func set_tipo_grid(data: ManagerGrids.GridType):
	tipo = data
	
'''Método para actualizar slots de UI según índice'''
func _update_slot_ui(index: int) -> void:
	if index < 0 or index >= slots.size():
		print("Índice fuera de rango: %s" % index)
		return

	var slot: Slot = slots[index]
	var item: ItemBase = gridItems.get_item_by_index(index)

	# Limpiar completamente el estado visual anterior.
	slot.crown_overlay.visible = false

	slot.empty_slot()
	slot.empty_slot_bloqueo()
	slot.empty_slot_bloqueo_completo()

	slot.glow_overlay.visible = false
	slot.glow_overlay.texture = null

	if item == null:
		return

	# Asignar el ítem actual al slot.
	slot.set_slot(item)

	# Bloqueo parcial.
	if item.get_item_bloqueado():
		slot.set_slot_bloqueo()

	# Bloqueo completo.
	if item.get_item_bloqueado_completo():
		slot.set_slot_bloqueo_completo()

	# Mostrar corona cuando el ítem alcanzó su nivel máximo.
	slot.crown_overlay.visible = not item.get_item_is_fusion()

	# Brillo de los generadores.
	if item is LimitedGenerator:
		if not item.category_chain.is_empty():
			slot.glow_overlay.texture = preload(
				"res://assets/images/icon/glow_box.png"
			)
			slot.glow_overlay.visible = true

	elif item is ItemGenerator:
		if not item.category_chain.is_empty():
			slot.glow_overlay.texture = preload(
				"res://assets/images/icon/glow_battery.png"
			)
			slot.glow_overlay.visible = true
	
'''Método para sincronizar UI y guardar'''
func _commit(indices: Array, request_persistence: bool = true) -> void:
	for i in indices:
		if typeof(i) == TYPE_INT:
			_update_slot_ui(i)
		elif i is Slot:
			_update_slot_ui(i.get_index())
	grid_updated.emit()
	if request_persistence:
		ManagerGrids.request_save()
	
'''Método para sincronizar UI y guardar'''
func sync_ui() -> void:
	_commit(slots, false)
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
		_show_grid_full_message("¡La grilla está llena!")
		emit_signal("stack_complete", false)
		return
	
	var item = ManagerGrids.get_item_from_config(id_item)
	add_item_to_grid(item, null, false, false, false)
	emit_signal("stack_complete", true)
	
'''Método que recibe la señal de slot. Identifica en donde termino el arrastre'''
func on_item_drop_attempt(from_slot: Slot, mouse_pos: Vector2, duration_ms: int) -> void:
	# Si termino en un inventario se envia el item allá
	if _is_mouse_over_inventory(mouse_pos):
		add_item_to_inventory(from_slot)
		return
	
	var target_slot := _get_slot_under_mouse(mouse_pos)
	if target_slot == null or target_slot == from_slot:
		return
		
	_on_item_drop(from_slot, target_slot, duration_ms)
	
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
func add_item_to_inventory(from_slot: Slot) -> bool:
	var item := from_slot.get_slot_item()
	if item == null:
		return false

	var source_index := slots.find(from_slot)
	if source_index == -1:
		print("No se encontró el slot de origen")
		return false

	# Solo continuar si realmente se pudo eliminar de la grilla
	if not delete_item_to_grid(source_index):
		return false

	emit_signal("item_to_inventory", item)
	return true
		
'''Método para eliminar un ítem de la grilla'''
func delete_item_to_grid(slot_index: int) -> bool:
	# Se emite antes de eliminarlo para que el índice del ítem seleccionado todavía sea válido.
	item_about_to_be_deleted.emit(slot_index)
	_clear_selection_if_matches(slot_index)
	gridItems.delete_item(slot_index)
	# Como la posición ahora es null, se elimina su representación visual.
	_commit([slot_index])
	return true

'''Método que maneja la mecánica de merge'''
func _on_item_drop(
	from_slot: Slot,
	to_slot: Slot,
	duration_ms: int = 300
) -> Dictionary:

	if from_slot == null or to_slot == null:
		return {"type": "none"}

	var from_idx := from_slot.get_index()
	var to_idx := to_slot.get_index()
	var from_item := from_slot.get_slot_item()
	var to_item := to_slot.get_slot_item()

	if from_item == null:
		return {"type": "none"}

	# Se guardan antes de modificar la grilla.
	var from_item_id := String(from_item.get_item_id())
	var to_item_id := (
		String(to_item.get_item_id())
		if to_item != null
		else ""
	)

	# Inicio del procesamiento de la acción.
	var response_start_us := Time.get_ticks_usec()

	var action := gridLogic.resolve_drop(
		from_item,
		to_item,
		to_slot.get_slot_bloqueo() != null,
		to_slot.get_slot_bloqueo_completo() != null
	)

	var action_type := String(action.get("type", "none"))

	match action_type:
		"none":
			return {"type": "none"}

		"move":
			gridItems.delete_item(from_idx)
			gridItems.add_item(from_item, to_idx)
			_commit([from_idx, to_idx])
			to_slot.on_slot_clicked()

		"fusion":
			var new_item: ItemBase = action["items"][0]

			gridItems.delete_item(from_idx)
			_commit([from_idx])

			var tween := to_slot.create_tween()
			tween.set_trans(Tween.TRANS_SINE)
			tween.set_ease(Tween.EASE_IN)
			tween.tween_property(
				to_slot.icono_item,
				"modulate",
				Color(1, 1, 1, 0),
				0.18
			)
			await tween.finished

			gridItems.delete_item(to_idx)
			gridItems.add_item(new_item, to_idx)
			_commit([to_idx])
			to_slot.set_slot(new_item)

			var tween2 := to_slot.create_tween()
			tween2.set_trans(Tween.TRANS_SINE)
			tween2.set_ease(Tween.EASE_OUT)
			tween2.tween_property(
				to_slot.icono_item,
				"modulate",
				Color(1, 1, 1, 1),
				0.15
			)
			await tween2.finished

			var update := gridItems.desbloquear_bloqueos_completos(to_idx)
			if not update.is_empty():
				_commit(update)

			to_slot.on_slot_clicked()

			if new_item != null and _is_generator_item(new_item):
				new_item.initialize_runtime()

			ManagerAudio.play_sfx(preload(
					"res://assets/sound/sfx/floraphonic-marimba-bloop-3-188151.ogg"
				)
			)

		"power":
			var items = action["items"]
			gridItems.delete_item(from_idx)
			gridItems.delete_item(to_idx)
			_commit([from_idx, to_idx])

			add_item_to_grid(items[0], to_slot, false, false, false)
			to_slot.on_slot_clicked()

			for index in range(1, items.size()):
				add_item_to_grid(items[index], null, false, false, false)

			grid_updated.emit()
			
			ManagerAudio.play_sfx(preload(
					"res://assets/sound/sfx/floraphonic-marimba-bloop-1-188150.ogg"
				)
			)

		"blocked":
			return {"type": "blocked"}

		"swap":
			gridItems.set_item_array(from_idx, to_item)
			gridItems.set_item_array(to_idx, from_item)
			_commit([from_idx, to_idx])
			to_slot.on_slot_clicked()
			
			ManagerAudio.play_sfx(preload(
					"res://assets/sound/sfx/floraphonic-bloop-2-186531.ogg"
				)
			)

	# Solo se registran las acciones usadas en la prueba.
	if action_type in ["move", "fusion", "swap"]:
		var response_ms := (
			Time.get_ticks_usec() - response_start_us
		) / 1000.0

		ManagerBenchmark.record_grid_action(
			from_idx,
			to_idx,
			action_type,
			duration_ms,
			response_ms,
			from_item_id,
			to_item_id
		)

	return {"type": action_type}

'''Método para añadir un ítem'''
func add_item_to_grid(
	item: ItemBase,
	slot: Slot,
	bloqueo: bool,
	is_generated: bool,
	from_inventory: bool = false
) -> Dictionary:
	if item == null:
		return {"ok": false, "error": "El ítem recibido es nulo"}

	# Las generaciones tienen un flujo separado.
	if is_generated and _is_generator_item(item):

		if gridItems.is_full():
			_show_grid_full_message("¡La grilla está llena!")
			return {"ok": false, "error": "La grilla está llena"}

		return _generate_from_generator(item, slot, bloqueo, true)

	if gridItems.is_full():
		_show_grid_full_message("¡La grilla está llena!")

		if from_inventory:
			# Si venía del inventario, se devuelve.
			emit_signal("item_to_inventory", item)
		else:
			# Se mantiene el comportamiento existente para Stack.
			ManagerStack.add_item_stack(item.get_item_id())
			ManagerStack.emit_signal("update_icon_stack")

		return {"ok": false, "error": "La grilla está llena"}

	var slot_index := -1

	if slot == null:
		slot_index = gridItems.get_empty_index()
	else:
		var requested_index := slot.get_index()

		if gridItems.get_item_by_index(requested_index) == null:
			slot_index = requested_index

	if slot_index < 0:
		if from_inventory:
			emit_signal("item_to_inventory", item)

		return {"ok": false, "error": "No se encontró un slot disponible"}

	if not gridItems.add_item(item, slot_index):
		if from_inventory:
			emit_signal("item_to_inventory", item)

		return {"ok": false, "error": "GridItems rechazó el ítem"}

	item.set_item_bloqueado(bloqueo)

	# si es generador
	if _is_generator_item(item):
		item.initialize_runtime()

	_commit([slot_index])
	ManagerAudio.play_sfx(
		preload("res://assets/sound/sfx/floraphonic-multi-pop-2-188167.ogg")
	)

	return {
		"ok": true,
		"slot_index": slot_index,
		"item_id": String(item.get_item_id())
	}


func _can_generate(
	item: ItemBase,
	slot: Slot,
	require_selection: bool = true
) -> bool:

	if not _is_generator_item(item):
		print("GENERATE FAIL: no es generador")
		return false

	if slot == null:
		print("GENERATE FAIL: slot null")
		return false

	if _is_generator_slot_blocked(slot):
		print("GENERATE FAIL: slot bloqueado")
		return false

	if require_selection:
		if selected_slot == null:
			print("GENERATE FAIL: selected_slot null")
			return false

		if selected_slot != slot:
			print("GENERATE FAIL: selected_slot != slot")
			return false

	if not item.can_generate():
		print("GENERATE FAIL: item.can_generate() == false | ", item.get_item_id(),
			" instance_id=", item.get_instance_id()
		)
		return false

	if gridItems.is_full():
		print("GENERATE FAIL: GridItems dice que está llena")
		return false

	return true

# La eliminación y la inserción se realizan una sola vez.
func _generate_from_generator(
	generator: ItemBase,
	generator_slot_node: Slot,
	bloqueo: bool,
	record_action: bool
) -> Dictionary:
	if generator_slot_node == null:
		return {
			"ok": false,
			"error": "El slot del generador es nulo"
		}

	if Manageruser.get_total_energy() <= 0:
		return {
			"ok": false,
			"type": "no_energy",
			"error": "No tienes energía suficiente"
		}

	if _is_generator_slot_blocked(generator_slot_node):
		return {
			"ok": false,
			"type": "blocked",
			"error": "El generador se encuentra en un slot bloqueado"
		}

	if not _can_generate(generator, generator_slot_node, true):
		return {
			"ok": false,
			"error": "El generador no puede generar en este momento"
		}

	var generator_slot := generator_slot_node.get_index()
	var generator_item_id := String(generator.get_item_id())

	# Solo se ejecuta después de validar el bloqueo.
	var generated_item: ItemBase = generator.generate_item()

	if generated_item == null:
		return {
			"ok": false,
			"error": "El generador devolvió null"
		}

	var replaced_generator: bool = (
		generator is LimitedGenerator
		and not generator.can_generate()
	)

	var target_slot := generator_slot

	if not replaced_generator:
		target_slot = gridItems.get_empty_index()

	if target_slot < 0:
		return {
			"ok": false,
			"error": "No existe un slot destino"
		}

	if replaced_generator:
		gridItems.delete_item(generator_slot)

	if not gridItems.add_item(generated_item, target_slot):
		if replaced_generator:
			gridItems.add_item(generator, generator_slot)

		return {
			"ok": false,
			"error": "No se pudo insertar el ítem generado"
		}

	generated_item.set_item_bloqueado(bloqueo)
	_consume_generator_energy()

	if _is_generator_item(generated_item):
		generated_item.initialize_runtime()

	_commit([target_slot])

	if record_action:
		ManagerBenchmark.record_generator_action(
			generator_slot,
			generator_item_id,
			String(generated_item.get_item_id()),
			target_slot,
			replaced_generator
		)
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/floraphonic-multi-pop-2-188167.ogg"))
	return {
		"ok": true,
		"generator_slot": generator_slot,
		"generator_item_id": generator_item_id,
		"generated_item_id": String(generated_item.get_item_id()),
		"target_slot": target_slot,
		"replaced_generator": replaced_generator
	}


func _consume_generator_energy() -> void:
	Manageruser.subtract_energy(1)

	# No persiste energía ni estado global de las pruebas.
	if not ManagerBenchmark.should_skip_game_save():
		Manageruser.save_global()


func _is_generator_item(item: ItemBase) -> bool:
	if item == null:
		return false
	return item.is_item_generator() or item is LimitedGenerator

	
'''Método que recibe un click de un item, la información del item se envia a UIBarInfoItem'''	
func _on_slot_item_clicked(item: ItemBase, slot: Slot) -> void:
	# Caso: ya estaba seleccionado y se vuelve a hacer click
	if selected_slot == slot:
		# Generadores (normal o limitado)
		if item.is_item_generator() or item is LimitedGenerator:
			var result := add_item_to_grid(item, slot, false, true, false)
			
			if not result.get("ok", false):
				match String(result.get("type", "")):
					"no_energy":
						_show_grid_message("¡No tienes energía!")
					"blocked":
						_show_grid_message("¡Este generador está bloqueado!")
				return

			# Revisar qué quedó en el slot después de generar
			if slot.is_slot_empty():
				#print("Generador se vacio")
				# El generador desapareció y no hay nada en su lugar
				slot.set_selected(false)
				selected_slot = null
				emit_signal("item_selected", null, null)
			else:
				# El generador fue reemplazado por otro ítem
				#print("Generador se reemplazo")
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
			
			# eliminar ítem y limpiar selección
			delete_item_to_grid(item.slot_index)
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

	
func _clear_selection_if_matches(slot_index: int) -> void:
	if selected_slot == null:
		return

	if selected_slot != slots[slot_index]:
		return

	selected_slot.set_selected(false)
	selected_slot = null
	item_selected.emit(null, null)
		
func _show_grid_full_message(text : String):
	label_aviso.text = text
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

# ================================================================
# MÉTODOS UTILIZADOS POR ManagerBenchmark DURANTE EL REPLAY
# ================================================================
func benchmark_replay_drag(
	from_slot_index: int,
	to_slot_index: int,
	duration_ms: int
) -> Dictionary:
	if (
		from_slot_index < 0
		or from_slot_index >= slots.size()
		or to_slot_index < 0
		or to_slot_index >= slots.size()
	):
		return {"ok": false, "error": "Índice de slot fuera de rango"}

	var from_slot: Slot = slots[from_slot_index]
	var to_slot: Slot = slots[to_slot_index]

	if from_slot.is_slot_empty():
		return {"ok": false, "error": "El slot de origen está vacío"}

	# Simula el tiempo que duró el arrastre original.
	await get_tree().create_timer(
		float(max(duration_ms, 1)) / 1000.0,
		true,
		false,
		true
	).timeout

	var result := await _on_item_drop(from_slot, to_slot, duration_ms)
	var result_type := String(result.get("type", "none"))

	if result_type not in ["move", "fusion", "swap"]:
		return {
			"ok": false,
			"error": "El drop produjo una acción no reproducible: %s" % result_type,
			"result_type": result_type
		}

	return {"ok": true, "result_type": result_type}


func benchmark_replay_generate(action: Dictionary) -> Dictionary:
	var generator_slot := int(action.get("generator_slot", -1))
	var target_slot := int(action.get("target_slot", -1))
	var expected_generator_id := String(action.get("generator_item_id", ""))
	var expected_generated_id := String(action.get("generated_item_id", ""))
	var expected_replacement := bool(action.get("replaced_generator", false))

	if (
		generator_slot < 0
		or generator_slot >= slots.size()
		or target_slot < 0
		or target_slot >= slots.size()
	):
		return {"ok": false, "error": "Índice de generación fuera de rango"}

	var generator: ItemBase = gridItems.get_item_by_index(generator_slot)
	if generator == null:
		return {"ok": false, "error": "No existe generador en el slot esperado"}
	if String(generator.get_item_id()) != expected_generator_id:
		return {"ok": false, "error": "El ID del generador no coincide"}
	if not _is_generator_item(generator):
		return {"ok": false, "error": "El ítem esperado no es generador"}
	if not generator.can_generate():
		return {"ok": false, "error": "El generador todavía no puede generar"}

	if (
		not expected_replacement
		and gridItems.get_item_by_index(target_slot) != null
	):
		return {"ok": false, "error": "El slot destino grabado ya está ocupado"}

	# Mantiene usos, cooldowns y estado interno. El resultado se descarta.
	var discarded_random_item: ItemBase = generator.generate_item()
	if discarded_random_item == null:
		return {
			"ok": false,
			"error": "El generador real devolvió null durante replay"
		}

	var actual_replacement :bool= (
		generator is LimitedGenerator
		and not generator.can_generate()
	)

	if actual_replacement != expected_replacement:
		return {
			"ok": false,
			"error": "El estado de usos del LimitedGenerator no coincide con la grabación"
		}

	# Fuerza exactamente el resultado guardado en el JSON.
	var forced_item := _create_benchmark_item(expected_generated_id)
	if forced_item == null:
		return {
			"ok": false,
			"error": "No se pudo crear el ítem grabado: %s" % expected_generated_id
		}

	if expected_replacement:
		if target_slot != generator_slot:
			return {
				"ok": false,
				"error": "El reemplazo debe ocurrir en el slot del generador"
			}
		gridItems.delete_item(generator_slot)

	if not gridItems.add_item(forced_item, target_slot):
		return {"ok": false, "error": "No se pudo insertar el ítem forzado"}

	forced_item.set_item_bloqueado(false)
	_consume_generator_energy()

	if _is_generator_item(forced_item):
		forced_item.initialize_runtime()

	_commit([target_slot])

	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/floraphonic-multi-pop-2-188167.ogg"))

	return {
		"ok": true,
		"generated_item_id": String(forced_item.get_item_id()),
		"target_slot": target_slot,
		"replaced_generator": expected_replacement
	}


func _create_benchmark_item(item_id: String) -> ItemBase:
	var configured_item = ManagerGrids.get_item_from_config(item_id)
	if configured_item == null:
		return null

	# Evita reutilizar el mismo Resource entre iteraciones.
	if configured_item is Resource:
		var duplicated = configured_item.duplicate(true)
		if duplicated is ItemBase:
			return duplicated

	if configured_item is ItemBase:
		return configured_item

	return null


'''Método para reiniciar la grilla visual'''
func reset_for_benchmark() -> void:
	selected_slot = null

	for slot in slots:
		slot.dragging = false
		slot.is_click = true

		slot.icono_item.z_index = 0
		slot.set_selected(false)

		if slot.ready_generator_tween:
			slot.ready_generator_tween.kill()
			slot.ready_generator_tween = null

	sync_ui()

func _is_generator_slot_blocked(slot: Slot) -> bool:
	if slot == null:
		return true

	return (
		slot.get_slot_bloqueo() != null
		or slot.get_slot_bloqueo_completo() != null
	)

func _show_grid_message(text: String) -> void:
	if label_aviso.visible and label_aviso.text == text:
		return

	label_aviso.text = text
	label_aviso.visible = true
	label_aviso.modulate.a = 1.0
	label_aviso.position.y = 200

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(label_aviso, "position:y", 160, 0.4)
	tween.tween_interval(0.8)
	tween.tween_property(label_aviso, "modulate:a", 0.0, 0.6)
	tween.tween_property(label_aviso, "position:y", 180, 0.6)

	tween.finished.connect(func():
		label_aviso.visible = false
	)

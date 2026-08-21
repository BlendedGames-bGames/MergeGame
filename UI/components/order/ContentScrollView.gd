extends Control
class_name ContentScrollView


'''Maneja todo el contenido con pedidos, eventos, etc.'''


# ============================================================
# SEÑALES
# ============================================================

signal task_complete()
signal remove_task_items_to_grid(slot_index: int)
signal add_element_to_grid(id_item: String)
signal remove_element_to_grid(slot_index: int)
signal open_modal_info_item(item: ItemBase)
signal closed_modal_info_item()


# ============================================================
# VARIABLES Y REFERENCIAS
# ============================================================

var OrderCardScene := preload(
	"res://ui/components/order/OrderCard.tscn"
)

@onready var hboxcontainer = (
	$MarginContainer/ScrollContainer/HBoxContainer
)

@onready var btn_stack: Button = %ButtonStack


# ============================================================
# INICIALIZACIÓN
# ============================================================

func _ready() -> void:
	btn_stack.pressed.connect(extractTop)

	Managerorder.order_created.connect(
		_on_order_created
	)

	ManagerStack.update_icon_stack.connect(
		update_change_icon
	)


# ============================================================
# ÓRDENES
# ============================================================

# Se ejecuta cuando el manager crea una nueva orden.
func _on_order_created(
	order_data: OrderData
) -> void:
	if order_data == null:
		return

	# Evita crear dos tarjetas para la misma instancia
	# en caso de reconstrucciones consecutivas.
	if _has_order_card(order_data):
		return

	var card = OrderCardScene.instantiate()

	hboxcontainer.add_child(card)
	card.load_order(order_data)

	card.order_completed.connect(
		_on_order_completed
	)

	card.open_modal_item.connect(
		_on_open_modal_item
	)

	card.closed_modal_item.connect(
		_on_closed_modal_item
	)

	_play_spawn_animation(card)


func _has_order_card(
	order_data: OrderData
) -> bool:
	for child in hboxcontainer.get_children():
		if (
			child is OrderCard
			and child.current_data == order_data
		):
			return true

	return false


func rebuild_orders() -> void:
	# Elimina las tarjetas anteriores, pero conserva cualquier
	# botón fijo que exista dentro del contenedor.
	for child in hboxcontainer.get_children():
		if child is Button:
			continue

		hboxcontainer.remove_child(child)
		child.queue_free()

	# Reconstruye la interfaz a partir del estado del manager.
	for order_data in Managerorder.list_order:
		_on_order_created(order_data)


func _on_order_completed(order_data: OrderData) -> void:
	if order_data == null:
		return

	# Evita completar dos veces una tarjeta presionada
	# repetidamente.
	if not Managerorder.list_order.has(order_data):
		return

	# Se vuelve a comprobar el tablero porque su estado pudo
	# cambiar después de mostrar el botón de entrega.
	if not ManagerGrids.has_required_items(
		order_data.items_required
	):
		push_warning("La orden ya no dispone de todos los ítems requeridos.")
		_on_grid_updated()
		return

	# Se eliminan los ítems requeridos de la grilla.
	for item_id in order_data.items_required:
		var slot_index : int = ManagerGrids.get_index_by_item(ManagerGrids.GridType.MAIN,item_id)

		# El índice cero es válido. Solo un valor negativo
		# representa que no se encontró el objeto.
		if slot_index < 0:
			push_warning(
				"No se encontró el ítem %s para completar la orden."
				% item_id
			)

			_on_grid_updated()
			return

		remove_element_to_grid.emit(slot_index)

	# Se elimina primero la tarjeta ya completada.
	_remove_card_visual(order_data)

	# El manager entrega la recompensa, elimina los datos,
	# repone las órdenes y guarda el estado.
	ManagerAudio.play_sfx(preload("res://assets/sound/sfx/u_vdwj1c20kz-coin-collision-sound-342335.ogg"))
	Managerorder.complete_order(order_data)


func _remove_card_visual(
	order_data: OrderData
) -> void:
	for child in hboxcontainer.get_children():
		if (
			child is OrderCard
			and child.current_data == order_data
		):
			hboxcontainer.remove_child(child)
			child.queue_free()
			return


func _on_grid_updated() -> void:
	for card in hboxcontainer.get_children():
		if card is OrderCard:
			card.check_availability()


# ============================================================
# MODAL DE ÍTEMS
# ============================================================

func _on_open_modal_item(
	item: ItemBase
) -> void:
	open_modal_info_item.emit(item)


func _on_closed_modal_item() -> void:
	closed_modal_info_item.emit()


# ============================================================
# STACK DE ÍTEMS
# ============================================================

func extractTop() -> void:
	if ManagerStack.is_stack_empty():
		return

	var item_id := String(
		ManagerStack.get_top_stack()
	)

	if not item_id.is_empty():
		add_element_to_grid.emit(item_id)


func change_icon_stack(
	is_change: bool
) -> void:
	if not is_change:
		return

	ManagerStack.remove_top_stack()
	update_change_icon()


func update_change_icon() -> void:
	if ManagerStack.is_stack_empty():
		btn_stack.icon = null
		return

	var item_id := String(
		ManagerStack.get_top_stack()
	)

	if item_id.is_empty():
		btn_stack.icon = null
		return

	var item = (
		ManagerConfig.world_config
		.get_item_by_id(item_id)
	)

	if item != null:
		btn_stack.icon = item.get_item_icono()
	else:
		btn_stack.icon = null


# ============================================================
# ANIMACIÓN
# ============================================================

func _play_spawn_animation(
	card: Control
) -> void:
	card.modulate.a = 0.0
	card.scale = Vector2(0.8, 0.8)
	card.position.y += 40.0

	var final_position_y := card.position.y - 40.0
	var tween := create_tween()

	tween.set_parallel(true)

	tween.tween_property(
		card,
		"modulate:a",
		1.0,
		0.25
	)

	tween.tween_property(
		card,
		"position:y",
		final_position_y,
		0.35
	).set_trans(
		Tween.TRANS_BACK
	).set_ease(
		Tween.EASE_OUT
	)

	tween.tween_property(
		card,
		"scale",
		Vector2.ONE,
		0.35
	).set_trans(
		Tween.TRANS_BACK
	).set_ease(
		Tween.EASE_OUT
	)

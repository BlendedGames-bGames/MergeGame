extends Resource
class_name GridItems

# representa el inventario de item's que tiene una grilla
'''
Atributos base de una lista de items
gridItems: lista de item's
limite: largo máximo de item's en el inventario, limite = ancho x largo
'''
var gridItems : Array;
var limite : int;

'''Método para inicializar el array'''
func create_items_array(limit: int) -> void:
	self.limite = limit
	gridItems.resize(limit)
	for i in range(limit):
		gridItems[i] = null
		
'''
Método para verificar si la grilla esta llena
'''
func is_full() -> bool:
	return not gridItems.has(null)

'''Método para traer la lista'''
func get_griditems() -> Array:
	return gridItems
	
'''Método para traer limite'''
func get_limite() -> int:
	return limite
	
'''Método para encontrar y traer un item de la lista según posición'''
func get_item_by_index(index: int) -> ItemBase:
	if index < 0 or index >= limite:
		return null
	return gridItems[index]
	
'''Método para traer item según ID'''
func get_item_by_id(id : String):
	for item in gridItems:
		if item != null and item.item_id == id and not item.bloqueado:
			return item
	return null

'''Método para añadir un item a la lista'''
func add_item(item: ItemBase, slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= limite:
		print("add_item: índice inválido")
		return false
	if gridItems[slot_index] != null:
		print("add_item: slot ocupado en índice", slot_index)
		return false
	gridItems[slot_index] = item
	item.slot_index = slot_index
	#print("add_item: item añadido en slot", slot_index)
	return true
	
'''Método para eliminar un item de la lista'''
func delete_item(slot_index: int) -> bool:
	if slot_index < 0 or slot_index >= limite:
		return false
	if gridItems[slot_index] == null:
		return false
	gridItems[slot_index].slot_index = -1
	gridItems[slot_index] = null
	#print("delete_item: item eliminado")
	return true

'''Método para encontrar posición vacia'''
func get_empty_index() -> int:
	return gridItems.find(null)
	
'''Método para verificar si la lista no tiene items'''
func _is_grid_empty() -> bool:
	for item in gridItems:
		if item != null:
			return false
	return true
	
'''Método para preparar información de los items del arrat'''
func serialize() -> Array:
	var data := []
	
	for item in gridItems:
		if item == null:
			data.append(null)
		else:
			var item_data := {
				"id": item.item_id,
				"bloqueado": item.bloqueado
			}
			
			if item is ItemGenerator:
				item_data["uses_current"] = item.uses_current
				item_data["cooldown_end_time"] = int(item.cooldown_end_time)
				#print("Para item " + item.nombre + "Cooldown_end_time guardado es ", item.cooldown_end_time)
				
				
			data.append(item_data)
			
	return data


'''Método para resolver la información preparada en serialize'''
func deserialize(data: Array) -> void:
	create_items_array(data.size())
	
	for i in range(data.size()):
		var item_data = data[i]
		
		# Slot vacío
		if item_data == null:
			gridItems[i] = null
			continue
			
		# Obtener ID
		var id: String = item_data.get("id", "")

		if id == "":
			push_error("deserialize: item sin id en índice " + str(i))
			continue
			
		# Buscar en la base de datos
		var base_resource = Manageritem.get_item(id)
		
		if base_resource == null:
			push_error("deserialize: Item id no encontrado: " + id)
			continue
			
		# Duplicar recurso base
		var new_item = base_resource.duplicate(true)
		new_item.slot_index = i
		
		# Restaurar propiedades comunes
		if item_data.has("bloqueado"):
			new_item.bloqueado = item_data["bloqueado"]
			
		# Restaurar estado runtime de generadores
		if new_item is ItemGenerator:
			
			# Restaurar valores guardados
			if item_data.has("uses_current"):
				new_item.uses_current = item_data["uses_current"]

			if item_data.has("cooldown_end_time"):
				new_item.cooldown_end_time = float(item_data["cooldown_end_time"])
			
			#print("Para item ", new_item.nombre + "Cooldown_end_time traido es ", new_item.cooldown_end_time)
			# Luego inicializar runtime
			new_item.initialize_runtime()
			
		# Guardar en el array
		gridItems[i] = new_item

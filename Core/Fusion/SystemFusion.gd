extends Node
class_name SystemFusion;

'''
Reglas de fusión (combinación de dos items diferentes o items iguales)
Formato clave: "id_a+id_b"
Los ID de un item es la combinación del tipo y nivel.
'''

'''Método para normalizar ids'''
func _normalize_id(id: String) -> String:
	return id.strip_edges().to_lower()
	
'''
Método que genera una clave única para combinación (A+B)
'''
func _get_fusion_key(item_a: ItemBase, item_b: ItemBase) -> String:
	var key_a = _normalize_id(item_a.get_item_id())
	var key_b = _normalize_id(item_b.get_item_id())
	
	if key_a < key_b:
		print(key_a + "+" + key_b)
		return key_a + "+" + key_b
	else:
		return key_b + "+" + key_a
		print(key_b + "+" + key_a)

'''Método que verifica si se pueden fusionar dos item's'''
func is_fusion(item_a: ItemBase, item_b: ItemBase) -> Dictionary:
	# Revisar si aplican reglas de power up's 
	var power_results = _resolver_power_up(item_a, item_b)
	if power_results.size() > 0:
		return {
			"type": "power",
			"items": power_results
		}
	
	# Validación base de fusión
	if not item_a.get_item_is_fusion() or not item_b.get_item_is_fusion():
		return {}
	
	# Revisar si aplican reglas de fusión
	var key = _get_fusion_key(item_a, item_b)
	var fusion_rules = ManagerConfig.world_config.get_fusion_rules()
	if fusion_rules.has(key):
		var item_template: ItemBase = fusion_rules[key]
		if item_template == null:
			return {}

		var new_item := item_template.duplicate(true) as ItemBase
		if new_item == null:
			push_error("No se pudo duplicar el resultado de fusión: %s" % key)
			return {}

		return {
			"type": "fusion",
			"items": [new_item]
		}
	
	return {}
	
'''Método que entrega el item de un tipo y nivel'''
func get_item_by_type_level(tipo: String, nivel: int):
	var id = tipo + str(nivel) #cafe3
	var item = ManagerConfig.world_config.get_item_by_id(id)
	if item == null:
		return null
	else: 
		return item
		
'''Método para aplicar power up's'''
func _resolver_power_up(item_a: ItemBase, item_b: ItemBase) -> Array:
	
	# a la energía no se le aplica nada
	if item_b.tipo == "energy":
		return []
	
	# cooldown sobre cooldown aumenta el tiempo
	if item_a is ItemCooldownReducer and item_b is ItemCooldownReducer:
		return item_a.apply_to(item_b)
	
	# no se puede aplicar power ups sobre otro, la anterior fue la única excepción
	if 	item_a is ItemModifier and item_b is ItemModifier:
		return []
		
	# para el caso de reducir enfriamiento solo se puede aplicar sobre generadores
	if item_a is ItemCooldownReducer and item_b.is_item_generator():
		return item_a.apply_to(item_b)
		
	if item_a is ItemDuplicator: # los item_a se splican sobre item_b
		return item_a.apply_to(item_b)
		
	if item_a is ItemDivider:
		return item_a.apply_to(item_b)
		
	if item_a is ItemEvolver:
		return item_a.apply_to(item_b)
		
	return []

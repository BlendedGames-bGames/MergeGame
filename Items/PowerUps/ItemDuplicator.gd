@tool
extends ItemModifier
class_name ItemDuplicator

@export var copies: int = 1  # cuántas copias extra

func apply_to(item: ItemBase):
	# No se pueden duplicar los items bloqueados y tampoco los generadores
	if item.get_item_bloqueado() or item.is_item_generator() or item is LimitedGenerator:
		return []
	var results: Array = []
	for i in range(copies + 1):
		results.append(item.duplicate())
	return results

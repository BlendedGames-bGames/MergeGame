extends ItemModifier
class_name ItemDuplicator

@export var copies: int = 1  # cuántas copias extra

func apply_to(target: ItemBase):
	var results = []

	for i in range(copies + 1):
		results.append(target.duplicate())

	return results 

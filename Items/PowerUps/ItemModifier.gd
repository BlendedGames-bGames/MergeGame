@tool
extends ItemBase
class_name ItemModifier

@export var target_type: String = "any" # "any", "generator", "itembase"

func apply_to(item: ItemBase):
	# override en hijos
	return null

extends Resource
class_name WorldData

@export var states: Array[SceneData]


func get_states(i):
	if i < 0 or i > states.size():
		print("Este state n° ", i, " no está declarado")
		return
	else:
		return states[i]

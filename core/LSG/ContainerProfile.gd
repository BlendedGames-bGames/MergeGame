extends PanelContainer
class_name ContainerProfile

var puntos_afectivo = 0
var puntos_fisico = 0
var puntos_linguistico = 0
var puntos_mental = 0
var puntos_social = 0
var puntos = []

@onready var username : Label = %LabelUserName

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	puntos = [%LabelPointS,%LabelPointF,%LabelPointA,%LabelPointC,%LabelPointL]
	
'''Método para refrescar los puntos de profile'''
func _on_item_redeemed():
	var token = ManagerSession.get_token()
	var player_id = ManagerSession.user_data["id_players"]
	ManagerApi.api_core.get_points(token, player_id) # refresca puntos

'''Método para rellenar el profile de datos'''
func _on_profile_ready(data: Dictionary, token: String):
	#print("Profile abierto")
	username.text = data["name"]
	ManagerApi.api_core.get_points(token, data["id_players"])
	
func update_point_profile(data: Dictionary):
	var token = ManagerSession.get_token()
	var player_id = data["id_players"]
	ManagerApi.api_core.get_points(token, player_id)

'''Método cuando se recibe bien los puntos de get_points'''
func _on_points_success(data: Array) -> void:
	var previous_total = puntos_afectivo + puntos_fisico + puntos_linguistico + puntos_mental + puntos_social

	puntos_afectivo = 0
	puntos_fisico = 0
	puntos_linguistico = 0
	puntos_mental = 0
	puntos_social = 0

	for attr in data:
		match attr["attribute_name"]:
			"Afectivo": puntos_afectivo = attr["snapshot_points"]
			"Fisico": puntos_fisico = attr["snapshot_points"]
			"Linguistico": puntos_linguistico = attr["snapshot_points"]
			"Mental": puntos_mental = attr["snapshot_points"]
			"Social": puntos_social = attr["snapshot_points"]

	# actualizar labels
	puntos[0].text = str(int(puntos_social))
	puntos[1].text = str(int(puntos_fisico))
	puntos[2].text = str(int(puntos_afectivo))
	puntos[3].text = str(int(puntos_mental))
	puntos[4].text = str(int(puntos_linguistico))

	# calcular delta de puntos ganados
	var new_total = puntos_afectivo + puntos_fisico + puntos_linguistico + puntos_mental + puntos_social
	var earned_delta = new_total - previous_total
	if earned_delta > 0:
		Manageruser.total_points_earned += earned_delta

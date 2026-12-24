extends Node
# autoload de ManagerApi

# urls
var baseUrlContent = "https://blendedgames-bgames.github.io/MergeGame-game-world-data/"
var baseUrlStory = "https://modulonarrativa.onrender.com"
var baseAuth: String = "https://lsg.diinf.usach.cl/lsg-auth"
var baseCore = "https://lsg.diinf.usach.cl/lsg-core-api"

var api_story : ApiStory
var api_core : ApiCore
var api_auth : ApiAuth
var api_content_game : ApiContentGame

func _ready():
	api_story = ApiStory.new()
	add_child(api_story)
	
	api_core = ApiCore.new()
	add_child(api_core)
	
	api_auth = ApiAuth.new()
	add_child(api_auth)
	
	api_content_game = ApiContentGame.new()
	add_child(api_content_game)
	

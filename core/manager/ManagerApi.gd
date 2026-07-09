extends Node
# autoload de ManagerApi

var api_story : ApiStory
var api_core : ApiCore
var api_auth : ApiAuth
var api_content_game : ApiContentGame

var performance_test : PerformanceTest

func _ready():
	api_story = ApiStory.new()
	add_child(api_story)
	
	api_core = ApiCore.new()
	add_child(api_core)
	
	api_auth = ApiAuth.new()
	add_child(api_auth)
	
	api_content_game = ApiContentGame.new()
	add_child(api_content_game)
	
	 # Inicializar logger de rendimiento
	performance_test = PerformanceTest.new()
	#add_child(performance_test)

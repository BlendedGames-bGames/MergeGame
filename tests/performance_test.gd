extends Node
class_name PerformanceTest

var log_file_path : String
var log_data : Array = []

func _ready():
	# Crear nombre único con fecha y hora para poder identificar los logs de prueba
	var now = Time.get_datetime_dict_from_system()
	var filename = "performance_%s-%s-%s_%s-%s-%s.csv" % [
		now.year, now.month, now.day,
		now.hour, now.minute, now.second
	]
	log_file_path = "user://logs_test/%s" % filename
	
	# Crear carpeta si no existe
	var dir = DirAccess.open("user://")
	dir.make_dir_recursive("logs_test")

	# Encabezados del CSV
	log_data.append("Tiempo,FPS,Memoria_RAM,CPU,Memoria_GPU")
	set_process(true)

func _process(delta):
	var fps = Engine.get_frames_per_second()
	var ram = OS.get_static_memory_usage()
	var cpu_time = Performance.get_monitor(Performance.TIME_PROCESS)
	var gpu_mem = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)

	var timestamp = Time.get_ticks_msec()
	var line = "%s,%s,%s,%s,%s" % [timestamp, fps, ram, cpu_time, gpu_mem]
	log_data.append(line)

	if timestamp % 5000 < 16:
		_save_csv()

func _save_csv():
	var file = FileAccess.open(log_file_path, FileAccess.WRITE)
	if file: # Verifica que no sea null
		for l in log_data:
			file.store_line(l)
		file.close()
	else:
		push_error("No se pudo abrir el archivo: %s" % log_file_path)

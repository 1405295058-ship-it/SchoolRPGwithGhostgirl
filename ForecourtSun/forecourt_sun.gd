extends Node2D

## 1.0 matches CloudLight's original wind and evolution speeds.
@export_range(0.0, 4.0, 0.05) var playback_speed := 1.0
@export_range(0.0, 2.0, 0.01) var energy := 0.6:
	set(value):
		energy = value
		if is_node_ready():
			sunlight.set_shader_parameter("energy", energy)

@export_color_no_alpha var light_color := Color(0.6028359, 0.5256737, 0.30695117):
	set(value):
		light_color = value
		if is_node_ready():
			sunlight.set_shader_parameter("sun_color", light_color)

@onready var sunlight := $Sunlight.material as ShaderMaterial
@onready var ambient := get_parent().get_node_or_null("CanvasModulate") as CanvasModulate
var cloud_time := 0.0
var last_ambient := Color.WHITE

func _ready() -> void:
	sunlight.set_shader_parameter("energy", energy)
	sunlight.set_shader_parameter("sun_color", light_color)
	sync_ambient()

func _process(delta: float) -> void:
	cloud_time = fmod(cloud_time + delta * playback_speed, 48.0)
	sunlight.set_shader_parameter("cloud_time", cloud_time)
	sync_ambient()

func sync_ambient() -> void:
	if is_instance_valid(ambient) and ambient.color != last_ambient:
		last_ambient = ambient.color
		sunlight.set_shader_parameter("ambient_color", last_ambient)

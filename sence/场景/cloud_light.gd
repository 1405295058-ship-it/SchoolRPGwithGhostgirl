extends PointLight2D

@export var wind_speed := Vector2(3.0, 1.0)
@export var evolution_speed := 2.0
@export var update_interval := 0.1

@onready var noise_texture := texture as NoiseTexture2D
@onready var cloud_noise := noise_texture.noise as FastNoiseLite

var elapsed := 0.0
var last_update_time := 0


func _ready() -> void:
	noise_texture.in_3d_space = true

	# 连接噪声贴图更新信号
	noise_texture.changed.connect(_on_noise_updated)
	last_update_time = Time.get_ticks_usec()


func _process(delta: float) -> void:
	elapsed += delta

	if elapsed >= update_interval:
		cloud_noise.offset += Vector3(
			wind_speed.x,
			wind_speed.y,
			evolution_speed
		) * elapsed

		elapsed = 0.0


func _on_noise_updated() -> void:
	var now := Time.get_ticks_usec()

	var duration := (now - last_update_time) / 1000.0

	last_update_time = now

	if duration > 0:
		print("Noise interval: %.2f ms | FPS: %.1f" % [
			duration,
			1000.0 / duration
		])

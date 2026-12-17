extends Node2D


@onready var music_1 = $Music1
@onready var music_2 = $Music2
@onready var sfx_root = $SFXRoot

var music_path = {
	&"Before_Fade":"res://Music/BGM/Before Fade.wav",
	&"Scary":"res://Music/BGM/scary.wav",
	&"incect":"res://Music/蝉叫声.ogg"
}

var SFX = {
	&"Main_menu_Start_sound":{
								"path":"res://Music/BGM/intro 音效.wav",
								"allow_overlap":false,
								"volume_db": 0
								},
	&"Start_game":{
						"path":"res://Music/SFC/start game sound effect.wav",
						"allow_overlap":false,
						"volume_db": -3.0
					},
	&"dialog_click":{
						"path":"res://Music/SFC/click_001-converted.wav",
						"allow_overlap":false,
						"volume_db": -10.0
					},
	&"start_dialog":{
						"path":"res://Music/SFC/start_dialog.wav",
						"allow_overlap":false,
						"volume_db": -5.0
					},
	&"bird_fly":{
					"path":"res://Music/SFC/birdfly.wav",
						"allow_overlap":false,
						"volume_db": 0.0
				}
}


var music_requests = {
	
}

enum MusicPriority {
	ROUTINE = 0,
	SCENE = 10,
	QUEST = 20,
	CG = 30
}

var current_bgm:String
var current_environ_music:String
var active_sfx = {}
var current_priority := -1
var current_loop := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music_1.finished.connect(_on_bgm_finished)

func _on_bgm_finished():
	if current_loop:
		return

	if current_priority == -1:
		return

	remove_music_from_request(current_priority)

func request_music(
	music_name:StringName,
	priority:int,
	loop := false
	):
	music_requests[priority] = {
		"music_name": music_name,
		"loop": loop
	}
	refresh_music()
	
func refresh_music() -> void:
	if music_requests.is_empty():
		stop_bgm()
		return
	var highest_priority: int = music_requests.keys().max()

	var music: Dictionary = resolve_music()
	var music_name: StringName = music["music_name"]
	var loop: bool = music["loop"]

	# 如果正在播放相同的音乐，不重新播放
	if music_name == StringName(current_bgm) and loop == current_loop and music_1.playing:
		current_priority = highest_priority
		return

	play_bgm(music_name, loop)

func resolve_music() -> Dictionary:
	if music_requests.is_empty():
		return {}

	var highest_priority = music_requests.keys().max()

	return music_requests[highest_priority]

func remove_music_from_request(priority:int):
	music_requests.erase(priority)
	refresh_music()

func stop_bgm() -> void:
	music_1.stop()

	current_bgm = ""
	current_priority = -1
	current_loop = false

func play_bgm(music_name: StringName, loop:bool) -> void:
	var path = music_path.get(music_name,"res://Music/Before Fade.wav")
	var audio: AudioStream = load(path)

	if audio == null:
		push_error("音乐文件不存在: " + path)
		return
		
	if music_name == current_bgm:
		return
	
	if audio is AudioStreamWAV:
		if loop:
			audio.loop_mode = AudioStreamWAV.LOOP_FORWARD
			audio.loop_begin = 0
			audio.loop_end = roundi(
				audio.get_length() * audio.mix_rate
			)
		else:
			audio.loop_mode = AudioStreamWAV.LOOP_DISABLED
	
	current_bgm = music_name
	music_1.stream = audio
	music_1.play()
	
func play_environ_music(music_name:StringName):
	var path = music_path.get(music_name,"res://Music/Before Fade.wav")
	var audio: AudioStream = load(path)

	if audio == null:
		push_error("音乐文件不存在: " + path)
		return
		
	if music_name == current_environ_music:
		return
	
	current_environ_music = music_name
	music_2.stream = audio
	music_2.play()	

func play_sfx(sound_name: StringName) -> void:
	if not SFX.has(sound_name):
		push_warning("未登记的音效: %s" % sound_name)
		return

	var config: Dictionary = SFX[sound_name]
	var allow_overlap: bool = config["allow_overlap"]

	if not allow_overlap and active_sfx.has(sound_name):
		return

	var path: String = config["path"]
	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("无法加载音效: %s" % path)
		return

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"SFX"
	player.volume_db = config.get("volume_db", 0.0) # 新增
	sfx_root.add_child(player)

	if not allow_overlap:
		active_sfx[sound_name] = player

	player.finished.connect(func() -> void:
		if not allow_overlap:
			active_sfx.erase(sound_name)
		player.queue_free()
	)

	player.play()	

func apply_world_change(change:Dictionary,find_object: Callable):
	if change.has("music_name"):
		var music_name = change["music_name"]
		var priority = change.get("priority",0)
		var loop = change.get("loop",true)
		request_music(music_name,priority,loop)
"""
{
	"music_name":xxx,
	"priority":10 int,
	"loop": false
}
"""
	

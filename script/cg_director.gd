#CGDirector
extends Node2D

@export var ID := "CGDirector"
@export_file("*.json") var cg_dialog_database_path = ""

var cg_dialog_database = {}

@onready var animation_player := $AnimationPlayer
var played_once = {}


var can_skipping := true
var is_skipping := false
var normal_speed := 1.0
var skip_speed := 5.0

func _ready() -> void:
	cg_dialog_database = load_file_from_json(cg_dialog_database_path)
	EventBus.play_this_animation.connect(play_animation)
	


func _process(delta: float) -> void:
	update_fast_forward()

func play_animation(anim_name: String, is_play_once_only := false):
	if played_once and played_once.get(anim_name, false):
		return

	if animation_player.is_playing():
		return

	print("CG 准备播放：", anim_name, "，节点：", get_path())
	
	if anim_name == "Start_Animation":
		FadeLayer.set_black_screen()
	
	animation_player.play(anim_name)
	animation_player.advance(0.0)

	print("CG 发出开始信号：", anim_name)
	EventBus.start_play_cg.emit()

	var finished_anim = await animation_player.animation_finished

	print("CG 动画结束：", finished_anim)
	EventBus.end_play_cg.emit(anim_name)




func start_cg_dialog(cg_dialog_name: String) -> void:
	can_skipping = true
	EventBus.enable_fast_forward.emit(can_skipping)

	if not cg_dialog_database.has(cg_dialog_name):
		push_error("缺少这一段的cg_dialog: " + cg_dialog_name)
		return

	var cg_dialog = cg_dialog_database[cg_dialog_name]

	animation_player.pause()

	# 分支对话
	if not cg_dialog.is_empty() and cg_dialog[0].has("talk_state"):
		DialogBox.start_dialog(cg_dialog, [], "start")

	# 普通对话
	else:
		DialogBox.start_dialog([], cg_dialog)

	await EventBus.on_dialog_finished

	animation_player.play()


	
func load_file_from_json(path:String)->Dictionary:
	if not FileAccess.file_exists(path):
		push_error("JSON不存在： ",path)
		return {}
	
	var text = FileAccess.get_file_as_string(path)
	var data = JSON.parse_string(text)
	
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Json解析失败或者不是JSON文件:", path)
		return{}
	return data

func change_scene_when_cg_play(scene_id:String,next_cg_id:String):
	ban_fast_forward()
	SceneManager.change_scene_during_cg(scene_id,next_cg_id)

func update_fast_forward():
	if not animation_player.is_playing():
		return
	if not can_skipping:
		animation_player.speed_scale = normal_speed
		return
	
	if Input.is_action_pressed("Space_Button"):
		if not is_skipping:
			is_skipping = true
			EventBus.cg_start_fast_forward.emit()
		animation_player.speed_scale = skip_speed
	else:
		is_skipping = false
		animation_player.speed_scale = normal_speed
		

func switch_to_cg_camera():
	var player := get_tree().get_first_node_in_group("player")
	var cg_camera := get_tree().get_first_node_in_group("CGCamera")
	if cg_camera == null:
		push_error("这个场景没有CGCamera")
		return
	if player == null:
		push_error("这个场景没有玩家")
		return
	player.disable_player_camera()
	cg_camera.enabled = true
	cg_camera.make_current()
	
	
	
	
func switch_to_player_camera():
	var player := get_tree().get_first_node_in_group("player")
	var cg_camera := get_tree().get_first_node_in_group("CGCamera")
	if cg_camera == null:
		push_error("这个场景没有CGCamera")
		return
	if player == null:
		push_error("这个场景没有玩家")
		return
	cg_camera.enabled = false
	player.enable_player_camera()
func cg_fade_in(time:float):
	FadeLayer.fade_in(time)	
func cg_fade_out(time:float):
	FadeLayer.fade_out(time)			
func start_with_black_screen():
	FadeLayer.set_black_screen()

func ban_fast_forward():
	can_skipping = false
	EventBus.enable_fast_forward.emit(can_skipping)

func hide_cg_fade_layer():
	NormalStateUi.hide_fade_layer()

func interrupt_cg(anim_name) -> void:
	animation_player.stop()
	animation_player.speed_scale = normal_speed
	is_skipping = false

	EventBus.end_play_cg.emit(anim_name)

func apply_world_change(change:Dictionary,find_object: Callable):
	if change.has("play_animation"):
		var anim_name = change["play_animation"].get("anim_name","")
		play_animation(anim_name, true)

func play_cg_music(music_name:String,priority:int,loop:bool):
	AudioManager.request_music(music_name,priority,loop)
		
func play_sfx(sound_name:String):
	AudioManager.play_sfx(sound_name)

func stop_play_music():
	AudioManager.stop_bgm()
	
func cg_change_environment_color(target_color:String):
	EnvironmentLayer.cg_change_color(target_color)

func cg_refresh_scene():
	NewGamestateManager.refresh_scene_state()

func play_envir_bgm(music_name:String):
	AudioManager.play_environ_music(music_name)
#{
#							"scene": ["Home_player_room"],
#							"group":"CGDirector",
#							"action": {
#								
#										"play_animation":
#												{
#													"anim_name":"intro_0"
#												}
#									}
#								},

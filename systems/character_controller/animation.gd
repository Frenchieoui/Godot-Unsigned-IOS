class_name CharacterAnimation
extends Node

@onready var animation_tree: AnimationTree = $"../AnimationTree"
@onready var playback = animation_tree.get("parameters/playback")
@onready var player: CharacterBody3D = $".."

var target_direction: Vector2 = Vector2.ZERO
var player_input_dir_last_frame = Vector2.ZERO
var was_vaulting_last_frame: bool = false

func _process(delta: float) -> void:
	if player == null or animation_tree == null:
		return

	var is_sprinting = player.is_sprinting
	
	var back_last_frame = player_input_dir_last_frame.y > 0
	player_input_dir_last_frame = player.input_dir
	var back_this_frame = player.input_dir.y > 0
	var playback_speed = 1
	
	var blend = player.input_dir
	#blend.y *= -1
	
	#if back_this_frame: # correct left/right dir and reverse speed when going backward
		#blend.x *= -1
		#playback_speed *= -1
		
	# Update blend positions for all movement types (switch back current blend then reapply it if back this frame)
	var current_run = animation_tree.get("parameters/Locomotion/RunBlend/blend_position")
	var smooth_run = Utils.lerp_dt(current_run, blend, 10, delta)
	animation_tree.set("parameters/Locomotion/RunBlend/blend_position", smooth_run)

	var current_sprint = animation_tree.get("parameters/Locomotion/SprintBlend/blend_position")
	var smooth_sprint = Utils.lerp_dt(current_run, blend, 10, delta)
	animation_tree.set("parameters/Locomotion/SprintBlend/blend_position", smooth_sprint)

	var target_speed = 1.0 if (is_sprinting) else 0.0
	var current_speed = animation_tree.get("parameters/Locomotion/SpeedBlend/blend_amount")
	var smooth_speed = Utils.lerpf_dt(current_speed, target_speed, 8, delta)
	animation_tree.set("parameters/Locomotion/SpeedBlend/blend_amount", smooth_speed)
	
	animation_tree.set("parameters/Locomotion/LocomotionSpeed/scale", playback_speed)
	
	if player.is_vaulting and not was_vaulting_last_frame:
		playback.travel("vault")
	
	was_vaulting_last_frame = player.is_vaulting
	

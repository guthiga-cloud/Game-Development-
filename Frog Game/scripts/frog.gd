class_name Frog
extends Area2D

signal hit(frog_position: Vector2)
signal escaped(frog_position: Vector2)

const FROG_HIT_TEXTURE_PATH := "res://assets/images/frog_hit.png"

@export var default_lifetime: float = 1.8

@onready var visual_root: Node2D = $VisualRoot
@onready var sprite: Sprite2D = $VisualRoot/Sprite2D
@onready var hit_star: Sprite2D = $VisualRoot/HitStar
@onready var collision_shape: CollisionShape2D = $CollisionShape2D
@onready var life_timer: Timer = $LifeTimer

var _is_resolved: bool = false
var _bounce_tween: Tween
var _active_tween: Tween
var _hit_texture: Texture2D = null


func _ready() -> void:
	if ResourceLoader.exists(FROG_HIT_TEXTURE_PATH):
		_hit_texture = load(FROG_HIT_TEXTURE_PATH)

	hit_star.visible = false
	life_timer.one_shot = true
	life_timer.timeout.connect(_on_life_timer_timeout)


func setup(lifetime: float) -> void:
	_is_resolved = false
	collision_shape.disabled = false
	life_timer.wait_time = maxf(0.4, lifetime)
	life_timer.start()
	_play_appear_animation()


func is_active() -> bool:
	return not _is_resolved and is_inside_tree()


func register_hit() -> bool:
	if _is_resolved:
		return false

	_is_resolved = true
	life_timer.stop()
	collision_shape.set_deferred("disabled", true)
	_stop_tweens()

	hit.emit(global_position)
	if not is_inside_tree() or is_queued_for_deletion():
		return true
	_play_hit_animation()
	return true


func force_cleanup() -> void:
	_is_resolved = true
	if is_instance_valid(life_timer):
		life_timer.stop()
	_stop_tweens()
	queue_free()


func _on_life_timer_timeout() -> void:
	if _is_resolved:
		return

	_is_resolved = true
	collision_shape.set_deferred("disabled", true)
	_stop_tweens()

	escaped.emit(global_position)
	if not is_inside_tree() or is_queued_for_deletion():
		return
	_play_escape_animation()


func _stop_tweens() -> void:
	if _bounce_tween and _bounce_tween.is_valid():
		_bounce_tween.kill()
	if _active_tween and _active_tween.is_valid():
		_active_tween.kill()


func _play_appear_animation() -> void:
	_stop_tweens()
	visual_root.scale = Vector2(0.08, 0.08)
	visual_root.position = Vector2(0.0, 14.0)
	visual_root.modulate = Color(1.0, 1.0, 1.0, 0.0)

	_active_tween = create_tween()
	_active_tween.set_parallel(true)
	_active_tween.tween_property(visual_root, "modulate:a", 1.0, 0.14)
	_active_tween.tween_property(visual_root, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(visual_root, "scale", Vector2(1.0, 1.0), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.finished.connect(_start_bounce_animation)


func _start_bounce_animation() -> void:
	if _is_resolved or not is_inside_tree():
		return

	if _bounce_tween and _bounce_tween.is_valid():
		_bounce_tween.kill()

	_bounce_tween = create_tween()
	_bounce_tween.set_loops()
	_bounce_tween.tween_property(visual_root, "scale", Vector2(1.06, 0.94), 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bounce_tween.parallel().tween_property(visual_root, "position:y", 3.0, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bounce_tween.tween_property(visual_root, "scale", Vector2(0.95, 1.06), 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bounce_tween.parallel().tween_property(visual_root, "position:y", -7.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _play_hit_animation() -> void:
	if _hit_texture != null:
		sprite.texture = _hit_texture

	visual_root.modulate = Color(1.0, 1.0, 1.0, 1.0)
	hit_star.visible = true
	hit_star.scale = Vector2(0.3, 0.3)
	hit_star.modulate = Color(1.0, 1.0, 1.0, 1.0)
	hit_star.rotation = randf_range(-0.3, 0.3)

	_active_tween = create_tween()
	# Quick squash and burst
	_active_tween.set_parallel(true)
	_active_tween.tween_property(visual_root, "scale", Vector2(1.32, 0.72), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(hit_star, "scale", Vector2(1.15, 1.15), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(hit_star, "rotation", hit_star.rotation + 0.5, 0.24)
	_active_tween.tween_property(hit_star, "modulate:a", 0.0, 0.24).set_delay(0.06)

	# Pop upward and fade away
	_active_tween.chain().set_parallel(true)
	_active_tween.tween_property(visual_root, "scale", Vector2(0.18, 0.18), 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_active_tween.tween_property(visual_root, "position:y", -28.0, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_active_tween.tween_property(visual_root, "modulate:a", 0.0, 0.20)
	_active_tween.finished.connect(queue_free)


func _play_escape_animation() -> void:
	_active_tween = create_tween()
	_active_tween.set_parallel(true)
	_active_tween.tween_property(visual_root, "scale", Vector2(0.15, 0.15), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_active_tween.tween_property(visual_root, "modulate:a", 0.0, 0.18)
	_active_tween.finished.connect(queue_free)

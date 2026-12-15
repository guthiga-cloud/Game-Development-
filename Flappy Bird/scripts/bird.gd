extends CharacterBody2D
## Player-controlled bird with responsive flapping, gravity, smooth rotation, and death animation.

signal flapped
signal died
signal death_animation_finished

const START_POSITION := Vector2(140.0, 340.0)
const GRAVITY := 1200.0
const FLAP_VELOCITY := -390.0
const MAX_FALL_SPEED := 560.0
const TOP_BOUNDARY := 18.0
const GROUND_Y := 664.0
const MAX_UP_ANGLE_DEG := -25.0
const MAX_DOWN_ANGLE_DEG := 85.0

var is_alive: bool = true
var is_active: bool = false
var is_dying: bool = false
var _bob_time: float = 0.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("bird")
	reset_bird()


func reset_bird() -> void:
	position = START_POSITION
	velocity = Vector2.ZERO
	rotation = 0.0
	is_alive = true
	is_active = false
	is_dying = false
	_bob_time = 0.0
	if sprite != null:
		sprite.speed_scale = 1.0
		sprite.play("fly")


func flap() -> void:
	if not is_alive:
		return
	if not is_active:
		is_active = true
	velocity.y = FLAP_VELOCITY
	rotation = deg_to_rad(MAX_UP_ANGLE_DEG)
	if sprite != null:
		sprite.frame = 0
		sprite.speed_scale = 1.6
		sprite.play("fly")
	AudioManager.play_flap()
	flapped.emit()


func die() -> void:
	if not is_alive:
		return
	is_alive = false
	is_active = false
	is_dying = true
	position.y = clampf(position.y, TOP_BOUNDARY, GROUND_Y)
	# Brief upward pop if colliding mid-air (away from ceiling and ground)
	if position.y > TOP_BOUNDARY + 25.0 and position.y < GROUND_Y - 2.0:
		velocity.y = -210.0
	else:
		velocity.y = 0.0
	if sprite != null:
		sprite.stop()
		sprite.frame = 1
	AudioManager.play_hit()
	died.emit()


func _physics_process(delta: float) -> void:
	if is_alive and not is_active:
		# Gentle hover animation in MENU and READY states
		_bob_time += delta * 4.5
		position.y = START_POSITION.y + sin(_bob_time) * 10.0
		rotation = sin(_bob_time) * 0.06
		return

	if is_alive and is_active:
		velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
		move_and_slide()

		# Smoothly rotate bird based on vertical velocity
		if velocity.y < 0.0:
			rotation = lerp_angle(rotation, deg_to_rad(MAX_UP_ANGLE_DEG), clampf(delta * 14.0, 0.0, 1.0))
			if sprite != null:
				sprite.speed_scale = 1.5
		else:
			var fall_ratio := clampf(velocity.y / MAX_FALL_SPEED, 0.0, 1.0)
			var target_angle := deg_to_rad(lerpf(0.0, MAX_DOWN_ANGLE_DEG, fall_ratio))
			rotation = lerp_angle(rotation, target_angle, clampf(delta * 7.5, 0.0, 1.0))
			if sprite != null:
				sprite.speed_scale = 0.9

		# Top screen boundary check (prevents leaving playable area + registers boundary collision)
		if position.y <= TOP_BOUNDARY:
			position.y = TOP_BOUNDARY
			velocity.y = 0.0
			die()
			return

		# Ground boundary check
		if position.y >= GROUND_Y:
			position.y = GROUND_Y
			velocity.y = 0.0
			die()
			return

	elif is_dying:
		velocity.y = minf(velocity.y + GRAVITY * 1.2 * delta, MAX_FALL_SPEED * 1.25)
		position.y = maxf(TOP_BOUNDARY, position.y + velocity.y * delta)
		rotation = lerp_angle(rotation, deg_to_rad(90.0), clampf(delta * 10.0, 0.0, 1.0))
		if position.y >= GROUND_Y:
			position.y = GROUND_Y
			velocity = Vector2.ZERO
			rotation = deg_to_rad(90.0)
			is_dying = false
			death_animation_finished.emit()

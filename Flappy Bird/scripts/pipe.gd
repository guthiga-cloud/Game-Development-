extends Node2D
## A paired upper and lower pipe obstacle with a single-use scoring zone.

signal bird_hit
signal score_passed

const DESPAWN_X := -100.0

var speed: float = 165.0
var gap_size: float = 168.0
var is_moving: bool = true
var scored: bool = false

@onready var top_pipe: Area2D = $TopPipe
@onready var bottom_pipe: Area2D = $BottomPipe
@onready var score_zone: Area2D = $ScoreZone
@onready var score_shape: CollisionShape2D = $ScoreZone/CollisionShape2D


func _ready() -> void:
	top_pipe.body_entered.connect(_on_pipe_body_entered)
	bottom_pipe.body_entered.connect(_on_pipe_body_entered)
	score_zone.body_entered.connect(_on_score_zone_body_entered)
	_apply_gap_layout()


func setup(gap_y: float, new_gap_size: float, new_speed: float) -> void:
	position.y = gap_y
	gap_size = new_gap_size
	speed = new_speed
	scored = false
	is_moving = true
	if is_node_ready():
		_apply_gap_layout()


func _apply_gap_layout() -> void:
	var half_gap := gap_size * 0.5
	top_pipe.position.y = -half_gap
	bottom_pipe.position.y = half_gap
	if score_shape != null and score_shape.shape is RectangleShape2D:
		var rect := score_shape.shape.duplicate() as RectangleShape2D
		rect.size = Vector2(18.0, gap_size + 40.0)
		score_shape.shape = rect


func stop_moving() -> void:
	is_moving = false


func _physics_process(delta: float) -> void:
	if not is_moving:
		return
	position.x -= speed * delta
	if position.x < DESPAWN_X:
		queue_free()


func _on_pipe_body_entered(body: Node2D) -> void:
	if body.is_in_group("bird"):
		bird_hit.emit()


func _on_score_zone_body_entered(body: Node2D) -> void:
	if scored:
		return
	if body.is_in_group("bird"):
		scored = true
		score_zone.set_deferred("monitoring", false)
		score_passed.emit()

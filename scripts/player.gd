extends Area2D

@export var speed: float = 25.0

@onready var sprite_2d: Sprite2D = $Sprite2D

var velocity = Vector2.ZERO


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

func _physics_process(delta: float) -> void:
	var input_vector = get_input()
	
	if input_vector == Vector2.ZERO:
		return
	
	update_tank_rotation(input_vector)
	
	velocity = input_vector 
	
	position += velocity

func get_input() -> Vector2:
	if Input.is_action_pressed("right"):
		return Vector2.RIGHT
	if Input.is_action_pressed("left"):
		return Vector2.LEFT
	if Input.is_action_pressed("down"):
		return Vector2.DOWN
	if Input.is_action_pressed("up"):
		return Vector2.UP
	return Vector2.ZERO

func update_tank_rotation(input_vector: Vector2) -> void:
	if input_vector == Vector2.RIGHT:
		rotation = PI/2
	elif input_vector == Vector2.DOWN:
		rotation = PI
	elif input_vector == Vector2.LEFT:
		rotation = -PI/2
	elif input_vector == Vector2.UP:
		rotation = 0

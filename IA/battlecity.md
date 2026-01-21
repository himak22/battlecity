# Battle City Remake - Godot Documentation
## Overview
A faithful remake of the classic NES Battle City game built with Godot 4.2. Players control tanks to defend their base while destroying enemy tanks and protecting the eagle emblem.
## Game Features
- **Classic Gameplay**: 35 stages with increasing difficulty
- **Tank Controls**: 8-directional movement and shooting
- **Enemy AI**: Smart enemy tanks with different behaviors
- **Power-ups**: Tank upgrades (speed, firepower, armor)
- **Destructible Environment**: Brick and steel walls
- **Base Defense**: Protect the eagle at all costs
- **2-Player Mode**: Local cooperative gameplay
- **Stage Editor**: Create custom battlefields
## Project Structure
```
battle_city/
├── scenes/
│   ├── main.tscn                  # Main game scene
│   ├── stage_select.tscn         # Stage selection screen
│   ├── entities/
│   │   ├── tanks/
│   │   │   ├── PlayerTank.tscn    # Player tank
│   │   │   ├── EnemyTank.tscn     # Enemy tank types
│   │   │   └── Tank.gd            # Base tank controller
│   │   ├── projectiles/
│   │   │   ├── Bullet.tscn        # Tank shell
│   │   │   └── Bullet.gd          # Bullet physics
│   │   ├── powerups/
│   │   │   ├── PowerUp.tscn       # Power-up items
│   │   │   └── PowerUp.gd         # Power-up logic
│   │   └── base/
│   │       ├── Eagle.tscn         # Player base
│   │       └── Eagle.gd           # Base defense logic
│   ├── environment/
│   │   ├── Stage.tscn             # Individual stage
│   │   ├── Wall.tscn              # Destructible walls
│   │   ├── SteelWall.tscn         # Indestructible walls
│   │   ├── Water.tscn             # Water obstacles
│   │   └── Ice.tscn               # Slippery ice tiles
│   └── ui/
│       ├── HUD.tscn               # Game interface
│       ├── GameOver.tscn          # Game over screen
│       └── StageComplete.tscn     # Stage victory screen
├── scripts/
│   ├── GameManager.gd             # Game state management
│   ├── StageManager.gd            # Stage loading/progression
│   ├── EnemySpawner.gd            # Enemy wave system
│   ├── CollisionManager.gd       # Physics handling
│   └── AudioManager.gd            # Sound management
├── stages/
│   ├── stage_data.json            # All 35 stage layouts
│   ├── custom_stages/             # User-created stages
│   └── stage_templates/           # Stage design patterns
├── assets/
│   ├── sprites/
│   │   ├── tanks.png              # Tank sprite sheet
│   │   ├── terrain.png            # Environment tiles
│   │   ├── ui_elements.png        # Interface graphics
│   │   └── powerups.png           # Power-up icons
│   ├── audio/
│   │   ├── tank_move.wav          # Tank engine sound
│   │   ├── tank_fire.wav          # Cannon fire
│   │   ├── explosion.wav          # Destruction effects
│   │   ├── powerup_collect.wav    # Power-up collection
│   │   └── stage_music.ogg        # Background music
│   └── fonts/
│       └── arcade_font.ttf       # Retro game font
└── project.godot                  # Godot project settings
```
## Core Scripts
### Tank.gd (Base Tank Controller)
```gdscript
extends CharacterBody2D
class_name Tank
@export var speed: float = 100.0
@export var fire_rate: float = 1.0
@export var max_health: int = 1
@export var bullet_speed: float = 200.0
@export var bullet_scene: PackedScene
var current_health: int
var can_shoot: bool = true
var current_direction: Vector2 = Vector2.UP
var is_player: bool = false
var tank_level: int = 1  # 1-4 for different power levels
signal tank_destroyed
signal bullet_fired(bullet_position, bullet_direction)
func _ready():
    current_health = max_health
    if is_player:
        connect("bullet_fired", _on_bullet_fired)
func _physics_process(delta):
    if is_player:
        handle_player_input(delta)
    else:
        handle_ai_movement(delta)
func handle_player_input(delta):
    var input_dir = Vector2.ZERO
    
    if Input.is_action_pressed("move_up"):
        input_dir = Vector2.UP
        current_direction = Vector2.UP
    elif Input.is_action_pressed("move_down"):
        input_dir = Vector2.DOWN
        current_direction = Vector2.DOWN
    elif Input.is_action_pressed("move_left"):
        input_dir = Vector2.LEFT
        current_direction = Vector2.LEFT
    elif Input.is_action_pressed("move_right"):
        input_dir = Vector2.RIGHT
        current_direction = Vector2.RIGHT
    
    if input_dir != Vector2.ZERO:
        velocity = input_dir * speed
        rotation_degrees = get_rotation_from_direction(input_dir)
    else:
        velocity = Vector2.ZERO
    
    move_and_slide()
    
    if Input.is_action_pressed("fire") and can_shoot:
        fire_bullet()
func get_rotation_from_direction(dir: Vector2) -> float:
    match dir:
        Vector2.UP: return 0
        Vector2.RIGHT: return 90
        Vector2.DOWN: return 180
        Vector2.LEFT: return 270
        _: return 0
func fire_bullet():
    if not can_shoot: return
    
    can_shoot = false
    var bullet = bullet_scene.instantiate()
    bullet.setup(global_position, current_direction, bullet_speed, is_player)
    get_tree().current_scene.add_child(bullet)
    
    bullet_fired.emit(global_position, current_direction)
    await get_tree().create_timer(fire_rate).timeout
    can_shoot = true
func take_damage(damage: int = 1):
    current_health -= damage
    if current_health <= 0:
        destroy_tank()
func destroy_tank():
    tank_destroyed.emit()
    create_explosion()
    queue_free()
func create_explosion():
    var explosion = preload("res://scenes/effects/Explosion.tscn").instantiate()
    get_tree().current_scene.add_child(explosion)
    explosion.global_position = global_position
```
### PlayerTank.gd
```gdscript
extends Tank
class_name PlayerTank
@export var player_number: int = 1
var respawn_position: Vector2
var power_up_timer: Timer
var current_power_up: String = ""
func _ready():
    is_player = true
    super._ready()
    setup_input_map()
    power_up_timer = Timer.new()
    add_child(power_up_timer)
    power_up_timer.timeout.connect(_on_power_up_expired)
func setup_input_map():
    var prefix = "player" + str(player_number) + "_"
    # Input actions set in Godot's Input Map
    # player1_move_up, player1_fire, etc.
func apply_power_up(power_type: String):
    current_power_up = power_type
    power_up_timer.start(10.0)  # 10 second duration
    
    match power_type:
        "speed":
            speed *= 1.5
        "rapid_fire":
            fire_rate *= 0.5
        "armor":
            max_health = 2
            current_health = 2
        "double_bullet":
            # Modify fire_bullet to shoot 2 bullets
            pass
func _on_power_up_expired():
    # Reset to base stats
    speed = 100.0
    fire_rate = 1.0
    max_health = 1
    current_health = 1
    current_power_up = ""
func respawn():
    global_position = respawn_position
    current_health = max_health
    visible = true
    set_collision_mask_value(1, true)
```
### EnemyTank.gd
```gdscript
extends Tank
class_name EnemyTank
enum EnemyType { BASIC, FAST, HEAVY, SMART }
@export var enemy_type: EnemyType = EnemyType.BASIC
var target_position: Vector2
var patrol_points: Array[Vector2]
var current_patrol_index: int = 0
var ai_state: String = "patrol"
var shoot_cooldown: float = 2.0
func _ready():
    is_player = false
    super._ready()
    setup_enemy_stats()
    setup_patrol_points()
func setup_enemy_stats():
    match enemy_type:
        EnemyType.BASIC:
            speed = 80.0
            fire_rate = 2.0
            max_health = 1
        EnemyType.FAST:
            speed = 120.0
            fire_rate = 1.5
            max_health = 1
        EnemyType.HEAVY:
            speed = 60.0
            fire_rate = 3.0
            max_health = 2
        EnemyType.SMART:
            speed = 100.0
            fire_rate = 1.8
            max_health = 1
func setup_patrol_points():
    # Generate random patrol points within stage bounds
    for i in range(3):
        patrol_points.append(Vector2(
            randi_range(100, 700),
            randi_range(100, 500)
        ))
func handle_ai_movement(delta):
    match ai_state:
        "patrol":
            patrol_behavior(delta)
        "attack":
            attack_behavior(delta)
        "retreat":
            retreat_behavior(delta)
func patrol_behavior(delta):
    if patrol_points.is_empty():
        return
    
    target_position = patrol_points[current_patrol_index]
    var direction = (target_position - global_position).normalized()
    
    if global_position.distance_to(target_position) < 20:
        current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
    
    velocity = direction * speed
    current_direction = direction
    rotation_degrees = get_rotation_from_direction(direction)
    
    move_and_slide()
    
    # Random shooting while patrolling
    if randf() < 0.01:  # 1% chance per frame
        fire_bullet()
func attack_behavior(delta):
    # Find and attack player
    var player = get_tree().get_first_node_in_group("player")
    if not player:
        ai_state = "patrol"
        return
    
    target_position = player.global_position
    var direction = (target_position - global_position).normalized()
    
    velocity = direction * speed * 0.8  # Slower when attacking
    current_direction = direction
    rotation_degrees = get_rotation_from_direction(direction)
    
    move_and_slide()
    
    # Shoot more frequently when attacking
    if can_shoot and global_position.distance_to(player.global_position) < 300:
        fire_bullet()
func retreat_behavior(delta):
    # Move away from player when health is low
    var player = get_tree().get_first_node_in_group("player")
    if not player:
        ai_state = "patrol"
        return
    
    var direction = (global_position - player.global_position).normalized()
    velocity = direction * speed * 1.2  # Faster when retreating
    current_direction = direction
    rotation_degrees = get_rotation_from_direction(direction)
    
    move_and_slide()
```
### StageManager.gd
```gdscript
extends Node
class_name StageManager
@export var stage_data_file: String = "res://stages/stage_data.json"
var current_stage: int = 1
var max_stages: int = 35
var stage_data: Dictionary
var current_stage_layout: Array
signal stage_completed(stage_number)
signal all_stages_completed
func _ready():
    load_stage_data()
func load_stage_data():
    var file = FileAccess.open(stage_data_file, FileAccess.READ)
    if file:
        var json_string = file.get_as_text()
        file.close()
        var json = JSON.new()
        var parse_result = json.parse(json_string)
        if parse_result == OK:
            stage_data = json.data
        else:
            print("Error parsing stage data")
func load_stage(stage_number: int):
    if stage_number > max_stages:
        all_stages_completed.emit()
        return
    
    current_stage = stage_number
    var stage_key = "stage_" + str(stage_number)
    
    if stage_data.has(stage_key):
        current_stage_layout = stage_data[stage_key]["layout"]
        build_stage_from_layout()
        spawn_enemies_for_stage(stage_number)
func build_stage_from_layout():
    # Clear existing stage
    for child in get_tree().current_scene.get_node("Environment").get_children():
        child.queue_free()
    
    # Build stage from 2D array layout
    for y in range(current_stage_layout.size()):
        for x in range(current_stage_layout[y].size()):
            var tile_type = current_stage_layout[y][x]
            place_tile(x, y, tile_type)
func place_tile(x: int, y: int, tile_type: int):
    var tile_position = Vector2(x * 32, y * 32)
    var tile_node: Node2D
    
    match tile_type:
        0:  # Empty
            return
        1:  # Brick wall
            tile_node = preload("res://scenes/environment/Wall.tscn").instantiate()
        2:  # Steel wall
            tile_node = preload("res://scenes/environment/SteelWall.tscn").instantiate()
        3:  # Water
            tile_node = preload("res://scenes/environment/Water.tscn").instantiate()
        4:  # Ice
            tile_node = preload("res://scenes/environment/Ice.tscn").instantiate()
        5:  # Player base
            tile_node = preload("res://scenes/entities/base/Eagle.tscn").instantiate()
        _:  # Default to empty
            return
    
    tile_node.global_position = tile_position
    get_tree().current_scene.get_node("Environment").add_child(tile_node)
func spawn_enemies_for_stage(stage_number: int):
    var spawner = get_tree().current_scene.get_node("EnemySpawner")
    var enemy_count = min(5 + stage_number, 20)  # Increase difficulty
    spawner.spawn_wave(enemy_count, stage_number)
```
## Stage Data Format (JSON)
```json
{
  "stage_1": {
    "layout": [
      [0,0,0,0,0,0,0,0,0,0,0,0,0],
      [0,1,1,0,0,0,0,0,0,1,1,0,0],
      [0,1,0,0,0,0,0,0,0,0,1,0,0],
      [0,0,0,0,0,0,0,0,0,0,0,0,0],
      [0,0,0,0,0,0,0,0,0,0,0,0,0],
      [0,0,0,0,0,0,0,0,0,0,0,0,0],
      [0,0,0,0,0,0,0,0,0,0,0,0,0],
      [0,0,0,0,0,0,0,0,0,0,0,0,0],
      [0,0,0,0,0,0,0,0,0,0,0,0,0],
      [0,0,0,0,0,0,0,0,0,0,0,0,0],
      [0,0,0,0,0,0,0,0,0,0,0,0,0],
      [0,0,0,0,0,0,5,0,0,0,0,0,0]
    ],
    "enemy_types": ["basic", "basic", "fast"],
    "time_limit": 120
  }
}
```
## Input Configuration
```
Player 1:
- move_up: W key
- move_down: S key  
- move_left: A key
- move_right: D key
- fire: Space bar
Player 2:
- move_up: Up arrow
- move_down: Down arrow
- move_left: Left arrow
- move_right: Right arrow
- fire: Right Control
General:
- pause: Escape key
- start_game: Enter key
```
## Game Mechanics
### Tank Power-ups
- **Helmet**: Temporary invincibility
- **Shovel**: Fortify base walls
- **Star**: Upgrade tank firepower
- **Timer**: Freeze all enemies
- **Grenade**: Destroy all on-screen enemies
### Enemy Types
- **Basic Tank**: Standard speed and firepower
- **Fast Tank**: Quick movement, normal damage
- **Heavy Tank**: Slow but takes 2 hits to destroy
- **Smart Tank**: Tracks player intelligently
### Scoring System
- **Basic Enemy**: 100 points
- **Fast Enemy**: 200 points
- **Heavy Enemy**: 300 points
- **Smart Enemy**: 400 points
- **Power-up**: 500 points
- **Stage Clear**: 1000 points + time bonus
## Performance Optimizations
- **TileMap**: Use Godot's TileMap for efficient terrain rendering
- **Object Pooling**: Reuse bullet and explosion objects
- **LOD System**: Reduce enemy AI complexity at distance
- **Audio Management**: Stream background music, pool sound effects
## Export Settings
- **Target Platforms**: Windows, macOS, Linux, Web, Mobile
- **Resolution**: 832x624 (4:3 aspect ratio, NES-style)
- **Pixel Perfect**: Enable pixel perfect rendering
- **Filter**: Nearest neighbor for crisp pixels
## Development Notes
- **Grid-based Movement**: Tanks snap to 32px grid for authentic feel
- **Frame-based Animation**: 8 FPS tank rotation like original
- **Color Palette**: Limited NES color scheme
- **Sound Design**: 8-bit chiptune style audio
## Future Enhancements
- [ ] Online multiplayer
- [ ] Achievement system
- [ ] Tank customization
- [ ] Additional enemy types
- [ ] Boss battles
- [ ] Level sharing system
## Credits
- **Original Game**: Battle City by Namco (1985)
- **Remake Developer**: Your Name
- **Art**: Pixel art recreation or original sprites
- **Music**: Chiptune composer or licensed tracks
---
*A faithful tribute to the classic NES Battle City, rebuilt for modern platforms using Godot Engine.*

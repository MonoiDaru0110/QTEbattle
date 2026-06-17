class_name QTEProjectile
extends Sprite2D

signal hit_target()

@export var tex_arrow: Texture2D
@export var tex_fireball: Texture2D
@export var tex_bomb: Texture2D
@export var tex_shuriken: Texture2D

var qte_index: int = 0
var progress: float = 0.0:
	set(val):
		progress = val
		_update_trajectory()

var start_pos: Vector2 = Vector2.ZERO
var target_pos: Vector2 = Vector2.ZERO

func _ready() -> void:
	set_projectile_type(qte_index)

func set_projectile_type(index: int) -> void:
	qte_index = index
	
	if not is_inside_tree():
		await ready
		
	var tex = get_texture_for_index(index)
	texture = tex
	queue_redraw()

func get_texture_for_index(index: int) -> Texture2D:
	match index:
		0: return tex_arrow
		1: return tex_fireball
		2: return tex_bomb
		3: return tex_shuriken
	return null

func launch(from: Vector2, to: Vector2, duration: float = 0.8) -> void:
	start_pos = from
	target_pos = to
	progress = 0.0
	position = start_pos
	
	# Initial angle setting (align texture's top direction to target)
	rotation = (target_pos - start_pos).angle() + PI / 2.0
	
	var tween = create_tween()
	tween.tween_property(self, "progress", 1.0, duration).set_trans(Tween.TRANS_LINEAR)
	tween.tween_callback(_on_tween_completed)

func _process(delta: float) -> void:
	# Spin shuriken during flight
	# if qte_index == 3: # Shuriken
	# 	rotation += delta * 15.0
	pass

func _update_trajectory() -> void:
	position = start_pos.lerp(target_pos, progress)

func _on_tween_completed() -> void:
	hit_target.emit()
	queue_free()

func _draw() -> void:
	# Render vector preview shapes if texture is null
	if not texture:
		match qte_index:
			0: # Arrow (drawn facing right horizontally in local space, centered at 0,0)
				var points = PackedVector2Array([
					Vector2(32, 0),
					Vector2(-32, -16),
					Vector2(-16, 0),
					Vector2(-32, 16)
				])
				draw_colored_polygon(points, Color(0.2, 0.4, 0.8))
			1: # Fireball
				draw_circle(Vector2.ZERO, 32.0, Color(0.9, 0.4, 0.1, 0.4))
				draw_circle(Vector2.ZERO, 19.2, Color(0.8, 0.2, 0.2))
			2: # Bomb
				draw_circle(Vector2.ZERO, 25.6, Color(0.8, 0.8, 0.2))
				draw_line(Vector2(4, -4), Vector2(16, -16), Color(0.4, 0.2, 0.1), 3.0)
				draw_circle(Vector2(16, -16), 3.0, Color(0.9, 0.5, 0.1))
			3: # Shuriken
				draw_line(Vector2(-32, 0), Vector2(32, 0), Color(0.2, 0.8, 0.2), 6.0)
				draw_line(Vector2(0, -32), Vector2(0, 32), Color(0.2, 0.8, 0.2), 6.0)
				draw_circle(Vector2.ZERO, 4.0, Color(0.17, 0.11, 0.07))

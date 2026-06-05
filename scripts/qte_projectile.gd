class_name QTEProjectile
extends Control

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

@onready var texture_rect: TextureRect = $TextureRect

func _ready() -> void:
	custom_minimum_size = Vector2(32, 32)
	pivot_offset = Vector2(16, 16)
	if not texture_rect:
		texture_rect = get_node_or_null("TextureRect")
	set_projectile_type(qte_index)

func set_projectile_type(index: int) -> void:
	qte_index = index
	
	if not is_inside_tree():
		await ready
		
	if not texture_rect:
		texture_rect = get_node_or_null("TextureRect")
		
	var tex = get_texture_for_index(index)
	if texture_rect:
		if tex:
			texture_rect.texture = tex
			texture_rect.show()
		else:
			texture_rect.texture = null
			texture_rect.hide()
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
	
	# Initial angle setting (mostly for arrows to face forward)
	if qte_index == 0: # Arrow
		rotation = (target_pos - start_pos).angle()
	else:
		rotation = 0.0
	
	var tween = create_tween()
	tween.tween_property(self, "progress", 1.0, duration).set_trans(Tween.TRANS_LINEAR)
	tween.tween_callback(_on_tween_completed)

func _process(delta: float) -> void:
	# Spin shuriken during flight
	if qte_index == 3: # Shuriken
		rotation += delta * 15.0

func _update_trajectory() -> void:
	var base_pos = start_pos.lerp(target_pos, progress)
	
	match qte_index:
		1: # Fireball (sine wave wiggle perpendicular to flight direction)
			var dir = (target_pos - start_pos).normalized()
			var normal = Vector2(-dir.y, dir.x)
			var wave = sin(progress * PI * 3.0) * 20.0 # 3 wave periods, 20px amplitude
			base_pos += normal * wave
		2: # Bomb (parabolic arc)
			var peak_height = 120.0
			var arc = 4.0 * peak_height * progress * (1.0 - progress)
			base_pos.y -= arc
			
	position = base_pos

func _on_tween_completed() -> void:
	hit_target.emit()
	queue_free()

func _draw() -> void:
	# Render vector preview shapes if texture is null
	if not texture_rect or not texture_rect.texture:
		var size_half = size / 2.0
		match qte_index:
			0: # Arrow (drawn facing right horizontally in local space)
				var points = PackedVector2Array([
					Vector2(size.x, size_half.y),
					Vector2(0, size_half.y * 0.4),
					Vector2(size.x * 0.2, size_half.y),
					Vector2(0, size.y - size_half.y * 0.4)
				])
				draw_colored_polygon(points, Color(0.2, 0.4, 0.8))
			1: # Fireball
				draw_circle(size_half, size_half.x, Color(0.9, 0.4, 0.1, 0.4))
				draw_circle(size_half, size_half.x * 0.6, Color(0.8, 0.2, 0.2))
			2: # Bomb
				draw_circle(size_half, size_half.x * 0.8, Color(0.8, 0.8, 0.2))
				draw_line(size_half + Vector2(4, -4), size_half + Vector2(12, -12), Color(0.4, 0.2, 0.1), 3.0)
				draw_circle(size_half + Vector2(12, -12), 3.0, Color(0.9, 0.5, 0.1))
			3: # Shuriken
				var w = size.x
				var h = size.y
				draw_line(Vector2(0, size_half.y), Vector2(w, size_half.y), Color(0.2, 0.8, 0.2), 6.0)
				draw_line(Vector2(size_half.x, 0), Vector2(size_half.x, h), Color(0.2, 0.8, 0.2), 6.0)
				draw_circle(size_half, 4.0, Color(0.17, 0.11, 0.07))

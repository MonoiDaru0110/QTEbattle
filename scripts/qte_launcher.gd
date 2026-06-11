class_name QTELauncher
extends Control

@export var tex_bowgun: Texture2D
@export var tex_dragon: Texture2D
@export var tex_cannon: Texture2D
@export var tex_hand: Texture2D

var qte_index: int = 0

@onready var texture_rect: TextureRect = $TextureRect

func _ready() -> void:
	custom_minimum_size = Vector2(64, 64)
	pivot_offset = custom_minimum_size / 2.0
	
	if not texture_rect:
		texture_rect = get_node_or_null("TextureRect")
	set_qte_type(qte_index)




func set_qte_type(index: int) -> void:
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
		0: return tex_bowgun
		1: return tex_dragon
		2: return tex_cannon
		3: return tex_hand
	return null

func _draw() -> void:
	# Fallback colored drawing if texture is missing
	if not texture_rect or not texture_rect.texture:
		var color = Color.WHITE
		match qte_index:
			0: color = Color(0.2, 0.4, 0.8) # Blue: Bowgun
			1: color = Color(0.8, 0.2, 0.2) # Red: Dragon
			2: color = Color(0.8, 0.8, 0.2) # Yellow: Cannon
			3: color = Color(0.2, 0.8, 0.2) # Green: Hand
		draw_rect(Rect2(Vector2.ZERO, size), color)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.17, 0.11, 0.07, 1.0), false, 4.0)

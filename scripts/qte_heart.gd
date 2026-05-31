extends Control

@export var heart_color: Color = Color(0.78, 0.20, 0.16, 1.0) # Red
@export var border_color: Color = Color(0.17, 0.11, 0.07, 1.0) # Espresso Brown
@export var outline_width: float = 5.0
@export var size_multiplier: float = 2.5

func _ready() -> void:
	custom_minimum_size = Vector2(80, 80)
	# Center the pivot for scale animations
	pivot_offset = custom_minimum_size / 2.0

func _draw() -> void:
	var center = size / 2.0
	var points = PackedVector2Array()
	var steps = 40
	
	# Math equation for a perfect, gorgeous vector heart
	for i in range(steps + 1):
		var t = (i / float(steps)) * TAU
		var x = 16 * pow(sin(t), 3)
		# Negate y because screen y goes down
		var y = -(13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t))
		points.append(center + Vector2(x, y) * size_multiplier)
		
	# Draw filled heart polygon
	draw_polygon(points, PackedColorArray([heart_color]))
	
	# Draw thick outline polyline (closed)
	var closed_points = points
	closed_points.append(points[0])
	draw_polyline(closed_points, border_color, outline_width, true)

extends Control

# Groups for QTE button selection
const GROUP_ABXY = ["qte_a", "qte_b", "qte_x", "qte_y"]
const GROUP_DIR = ["qte_up", "qte_down", "qte_left", "qte_right"]
const GROUP_L_SHOULDER = ["qte_l1", "qte_l2"]
const GROUP_R_SHOULDER = ["qte_r1", "qte_r2"]
const ALL_BUTTONS = GROUP_ABXY + GROUP_DIR + GROUP_L_SHOULDER + GROUP_R_SHOULDER

# Player stats
var player_max_hp: int = 1250
var player_hp: int = 1250

var stats = {
	"single": { "atk": 100, "hits": 1, "name": "通常QTE" },
	"simultaneous": { "atk": 150, "hits": 2, "name": "同時押しQTE" },
	"timing": { "atk": 250, "hits": 1, "name": "タイミングQTE" },
	"mash": { "atk": 40, "hits": 6, "name": "連打QTE" },
	"finish": { "atk": 500, "hits": 3, "name": "QTEフィニッシュ" }
}

# Enemy stats
var enemy_max_hp: int = 32150
var enemy_hp: int = 32150
var stage: int = 1

# QTE execution tracking
var active_qte_queue: Array = []
var active_qte_index: int = -1
var is_active: bool = false
var sequence_duration: float = 6.0
var time_left: float = 6.0

# Node references
@onready var qte_display: QTEDisplay = $BattleArea/QTEDisplayContainer/QTEDisplay

# Enemy HUD elements
@onready var enemy_heart: Control = $BattleArea/EnemyHUD/EnemyHeart
@onready var enemy_hp_label: Label = $BattleArea/EnemyHUD/HPLabel
@onready var enemy_icon: TextureRect = $BattleArea/EnemyIcon

# Player HUD elements
@onready var player_heart: Control = $BattleArea/PlayerHUD/PlayerHeart
@onready var player_hp_label: Label = $BattleArea/PlayerHUD/HPLabel

# Right Panel elements (Stats & Stage info)
@onready var stat_grid: VBoxContainer = $StatsPanel/MarginContainer/VBoxContainer/StatGrid
@onready var stage_label: Label = $StatsPanel/MarginContainer/VBoxContainer/StageLabel
@onready var defeat_label: Label = $StatsPanel/MarginContainer/VBoxContainer/DefeatLabel

# Banners and Screen Controls
@onready var banner_label: Label = $BattleArea/BannerLabel
@onready var game_over_panel: ColorRect = $GameOverPanel
@onready var retry_button: Button = $GameOverPanel/VBoxContainer/RetryButton

# Launcher containers (one per QTE type, placed on screen edges)
@onready var launcher_single: QTELauncherContainer = $QTELauncherContainers/SingleQTELauncherContainer
@onready var launcher_simultaneous: QTELauncherContainer = $QTELauncherContainers/SimultaneousQTELauncherContainer
@onready var launcher_timing: QTELauncherContainer = $QTELauncherContainers/TimingQTELauncherContainer
@onready var launcher_mash: QTELauncherContainer = $QTELauncherContainers/MashQTELauncherContainer2

# Dynamic visual effects lists
var active_slashes: Array = []
var active_particles: Array = []
var is_screenshaking: bool = false
var shake_intensity: float = 0.0

func _ready() -> void:
	_init_inputs()
	setup_styles()
	
	# Connect buttons
	retry_button.pressed.connect(_on_retry_pressed)
	
	# Configure retro Final Fantasy white-flash shader material programmatically
	setup_enemy_flash_shader()
	
	# Initial UI updates
	update_hud()
	update_stats_panel()
	
	banner_label.text = ""
	game_over_panel.hide()
	
	# Setup launchers based on current stats
	setup_launchers()
	
	# Wait a short moment and start first battle sequence
	await get_tree().create_timer(1.0).timeout
	start_new_battle_sequence()

func setup_enemy_flash_shader() -> void:
	var shader = Shader.new()
	shader.code = """shader_type canvas_item;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	COLOR = texture(TEXTURE, UV);
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), flash_amount);
}"""
	var mat = ShaderMaterial.new()
	mat.shader = shader
	enemy_icon.material = mat
	# Center the pivot offset
	enemy_icon.pivot_offset = enemy_icon.custom_minimum_size / 2.0

func _init_inputs() -> void:
	var input_mappings = {
		"qte_up": [
			{"type": "key", "code": KEY_UP},
			{"type": "key", "code": KEY_W},
			{"type": "joy", "button": JOY_BUTTON_DPAD_UP}
		],
		"qte_down": [
			{"type": "key", "code": KEY_DOWN},
			{"type": "key", "code": KEY_S},
			{"type": "joy", "button": JOY_BUTTON_DPAD_DOWN}
		],
		"qte_left": [
			{"type": "key", "code": KEY_LEFT},
			{"type": "key", "code": KEY_A},
			{"type": "joy", "button": JOY_BUTTON_DPAD_LEFT}
		],
		"qte_right": [
			{"type": "key", "code": KEY_RIGHT},
			{"type": "key", "code": KEY_D},
			{"type": "joy", "button": JOY_BUTTON_DPAD_RIGHT}
		],
		"qte_a": [
			{"type": "key", "code": KEY_K},
			{"type": "key", "code": KEY_Z},
			{"type": "key", "code": KEY_SPACE},
			{"type": "joy", "button": JOY_BUTTON_A}
		],
		"qte_b": [
			{"type": "key", "code": KEY_L},
			{"type": "key", "code": KEY_X},
			{"type": "joy", "button": JOY_BUTTON_B}
		],
		"qte_x": [
			{"type": "key", "code": KEY_J},
			{"type": "key", "code": KEY_C},
			{"type": "joy", "button": JOY_BUTTON_X}
		],
		"qte_y": [
			{"type": "key", "code": KEY_I},
			{"type": "key", "code": KEY_V},
			{"type": "joy", "button": JOY_BUTTON_Y}
		],
		"qte_l1": [
			{"type": "key", "code": KEY_Q},
			{"type": "joy", "button": JOY_BUTTON_LEFT_SHOULDER}
		],
		"qte_l2": [
			{"type": "key", "code": KEY_1},
			{"type": "joy_axis", "axis": JOY_AXIS_TRIGGER_LEFT}
		],
		"qte_r1": [
			{"type": "key", "code": KEY_E},
			{"type": "joy", "button": JOY_BUTTON_RIGHT_SHOULDER}
		],
		"qte_r2": [
			{"type": "key", "code": KEY_3},
			{"type": "joy_axis", "axis": JOY_AXIS_TRIGGER_RIGHT}
		]
	}

	for action in input_mappings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		else:
			InputMap.erase_action(action)
			InputMap.add_action(action)
			
		for mapping in input_mappings[action]:
			if mapping["type"] == "key":
				var ev = InputEventKey.new()
				ev.keycode = mapping["code"]
				InputMap.action_add_event(action, ev)
			elif mapping["type"] == "joy":
				var ev = InputEventJoypadButton.new()
				ev.button_index = mapping["button"]
				InputMap.action_add_event(action, ev)
			elif mapping["type"] == "joy_axis":
				var ev = InputEventJoypadMotion.new()
				ev.axis = mapping["axis"]
				ev.axis_value = 1.0
				InputMap.action_add_event(action, ev)

func setup_launchers() -> void:
	# Map: QTE stat key -> (launcher container, qte_index for QTELauncher)
	# qte_index: 0=Bowgun(single), 1=Dragon(simultaneous), 2=Cannon(timing), 3=Hand(mash)
	var launcher_map = [
		{ "container": launcher_single,       "qte_index": 0, "stat_key": "single" },
		{ "container": launcher_simultaneous, "qte_index": 1, "stat_key": "simultaneous" },
		{ "container": launcher_timing,       "qte_index": 2, "stat_key": "timing" },
		{ "container": launcher_mash,         "qte_index": 3, "stat_key": "mash" },
	]
	
	for entry in launcher_map:
		var container: QTELauncherContainer = entry["container"]
		var qte_index: int = entry["qte_index"]
		var hits: int = stats[entry["stat_key"]]["hits"]
		
		# Clear existing launchers
		for child in container.get_children():
			child.queue_free()
		
		# Add one launcher per hit
		for i in range(hits):
			container.add_launcher(qte_index)

func setup_styles() -> void:
	# Styled panels using our warm cream and brownish palette
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0.96, 0.949, 0.922, 1.0) # Warm Cream background
	add_theme_stylebox_override("panel", bg_style)

func update_hud() -> void:
	# Update numerical values
	enemy_hp_label.text = str(enemy_hp)
	player_hp_label.text = str(player_hp)

func update_stats_panel() -> void:
	stage_label.text = "STAGE %d" % stage
	defeat_label.text = "討伐数: %d" % (stage - 1)
	
	# Clear stat items first
	for child in stat_grid.get_children():
		stat_grid.remove_child(child)
		child.queue_free()
		
	# Populate player QTE stats
	for key in ["single", "simultaneous", "timing", "mash", "finish"]:
		var data = stats[key]
		var item = HBoxContainer.new()
		item.add_theme_constant_override("separation", 10)
		
		var name_label = Label.new()
		name_label.text = "・ " + data.name + ":"
		name_label.add_theme_color_override("font_color", Color(0.29, 0.208, 0.145, 1.0))
		name_label.add_theme_font_size_override("font_size", 16)
		name_label.custom_minimum_size.x = 180
		
		var val_label = Label.new()
		val_label.text = "%3d ATK  ×  %d HITS" % [data.atk, data.hits]
		val_label.add_theme_color_override("font_color", Color(0.835, 0.545, 0.263, 1.0)) # Caramel text
		val_label.add_theme_font_size_override("font_size", 16)
		
		item.add_child(name_label)
		item.add_child(val_label)
		stat_grid.add_child(item)

func _process(delta: float) -> void:
	# Update screenshake
	if is_screenshaking:
		shake_intensity = lerp(shake_intensity, 0.0, delta * 8.0)
		if shake_intensity < 0.2:
			is_screenshaking = false
			shake_intensity = 0.0
			position = Vector2.ZERO
		else:
			position = Vector2(randf_range(-shake_intensity, shake_intensity), randf_range(-shake_intensity, shake_intensity))

	# Update active QTE sequence timer
	if is_active:
		time_left -= delta
		qte_display.update_timer(time_left)
		
		if time_left <= 0.0:
			fail_sequence("タイムアップ！")
			
	# Update custom visual slashes
	var slashes_to_keep = []
	for slash in active_slashes:
		slash.progress += delta * 6.0 # Fast animation
		if slash.progress < 1.0:
			slashes_to_keep.append(slash)
	active_slashes = slashes_to_keep
	
	# Update dynamic particles
	var parts_to_keep = []
	for p in active_particles:
		p.pos += p.vel * delta
		p.vel.y += 900.0 * delta # Gravity
		p.life -= delta
		if p.life > 0:
			parts_to_keep.append(p)
	active_particles = parts_to_keep
	
	if not active_slashes.is_empty() or not active_particles.is_empty():
		queue_redraw()

func _draw() -> void:
	# 1. Draw slashes across enemy heart
	for slash in active_slashes:
		var p = slash.progress
		var current_end = slash.start.lerp(slash.end, p)
		# Draw thick white/caramel core with dark outline
		draw_line(slash.start, current_end, Color(0.17, 0.11, 0.07, 1.0), slash.width + 4.0, true)
		draw_line(slash.start, current_end, slash.color, slash.width, true)
		
	# 2. Draw vector particles
	for p in active_particles:
		var alpha = p.life / p.max_life
		var col = p.color
		col.a = alpha
		draw_circle(p.pos, p.size * alpha, col)

func trigger_screenshake(intensity: float) -> void:
	is_screenshaking = true
	shake_intensity = intensity

func spawn_particles(pos: Vector2, color: Color, count: int = 15) -> void:
	for i in range(count):
		var angle = randf_range(0, TAU)
		var speed = randf_range(150, 480)
		var particle = {
			"pos": pos,
			"vel": Vector2(cos(angle), sin(angle)) * speed,
			"color": color,
			"life": randf_range(0.3, 0.5),
			"max_life": 0.5,
			"size": randf_range(5.0, 9.0)
		}
		active_particles.append(particle)
	queue_redraw()

func trigger_hit_slash(center: Vector2, count: int = 1) -> void:
	for i in range(count):
		var angle = randf_range(-PI/6, PI/6) + (PI/2 if randf() > 0.5 else 0)
		var length = randf_range(120, 240)
		var offset = Vector2(cos(angle), sin(angle)) * (length / 2.0)
		var slash = {
			"start": center - offset,
			"end": center + offset,
			"progress": 0.0,
			"color": Color(1.0, 0.95, 0.90, 1.0), # Bright warm slash
			"width": randf_range(8.0, 14.0)
		}
		active_slashes.append(slash)
	queue_redraw()

func spawn_damage_number(amount: int, center_pos: Vector2, is_finish: bool = false, is_player: bool = false) -> void:
	var label = Label.new()
	label.text = str(amount)
	
	# Layout styling
	label.add_theme_font_size_override("font_size", 54 if is_finish else 38)
	
	var text_color = Color(0.835, 0.545, 0.263, 1.0) # Caramel for criticals
	if is_player:
		text_color = Color(0.72, 0.333, 0.278, 1.0) # Terracotta red for player被弾
	elif not is_finish:
		text_color = Color(0.29, 0.208, 0.145, 1.0) # Espresso Brown for regular hits
		
	label.add_theme_color_override("font_color", text_color)
	label.add_theme_color_override("font_shadow_color", Color(0.96, 0.949, 0.922, 1.0))
	label.add_theme_constant_override("shadow_offset_x", 3)
	label.add_theme_constant_override("shadow_offset_y", 3)
	
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	
	# Spawn at fixed position (perfectly centered)
	label.custom_minimum_size = Vector2(200, 60)
	label.position = center_pos - Vector2(100, 30)
	add_child(label)
	
	# Animation: Rise straight up
	var target_y = label.position.y - 180.0
	var tween = create_tween().set_parallel(true)
	
	label.scale = Vector2(0.6, 0.6)
	label.pivot_offset = Vector2(100, 30)
	
	tween.tween_property(label, "position:y", target_y, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "scale", Vector2(1.2, 1.2) if is_finish else Vector2(1.0, 1.0), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.chain().tween_property(label, "modulate:a", 0.0, 0.3)
	
	tween.chain().tween_callback(label.queue_free)

func start_new_battle_sequence() -> void:
	if player_hp <= 0 or enemy_hp <= 0:
		return
		
	banner_label.text = ""
	generate_qte_sequence(randi_range(3, 5))

func generate_qte_sequence(length: int = 4) -> void:
	active_qte_queue.clear()
	
	# Determine base sequence timer (ample time to feel tactical)
	sequence_duration = length * 1.6
	time_left = sequence_duration
	
	# Random generation mimicking qte_playground logic
	for i in range(length):
		var qte_data = {}
		var chosen_type
		
		if i == length - 1:
			# Last unit is a weighted random selection,连打 is 50%
			var last_allowed = [
				QTEUnit.QTEType.SINGLE,
				QTEUnit.QTEType.SINGLE,
				QTEUnit.QTEType.SINGLE,
				QTEUnit.QTEType.SIMULTANEOUS,
				QTEUnit.QTEType.TIMING,
				QTEUnit.QTEType.MASH,
				QTEUnit.QTEType.MASH,
				QTEUnit.QTEType.MASH,
				QTEUnit.QTEType.MASH,
				QTEUnit.QTEType.MASH,
			]
			chosen_type = last_allowed[randi() % last_allowed.size()]
		else:
			var allowed_types: Array
			if i == 0:
				# Timing QTE never appears first
				allowed_types = [
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SIMULTANEOUS,
				]
			else:
				allowed_types = [
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SINGLE,
					QTEUnit.QTEType.SIMULTANEOUS,
					QTEUnit.QTEType.TIMING
				]
			chosen_type = allowed_types[randi() % allowed_types.size()]
			
		qte_data["type"] = chosen_type
		
		# Button selection rules
		match chosen_type:
			QTEUnit.QTEType.SINGLE:
				var btn = ALL_BUTTONS[randi() % ALL_BUTTONS.size()]
				qte_data["buttons"] = [btn]
				
			QTEUnit.QTEType.SIMULTANEOUS:
				var groups = [GROUP_ABXY, GROUP_DIR, GROUP_L_SHOULDER, GROUP_R_SHOULDER]
				groups.shuffle()
				var btn1 = groups[0][randi() % groups[0].size()]
				var btn2 = groups[1][randi() % groups[1].size()]
				qte_data["buttons"] = [btn1, btn2]
				
			QTEUnit.QTEType.TIMING:
				var btn = GROUP_ABXY[randi() % GROUP_ABXY.size()]
				qte_data["buttons"] = [btn]
				qte_data["timing_duration"] = 1.5
				
			QTEUnit.QTEType.MASH:
				var allowed_mash = GROUP_ABXY + ["qte_l1", "qte_r1"]
				var btn = allowed_mash[randi() % allowed_mash.size()]
				qte_data["buttons"] = [btn]
				qte_data["mash_count"] = randi_range(4, 7)
				
		active_qte_queue.append(qte_data)
		
	# Bind QTEDisplay UI
	qte_display.setup_sequence(active_qte_queue, sequence_duration)
	
	# Connect resolution signals
	for k in range(qte_display.qte_units.size()):
		var unit = qte_display.qte_units[k]
		if unit.qte_resolved.is_connected(_on_unit_resolved):
			unit.qte_resolved.disconnect(_on_unit_resolved)
		unit.qte_resolved.connect(_on_unit_resolved.bind(k))
		
		if unit.qte_mashed.is_connected(_on_unit_mashed):
			unit.qte_mashed.disconnect(_on_unit_mashed)
		unit.qte_mashed.connect(_on_unit_mashed)
		
	# Start execution
	is_active = true
	active_qte_index = 0
	qte_display.qte_units[0].activate()

func _on_unit_mashed() -> void:
	trigger_screenshake(2.0)

func _on_unit_resolved(success: bool, index: int) -> void:
	if not is_active or index != active_qte_index:
		return
		
	if not success:
		fail_sequence("QTEミス！")
		return
		
	# Apply attack corresponding to this QTE unit
	var current_qte = active_qte_queue[index]
	var key = "single"
	match current_qte["type"]:
		QTEUnit.QTEType.SINGLE: key = "single"
		QTEUnit.QTEType.SIMULTANEOUS: key = "simultaneous"
		QTEUnit.QTEType.TIMING: key = "timing"
		QTEUnit.QTEType.MASH: key = "mash"
		
	perform_player_attack(key)
	
	# Check progress
	active_qte_index += 1
	if active_qte_index >= qte_display.qte_units.size():
		success_sequence()
	else:
		qte_display.update_active_index(active_qte_index)

func perform_player_attack(stat_key: String) -> void:
	var stat_data = stats[stat_key]
	var dmg_per_hit = stat_data.atk
	var hits_count = stat_data.hits
	
	# Animate visual hits at the center of the enemy icon!
	var icon_center = enemy_icon.global_position + enemy_icon.custom_minimum_size / 2.0
	
	# Multi-hit queue simulation
	for h in range(hits_count):
		# Rapid successive hitting delay
		await get_tree().create_timer(h * 0.08).timeout
		if enemy_hp <= 0:
			break
			
		enemy_hp = max(0, enemy_hp - dmg_per_hit)
		update_hud()
		
		# Visual hits centered on the enemy icon
		spawn_damage_number(dmg_per_hit, icon_center, stat_key == "finish")
		spawn_particles(icon_center, Color(0.78, 0.20, 0.16, 1.0), 8) # Red splash sparks
		trigger_hit_slash(icon_center, 1)
		trigger_screenshake(6.0 if stat_key == "finish" else 2.5)
		
		# Retro Final Fantasy style rapid white flashing on hit
		if enemy_icon.material:
			var flash_tween = create_tween()
			flash_tween.tween_method(func(val: float): enemy_icon.material.set_shader_parameter("flash_amount", val), 0.0, 1.0, 0.04)
			flash_tween.tween_method(func(val: float): enemy_icon.material.set_shader_parameter("flash_amount", val), 1.0, 0.0, 0.04)
			flash_tween.tween_method(func(val: float): enemy_icon.material.set_shader_parameter("flash_amount", val), 0.0, 1.0, 0.04)
			flash_tween.tween_method(func(val: float): enemy_icon.material.set_shader_parameter("flash_amount", val), 1.0, 0.0, 0.08)
		
		# Quick punchy scale animation on enemy icon
		var icon_tween = create_tween()
		icon_tween.tween_property(enemy_icon, "scale", Vector2(0.9, 0.9), 0.04)
		icon_tween.tween_property(enemy_icon, "scale", Vector2(1.0, 1.0), 0.04)
		
		# Minor bounce on enemy heart as well
		var heart_tween = create_tween()
		heart_tween.tween_property(enemy_heart, "scale", Vector2(0.9, 0.9), 0.04)
		heart_tween.tween_property(enemy_heart, "scale", Vector2(1.0, 1.0), 0.04)
		
		# If defeated midway
		if enemy_hp <= 0:
			handle_enemy_defeat()
			break

func success_sequence() -> void:
	is_active = false
	qte_display.play_success_fx()
	
	# Wait a short moment and deliver the devastating QTE Finish!
	await get_tree().create_timer(0.2).timeout
	if enemy_hp > 0:
		perform_player_attack("finish")
		
	# Wait for final damage animations to roll, then check next loop
	await get_tree().create_timer(1.2).timeout
	if enemy_hp > 0:
		start_new_battle_sequence()

func fail_sequence(reason: String) -> void:
	is_active = false
	qte_display.play_failed_fx()
	
	# Counter-attack from enemy
	var counter_damage = int((80 + stage * 25) * randf_range(0.9, 1.1))
	banner_label.text = "ENEMY COUNTER!"
	banner_label.add_theme_color_override("font_color", Color(0.72, 0.333, 0.278, 1.0)) # Terracotta
	
	# Bullet trace / line effect from enemy down to player
	var e_center = enemy_heart.global_position + enemy_heart.size / 2.0
	var p_center = player_heart.global_position + player_heart.size / 2.0
	
	var bullet_slash = {
		"start": e_center,
		"end": p_center,
		"progress": 0.0,
		"color": Color(0.72, 0.333, 0.278, 1.0),
		"width": 8.0
	}
	active_slashes.append(bullet_slash)
	queue_redraw()
	
	# Wait for trace impact
	await get_tree().create_timer(0.2).timeout
	
	# Apply damage to player
	player_hp = max(0, player_hp - counter_damage)
	update_hud()
	
	# Player hit feedback
	spawn_damage_number(counter_damage, p_center, false, true)
	spawn_particles(p_center, Color(0.29, 0.208, 0.145, 1.0), 12) # Cocoa sparks
	trigger_screenshake(12.0)
	
	# Wiggle wiggle tween on player heart
	var wt = create_tween()
	var op = player_heart.position
	for k in range(4):
		wt.tween_property(player_heart, "position", op + Vector2(randf_range(-10, 10), randf_range(-5, 5)), 0.04)
	wt.tween_property(player_heart, "position", op, 0.04)
	
	# Check Player status
	if player_hp <= 0:
		handle_game_over()
	else:
		# Auto restart sequence after brief recovery
		await get_tree().create_timer(1.2).timeout
		start_new_battle_sequence()

func handle_enemy_defeat() -> void:
	is_active = false
	banner_label.text = "STAGE CLEAR!"
	banner_label.add_theme_color_override("font_color", Color(0.29, 0.208, 0.145, 1.0))
	
	# Defeat explosion at the center of the enemy icon!
	var icon_center = enemy_icon.global_position + enemy_icon.custom_minimum_size / 2.0
	spawn_particles(icon_center, Color(0.835, 0.545, 0.263, 1.0), 40) # Golden fireworks
	
	# Spin, scale down, and fly away for both heart and icon!
	var tween = create_tween().set_parallel(true)
	tween.tween_property(enemy_heart, "scale", Vector2.ZERO, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(enemy_heart, "rotation", 8.0, 0.8)
	tween.tween_property(enemy_icon, "scale", Vector2.ZERO, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(enemy_icon, "rotation", 8.0, 0.8)
	
	# Scale punchclear banner text
	var bt = create_tween()
	bt.tween_property(banner_label, "scale", Vector2(1.3, 1.3), 0.15)
	bt.tween_property(banner_label, "scale", Vector2(1.0, 1.0), 0.15)
	
	await get_tree().create_timer(1.5).timeout
	
	# Advance stage and scale enemy maximum HP
	stage += 1
	enemy_max_hp = int(32150 * pow(1.25, stage - 1))
	enemy_hp = enemy_max_hp
	
	# Partial recovery for player
	player_hp = min(player_max_hp, player_hp + 400)
	
	# Reset visual nodes
	enemy_heart.scale = Vector2.ONE
	enemy_heart.rotation = 0.0
	enemy_icon.scale = Vector2.ONE
	enemy_icon.rotation = 0.0
	enemy_icon.material.set_shader_parameter("flash_amount", 0.0)
	
	# Refresh HUDS
	update_hud()
	update_stats_panel()
	
	# Start next wave
	start_new_battle_sequence()

func handle_game_over() -> void:
	is_active = false
	game_over_panel.show()
	game_over_panel.modulate.a = 0.0
	
	var tween = create_tween()
	tween.tween_property(game_over_panel, "modulate:a", 1.0, 0.5)

func _on_retry_pressed() -> void:
	# Hide overlay
	game_over_panel.hide()
	
	# Reset states
	player_hp = player_max_hp
	stage = 1
	enemy_max_hp = 32150
	enemy_hp = enemy_max_hp
	
	# Reset visual nodes
	enemy_heart.scale = Vector2.ONE
	enemy_heart.rotation = 0.0
	enemy_icon.scale = Vector2.ONE
	enemy_icon.rotation = 0.0
	enemy_icon.material.set_shader_parameter("flash_amount", 0.0)
	
	update_hud()
	update_stats_panel()
	
	# Restart battle sequence
	start_new_battle_sequence()

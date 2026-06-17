class_name QTELauncherContainer
extends Control

const LAUNCHER_SCENE = preload("res://scenes/qte_launcher.tscn")

# Orbit configuration parameters
@export var base_radius: float = 240.0
@export var radius_step: float = 80.0
@export var launcher_size: float = 64.0
@export var spacing: float = 20.0
@export var linear_speed: float = 19.2 # Constant tangential speed (px/s) across all orbits

# Array holding dynamic Control nodes for each orbit
var orbit_containers: Array[Control] = []

func _ready() -> void:
	# Set size to zero so the local origin is exactly the center of rotation
	custom_minimum_size = Vector2.ZERO
	size = Vector2.ZERO

func _process(delta: float) -> void:
	# Rotate orbit containers with alternating directions
	for i in range(orbit_containers.size()):
		var orbit = orbit_containers[i]
		if is_instance_valid(orbit):
			# Get the radius of the current orbit to compute correct angular velocity
			var radius = get_orbit_radius(i)
			# Angular velocity (omega = v / r) to keep tangential speed constant
			var angular_velocity = linear_speed / radius
			
			var direction = 1.0 if (i % 2 == 0) else -1.0
			orbit.rotation += direction * angular_velocity * delta


# Calculates the maximum number of launchers an orbit can hold based on its circumference
func get_orbit_capacity(orbit_index: int) -> int:
	var r = base_radius + orbit_index * radius_step
	var circumference = 2.0 * PI * r
	var slot_width = launcher_size + spacing
	return int(floor(circumference / slot_width))

# Gets the radius for a given orbit index
func get_orbit_radius(orbit_index: int) -> float:
	return base_radius + orbit_index * radius_step

# Clears all launcher instances and orbit containers
func clear_launchers() -> void:
	for orbit in orbit_containers:
		if is_instance_valid(orbit):
			orbit.queue_free()
	orbit_containers.clear()

# Spawns a launcher in the first available (inner-most) orbit that is not full
func add_launcher_to_orbits(qte_index: int) -> void:
	var orbit_index = 0
	while true:
		var capacity = get_orbit_capacity(orbit_index)
		
		# Find or prepare the container for this orbit
		while orbit_containers.size() <= orbit_index:
			var new_orbit = Control.new()
			new_orbit.name = "Orbit_%d" % orbit_containers.size()
			new_orbit.custom_minimum_size = Vector2.ZERO
			new_orbit.size = Vector2.ZERO
			add_child(new_orbit)
			orbit_containers.append(new_orbit)
			
		var orbit_container = orbit_containers[orbit_index]
		var current_count = orbit_container.get_child_count()
		
		if current_count < capacity:
			# Space available in this orbit! Spawn it here.
			_spawn_in_orbit(orbit_container, orbit_index, qte_index, capacity)
			break
		
		# Try next outer orbit
		orbit_index += 1

func _spawn_in_orbit(orbit_container: Control, orbit_index: int, qte_index: int, capacity: int) -> void:
	# Find currently occupied slots to prevent duplicate assignments
	var occupied_slots = []
	for child in orbit_container.get_children():
		if child.has_meta("slot_index"):
			occupied_slots.append(child.get_meta("slot_index"))
			
	# Identify all available free slots
	var free_slots = []
	for s in range(capacity):
		if not s in occupied_slots:
			free_slots.append(s)
			
	if free_slots.is_empty():
		return # Defensively prevent infinite loop/crash if capacity check was somehow bypassed
		
	# Select a random free slot
	var chosen_slot = free_slots[randi() % free_slots.size()]
	
	# Instantiate and configure launcher
	var launcher = LAUNCHER_SCENE.instantiate()
	orbit_container.add_child(launcher)
	launcher.set_qte_type(qte_index)
	
	# Calculate angle based on the chosen slot index
	var angle = chosen_slot * (TAU / capacity)
	var radius = get_orbit_radius(orbit_index)
	
	# Position at target angle and radius, offset by half size for centering
	var half_size = Vector2(launcher_size, launcher_size) / 2.0
	launcher.position = Vector2(cos(angle), sin(angle)) * radius - half_size
	
	# Rotate launcher so that the top direction points towards the local center (0, 0)
	launcher.rotation = angle - PI/2
	
	# Remember the slot index on the launcher node metadata
	launcher.set_meta("slot_index", chosen_slot)

# Gets all launcher instances currently orbiting that match the given qte_index
func get_launchers_by_type(target_qte_index: int) -> Array[QTELauncher]:
	var result: Array[QTELauncher] = []
	for orbit in orbit_containers:
		if is_instance_valid(orbit):
			for child in orbit.get_children():
				if child is QTELauncher and child.qte_index == target_qte_index:
					result.append(child)
	return result

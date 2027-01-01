extends Node3D

const ARENA_SIZE: float = 24.0
const BALL_START := Vector3(0.0, 1.15, 0.0)
const CAMERA_DISTANCE: float = 13.0

var ball: RigidBody3D
var camera: Camera3D
var physics_objects: Array[RigidBody3D] = []
var initial_states: Array[Dictionary] = []
var camera_yaw: float = 0.0
var camera_pitch: float = -0.48
var camera_distance: float = CAMERA_DISTANCE
var joystick_vector := Vector2.ZERO
var joystick_touch_id: int = -1
var camera_touch_id: int = -1
var camera_dragging: bool = false
var joystick_base: Panel
var joystick_knob: Panel
var joystick_center := Vector2(112.0, 0.0)
var joystick_radius: float = 55.0
var ui_layer: CanvasLayer

func _ready() -> void:
	create_environment()
	create_lighting()
	create_arena()
	create_ball()
	create_test_block()
	create_sticks()
	create_camera()
	create_controls()
	call_deferred("save_initial_states")


func create_environment() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.78, 0.82, 0.88)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.82, 0.86, 0.95)
	environment.ambient_light_energy = 0.7
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.35
	environment.glow_strength = 0.7
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.78, 0.83, 0.91)
	environment.fog_density = 0.018
	environment.fog_sky_affect = 0.35
	world.environment = environment
	add_child(world)


func create_lighting() -> void:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	light.light_color = Color(1.0, 0.93, 0.88)
	light.light_energy = 1.15
	light.shadow_enabled = true
	add_child(light)


func create_arena() -> void:
	var floor_body := StaticBody3D.new()
	floor_body.name = "ArenaFloor"
	add_child(floor_body)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(ARENA_SIZE, ARENA_SIZE)
	var floor_visual := MeshInstance3D.new()
	floor_visual.mesh = floor_mesh
	var floor_material := ShaderMaterial.new()
	floor_material.shader = Shader.new()
	floor_material.shader.code = """
shader_type spatial;
uniform vec3 color_a : source_color = vec3(0.78, 0.82, 0.86);
uniform vec3 color_b : source_color = vec3(0.68, 0.74, 0.80);
void fragment() {
    vec2 tile = floor(UV * 24.0);
    float pattern = mod(tile.x + tile.y, 2.0);
    ALBEDO = mix(color_a, color_b, pattern * 0.55);
    ROUGHNESS = 0.92;
}
"""
	floor_visual.material_override = floor_material
	floor_body.add_child(floor_visual)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(ARENA_SIZE, 0.5, ARENA_SIZE)
	floor_collision.shape = floor_shape
	floor_collision.position.y = -0.25
	floor_body.add_child(floor_collision)
	create_wall(Vector3(0.0, 0.65, -ARENA_SIZE / 2.0), Vector3(ARENA_SIZE, 1.3, 0.35))
	create_wall(Vector3(0.0, 0.65, ARENA_SIZE / 2.0), Vector3(ARENA_SIZE, 1.3, 0.35))
	create_wall(Vector3(-ARENA_SIZE / 2.0, 0.65, 0.0), Vector3(0.35, 1.3, ARENA_SIZE))
	create_wall(Vector3(ARENA_SIZE / 2.0, 0.65, 0.0), Vector3(0.35, 1.3, ARENA_SIZE))


func create_wall(wall_position: Vector3, wall_size: Vector3) -> void:
	var wall := StaticBody3D.new()
	wall.position = wall_position
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = wall_size
	shape_node.shape = shape
	wall.add_child(shape_node)
	add_child(wall)


func create_ball() -> void:
	ball = RigidBody3D.new()
	ball.name = "Ball"
	ball.position = BALL_START
	ball.mass = 1.0
	ball.continuous_cd = true
	ball.angular_damp = 0.35
	var physics_material := PhysicsMaterial.new()
	physics_material.friction = 0.7
	physics_material.bounce = 0.12
	ball.physics_material_override = physics_material
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = 0.65
	ball_mesh.height = 1.3
	ball_mesh.radial_segments = 48
	ball_mesh.rings = 24
	var ball_material := StandardMaterial3D.new()
	ball_material.albedo_color = Color(0.78, 0.84, 0.91)
	ball_material.metallic = 0.92
	ball_material.roughness = 0.12
	ball_material.clearcoat_enabled = true
	ball_material.clearcoat = 0.8
	var visual := MeshInstance3D.new()
	visual.mesh = ball_mesh
	visual.material_override = ball_material
	ball.add_child(visual)
	var collision := CollisionShape3D.new()
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = 0.65
	collision.shape = sphere_shape
	ball.add_child(collision)
	add_child(ball)
	physics_objects.append(ball)


func create_test_block() -> void:
	var block := RigidBody3D.new()
	block.name = "TestBlock"
	block.position = Vector3(2.2, 0.55, -1.8)
	block.mass = 2.0
	block.physics_material_override = PhysicsMaterial.new()
	block.physics_material_override.friction = 0.85
	var block_mesh := BoxMesh.new()
	block_mesh.size = Vector3(1.1, 1.1, 1.1)
	var block_material := StandardMaterial3D.new()
	block_material.albedo_color = Color(0.12, 0.14, 0.18)
	block_material.roughness = 0.72
	var visual := MeshInstance3D.new()
	visual.mesh = block_mesh
	visual.material_override = block_material
	block.add_child(visual)
	var collision := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(1.1, 1.1, 1.1)
	collision.shape = box_shape
	block.add_child(collision)
	add_child(block)
	physics_objects.append(block)


func create_sticks() -> void:
	create_stick(Vector3(-2.4, 0.16, -2.0), Vector3(2.8, 0.22, 0.22), 0.45, 0.15)
	create_stick(Vector3(3.0, 0.16, 2.4), Vector3(3.2, 0.22, 0.22), 0.5, -0.55)
	create_stick(Vector3(-4.0, 0.16, 3.0), Vector3(2.2, 0.22, 0.22), 0.4, 0.9)


func create_stick(stick_position: Vector3, stick_size: Vector3, object_mass: float, angle: float) -> void:
	var stick := RigidBody3D.new()
	stick.name = "PhysicsStick"
	stick.position = stick_position
	stick.rotation.y = angle
	stick.mass = object_mass
	stick.linear_damp = 0.12
	stick.angular_damp = 0.18
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.035, 0.04, 0.055)
	material.roughness = 0.48
	var mesh := BoxMesh.new()
	mesh.size = stick_size
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	stick.add_child(visual)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = stick_size
	collision.shape = shape
	stick.add_child(collision)
	add_child(stick)
	physics_objects.append(stick)


func create_camera() -> void:
	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.fov = 55.0
	camera.current = true
	add_child(camera)
	update_camera_position()


func update_camera_position() -> void:
	if not is_instance_valid(camera):
		return
	var target := ball.global_position if is_instance_valid(ball) else Vector3.ZERO
	var offset := Vector3(sin(camera_yaw) * camera_distance * cos(camera_pitch),
		-camera_distance * sin(camera_pitch),
		cos(camera_yaw) * camera_distance * cos(camera_pitch))
	camera.global_position = target + offset
	camera.look_at(target, Vector3.UP)


func create_controls() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(root)

	joystick_base = Panel.new()
	joystick_base.position = Vector2(38.0, 0.0)
	joystick_base.size = Vector2(148.0, 148.0)
	joystick_base.anchor_top = 1.0
	joystick_base.anchor_bottom = 1.0
	joystick_base.position.y = -178.0
	joystick_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color(0.25, 0.30, 0.38, 0.28)
	base_style.corner_radius_top_left = 74
	base_style.corner_radius_top_right = 74
	base_style.corner_radius_bottom_left = 74
	base_style.corner_radius_bottom_right = 74
	base_style.border_color = Color(0.85, 0.9, 1.0, 0.35)
	base_style.set_border_width_all(2)
	joystick_base.add_theme_stylebox_override("panel", base_style)
	root.add_child(joystick_base)

	joystick_knob = Panel.new()
	joystick_knob.size = Vector2(58.0, 58.0)
	joystick_knob.position = Vector2(45.0, 45.0)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_style := StyleBoxFlat.new()
	knob_style.bg_color = Color(0.82, 0.87, 0.94, 0.72)
	knob_style.corner_radius_top_left = 29
	knob_style.corner_radius_top_right = 29
	knob_style.corner_radius_bottom_left = 29
	knob_style.corner_radius_bottom_right = 29
	joystick_knob.add_theme_stylebox_override("panel", knob_style)
	joystick_base.add_child(joystick_knob)

	var reset_button := Button.new()
	reset_button.text = "↻"
	reset_button.position = Vector2(-76.0, 24.0)
	reset_button.size = Vector2(58.0, 58.0)
	reset_button.anchor_left = 1.0
	reset_button.anchor_right = 1.0
	reset_button.add_theme_font_size_override("font_size", 32)
	reset_button.pressed.connect(reset_world)
	root.add_child(reset_button)


func save_initial_states() -> void:
	initial_states.clear()
	for object in physics_objects:
		initial_states.append({
			"position": object.global_position,
			"rotation": object.global_rotation,
			"linear_velocity": Vector3.ZERO,
			"angular_velocity": Vector3.ZERO
		})


func reset_world() -> void:
	for i in range(physics_objects.size()):
		var object := physics_objects[i]
		var state: Dictionary = initial_states[i]
		object.freeze = true
		object.global_position = state["position"]
		object.global_rotation = state["rotation"]
		object.linear_velocity = Vector3.ZERO
		object.angular_velocity = Vector3.ZERO
		object.sleeping = false
		object.freeze = false
	camera_yaw = 0.0
	camera_pitch = -0.48
	camera_distance = CAMERA_DISTANCE
	joystick_vector = Vector2.ZERO
	reset_joystick_visual()
	update_camera_position()


func _physics_process(_delta: float) -> void:
	if is_instance_valid(ball):
		var forward := Vector3(sin(camera_yaw), 0.0, cos(camera_yaw))
		var right := Vector3(forward.z, 0.0, -forward.x)
		var movement := right * joystick_vector.x - forward * joystick_vector.y
		if movement.length() > 0.05:
			ball.apply_central_force(movement.normalized() * 19.0)


func _process(_delta: float) -> void:
	update_camera_position()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if touch.position.x < get_viewport().get_visible_rect().size.x * 0.42 and touch.position.y > get_viewport().get_visible_rect().size.y * 0.55:
				joystick_touch_id = touch.index
				update_joystick(touch.position)
			else:
				camera_touch_id = touch.index
				camera_dragging = true
		else:
			if touch.index == joystick_touch_id:
				joystick_touch_id = -1
				joystick_vector = Vector2.ZERO
				reset_joystick_visual()
			if touch.index == camera_touch_id:
				camera_touch_id = -1
				camera_dragging = false
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == joystick_touch_id:
			update_joystick(drag.position)
		elif drag.index == camera_touch_id:
			rotate_camera(drag.relative)
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index == MOUSE_BUTTON_LEFT:
			camera_dragging = mouse.pressed
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_UP and mouse.pressed:
			camera_distance = maxf(6.0, camera_distance - 1.0)
		elif mouse.button_index == MOUSE_BUTTON_WHEEL_DOWN and mouse.pressed:
			camera_distance = minf(22.0, camera_distance + 1.0)
	elif event is InputEventMouseMotion and camera_dragging:
		rotate_camera((event as InputEventMouseMotion).relative)


func update_joystick(screen_position: Vector2) -> void:
	var center := joystick_base.global_position + joystick_base.size * 0.5
	var offset := screen_position - center
	if offset.length() > joystick_radius:
		offset = offset.normalized() * joystick_radius
	joystick_vector = Vector2(offset.x, -offset.y) / joystick_radius
	joystick_knob.position = joystick_base.size * 0.5 + offset - joystick_knob.size * 0.5


func reset_joystick_visual() -> void:
	if is_instance_valid(joystick_knob):
		joystick_knob.position = joystick_base.size * 0.5 - joystick_knob.size * 0.5


func rotate_camera(relative_motion: Vector2) -> void:
	camera_yaw -= relative_motion.x * 0.006
	camera_pitch = clampf(camera_pitch - relative_motion.y * 0.004, -1.05, -0.12)

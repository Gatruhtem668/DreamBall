extends Node3D

const ARENA_SIZE: float = 24.0

func _ready() -> void:
	create_environment()
	create_lighting()
	create_arena()
	create_ball()
	create_test_block()
	create_camera()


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
	var ball := RigidBody3D.new()
	ball.name = "Ball"
	ball.position = Vector3(0.0, 1.15, 0.0)
	ball.mass = 1.0
	ball.continuous_cd = true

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


func create_test_block() -> void:
	var block := RigidBody3D.new()
	block.name = "TestBlock"
	block.position = Vector3(2.2, 0.55, -1.8)
	block.mass = 2.0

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


func create_camera() -> void:
	var camera := Camera3D.new()
	camera.name = "MainCamera"
	camera.position = Vector3(0.0, 9.0, 13.0)
	camera.fov = 55.0
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)

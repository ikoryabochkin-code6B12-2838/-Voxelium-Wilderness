extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")

var player: WildernessPlayer
var menu_layer: CanvasLayer
var hud_layer: CanvasLayer
var menu_root: Control
var inventory_panel: PanelContainer
var dialogue_panel: PanelContainer
var objective_label: Label
var status_label: Label
var nearby_mira := false
var nearby_gatherable: Dictionary = {}
var gatherables: Array[Dictionary] = []
var quest_stage := 0
var inventory_open := false
var dialogue_open := false
var collected_wood := 0
var collected_berries := 0
var mira_spoken := false
var time_of_day := 0.0
var fire_light: OmniLight3D
var fire_flames: Array[Node3D] = []
var fire_audio: AudioStreamPlayer3D
var fire_audio_playback: AudioStreamGeneratorPlayback
var fire_audio_rng := RandomNumberGenerator.new()
var mira_node: Node3D
var mira_torso: MeshInstance3D
var mira_left_arm: Node3D
var mira_right_arm: Node3D
var forest_trees: Array[Node3D] = []

func _ready() -> void:
	_build_world()
	_build_menu()
	_build_hud()

func _process(delta: float) -> void:
	time_of_day += delta
	if fire_light:
		fire_light.light_energy = 2.5 + sin(time_of_day * 5.2) * 0.24 + sin(time_of_day * 8.7) * 0.12
	for flame_index in range(fire_flames.size()):
		var flame_node: Node3D = fire_flames[flame_index]
		if is_instance_valid(flame_node):
			var flicker := sin(time_of_day * (7.0 + float(flame_index)) + float(flame_index) * 1.7)
			flame_node.scale.y = 0.88 + (flicker + 1.0) * 0.11
			flame_node.rotation.y = sin(time_of_day * 4.0 + float(flame_index)) * 0.12
	_update_fire_audio()
	for tree_index in range(forest_trees.size()):
		var tree: Node3D = forest_trees[tree_index]
		if is_instance_valid(tree):
			var phase := time_of_day * 0.48 + float(tree_index) * 0.73
			tree.rotation.z = sin(phase) * 0.012 + sin(phase * 0.57) * 0.006
			tree.rotation.x = cos(phase * 0.81) * 0.009
	if mira_node and is_instance_valid(mira_node):
		mira_node.rotation.y = sin(time_of_day * 0.42) * 0.035
		mira_torso.scale.y = 1.0 + sin(time_of_day * 1.5) * 0.012
		mira_left_arm.rotation.x = sin(time_of_day * 1.1) * 0.035
		mira_right_arm.rotation.x = -sin(time_of_day * 1.1 + 0.7) * 0.035
	if player and is_instance_valid(player) and not dialogue_open and not inventory_open:
		nearby_mira = player.global_position.distance_to(Vector3(5, 0, -13)) < 3.2
		nearby_gatherable = {}
		var nearest_distance := 2.5
		for entry in gatherables:
			var item_node: Node3D = entry["node"]
			if is_instance_valid(item_node):
				var item_distance := player.global_position.distance_to(item_node.global_position)
				if item_distance < nearest_distance:
					nearest_distance = item_distance
					nearby_gatherable = entry
		if status_label:
			if nearby_mira:
				status_label.text = "F  ПОГОВОРИТЬ С МИРОЙ"
			elif not nearby_gatherable.is_empty():
				status_label.text = "F  СОБРАТЬ " + ("ВЕТКИ" if nearby_gatherable["kind"] == "wood" else "ЯГОДЫ")
			else:
				status_label.text = "WASD  ДВИЖЕНИЕ   ·   SHIFT  БЕГ   ·   E  ИНВЕНТАРЬ   ·   M  КАРТА"

func _unhandled_input(event: InputEvent) -> void:
	if not player or not is_instance_valid(player):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E and not dialogue_open:
			_toggle_inventory()
		elif event.keycode == KEY_F and not inventory_open:
			if nearby_mira:
				_open_mira_dialogue()
			elif not nearby_gatherable.is_empty():
				_collect_gatherable()
		elif event.keycode == KEY_M and not inventory_open and not dialogue_open:
			_show_map()
		elif event.keycode == KEY_ESCAPE:
			if inventory_open:
				_toggle_inventory()
			elif dialogue_open:
				_close_dialogue()
			else:
				_pause_game()

func _build_world() -> void:
	var world_env := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#344b62")
	sky_mat.sky_horizon_color = Color("#d69a72")
	sky_mat.ground_bottom_color = Color("#17241e")
	sky_mat.ground_horizon_color = Color("#68705e")
	sky.sky_material = sky_mat
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	# Layered distance haze plus true volumetric atmosphere (Forward+ renderer).
	environment.fog_enabled = true
	environment.fog_light_color = Color("#b5b4a2")
	environment.fog_sun_scatter = 0.16
	environment.fog_density = 0.0018
	environment.fog_aerial_perspective = 0.72
	environment.fog_sky_affect = 0.8
	environment.volumetric_fog_enabled = true
	environment.volumetric_fog_density = 0.025
	environment.volumetric_fog_albedo = Color("#b5b7a3")
	environment.volumetric_fog_emission = Color("#161c18")
	environment.volumetric_fog_emission_energy = 0.08
	environment.volumetric_fog_length = 110.0
	environment.volumetric_fog_detail_spread = 2.2
	environment.volumetric_fog_gi_inject = 0.35
	environment.volumetric_fog_anisotropy = 0.58
	world_env.environment = environment
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-34, -28, 0)
	sun.light_color = Color("#ffd5a5")
	sun.light_energy = 1.45
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	add_child(sun)

	_add_ground()
	_add_water()
	_add_hills()
	_add_forest()
	_add_camp()
	_add_gatherables()
	_add_mira()

func _add_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "ForestGround"
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 220)
	mesh.mesh = plane
	mesh.material_override = _make_ground_material()
	ground.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(220, 1, 220)
	shape.shape = box
	shape.position.y = -0.55
	ground.add_child(shape)
	add_child(ground)

func _make_ground_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * vec2(220.0, 220.0);
	float broad = noise2(p * 0.045);
	float medium = noise2(p * 0.34);
	float fine = noise2(p * 2.8);
	float flecks = smoothstep(0.76, 0.94, fine);
	float damp = smoothstep(0.48, 0.78, broad) * 0.22;
	vec3 soil = vec3(0.16, 0.19, 0.13);
	vec3 moss = vec3(0.25, 0.31, 0.18);
	vec3 earth = vec3(0.29, 0.25, 0.17);
	vec3 ground = mix(soil, moss, smoothstep(0.28, 0.78, medium) * 0.68);
	ground = mix(ground, earth, smoothstep(0.72, 0.92, broad) * 0.38);
	ground += vec3(0.07, 0.065, 0.045) * flecks;
	ground *= 0.82 + broad * 0.24;
	ALBEDO = ground;
	ROUGHNESS = mix(0.96, 0.72, damp);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _make_water_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 deep_color : source_color = vec4(0.035, 0.105, 0.12, 1.0);
uniform vec4 shallow_color : source_color = vec4(0.20, 0.34, 0.31, 1.0);
varying vec3 water_world;
void vertex() {
	water_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wave_a = sin(VERTEX.x * 0.48 + TIME * 0.85) * 0.035;
	float wave_b = cos(VERTEX.z * 0.62 - TIME * 0.68) * 0.025;
	float wave_c = sin((VERTEX.x + VERTEX.z) * 0.28 + TIME * 0.52) * 0.018;
	VERTEX.y += wave_a + wave_b + wave_c;
}
void fragment() {
	vec2 p = water_world.xz;
	float ripple_a = sin(p.x * 1.6 + TIME * 1.1) * 0.5 + 0.5;
	float ripple_b = cos(p.y * 1.9 - TIME * 0.8) * 0.5 + 0.5;
	float ripple = ripple_a * ripple_b;
	float depth_mix = clamp(0.34 + ripple * 0.12 + sin(p.x * 0.08 + p.y * 0.06) * 0.10, 0.0, 1.0);
	ALBEDO = mix(deep_color.rgb, shallow_color.rgb, depth_mix);
	ROUGHNESS = 0.16 + ripple * 0.10;
	METALLIC = 0.18;
	SPECULAR = 0.78;
	NORMAL = normalize(vec3(sin(p.x * 1.7 + TIME) * 0.10, 1.0, cos(p.y * 1.5 - TIME) * 0.10));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _make_grass_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
varying vec3 grass_world;
void vertex() {
	grass_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height_weight = clamp(VERTEX.y / 0.58, 0.0, 1.0);
	float breeze = sin(TIME * 1.35 + grass_world.x * 0.32 + grass_world.z * 0.21) * 0.10;
	VERTEX.x += breeze * height_weight;
	VERTEX.z += cos(TIME * 0.92 + grass_world.x * 0.17) * 0.055 * height_weight;
}
void fragment() {
	float variation = sin(grass_world.x * 1.7 + grass_world.z * 1.3) * 0.10;
	ALBEDO = vec3(0.27, 0.34, 0.16) * (0.90 + variation);
	ROUGHNESS = 0.94;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat


func _make_rock_material(mossy: bool) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform bool mossy = false;
varying vec3 rock_local;
float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
void vertex() {
	rock_local = VERTEX;
}
void fragment() {
	float grain = hash31(floor(rock_local * 19.0));
	float height_mask = smoothstep(0.02, 0.45, rock_local.y);
	vec3 stone_dark = vec3(0.19, 0.20, 0.18);
	vec3 stone_light = vec3(0.39, 0.39, 0.34);
	vec3 stone = mix(stone_dark, stone_light, grain * 0.62 + 0.12);
	vec3 moss = vec3(0.16, 0.23, 0.12) * (0.78 + grain * 0.38);
	ALBEDO = mossy ? mix(moss, stone, height_mask * 0.28) : stone;
	ROUGHNESS = 0.96;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("mossy", mossy)
	return mat


func _add_water() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(48, 34)
	plane.subdivide_width = 96
	plane.subdivide_depth = 72
	water.mesh = plane
	water.position = Vector3(-24, 0.08, -48)
	water.material_override = _make_water_material()
	add_child(water)

func _add_hills() -> void:
	# Build distant mountain ridges from real 3D terrain meshes, not billboard-like spheres.
	var ridge_specs := [
		{"position": Vector3(-48.0, -1.5, -112.0), "width": 76.0, "depth": 35.0, "height": 34.0, "seed": 12},
		{"position": Vector3(30.0, -2.0, -126.0), "width": 91.0, "depth": 42.0, "height": 43.0, "seed": 28},
		{"position": Vector3(108.0, -3.0, -116.0), "width": 70.0, "depth": 38.0, "height": 31.0, "seed": 41}
	]
	for spec in ridge_specs:
		var ridge := MeshInstance3D.new()
		ridge.name = "DistantMountainRidge"
		ridge.mesh = _make_mountain_mesh(int(spec.seed), float(spec.width), float(spec.depth), float(spec.height))
		ridge.position = spec.position
		var material := StandardMaterial3D.new()
		material.vertex_color_use_as_albedo = true
		material.roughness = 1.0
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		ridge.material_override = material
		add_child(ridge)

func _make_mountain_mesh(seed_value: int, width: float, depth: float, peak_height: float) -> ArrayMesh:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.035
	noise.fractal_octaves = 4
	noise.fractal_lacunarity = 2.1
	noise.fractal_gain = 0.48

	const GRID_X := 48
	const GRID_Z := 30
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var peak_centers := [
		Vector2(-0.82, 0.28), Vector2(-0.48, 0.66),
		Vector2(-0.12, 0.34), Vector2(0.25, 0.72),
		Vector2(0.58, 0.40), Vector2(0.88, 0.68)
	]
	for z_index in range(GRID_Z + 1):
		var v := float(z_index) / float(GRID_Z)
		var local_z := (v - 0.5) * depth
		for x_index in range(GRID_X + 1):
			var u := float(x_index) / float(GRID_X)
			var local_x := (u - 0.5) * width
			var ridge_profile := 0.0
			for peak in peak_centers:
				var dx: float = (u - peak.x) / 0.19
				var dz: float = (v - peak.y) / 0.30
				var peak_shape := exp(-(dx * dx * 1.35 + dz * dz * 0.72))
				ridge_profile = maxf(ridge_profile, peak_shape)
			var edge_fade := sin(PI * u) * sin(PI * v)
			edge_fade = pow(maxf(edge_fade, 0.0), 0.48)
			var broad_noise := noise.get_noise_2d(local_x, local_z) * 0.13
			var crag_noise := noise.get_noise_2d(local_x * 2.8 + 93.0, local_z * 2.8 - 41.0) * 0.045
			var height := maxf(0.0, (0.12 + ridge_profile * 0.88 + broad_noise + crag_noise) * edge_fade) * peak_height
			# Carve a few narrow gullies into the ridge face.
			var gully := absf(sin(local_x * 0.19 + noise.get_noise_2d(local_x, local_z) * 2.0))
			height -= pow(maxf(0.0, 0.20 - gully), 2.0) * peak_height * 0.42
			height = maxf(0.0, height)
			vertices.append(Vector3(local_x, height, local_z))
			var rock_noise := noise.get_noise_2d(local_x * 0.22, local_z * 0.22)
			var altitude := clampf(height / peak_height, 0.0, 1.0)
			var low := Color("#405347").lerp(Color("#68705e"), clampf(rock_noise * 0.5 + 0.5, 0.0, 1.0) * 0.28)
			var high := Color("#777a70").lerp(Color("#a09b88"), clampf(rock_noise * 0.5 + 0.5, 0.0, 1.0) * 0.42)
			var snowline := smoothstep(0.78, 0.98, altitude)
			colors.append(low.lerp(high, snowline * 0.72 + altitude * 0.16))

	for z_index in range(GRID_Z):
		for x_index in range(GRID_X):
			var i := z_index * (GRID_X + 1) + x_index
			indices.append(i)
			indices.append(i + GRID_X + 1)
			indices.append(i + 1)
			indices.append(i + 1)
			indices.append(i + GRID_X + 1)
			indices.append(i + GRID_X + 2)

	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, StandardMaterial3D.new())
	return mesh

func _add_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 81377
	var bark_mat := _make_bark_material()
	var leaf_mats := [
		_make_canopy_material(Color("#263f30")),
		_make_canopy_material(Color("#31513a")),
		_make_canopy_material(Color("#3d6041")),
		_make_canopy_material(Color("#526b43")),
		_make_canopy_material(Color("#68734a"))
	]
	for i in range(150):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(18.0, 96.0)
		var x := cos(angle) * radius
		var z := sin(angle) * radius - 18.0
		if absf(x - 5.0) < 11.0 and z > -29.0 and z < -3.0:
			continue
		_add_tree(Vector3(x, 0, z), rng.randf_range(0.78, 1.48), bark_mat, leaf_mats, rng)
	_add_understory(rng)
	_add_falling_leaves()

func _make_canopy_material(tint: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 canopy_tint : source_color;
varying vec3 world_position;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float height_weight = clamp(VERTEX.y / 3.0, 0.0, 1.0);
	float breeze = sin(TIME * 1.15 + world_position.x * 0.22 + world_position.z * 0.17 + VERTEX.y) * 0.075;
	VERTEX.x += breeze * height_weight;
	VERTEX.z += cos(TIME * 0.82 + world_position.z * 0.19) * 0.045 * height_weight;
}
void fragment() {
	float variation = sin(world_position.x * 0.8 + world_position.z * 0.63) * 0.07;
	ALBEDO = canopy_tint.rgb * (0.94 + variation);
	ROUGHNESS = 0.96;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("canopy_tint", tint)
	return mat

func _make_bark_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 local_position;
void vertex() {
	local_position = VERTEX;
}
float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}
void fragment() {
	float vertical_grain = sin(UV.y * 190.0 + sin(UV.x * 31.0) * 2.4);
	float fine_grain = sin(UV.y * 410.0 + UV.x * 47.0);
	float noise_value = hash31(floor(local_position * 13.0));
	float groove = smoothstep(0.35, 0.9, vertical_grain * 0.5 + 0.5);
	vec3 dark_bark = vec3(0.105, 0.073, 0.047);
	vec3 warm_bark = vec3(0.30, 0.205, 0.125);
	vec3 bark = mix(dark_bark, warm_bark, 0.38 + groove * 0.32 + noise_value * 0.18);
	bark *= 0.94 + fine_grain * 0.055;
	ALBEDO = bark;
	ROUGHNESS = 0.94;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

func _add_tree(at: Vector3, scale_value: float, bark_mat: Material, leaf_mats: Array, rng: RandomNumberGenerator) -> void:
	var tree := Node3D.new()
	tree.position = at
	tree.rotation.y = rng.randf_range(0.0, TAU)
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.19
	cylinder.bottom_radius = 0.39
	cylinder.height = 7.4
	cylinder.radial_segments = 12
	trunk.mesh = cylinder
	trunk.position.y = 3.7 * scale_value
	trunk.scale = Vector3.ONE * scale_value
	trunk.material_override = bark_mat
	tree.add_child(trunk)

	# Exposed roots make the tree sit naturally in the forest floor.
	for root_index in range(5):
		var root := MeshInstance3D.new()
		var root_mesh := CylinderMesh.new()
		root_mesh.top_radius = 0.055
		root_mesh.bottom_radius = 0.19
		root_mesh.height = 1.55
		root.mesh = root_mesh
		var root_angle := TAU * float(root_index) / 5.0
		root.position = Vector3(cos(root_angle) * 0.43, 0.28 * scale_value, sin(root_angle) * 0.43)
		root.rotation = Vector3(0.0, -root_angle, deg_to_rad(66.0))
		root.scale = Vector3.ONE * scale_value
		root.material_override = bark_mat
		tree.add_child(root)

	# Angled branches break up the silhouette and carry the canopy.
	for branch_index in range(4):
		var branch := MeshInstance3D.new()
		var branch_mesh := CylinderMesh.new()
		branch_mesh.top_radius = 0.045
		branch_mesh.bottom_radius = 0.13
		branch_mesh.height = 2.5
		branch.mesh = branch_mesh
		var branch_angle := float(branch_index) * TAU / 4.0 + rng.randf_range(-0.25, 0.25)
		branch.position = Vector3(cos(branch_angle) * 0.72, (4.0 + float(branch_index) * 0.48) * scale_value, sin(branch_angle) * 0.72)
		branch.rotation = Vector3(cos(branch_angle) * deg_to_rad(-48.0), -branch_angle, sin(branch_angle) * deg_to_rad(48.0))
		branch.scale = Vector3.ONE * scale_value
		branch.material_override = bark_mat
		tree.add_child(branch)

	# Layered, irregular crowns use several overlapping volumes and varied tones.
	for crown_index in range(11):
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = rng.randf_range(1.05, 1.75)
		sphere.height = sphere.radius * 1.9
		sphere.radial_segments = 12
		sphere.rings = 7
		crown.mesh = sphere
		var crown_angle := rng.randf_range(0.0, TAU)
		var crown_radius := rng.randf_range(0.0, 1.7)
		crown.position = Vector3(cos(crown_angle) * crown_radius, rng.randf_range(5.1, 8.3) * scale_value, sin(crown_angle) * crown_radius)
		crown.scale = Vector3(rng.randf_range(0.9, 1.35), rng.randf_range(0.8, 1.18), rng.randf_range(0.9, 1.3)) * scale_value
		crown.material_override = leaf_mats[rng.randi_range(0, leaf_mats.size() - 1)]
		tree.add_child(crown)
	add_child(tree)
	forest_trees.append(tree)

func _add_understory(rng: RandomNumberGenerator) -> void:
	var grass_mesh := _make_grass_mesh()
	var grass_mat := _make_grass_material()
	var grass_multi := MultiMesh.new()
	grass_multi.transform_format = MultiMesh.TRANSFORM_3D
	grass_multi.mesh = grass_mesh
	grass_multi.instance_count = 950
	for i in range(grass_multi.instance_count):
		var x := rng.randf_range(-92.0, 92.0)
		var z := rng.randf_range(-108.0, 82.0)
		var transform := Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3.ONE * rng.randf_range(0.55, 1.35)), Vector3(x, 0.04, z))
		grass_multi.set_instance_transform(i, transform)
	var grass_instance := MultiMeshInstance3D.new()
	grass_instance.multimesh = grass_multi
	grass_instance.material_override = grass_mat
	add_child(grass_instance)

	_add_ferns(rng)
	var rock_mat := _make_rock_material(false)
	var moss_mat := _make_rock_material(true)
	for i in range(75):
		var rock := MeshInstance3D.new()
		var rock_mesh := SphereMesh.new()
		rock_mesh.radial_segments = 7
		rock_mesh.rings = 4
		rock.mesh = rock_mesh
		var size_value := rng.randf_range(0.25, 1.05)
		rock.scale = Vector3(size_value * rng.randf_range(0.8, 1.5), size_value * 0.55, size_value)
		rock.position = Vector3(rng.randf_range(-90.0, 90.0), size_value * 0.22, rng.randf_range(-100.0, 75.0))
		rock.rotation = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2))
		rock.material_override = moss_mat if i % 4 == 0 else rock_mat
		add_child(rock)

func _add_ferns(rng: RandomNumberGenerator) -> void:
	var fern_leaf := _make_leaf_mesh()
	var fern_material := _material("#456b42")
	var fern_multi := MultiMesh.new()
	fern_multi.transform_format = MultiMesh.TRANSFORM_3D
	fern_multi.mesh = fern_leaf
	var fern_count := 24
	var fronds_per_fern := 5
	var leaflets_per_frond := 9
	fern_multi.instance_count = fern_count * fronds_per_fern * leaflets_per_frond * 2
	var instance_index := 0
	for fern_index in range(fern_count):
		var fern_x := rng.randf_range(-78.0, 78.0)
		var fern_z := rng.randf_range(-92.0, 68.0)
		var fern_size := rng.randf_range(0.7, 1.35)
		for frond_index in range(fronds_per_fern):
			var frond_angle := TAU * float(frond_index) / float(fronds_per_fern) + rng.randf_range(-0.2, 0.2)
			for leaflet_index in range(leaflets_per_frond):
				var progress := float(leaflet_index + 1) / float(leaflets_per_frond + 1)
				var radius := progress * 0.9 * fern_size
				for side in [-1.0, 1.0]:
					var leaf_angle: float = frond_angle + side * 0.82
					var position := Vector3(
						fern_x + cos(frond_angle) * radius,
						0.16 + sin(progress * PI * 0.72) * 0.42 * fern_size,
						fern_z + sin(frond_angle) * radius
					)
					position += Vector3(cos(leaf_angle), 0.0, sin(leaf_angle)) * 0.16 * fern_size
					var basis := Basis.from_euler(Vector3(deg_to_rad(-18.0), -leaf_angle, deg_to_rad(side * 13.0)))
					basis = basis.scaled(Vector3(0.19, 0.07, 0.34) * fern_size)
					fern_multi.set_instance_transform(instance_index, Transform3D(basis, position))
					instance_index += 1
	var fern_instance := MultiMeshInstance3D.new()
	fern_instance.multimesh = fern_multi
	fern_instance.material_override = fern_material
	fern_instance.name = "FernUnderstory"
	add_child(fern_instance)

func _make_grass_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade_index in range(3):
		var angle := float(blade_index) * TAU / 3.0
		var side := Vector3(cos(angle), 0.0, sin(angle)) * 0.11
		var forward := Vector3(-sin(angle), 0.0, cos(angle))
		var base := Vector3.ZERO
		var tip := forward * 0.18 + Vector3.UP * 0.58
		var left := base - side
		var right := base + side
		st.set_normal(Vector3.UP)
		st.add_vertex(left)
		st.add_vertex(right)
		st.add_vertex(tip)
	st.generate_normals()
	return st.commit()

func _make_leaf_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := Vector3(0.0, 0.0, -0.48)
	var tip := Vector3(0.0, 0.025, 0.52)
	var center := Vector3(0.0, 0.085, 0.0)
	var points := [
		base,
		Vector3(-0.22, 0.025, -0.12),
		Vector3(-0.16, 0.045, 0.25),
		tip,
		Vector3(0.16, 0.045, 0.25),
		Vector3(0.22, 0.025, -0.12)
	]
	var uvs := [
		Vector2(0.5, 0.0), Vector2(0.0, 0.34),
		Vector2(0.14, 0.76), Vector2(0.5, 1.0),
		Vector2(0.86, 0.76), Vector2(1.0, 0.34)
	]
	for i in range(points.size()):
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(center)
		st.set_uv(uvs[i])
		st.add_vertex(points[i])
		st.set_uv(uvs[(i + 1) % points.size()])
		st.add_vertex(points[(i + 1) % points.size()])
	st.generate_normals()
	return st.commit()

func _make_leaf_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
float line_mask(float value, float width) {
	return 1.0 - smoothstep(width, width + 0.025, abs(value));
}
void fragment() {
	float center_vein = line_mask(UV.x - 0.5, 0.018);
	float side_veins = 0.0;
	for (int i = 1; i < 6; i++) {
		float row = float(i) / 6.0;
		float distance_to_row = abs(UV.y - row);
		float diagonal = abs(abs(UV.x - 0.5) - (UV.y - row) * 0.30);
		side_veins = max(side_veins, (1.0 - smoothstep(0.0, 0.018, diagonal)) * (1.0 - smoothstep(0.0, 0.025, distance_to_row)));
	}
	vec3 leaf_color = mix(vec3(0.48, 0.25, 0.085), vec3(0.78, 0.52, 0.20), UV.y * 0.42 + 0.18);
	leaf_color *= 0.92 + sin(UV.y * 48.0 + UV.x * 17.0) * 0.045;
	vec3 vein_color = vec3(0.32, 0.20, 0.075);
	ALBEDO = mix(leaf_color, vein_color, max(center_vein, side_veins * 0.72));
	ROUGHNESS = 0.82;
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	return mat

func _add_falling_leaves() -> void:
	var particles := GPUParticles3D.new()
	particles.name = "AutumnLeavesInTheBreeze"
	particles.amount = 105
	particles.lifetime = 11.0
	particles.preprocess = 5.0
	particles.position = Vector3(0.0, 5.5, -12.0)
	particles.visibility_aabb = AABB(Vector3(-32, -10, -32), Vector3(64, 28, 64))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(25.0, 8.0, 25.0)
	process.direction = Vector3(0.6, -0.8, 0.15)
	process.spread = 48.0
	process.initial_velocity_min = 0.18
	process.initial_velocity_max = 0.8
	process.gravity = Vector3(0.0, -0.12, 0.0)
	process.angular_velocity_min = -2.0
	process.angular_velocity_max = 2.0
	process.scale_min = 0.48
	process.scale_max = 1.0
	var leaf_gradient := Gradient.new()
	leaf_gradient.set_color(0, Color("#bd7737"))
	leaf_gradient.add_point(0.48, Color("#d6a64f"))
	leaf_gradient.set_color(1, Color("#7d6a35"))
	var leaf_ramp := GradientTexture1D.new()
	leaf_ramp.gradient = leaf_gradient
	process.color_ramp = leaf_ramp
	process.damping_min = 0.05
	process.damping_max = 0.18
	particles.process_material = process
	var leaf := _make_leaf_mesh()
	var leaf_material := _make_leaf_material()
	particles.draw_pass_1 = leaf
	particles.material_override = leaf_material
	add_child(particles)

func _add_gatherables() -> void:
	var wood_positions := [
		Vector3(-5.0, 0.12, -8.0), Vector3(8.0, 0.12, -5.0),
		Vector3(-8.0, 0.12, -18.0), Vector3(12.0, 0.12, -21.0),
		Vector3(-14.0, 0.12, -10.0), Vector3(17.0, 0.12, -13.0),
		Vector3(-18.0, 0.12, -25.0), Vector3(2.0, 0.12, -30.0)
	]
	for at in wood_positions:
		var pickup := Node3D.new()
		pickup.name = "GatherableBranch"
		pickup.position = at
		var branch := MeshInstance3D.new()
		var branch_mesh := CylinderMesh.new()
		branch_mesh.top_radius = 0.045
		branch_mesh.bottom_radius = 0.065
		branch_mesh.height = 1.15
		branch.mesh = branch_mesh
		branch.rotation.z = deg_to_rad(78.0)
		branch.rotation.y = randf() * TAU
		branch.material_override = _material("#79563a")
		pickup.add_child(branch)
		add_child(pickup)
		gatherables.append({"node": pickup, "kind": "wood"})
	var berry_positions := [
		Vector3(-10.0, 0.0, -6.0), Vector3(14.0, 0.0, -8.0),
		Vector3(-16.0, 0.0, -15.0), Vector3(19.0, 0.0, -23.0),
		Vector3(-4.0, 0.0, -28.0)
	]
	for at in berry_positions:
		var bush := Node3D.new()
		bush.name = "GatherableBerries"
		bush.position = at
		for berry_index in range(5):
			var berry := MeshInstance3D.new()
			var berry_mesh := SphereMesh.new()
			berry_mesh.radius = 0.11
			berry_mesh.height = 0.2
			berry.mesh = berry_mesh
			berry.position = Vector3(cos(float(berry_index) * TAU / 5.0) * 0.22, 0.42 + sin(float(berry_index) * 1.7) * 0.12, sin(float(berry_index) * TAU / 5.0) * 0.22)
			berry.material_override = _material("#9b3940")
			bush.add_child(berry)
		var leaves := MeshInstance3D.new()
		var leaf_mesh := SphereMesh.new()
		leaf_mesh.radius = 0.42
		leaf_mesh.height = 0.46
		leaves.mesh = leaf_mesh
		leaves.position.y = 0.3
		leaves.material_override = _material("#405d39")
		bush.add_child(leaves)
		add_child(bush)
		gatherables.append({"node": bush, "kind": "berries"})

func _collect_gatherable() -> void:
	if nearby_gatherable.is_empty():
		return
	var pickup_node: Node3D = nearby_gatherable["node"]
	var kind: String = nearby_gatherable["kind"]
	if kind == "wood":
		collected_wood += 1
	else:
		collected_berries += 1
	gatherables.erase(nearby_gatherable)
	nearby_gatherable = {}
	pickup_node.queue_free()
	if quest_stage == 1 and collected_wood >= 5:
		quest_stage = 2
		objective_label.text = "ТЕКУЩАЯ ЦЕЛЬ\nНайди 3 горсти ягод для припасов"
	elif quest_stage == 2 and collected_berries >= 3:
		quest_stage = 3
		objective_label.text = "ТЕКУЩАЯ ЦЕЛЬ\nВернись к Мире у костра"
	if status_label:
		status_label.text = "СОБРАНО  ·  Дерево %d  ·  Ягоды %d" % [collected_wood, collected_berries]

func _add_camp() -> void:
	var cabin := Node3D.new()
	cabin.position = Vector3(5, 0, -23)
	var walls := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(6, 3.5, 5)
	walls.mesh = box
	walls.position.y = 1.75
	walls.material_override = _material("#554638")
	cabin.add_child(walls)
	var roof := MeshInstance3D.new()
	var roof_mesh := PrismMesh.new()
	roof_mesh.size = Vector3(7, 2.2, 6)
	roof.mesh = roof_mesh
	roof.position.y = 4.4
	roof.material_override = _material("#303a33")
	cabin.add_child(roof)
	add_child(cabin)

	# Stone fire ring and a dark ash bed.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 1.12
	ring.mesh = torus
	ring.position = Vector3(0, 0.16, -14)
	ring.material_override = _material("#777568")
	add_child(ring)
	var ash := MeshInstance3D.new()
	var ash_mesh := CylinderMesh.new()
	ash_mesh.top_radius = 0.76
	ash_mesh.bottom_radius = 0.82
	ash_mesh.height = 0.10
	ash.mesh = ash_mesh
	ash.position = Vector3(0, 0.18, -14)
	ash.material_override = _material("#211f1b")
	add_child(ash)

	# Three visibly charred split logs, arranged as a small campfire.
	for log_index in range(3):
		var angle := float(log_index) * TAU / 3.0 + 0.28
		var log := MeshInstance3D.new()
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.105
		log_mesh.bottom_radius = 0.13
		log_mesh.height = 1.42
		log_mesh.radial_segments = 9
		log.mesh = log_mesh
		log.position = Vector3(cos(angle) * 0.32, 0.28, -14.0 + sin(angle) * 0.32)
		log.rotation = Vector3(0.0, -angle, deg_to_rad(76.0))
		log.material_override = _material("#211914")
		add_child(log)
		# Exposed cut ends catch a little warm light.
		var cut_end := MeshInstance3D.new()
		var cut_mesh := CylinderMesh.new()
		cut_mesh.top_radius = 0.105
		cut_mesh.bottom_radius = 0.105
		cut_mesh.height = 0.025
		cut_end.mesh = cut_mesh
		cut_end.position = log.position + Vector3(cos(angle) * 0.54, 0.0, sin(angle) * 0.54)
		cut_end.rotation = log.rotation
		cut_end.material_override = _material("#49372a")
		add_child(cut_end)

	# Layered flame tongues: dark orange outer body, orange mid-flame and hot core.
	var flame_specs := [
		{"position": Vector3(-0.16, 0.78, -14.0), "scale": Vector3(0.48, 1.18, 0.42), "color": "#c94b1e"},
		{"position": Vector3(0.17, 0.72, -14.04), "scale": Vector3(0.38, 0.94, 0.34), "color": "#f07828"},
		{"position": Vector3(0.0, 0.58, -13.82), "scale": Vector3(0.25, 0.72, 0.25), "color": "#ffb34b"}
	]
	for flame_spec in flame_specs:
		var flame := MeshInstance3D.new()
		var flame_mesh := SphereMesh.new()
		flame_mesh.radius = 0.5
		flame_mesh.height = 1.7
		flame_mesh.radial_segments = 12
		flame_mesh.rings = 8
		flame.mesh = flame_mesh
		flame.position = flame_spec.position
		flame.scale = flame_spec.scale
		flame.material_override = _emissive_material(flame_spec.color)
		add_child(flame)
		fire_flames.append(flame)

	# Small ember points around the base.
	for ember_index in range(12):
		var ember := MeshInstance3D.new()
		var ember_mesh := SphereMesh.new()
		ember_mesh.radius = 0.035
		ember_mesh.height = 0.07
		ember.mesh = ember_mesh
		var ember_angle := TAU * float(ember_index) / 12.0
		ember.position = Vector3(cos(ember_angle) * 0.53, 0.25, -14.0 + sin(ember_angle) * 0.53)
		ember.material_override = _emissive_material("#ff8a32")
		add_child(ember)

	# Lightweight sparks rising above the fire.
	var sparks := GPUParticles3D.new()
	sparks.name = "CampfireSparks"
	sparks.position = Vector3(0, 0.58, -14)
	sparks.amount = 28
	sparks.lifetime = 1.8
	sparks.explosiveness = 0.0
	sparks.emitting = true
	var particle_material := ParticleProcessMaterial.new()
	particle_material.direction = Vector3(0.0, 1.0, 0.0)
	particle_material.spread = 22.0
	particle_material.initial_velocity_min = 0.25
	particle_material.initial_velocity_max = 0.9
	particle_material.gravity = Vector3(0.0, 0.12, 0.0)
	particle_material.scale_min = 0.018
	particle_material.scale_max = 0.045
	particle_material.color = Color("#ff9a43")
	sparks.process_material = particle_material
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.035
	spark_mesh.height = 0.07
	sparks.draw_pass_1 = spark_mesh
	add_child(sparks)

	fire_light = OmniLight3D.new()
	fire_light.position = Vector3(0, 1.1, -14)
	fire_light.light_color = Color("#ff9347")
	fire_light.light_energy = 2.5
	fire_light.omni_range = 13.0
	fire_light.shadow_enabled = true
	add_child(fire_light)

	# Procedural, quiet crackle audio: no ripped game sound assets.
	fire_audio_rng.randomize()
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = 22050.0
	generator.buffer_length = 0.35
	fire_audio = AudioStreamPlayer3D.new()
	fire_audio.name = "CampfireCrackle"
	fire_audio.position = Vector3(0, 0.45, -14)
	fire_audio.stream = generator
	fire_audio.volume_db = -13.0
	fire_audio.unit_size = 7.0
	fire_audio.max_distance = 24.0
	add_child(fire_audio)
	fire_audio.play()
	fire_audio_playback = fire_audio.get_stream_playback() as AudioStreamGeneratorPlayback


func _update_fire_audio() -> void:
	if fire_audio_playback == null:
		return
	var available := fire_audio_playback.get_frames_available()
	if available <= 0:
		return
	var samples := PackedVector2Array()
	for sample_index in range(available):
		var value := 0.0
		# Sparse, short impulses create a soft irregular wood-crackle texture.
		if fire_audio_rng.randf() > 0.997:
			value = fire_audio_rng.randf_range(-0.42, 0.42)
		elif fire_audio_rng.randf() > 0.94:
			value = fire_audio_rng.randf_range(-0.035, 0.035)
		samples.append(Vector2(value, value * fire_audio_rng.randf_range(0.88, 1.12)))
	fire_audio_playback.push_buffer(samples)


func _add_mira() -> void:
	mira_node = Node3D.new()
	mira_node.name = "Mira"
	mira_node.position = Vector3(5, 0, -13)

	# Layered outdoor clothing gives the character a readable silhouette.
	mira_torso = _add_capsule_part(mira_node, "CanvasFieldJacket", Vector3(0, 1.12, 0), 0.36, 1.38, "#526f60")
	var front_panel := MeshInstance3D.new()
	var coat_mesh := BoxMesh.new()
	coat_mesh.size = Vector3(0.48, 0.72, 0.13)
	front_panel.mesh = coat_mesh
	front_panel.position = Vector3(0, 1.08, -0.29)
	front_panel.material_override = _material("#617d6b")
	mira_node.add_child(front_panel)

	var backpack := MeshInstance3D.new()
	var pack_mesh := BoxMesh.new()
	pack_mesh.size = Vector3(0.52, 0.72, 0.28)
	backpack.mesh = pack_mesh
	backpack.position = Vector3(0, 1.18, 0.34)
	backpack.material_override = _material("#554936")
	mira_node.add_child(backpack)
	var pack_top := MeshInstance3D.new()
	var pack_top_mesh := BoxMesh.new()
	pack_top_mesh.size = Vector3(0.42, 0.18, 0.3)
	pack_top.mesh = pack_top_mesh
	pack_top.position = Vector3(0, 1.57, 0.34)
	pack_top.material_override = _material("#6b5b40")
	mira_node.add_child(pack_top)

	var scarf := MeshInstance3D.new()
	var scarf_mesh := TorusMesh.new()
	scarf_mesh.inner_radius = 0.22
	scarf_mesh.outer_radius = 0.31
	scarf.mesh = scarf_mesh
	scarf.position = Vector3(0, 1.76, 0)
	scarf.rotation.x = deg_to_rad(90.0)
	scarf.material_override = _material("#b47c4c")
	mira_node.add_child(scarf)

	var head := _add_sphere_part(mira_node, "Face", Vector3(0, 2.02, 0), Vector3(0.25, 0.29, 0.24), "#c99d7b")
	var hair := _add_sphere_part(mira_node, "HairCap", Vector3(0, 2.17, 0.015), Vector3(0.27, 0.19, 0.27), "#342a25")
	for side in [-1.0, 1.0]:
		_add_sphere_part(mira_node, "HairLock", Vector3(side * 0.21, 2.0, -0.015), Vector3(0.09, 0.25, 0.11), "#342a25")
	_add_sphere_part(mira_node, "Nose", Vector3(0, 2.0, -0.235), Vector3(0.045, 0.055, 0.045), "#b9876d")

	# Facial features: eyes, pupils, brows, ears and a subtle mouth.
	var eye_white := _material("#eee4d2")
	var iris_mat := _material("#71816d")
	var pupil_mat := _material("#211d19")
	for side in [-1.0, 1.0]:
		var eye := _add_sphere_part(mira_node, "EyeWhite", Vector3(side * 0.092, 2.075, -0.211), Vector3(0.052, 0.034, 0.022), "#eee4d2")
		eye.material_override = eye_white
		var iris := _add_sphere_part(mira_node, "Iris", Vector3(side * 0.092, 2.073, -0.232), Vector3(0.022, 0.024, 0.012), "#71816d")
		iris.material_override = iris_mat
		var pupil := _add_sphere_part(mira_node, "Pupil", Vector3(side * 0.092, 2.073, -0.242), Vector3(0.010, 0.015, 0.008), "#211d19")
		pupil.material_override = pupil_mat
		var brow := _add_capsule_part(mira_node, "Eyebrow", Vector3(side * 0.092, 2.132, -0.218), 0.014, 0.09, "#392b25")
		brow.rotation.z = deg_to_rad(-side * 8.0)
		var ear := _add_sphere_part(mira_node, "Ear", Vector3(side * 0.247, 2.015, -0.005), Vector3(0.045, 0.075, 0.045), "#bd8d70")
		ear.material_override = _material("#bd8d70")
	_add_sphere_part(mira_node, "Mouth", Vector3(0, 1.925, -0.228), Vector3(0.052, 0.012, 0.012), "#80534a")
	# Layered fringe and loose locks break the simple cap silhouette.
	for strand_index in range(5):
		var strand := _add_capsule_part(mira_node, "HairStrand", Vector3(-0.16 + float(strand_index) * 0.08, 2.19 - absf(float(strand_index)-2.0)*0.012, -0.12), 0.035, 0.22, "#2b211e")
		strand.rotation.z = deg_to_rad(-12.0 + float(strand_index) * 6.0)

	mira_left_arm = Node3D.new()
	mira_left_arm.position = Vector3(-0.39, 1.55, 0)
	mira_node.add_child(mira_left_arm)
	_add_capsule_part(mira_left_arm, "LeftSleeve", Vector3(0, -0.34, 0), 0.145, 0.78, "#496757")
	_add_sphere_part(mira_left_arm, "LeftGlove", Vector3(0, -0.76, -0.01), Vector3(0.13, 0.13, 0.13), "#443d32")

	mira_right_arm = Node3D.new()
	mira_right_arm.position = Vector3(0.39, 1.55, 0)
	mira_node.add_child(mira_right_arm)
	_add_capsule_part(mira_right_arm, "RightSleeve", Vector3(0, -0.34, 0), 0.145, 0.78, "#496757")
	_add_sphere_part(mira_right_arm, "RightGlove", Vector3(0, -0.76, -0.01), Vector3(0.13, 0.13, 0.13), "#443d32")

	for side in [-1.0, 1.0]:
		_add_capsule_part(mira_node, "Trousers", Vector3(side * 0.16, 0.43, 0), 0.145, 0.72, "#393f39")
		var boot := MeshInstance3D.new()
		var boot_mesh := BoxMesh.new()
		boot_mesh.size = Vector3(0.25, 0.16, 0.38)
		boot.mesh = boot_mesh
		boot.position = Vector3(side * 0.16, 0.09, -0.055)
		boot.material_override = _material("#302b25")
		mira_node.add_child(boot)

	add_child(mira_node)

func _add_capsule_part(parent: Node3D, part_name: String, at: Vector3, radius: float, height: float, color_value: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	part.mesh = mesh
	part.position = at
	part.material_override = _material(color_value)
	parent.add_child(part)
	return part

func _add_sphere_part(parent: Node3D, part_name: String, at: Vector3, dimensions: Vector3, color_value: String) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 8
	part.mesh = mesh
	part.position = at
	part.scale = dimensions
	part.material_override = _material(color_value)
	parent.add_child(part)
	return part

func _material(color_value: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color_value)
	mat.roughness = 0.92
	return mat

func _emissive_material(color_value: String) -> StandardMaterial3D:
	var mat := _material(color_value)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(color_value)
	mat.emission_energy_multiplier = 1.6
	return mat

func _build_menu() -> void:
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	menu_root = Control.new()
	menu_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(menu_root)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.025, 0.04, 0.035, 0.58)
	menu_root.add_child(shade)

	var brand := Label.new()
	brand.text = "VOXELIUM\nW I L D E R N E S S"
	brand.position = Vector2(54, 42)
	brand.add_theme_font_size_override("font_size", 29)
	brand.add_theme_color_override("font_color", Color("#f0eee3"))
	menu_root.add_child(brand)

	var subtitle := Label.new()
	subtitle.text = "ТВОЯ ИСТОРИЯ НАЧИНАЕТСЯ ЗДЕСЬ"
	subtitle.position = Vector2(58, 158)
	subtitle.add_theme_font_size_override("font_size", 13)
	subtitle.add_theme_color_override("font_color", Color("#c4c6ad"))
	menu_root.add_child(subtitle)

	var title := Label.new()
	title.text = "Исследуй. Выживай.\nОткрой свой мир."
	title.position = Vector2(54, 194)
	title.add_theme_font_size_override("font_size", 39)
	title.add_theme_color_override("font_color", Color("#fff8e9"))
	menu_root.add_child(title)

	var start := _make_button("НОВАЯ ИГРА", Vector2(58, 330), Vector2(230, 54), true)
	start.pressed.connect(_start_game)
	menu_root.add_child(start)
	var story := _make_button("СЮЖЕТ", Vector2(58, 398), Vector2(230, 48))
	story.pressed.connect(_show_story)
	menu_root.add_child(story)
	var settings := _make_button("НАСТРОЙКИ", Vector2(58, 460), Vector2(230, 48))
	settings.pressed.connect(_show_settings)
	menu_root.add_child(settings)

	var right := Label.new()
	right.text = "01  /  WILDERNESS\n\nЛЕСНОЕ УБЕЖИЩЕ\n\nТуман скрывает старые тропы.\nКто-то уже ждёт тебя у костра."
	right.position = Vector2(-370, 220)
	right.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	right.size = Vector2(310, 260)
	right.add_theme_font_size_override("font_size", 17)
	right.add_theme_color_override("font_color", Color("#f2ead8"))
	menu_root.add_child(right)

	var version := Label.new()
	version.text = "VOXELIUM: WILDERNESS  ·  GODOT EDITION  ·  PROTOTYPE"
	version.position = Vector2(28, -34)
	version.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	version.add_theme_font_size_override("font_size", 11)
	version.add_theme_color_override("font_color", Color("#c2c6b7"))
	menu_root.add_child(version)

func _make_button(label_text: String, at: Vector2, dimensions: Vector2, primary := false) -> Button:
	var button := Button.new()
	button.text = label_text
	button.position = at
	button.size = dimensions
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("#182018") if primary else Color("#f1eddf"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#c5d29a") if primary else Color(0.08, 0.12, 0.1, 0.78)
	normal.border_color = Color("#dce4c5") if primary else Color(0.8, 0.85, 0.75, 0.38)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(7)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color("#e0e8bd") if primary else Color(0.17, 0.23, 0.18, 0.94)
	button.add_theme_stylebox_override("hover", hover)
	return button

func _build_hud() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_layer.add_child(root)

	var top := Label.new()
	top.text = "●  EPISODE 01  ·  FOREST EDGE"
	top.position = Vector2(30, 24)
	top.add_theme_font_size_override("font_size", 13)
	top.add_theme_color_override("font_color", Color("#e6e5d6"))
	root.add_child(top)

	objective_label = Label.new()
	objective_label.text = "ТЕКУЩАЯ ЦЕЛЬ\nНайди Миру у костра"
	objective_label.position = Vector2(30, 72)
	objective_label.add_theme_font_size_override("font_size", 18)
	objective_label.add_theme_color_override("font_color", Color("#f5f0df"))
	root.add_child(objective_label)

	status_label = Label.new()
	status_label.text = "WASD  ДВИЖЕНИЕ   ·   SHIFT  БЕГ   ·   E  ИНВЕНТАРЬ"
	status_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	status_label.position = Vector2(-280, -42)
	status_label.size = Vector2(560, 28)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 12)
	status_label.add_theme_color_override("font_color", Color("#f0ecdc"))
	root.add_child(status_label)

	inventory_panel = PanelContainer.new()
	inventory_panel.position = Vector2(0, 0)
	inventory_panel.size = Vector2(470, 240)
	inventory_panel.set_anchors_preset(Control.PRESET_CENTER)
	inventory_panel.position = Vector2(-235, -120)
	inventory_panel.visible = false
	var inv_label := Label.new()
	inv_label.text = "РЮКЗАК\n\nДерево       %d\nЯгоды         %d\n\nE — ЗАКРЫТЬ" % [collected_wood, collected_berries]
	inv_label.add_theme_font_size_override("font_size", 19)
	inv_label.add_theme_color_override("font_color", Color("#f0eddf"))
	inventory_panel.add_child(inv_label)
	root.add_child(inventory_panel)

	dialogue_panel = PanelContainer.new()
	dialogue_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	dialogue_panel.position = Vector2(-340, -190)
	dialogue_panel.size = Vector2(680, 150)
	dialogue_panel.visible = false
	var dialogue_text := Label.new()
	dialogue_text.name = "DialogueText"
	dialogue_text.text = "МИРА\nТы меня слышишь? Я уже думала, что в этом лесу никого не осталось."
	dialogue_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_text.add_theme_font_size_override("font_size", 18)
	dialogue_text.add_theme_color_override("font_color", Color("#f3efdf"))
	dialogue_panel.add_child(dialogue_text)
	root.add_child(dialogue_panel)

func _start_game() -> void:
	menu_root.visible = false
	if player:
		player.queue_free()
	player = PLAYER_SCRIPT.new()
	player.position = Vector3(0, 0.0, 0)
	player.set_input_enabled(false)
	add_child(player)
	objective_label.text = "ТЕКУЩАЯ ЦЕЛЬ\nНайди Миру у костра"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_play_intro_cutscene()

func _play_intro_cutscene() -> void:
	var cinematic_camera := Camera3D.new()
	cinematic_camera.name = "IntroCinematicCamera"
	cinematic_camera.fov = 58.0
	add_child(cinematic_camera)
	cinematic_camera.global_position = Vector3(-7.0, 10.0, -7.0)
	cinematic_camera.look_at(Vector3(1.0, 1.2, -14.0), Vector3.UP)
	cinematic_camera.current = true

	var overlay := ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 1.0)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cinematic_layer := CanvasLayer.new()
	cinematic_layer.layer = 20
	add_child(cinematic_layer)
	cinematic_layer.add_child(overlay)

	var caption := Label.new()
	caption.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	caption.position = Vector2(-470, -112)
	caption.size = Vector2(940, 70)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_size_override("font_size", 23)
	caption.add_theme_color_override("font_color", Color("#f4eddd"))
	caption.text = "Где-то на краю дикой чащи..."
	cinematic_layer.add_child(caption)

	var fade_in := create_tween()
	fade_in.tween_property(overlay, "color:a", 0.0, 1.5)
	await fade_in.finished
	await get_tree().create_timer(1.0).timeout

	caption.text = "Небольшой лагерь на краю чащи. И лес, который не хочет отпускать."
	var shot_one := create_tween()
	shot_one.set_parallel(true)
	shot_one.tween_property(cinematic_camera, "global_position", Vector3(1.0, 6.0, -5.0), 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	shot_one.tween_property(cinematic_camera, "rotation", Vector3(deg_to_rad(-22.0), deg_to_rad(8.0), 0.0), 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await shot_one.finished

	caption.text = "МИРА: «Тише... Ты слышал этот звук?»"
	var shot_two := create_tween()
	shot_two.tween_property(cinematic_camera, "global_position", Vector3(4.0, 2.8, -10.0), 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	shot_two.tween_callback(func(): cinematic_camera.look_at(Vector3(4.0, 1.4, -14.0), Vector3.UP))
	await shot_two.finished
	await get_tree().create_timer(1.8).timeout

	caption.text = "Тебе придётся выяснить, что произошло в этом лесу."
	var shot_three := create_tween()
	shot_three.tween_property(cinematic_camera, "global_position", Vector3(0.0, 2.4, -9.0), 2.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	shot_three.tween_callback(func(): cinematic_camera.look_at(Vector3(0.0, 1.0, -14.0), Vector3.UP))
	await shot_three.finished
	await get_tree().create_timer(1.2).timeout

	caption.text = "ЭПИЗОД 01 · WILDERNESS"
	var fade_out := create_tween()
	fade_out.tween_property(overlay, "color:a", 1.0, 1.1)
	await fade_out.finished
	cinematic_camera.current = false
	cinematic_camera.queue_free()
	cinematic_layer.queue_free()
	player.set_input_enabled(true)
	player.camera.current = true
	player.camera_pivot.rotation.x = -0.08
	player.look_pitch = -0.08
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await get_tree().create_timer(0.25).timeout
	var fade_game := ColorRect.new()
	fade_game.color = Color(0.0, 0.0, 0.0, 1.0)
	fade_game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 20
	add_child(fade_layer)
	fade_layer.add_child(fade_game)
	var reveal := create_tween()
	reveal.tween_property(fade_game, "color:a", 0.0, 1.0)
	await reveal.finished
	fade_layer.queue_free()

func _toggle_inventory() -> void:
	inventory_open = not inventory_open
	inventory_panel.visible = inventory_open
	var label := inventory_panel.get_child(0) as Label
	label.text = "РЮКЗАК\n\nДерево       %d\nЯгоды         %d\n\nE — ЗАКРЫТЬ" % [collected_wood, collected_berries]
	player.set_input_enabled(not inventory_open)
	status_label.visible = not inventory_open

func _open_mira_dialogue() -> void:
	dialogue_open = true
	dialogue_panel.visible = true
	var label := dialogue_panel.get_node("DialogueText") as Label
	if not mira_spoken:
		label.text = "МИРА · ПУТНИЦА\nЭй! Ты меня слышишь? Я Мира. Нам нужно подготовиться к ночи. Принеси пять сухих веток — я займусь костром."
		objective_label.text = "ТЕКУЩАЯ ЦЕЛЬ\nСобери 5 сухих веток в лесу"
		mira_spoken = true
		quest_stage = 1
	elif quest_stage == 1:
		label.text = "МИРА · ПУТНИЦА\nНам нужны ещё ветки для костра. Осмотри поляну и тропу рядом с лагерем."
	elif quest_stage == 2:
		label.text = "МИРА · ПУТНИЦА\nХорошо, ветки есть. Теперь найди три горсти ягод — пригодятся в дороге."
	elif quest_stage == 3:
		label.text = "МИРА · ПУТНИЦА\nОтлично. С этими припасами уже спокойнее. Возвращайся к костру, дальше решим, как провести ночь."
		quest_stage = 4
		objective_label.text = "ТЕКУЩАЯ ЦЕЛЬ\nПоговори с Мирой и подготовься к первой ночи"
	else:
		label.text = "МИРА · ПУТНИЦА\nСегодня мы сделали достаточно. Перед тем как стемнеет, осмотрим старую тропу за деревьями."
	player.set_input_enabled(false)

func _close_dialogue() -> void:
	dialogue_open = false
	dialogue_panel.visible = false
	player.set_input_enabled(true)

func _show_map() -> void:
	var panel := AcceptDialog.new()
	panel.title = "КАРТА МЕСТНОСТИ"
	panel.dialog_text = "Ты находишься у лесной тропы.\nЛагерь Миры расположен к северу от стартовой поляны.\nДальше карта пока скрыта туманом."
	add_child(panel)
	panel.popup_centered()

func _show_story() -> void:
	var panel := AcceptDialog.new()
	panel.title = "ГЛАВЫ VOXELIUM"
	panel.dialog_text = "01 · WILDERNESS — Лесное убежище (доступно)\n02 · FROZEN FRONTIER — Холодные горы (позже)\n03 · THE ABANDONED REACH — Заброшенные земли (позже)\n04 · LOST ISLAND — Затерянный остров (позже)"
	add_child(panel)
	panel.popup_centered()

func _show_settings() -> void:
	var panel := AcceptDialog.new()
	panel.title = "НАСТРОЙКИ"
	panel.dialog_text = "Прототип использует настройки качества, выбранные системой.\nУправление: WASD, мышь, Shift, Alt, Ctrl, E, F, M."
	add_child(panel)
	panel.popup_centered()

func _pause_game() -> void:
	if player:
		player.set_input_enabled(false)
	var panel := AcceptDialog.new()
	panel.title = "ПАУЗА"
	panel.dialog_text = "VOXELIUM: WILDERNESS\nНажми OK, чтобы вернуться в игру."
	add_child(panel)
	panel.confirmed.connect(func():
		if player:
			player.set_input_enabled(true)
	)
	panel.popup_centered()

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
var inventory_open := false
var dialogue_open := false
var collected_wood := 0
var collected_berries := 0
var mira_spoken := false
var time_of_day := 0.0
var fire_light: OmniLight3D

func _ready() -> void:
	_build_world()
	_build_menu()
	_build_hud()

func _process(delta: float) -> void:
	time_of_day += delta
	if fire_light:
		fire_light.light_energy = 2.8 + sin(time_of_day * 5.2) * 0.35
	if player and is_instance_valid(player) and not dialogue_open and not inventory_open:
		nearby_mira = player.global_position.distance_to(Vector3(5, 0, -13)) < 3.2
		if status_label:
			status_label.text = "F  ПОГОВОРИТЬ С МИРОЙ" if nearby_mira else "WASD  ДВИЖЕНИЕ   ·   SHIFT  БЕГ   ·   E  ИНВЕНТАРЬ   ·   M  КАРТА"

func _unhandled_input(event: InputEvent) -> void:
	if not player or not is_instance_valid(player):
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E and not dialogue_open:
			_toggle_inventory()
		elif event.keycode == KEY_F and nearby_mira and not inventory_open:
			_open_mira_dialogue()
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
	environment.fog_enabled = true
	environment.fog_light_color = Color("#a8a99a")
	environment.fog_density = 0.008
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
	_add_mira()

func _add_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "ForestGround"
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(220, 220)
	mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#40543a")
	mat.roughness = 1.0
	mat.vertex_color_use_as_albedo = false
	mesh.material_override = mat
	ground.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(220, 1, 220)
	shape.shape = box
	shape.position.y = -0.55
	ground.add_child(shape)
	add_child(ground)

func _add_water() -> void:
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(48, 34)
	water.mesh = plane
	water.position = Vector3(-24, 0.08, -48)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#426b70")
	mat.metallic = 0.22
	mat.roughness = 0.19
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.9
	water.material_override = mat
	add_child(water)

func _add_hills() -> void:
	var colors := [Color("#52624c"), Color("#64715a"), Color("#77806a")]
	for i in range(13):
		var hill := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.0
		sphere.height = 2.0
		hill.mesh = sphere
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[i % colors.size()]
		mat.roughness = 1.0
		hill.material_override = mat
		var x := -90.0 + float(i) * 15.0
		var z := -92.0 - float(i % 3) * 8.0
		hill.position = Vector3(x, 9.0 + float(i % 4) * 2.0, z)
		hill.scale = Vector3(12.0 + float(i % 3) * 5.0, 17.0 + float(i % 5) * 3.0, 12.0)
		add_child(hill)

func _add_forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 81377
	var trunk_mat := _material("#514234")
	var leaf_mats := [_material("#294735"), _material("#36583e"), _material("#496747")]
	for i in range(190):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(17.0, 94.0)
		var x := cos(angle) * radius
		var z := sin(angle) * radius - 18.0
		if absf(x - 5.0) < 10.0 and z > -26.0 and z < -4.0:
			continue
		_add_tree(Vector3(x, 0, z), rng.randf_range(0.75, 1.45), trunk_mat, leaf_mats[rng.randi_range(0, 2)], rng)

func _add_tree(at: Vector3, scale_value: float, trunk_mat: Material, leaf_mat: Material, rng: RandomNumberGenerator) -> void:
	var tree := Node3D.new()
	tree.position = at
	tree.rotation.y = rng.randf_range(0.0, TAU)
	var trunk := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.16
	cylinder.bottom_radius = 0.34
	cylinder.height = 6.8
	trunk.mesh = cylinder
	trunk.position.y = 3.4 * scale_value
	trunk.scale = Vector3.ONE * scale_value
	trunk.material_override = trunk_mat
	tree.add_child(trunk)
	for j in range(4):
		var crown := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 1.65
		sphere.height = 3.4
		crown.mesh = sphere
		var a := float(j) * TAU / 4.0
		crown.position = Vector3(cos(a) * 0.85, (5.4 + float(j % 2) * 1.1) * scale_value, sin(a) * 0.72)
		crown.scale = Vector3.ONE * scale_value * rng.randf_range(0.9, 1.2)
		crown.material_override = leaf_mat
		tree.add_child(crown)
	add_child(tree)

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

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.7
	torus.outer_radius = 1.1
	ring.mesh = torus
	ring.position = Vector3(0, 0.16, -14)
	ring.material_override = _material("#777568")
	add_child(ring)
	var flame := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.42
	cone.height = 1.3
	flame.mesh = cone
	flame.position = Vector3(0, 0.72, -14)
	flame.material_override = _emissive_material("#ff8b3d")
	add_child(flame)
	fire_light = OmniLight3D.new()
	fire_light.position = Vector3(0, 1.5, -14)
	fire_light.light_color = Color("#ff9a54")
	fire_light.light_energy = 2.8
	fire_light.omni_range = 12.0
	add_child(fire_light)

func _add_mira() -> void:
	var mira := Node3D.new()
	mira.name = "Mira"
	mira.position = Vector3(5, 0, -13)
	var torso := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.34
	capsule.height = 1.45
	torso.mesh = capsule
	torso.position.y = 1.0
	torso.material_override = _material("#718c79")
	mira.add_child(torso)
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.24
	sphere.height = 0.48
	head.mesh = sphere
	head.position.y = 1.9
	head.material_override = _material("#c99d7b")
	mira.add_child(head)
	var hair := MeshInstance3D.new()
	var hair_mesh := SphereMesh.new()
	hair_mesh.radius = 0.25
	hair_mesh.height = 0.34
	hair.mesh = hair_mesh
	hair.position.y = 2.04
	hair.material_override = _material("#342a25")
	mira.add_child(hair)
	add_child(mira)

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
	player = PLAYER_SCRIPT.new()
	player.position = Vector3(0, 0.0, 0)
	add_child(player)
	objective_label.text = "ТЕКУЩАЯ ЦЕЛЬ\nНайди Миру у костра"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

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
		label.text = "МИРА · ПУТНИЦА\nЭй! Ты меня слышишь? Я уже думала, что в этом лесу никого не осталось. Меня зовут Мира. Поможешь найти сухие ветки?"
		objective_label.text = "ТЕКУЩАЯ ЦЕЛЬ\nСобери ресурсы вокруг лагеря"
		mira_spoken = true
	else:
		label.text = "МИРА · ПУТНИЦА\nСпасибо, что остановился. Ночь здесь кажется странной. Давай сначала укрепим лагерь, а потом поговорим о старой сторожке."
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

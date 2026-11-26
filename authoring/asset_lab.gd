extends Node3D

@onready var player: RetroPlayer = $Player
@onready var environment: Environment = $WorldEnvironment.environment
@onready var side_light: DirectionalLight3D = $SideLight
@onready var light_status: Label = $Info/Margin/Instructions/LightMode


func _ready() -> void:
	_build_meter_grid()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	set_side_light(false)
	player.set_controls_enabled(true)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.physical_keycode == KEY_L and event.pressed and not event.echo:
		set_side_light(not side_light.visible)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if is_instance_valid(player):
			player.set_controls_enabled(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and is_instance_valid(player):
		player.set_controls_enabled(true)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func set_side_light(enabled: bool) -> void:
	side_light.visible = enabled
	environment.ambient_light_energy = 0.25 if enabled else 0.85
	light_status.text = "P3_LAB_SIDE_LIGHT" if enabled else "P3_LAB_EVEN_LIGHT"


func _build_meter_grid() -> void:
	var grid := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#53606a")
	grid.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for meter: int in range(-6, 7):
		grid.surface_add_vertex(Vector3(meter, 0.006, -6))
		grid.surface_add_vertex(Vector3(meter, 0.006, 6))
		grid.surface_add_vertex(Vector3(-6, 0.006, meter))
		grid.surface_add_vertex(Vector3(6, 0.006, meter))
	grid.surface_end()
	$MeterGrid.mesh = grid

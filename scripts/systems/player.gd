extends CharacterBody3D
var cam := Camera3D.new()
var ray := RayCast3D.new()
var torch := SpotLight3D.new()
var crouch := false
var auto_dir := Vector3.ZERO # 供自動測試

func _ready():
	var cs := CollisionShape3D.new()
	cs.shape = CapsuleShape3D.new()
	cs.shape.radius = 0.28
	cs.shape.height = 1.7
	cs.position.y = 0.85
	add_child(cs)
	cam.position.y = 1.55
	cam.fov = Game.cfg.fov
	add_child(cam)
	ray.target_position = Vector3(0, 0, -2)
	ray.add_exception(self)
	cam.add_child(ray)
	torch.spot_range = 12
	torch.spot_angle = 28
	torch.light_energy = 3.5
	torch.visible = false
	cam.add_child(torch)
	cam.make_current()
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50)

func _unhandled_input(e):
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= e.relative.x * 0.002 * Game.cfg.sens
		cam.rotation.x = clamp(cam.rotation.x - e.relative.y * 0.002 * Game.cfg.sens, -1.4, 1.4)
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode == KEY_F: torch.visible = not torch.visible
		if e.physical_keycode == KEY_C: crouch = not crouch

func _physics_process(dt):
	var v := Vector2(
		int(Input.is_physical_key_pressed(KEY_D)) - int(Input.is_physical_key_pressed(KEY_A)),
		int(Input.is_physical_key_pressed(KEY_S)) - int(Input.is_physical_key_pressed(KEY_W))).normalized()
	var dir := basis * Vector3(v.x, 0, v.y) + auto_dir
	var speed := 1.1 if crouch else (3.4 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.0)
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - 9.8 * dt
	cam.position.y = move_toward(cam.position.y, 1.0 if crouch else 1.55, dt * 2.5)
	move_and_slide()

func target(dist := 2.0):
	ray.target_position = Vector3(0, 0, -dist)
	ray.force_raycast_update()
	var c = ray.get_collider()
	return c if c != null and "prompt" in c else null

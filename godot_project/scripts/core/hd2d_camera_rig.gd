class_name HD2DCameraRig
extends Node3D
## LUDUS-HARNESS v6.2 HD-2D Telephoto Miniature Camera Rig
## Fixed -29 deg pitch, FOV 24.5 deg, Tilt-Shift Bokeh DoF, Dynamic Battle Focus Rack & Orbit, Trauma Shake

@export var target: Node3D
@export var default_fov := 24.5
@export var portrait_fov_bonus := 9.0
@export var pitch_degrees := -29.0
@export var focus_height := 1.05
@export var distance := 23.5
@export var follow_speed := 7.2
@export var focus_margin := 2.8
@export var blur_amount := 0.072
@export var near_transition := 4.4
@export var far_transition := 8.8
@export var follow_bounds := Rect2(-14.0, -10.0, 28.0, 20.0)

var camera := Camera3D.new()
var _lens := CameraAttributesPractical.new()
var _focal_override := Vector3.ZERO
var _focal_blend := 0.0
var _orbit_yaw := 0.0
var _target_orbit_yaw := 0.0
var _shake_trauma := 0.0


func _ready() -> void:
	camera.name = "Camera3D"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = default_fov
	camera.rotation_degrees.x = pitch_degrees
	camera.position = camera.basis.z * distance

	# HD2D-DOF-01: Real Tilt-Shift Bokeh Depth of Field (near + far transitions)
	_lens.dof_blur_near_enabled = true
	_lens.dof_blur_far_enabled = true
	_lens.dof_blur_near_transition = near_transition
	_lens.dof_blur_far_transition = far_transition
	_lens.dof_blur_amount = blur_amount
	if _is_mobile_web():
		# HD2D-MOBILE-PERF-01: Disable full-screen multi-pass DoF blur on mobile WebGL2 for 60 FPS!
		_lens.dof_blur_near_enabled = false
		_lens.dof_blur_far_enabled = false
	camera.attributes = _lens
	add_child(camera)
	camera.make_current()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_responsive_fov):
		vp.size_changed.connect(_update_responsive_fov)
	_update_responsive_fov()
	snap_to_target()


func _is_mobile_web() -> bool:
	var gs := get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "is_mobile_web" in gs:
		return bool(gs.get("is_mobile_web"))
	return false


func _update_responsive_fov() -> void:
	if camera == null:
		return
	var is_portrait := false
	var gs := get_node_or_null("/root/GameState") if is_inside_tree() else null
	if gs != null and "is_portrait_viewport" in gs:
		is_portrait = bool(gs.get("is_portrait_viewport"))
	else:
		var vp := get_viewport()
		if vp != null:
			var sz := vp.get_visible_rect().size
			is_portrait = sz.x < sz.y
	camera.fov = default_fov + (portrait_fov_bonus if is_portrait else 0.0)


func snap_to_target() -> void:
	if is_instance_valid(target):
		var aim := target.global_position + Vector3.UP * focus_height
		global_position = _clamp_framing(aim)
		_apply_focus(aim)
	else:
		_apply_focus(global_position)


func _clamp_framing(aim: Vector3) -> Vector3:
	if follow_bounds.has_area():
		var xz := Vector2(aim.x, aim.z).clamp(follow_bounds.position, follow_bounds.end)
		return Vector3(xz.x, aim.y, xz.y)
	return aim


func rack_focus_to(world_pos: Vector3, blend: float = 1.0, orbit_deg: float = 0.0) -> void:
	_focal_override = world_pos
	_focal_blend = clampf(blend, 0.0, 1.0)
	_target_orbit_yaw = orbit_deg


func clear_focus_rack() -> void:
	_focal_blend = 0.0
	_target_orbit_yaw = 0.0


func add_trauma(amount: float) -> void:
	_shake_trauma = clampf(_shake_trauma + amount, 0.0, 1.0)


func _apply_focus(aim: Vector3) -> void:
	var d := camera.global_position.distance_to(aim)
	_lens.dof_blur_near_distance = maxf(0.6, d - focus_margin)
	_lens.dof_blur_far_distance = d + focus_margin


func _process(delta: float) -> void:
	_orbit_yaw = lerpf(_orbit_yaw, _target_orbit_yaw, 1.0 - exp(-5.5 * delta))
	rotation_degrees.y = _orbit_yaw
	camera.rotation_degrees.x = pitch_degrees
	camera.position = camera.basis.z * distance

	if is_instance_valid(target):
		var aim := target.global_position + Vector3.UP * focus_height
		global_position = global_position.lerp(_clamp_framing(aim), 1.0 - exp(-follow_speed * delta))
		_apply_focus(aim.lerp(_focal_override, _focal_blend))
	else:
		_apply_focus(global_position.lerp(_focal_override, _focal_blend))

	if _shake_trauma > 0.001:
		_shake_trauma = maxf(0.0, _shake_trauma - delta * 2.6)
		var q := _shake_trauma * _shake_trauma
		camera.h_offset = sin(Time.get_ticks_msec() * 0.055) * 0.34 * q
		camera.v_offset = cos(Time.get_ticks_msec() * 0.068) * 0.24 * q
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

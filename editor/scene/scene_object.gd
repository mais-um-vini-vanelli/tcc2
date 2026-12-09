class_name SceneObject extends Node3D

const SELECTION_COLOR := Color("#ffd63d")
const ICONS_LAYER := 1 << 1
const SELECTION_LAYER := 1 << 2
const ICON_COLOR := Color("#e8eff7")
const ICON_SCREEN_HEIGHT := 0.04

func _ready() -> void:
	rotation_order = EULER_ORDER_ZYX

func scalable() -> bool:
	return true

# The basis is built the way Scene::apply_position_and_basis
# does.
func unscale_previews() -> void:
	var forward_world := (global_basis * Vector3.FORWARD).normalized()
	var right_world := forward_world.cross(global_basis * Vector3.UP).normalized()

	if forward_world.is_zero_approx() or right_world.is_zero_approx():
		return

	var aligned := Basis(right_world, right_world.cross(forward_world), -forward_world)

	for child in get_children(true):
		var preview := child as Node3D

		if preview == null or preview is SceneObject:
			continue

		if not preview.global_basis.is_equal_approx(aligned):
			preview.global_basis = aligned

func set_selected(_value: bool) -> void:
	pass

func sync_preview(_scene: SceneRoot, _tracing: bool) -> void:
	pass

func _add_icon(texture: Texture2D) -> Sprite3D:
	var icon := Sprite3D.new()
	icon.texture = texture
	icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	icon.fixed_size = true
	icon.shaded = false
	
	# texture height = pixel_size * texture_height
	#
	# screen height = 2 * d * tan(fov/2)
	# screen height = 2 * 1 * tan(fov/2)  # fixed_size fixes d at 1
	# screen height = 2 * 1 * 1           # we assume fov = 90, so tan(fov/2) = 1
	#
	# fraction of screen height = texture height / screen height
	# fraction of screen height = pixel_size * texture_height / 2
	# pixel_size = fraction of screen height * 2 / texture_height
	icon.pixel_size = ICON_SCREEN_HEIGHT * 2 / texture.get_height()
	
	icon.modulate = ICON_COLOR
	icon.layers = ICONS_LAYER
	add_child(icon, false, Node.INTERNAL_MODE_FRONT)
	return icon

func _gizmo_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color.BLACK
	return mat

func _selected_gizmo_material() -> StandardMaterial3D:
	var mat := _gizmo_material()
	mat.albedo_color = SELECTION_COLOR
	mat.no_depth_test = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = 2
	return mat

func _set_icon_selected(icon: Sprite3D, value: bool, base_color: Color) -> void:
	icon.modulate = SELECTION_COLOR if value else base_color
	icon.no_depth_test = value
	icon.render_priority = 2 if value else 0

func find_scene() -> SceneRoot:
	var n: Node = self
	while n != null:
		if n is SceneRoot:
			return n
		n = n.get_parent()
	return null

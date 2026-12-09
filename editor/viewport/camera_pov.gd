class_name CameraPov extends Node

signal reported(lines: Array[String])

var scene_view: SubViewport
var container: SubViewportContainer
var environment: Environment
var tracing := false

var _frame: TextureRect
var _editor_background: Color
var _active := false

var _saved := {}

func _ready() -> void:
	_editor_background = environment.background_color

	container.get_parent().resized.connect(_refit)

	_frame = TextureRect.new()
	_frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_frame.stretch_mode = TextureRect.STRETCH_SCALE
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.visible = false
	scene_view.add_child(_frame)

func is_active() -> bool:
	return _active

func render_camera() -> SceneCamera:
	var cameras := scene_view.find_children("*", "SceneCamera", true, false)
	return null if cameras.is_empty() else cameras[0]

func set_active(enabled: bool) -> void:
	_active = enabled and render_camera() != null

	if not _active:
		_frame.visible = false
		_frame.texture = null

		_restore()
		sync ()

		var none: Array[String] = []
		reported.emit(none)
		return

	_save()

	scene_view.msaa_3d = Viewport.MSAA_DISABLED
	container.stretch = false
	container.set_anchors_preset(Control.PRESET_TOP_LEFT)

	sync ()
	_render(tracing)

func sync() -> void:
	var scene := _scene()

	if scene == null:
		return

	_sync_options(scene)

	if _active:
		_fit(maxi(scene.width, 1), maxi(scene.height, 1))

func _render(ray_tracing: bool) -> void:
	var scene := _scene()

	if scene == null:
		return

	var waiting: Array[String] = ["processando..."]
	reported.emit(waiting)

	# The render blocks everything: let the toast and the pane land first.
	await get_tree().process_frame
	await get_tree().process_frame

	if not _active:
		return

	var lines: Array[String] = []
	var bytes := Write.to_tcc2(scene, lines)
	var rendered: Dictionary = Tcc2Render.image(bytes, ray_tracing, lines)

	if rendered.is_empty():
		reported.emit(lines)
		return

	var width: int = rendered["width"]
	var height: int = rendered["height"]

	var image := Image.create_from_data(width, height, false,
		Image.FORMAT_RGB8, rendered["pixels"])

	_frame.size = Vector2(width, height)
	_frame.texture = ImageTexture.create_from_image(image)
	_frame.visible = true

	var summary: Array[String] = [
		"ray tracing" if ray_tracing else "rasterization",
		"%d x %d" % [width, height],
	]
	summary.append_array(lines)

	reported.emit(summary)

func _sync_options(scene: SceneRoot) -> void:
	for node in scene_view.find_children("*", "SceneObject", true, false):
		node.sync_preview(scene, tracing)

	var ambient := _environment_color()

	environment.background_color = _editor_background
	environment.ssr_enabled = scene.reflections and scene.max_depth > 0

	environment.tonemap_mode = (Environment.TONE_MAPPER_REINHARDT
		if scene.tonemap == SceneRoot.Tonemap.REINHARD
		else Environment.TONE_MAPPER_LINEAR)
	environment.tonemap_white = 16.0
	environment.tonemap_exposure = pow(2.0, scene.exposure)

	var energy := maxf(maxf(ambient.r, ambient.g), ambient.b)

	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_energy = energy
	environment.ambient_light_color = (Color(ambient.r / energy,
		ambient.g / energy, ambient.b / energy) if energy > 0.0 else Color.BLACK)

func _refit() -> void:
	var scene := _scene()

	if _active and scene != null:
		_fit(maxi(scene.width, 1), maxi(scene.height, 1))

## Renders at the output size and scales the result to whichever extent of the
## pane runs out first.
func _fit(width: int, height: int) -> void:
	var output := Vector2(width, height)
	var pane := container.get_parent_area_size()
	var factor := minf(pane.x / output.x, pane.y / output.y)

	scene_view.size = Vector2i(width, height)
	container.size = output
	container.scale = Vector2(factor, factor)
	container.position = ((pane - output * factor) * 0.5).floor()
	container.texture_filter = (CanvasItem.TEXTURE_FILTER_NEAREST if factor >= 1.0
		else CanvasItem.TEXTURE_FILTER_LINEAR)

func _environment_color() -> Color:
	var r := 0.0
	var g := 0.0
	var b := 0.0

	for light in scene_view.find_children("*", "SceneLight", true, false):
		if light.kind == SceneLight.Kind.ENVIRONMENT:
			var env = light.environment
			r += env.color.r * env.intensity
			g += env.color.g * env.intensity
			b += env.color.b * env.intensity

	return Color(r, g, b)

func _scene() -> SceneRoot:
	var found := scene_view.find_children("*", "SceneRoot", true, false)
	return null if found.is_empty() else found[0]

func _save() -> void:
	if not _saved.is_empty():
		return

	_saved = {
		"msaa": scene_view.msaa_3d,
		"filter": container.texture_filter,
		"stretch": container.stretch,
		"scale": container.scale,
		"anchors": [container.anchor_left, container.anchor_top,
			container.anchor_right, container.anchor_bottom],
		"offsets": [container.offset_left, container.offset_top,
			container.offset_right, container.offset_bottom],
	}

func _restore() -> void:
	if _saved.is_empty():
		return

	container.scale = _saved["scale"]

	var anchors: Array = _saved["anchors"]
	container.anchor_left = anchors[0]
	container.anchor_top = anchors[1]
	container.anchor_right = anchors[2]
	container.anchor_bottom = anchors[3]

	var offsets: Array = _saved["offsets"]
	container.offset_left = offsets[0]
	container.offset_top = offsets[1]
	container.offset_right = offsets[2]
	container.offset_bottom = offsets[3]

	container.stretch = _saved["stretch"]
	container.texture_filter = _saved["filter"]
	scene_view.msaa_3d = _saved["msaa"]

	_saved = {}

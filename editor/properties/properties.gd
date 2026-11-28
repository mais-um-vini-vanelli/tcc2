# Picks the property panel for the current selection.
extends VBoxContainer

signal edited

static var PANELS: Array = [
	[SceneRoot, preload("res://properties/root_form.tscn")],
	[SceneLight, preload("res://properties/light_form.tscn")],
	[SceneCamera, preload("res://properties/camera_form.tscn")],
	[SceneGeometry, preload("res://properties/geometry_form.tscn")],
	[SceneObject, preload("res://properties/group_form.tscn")],
]

var _panel: Form
var _editable := true

func show_node(node: SceneObject) -> void:
	if _panel != null:
		remove_child(_panel)
		_panel.queue_free()
		_panel = null

	if node == null:
		return

	for entry in PANELS:
		if is_instance_of(node, entry[0]):
			var scene := entry[1] as PackedScene

			if scene != null:
				_panel = scene.instantiate()
			else:
				_panel = (entry[1] as GDScript).new()

			break

	if _panel == null:
		return

	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.edited.connect(edited.emit)
	add_child(_panel)
	_panel.build(node)
	_panel.set_editable(_editable)

func refresh_values() -> void:
	if _panel != null:
		_panel.refresh_values()

func set_editable(value: bool) -> void:
	_editable = value

	if _panel != null:
		_panel.set_editable(value)

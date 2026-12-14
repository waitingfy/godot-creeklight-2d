@tool
extends Path2D
## Animated stream along a native, editable Curve2D. No map or autoload needed.
## Coordinates passed to contains_point, flow_at and splash are global.

const Ribbon = preload("ribbon.gd")
const WaveField = preload("wave_field.gd")
const SURFACE = preload("river.gdshader")

@export_group("Channel")
## Full width in the node's local coordinates.
@export_range(4, 2048, 1, "or_greater") var river_width := 136.0:
    set(value):
        river_width = maxf(value, 4.0)
        _dirty = true
## Optional width multiplier along the course, sampled at arc length 0..1.
@export var width_profile: Curve:
    set(value):
        if width_profile and width_profile.changed.is_connected(_invalidate):
            width_profile.changed.disconnect(_invalidate)
        width_profile = value
        if value: value.changed.connect(_invalidate)
        _dirty = true
@export_range(2,64,1) var vertex_spacing := 8.0:
    set(value):
        vertex_spacing = value
        _dirty = true
## Procedural sand and pebbles outside the wet area. Set to 0 for existing banks.
@export_range(0,48,1) var bank_width := 16.0:
    set(value):
        bank_width = maxf(0.0,value)
        _dirty = true
## Pixels per second. Negative speed reverses the flow.
@export_range(-400,400,1,"or_greater","or_less") var flow_speed := 44.0
@export_range(0,1,0.01) var depth := 0.84
@export_group("Appearance")
@export var shallow_color := Color("65c6d9")
@export var deep_color := Color("2967b5")
@export_range(0,1,0.01) var opacity := 0.98
@export_range(0,2,0.01) var refraction := 0.85
@export_range(0,2,0.01) var foam := 1.0
@export_range(0,2,0.01) var sparkle := 1.0
@export_range(0.1,6.0,0.05) var wave_scale := 1.0
@export_group("Playback")
@export var animate_in_editor := true
@export var paused := false
@export var show_grid := false
@export var enable_splashes := true

var _strip: MeshInstance2D
var _water: ShaderMaterial
var _field: WaveField
var _dirty := true
var _clock := 0.0
var _travel := 0.0
var _params := []
var _observed: Curve2D


func _init() -> void:
    if not curve or curve.point_count == 0:
        curve = Ribbon.smooth_path(PackedVector2Array([Vector2.ZERO,Vector2(214,62),Vector2(440,-32),Vector2(628,24)]))
        curve.resource_local_to_scene = true


func _ready() -> void:
    _strip = MeshInstance2D.new()
    _strip.name = "WaterRibbon"
    _water = ShaderMaterial.new()
    _water.shader = SURFACE
    var dir: String = get_script().resource_path.get_base_dir()
    _water.set_shader_parameter("detail",load(dir.path_join("waves.png")))
    _water.set_shader_parameter("lighting",load(dir.path_join("light.png")))
    _strip.material = _water
    add_child(_strip, false, Node.INTERNAL_MODE_FRONT)
    rebuild()


func _invalidate() -> void:
    _dirty = true


## Set a smooth open path from local points at runtime.
func set_points(points: PackedVector2Array) -> void:
    curve = Ribbon.smooth_path(points)
    curve.resource_local_to_scene = true
    _dirty = true


func rebuild() -> void:
    if not is_instance_valid(_strip): return
    if curve != _observed:
        if _observed and _observed.changed.is_connected(_invalidate):
            _observed.changed.disconnect(_invalidate)
        _observed = curve
        if _observed: _observed.changed.connect(_invalidate)
    _dirty = false
    _strip.mesh = Ribbon.build(curve,river_width,vertex_spacing,width_profile,bank_width)
    _strip.visible = _strip.mesh.get_surface_count() > 0
    _water.set_shader_parameter("path_length",maxf(curve.get_baked_length() if curve else 0.0, 0.001))
    _water.set_shader_parameter("width",river_width)
    _water.set_shader_parameter("margin",bank_width)
    _refresh()
    if Engine.is_editor_hint(): update_configuration_warnings()


func _get_configuration_warnings() -> PackedStringArray:
    if not curve or curve.point_count<2 or curve.get_baked_length()<0.5:
        return PackedStringArray(["River2D needs at least two distinct curve points."])
    return PackedStringArray()


func _refresh() -> void:
    var params := [shallow_color,deep_color,depth,opacity,refraction,foam,sparkle,wave_scale,show_grid]
    if _params == params: return
    _params = params
    var names := ["shallow","deep","depth","opacity","refraction","foam","sparkle","scale_waves","debug_flow"]
    for i in names.size():
        _water.set_shader_parameter(names[i], params[i])


func _process(delta: float) -> void:
    if not is_instance_valid(_strip): return
    if _dirty or curve != _observed: rebuild()
    if not is_visible_in_tree() or not _strip.visible: return
    _refresh()
    if paused or (Engine.is_editor_hint() and not animate_in_editor): return
    _clock += delta
    _travel += delta*flow_speed
    _water.set_shader_parameter("animation",_clock)
    _water.set_shader_parameter("distance_downstream",_travel)
    if _field:
        _field.tick(delta,_water)


## Signed cross-channel position and longitudinal fraction, in local path space.
func _coordinates(point: Vector2) -> Vector2:
    if not curve or curve.point_count<2: return Vector2(-1,2)
    var length := curve.get_baked_length()
    if length<0.5: return Vector2(-1,2)
    var p := to_local(point)
    var s := curve.get_closest_offset(p)
    var center := curve.sample_baked(s,true)
    var dir := _tangent(s)
    var d := p-center
    if (s < 0.001 and d.dot(dir) < 0) or (s >= length-0.001 and d.dot(dir)>0):
        return Vector2(-1,2)
    var f := s/length
    var factor := clampf(width_profile.sample_baked(f),0.02,2.0) if width_profile else 1.0
    return Vector2(f,dir.cross(d)/(river_width*0.5*factor))


func _tangent(s: float) -> Vector2:
    var start := curve.sample_baked(maxf(0.0,s-vertex_spacing),true)
    var end := curve.sample_baked(minf(s+vertex_spacing,curve.get_baked_length()),true)
    return start.direction_to(end)


func contains_point(global_point: Vector2) -> bool:
    return absf(_coordinates(global_point).y)<=1.0


## Approximate velocity at the point, accounting for the node transform.
func flow_at(global_point: Vector2) -> Vector2:
    var uv := _coordinates(global_point)
    if absf(uv.y)>1.0 or paused: return Vector2.ZERO
    var speed := flow_speed * lerpf(1.0,0.56,smoothstep(0.15,0.96,absf(uv.y)))
    return global_transform.basis_xform(_tangent(uv.x*curve.get_baked_length())*speed)


## Add a wave at a global point. Returns false outside the strip.
func splash(global_point: Vector2, strength := 1.0, radius := 9.0) -> bool:
    if not enable_splashes or paused or not is_inside_tree(): return false
    var uv := _coordinates(global_point)
    if absf(uv.y)>1.0: return false
    if not _field:
        _field = WaveField.new()
        add_child(_field,false,Node.INTERNAL_MODE_BACK)
        _field.setup(curve.get_baked_length(),river_width)
    _field.impulse(Vector2(uv.x,uv.y*0.5+0.5),clampf(strength,-2.0,2.0),radius*_field.dimensions.x/curve.get_baked_length())
    return true

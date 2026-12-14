extends Node
## Allocate the solver only when the first impact hits the river. The grid
## follows the curve in UV space, so it travels with an edited path.
const STEP = preload("wave_step.gdshader")
var buffers: Array[SubViewport] = []
var index := -1
var remaining := 0.0
var timer := 0.0
var pending := PackedVector4Array()
var dimensions: Vector2i


func setup(length: float, width: float) -> void:
    var step := maxf(2.0, length / 1024.0)
    dimensions = Vector2i(clampi(roundi(length/step),16,1024),clampi(roundi(width/step),8,256))
    for i in 2:
        var vp := SubViewport.new()
        vp.disable_3d = true
        vp.transparent_bg = true
        vp.size = dimensions
        vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
        var rect := ColorRect.new()
        rect.size = dimensions
        var mat := ShaderMaterial.new()
        mat.shader = STEP
        mat.set_shader_parameter("texel",Vector2.ONE / Vector2(dimensions))
        rect.material = mat
        vp.add_child(rect)
        add_child(vp)
        buffers.append(vp)


func impulse(uv: Vector2, amplitude: float, radius: float) -> void:
    if pending.size() == 8: pending.remove_at(0)
    pending.append(Vector4(uv.x,uv.y,amplitude,radius))
    remaining = 3.4


func tick(dt: float, target: ShaderMaterial) -> void:
    if remaining <= 0.0: return
    remaining -= dt
    if remaining <= 0.0:
        target.set_shader_parameter("rippling",false)
        index = -1
        return
    timer += dt
    if timer < 1.0/60.0 and pending.is_empty(): return
    timer = fmod(timer,1.0/60.0)
    var next := 1 if index == 0 else 0
    var material: ShaderMaterial = buffers[next].get_child(0).material
    if index >= 0:
        buffers[index].get_child(0).material.set_shader_parameter("state",null)
        material.set_shader_parameter("state",buffers[index].get_texture())
    material.set_shader_parameter("start", index < 0)
    material.set_shader_parameter("count",pending.size())
    if not pending.is_empty():
        pending.resize(8)
        material.set_shader_parameter("impulses",pending)
        pending = PackedVector4Array()
    buffers[next].render_target_update_mode = SubViewport.UPDATE_ONCE
    target.set_shader_parameter("rippling",true)
    target.set_shader_parameter("wave_field",buffers[next].get_texture())
    target.set_shader_parameter("wave_texel",Vector2.ONE / Vector2(dimensions))
    index = next

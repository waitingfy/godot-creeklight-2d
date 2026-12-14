@tool
extends RefCounted

## UV.x is distance in local pixels, UV.y runs from -1 to +1 across the bed.
## Vertex colors encode direction in RG. B carries the local width fraction.
static func build(curve: Curve2D, width: float, spacing: float, profile: Curve = null, margin := 0.0) -> ArrayMesh:
    var mesh := ArrayMesh.new()
    if not curve or curve.point_count < 2 or curve.get_baked_length() < 0.5:
        return mesh
    var length := curve.get_baked_length()
    var count := clampi(ceili(length / maxf(spacing, 1.0)), 2, 16384)
    var points := PackedVector2Array()
    var uv := PackedVector2Array()
    var colors := PackedColorArray()
    var elements := PackedInt32Array()
    for i in count + 1:
        var f := float(i) / count
        var s := f * length
        var center := curve.sample_baked(s, true)
        var span := minf(spacing, length * 0.35)
        var before := curve.sample_baked(maxf(0, s - span), true)
        var after := curve.sample_baked(minf(length, s + span), true)
        var tangent := before.direction_to(after)
        var normal := Vector2(-tangent.y, tangent.x)
        var scale_at_s := clampf(profile.sample_baked(f), 0.02, 2.0) if profile else 1.0
        var half := 0.5 * width * scale_at_s + margin
        for side in [-1.0, 1.0]:
            points.push_back(center + normal * half * side)
            uv.push_back(Vector2(s, side))
            colors.push_back(Color(tangent.x * 0.5 + 0.5, tangent.y * 0.5 + 0.5, scale_at_s * 0.5))
        if i > 0:
            var a := (i - 1) * 2
            elements.append_array(PackedInt32Array([a, a+1, a+2, a+1, a+3, a+2]))
    var data := []
    data.resize(Mesh.ARRAY_MAX)
    data[Mesh.ARRAY_VERTEX] = points
    data[Mesh.ARRAY_TEX_UV] = uv
    data[Mesh.ARRAY_COLOR] = colors
    data[Mesh.ARRAY_INDEX] = elements
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
    return mesh


static func smooth_path(knots: PackedVector2Array) -> Curve2D:
    var path := Curve2D.new()
    for i in knots.size():
        var prev := knots[maxi(0, i - 1)]
        var next := knots[mini(knots.size() - 1, i + 1)]
        var direction := prev.direction_to(next) * 0.31
        path.add_point(knots[i], -direction * knots[i].distance_to(prev), direction * knots[i].distance_to(next))
    return path

# Creeklight 2D

Draw a river in Godot 4.6 with a **Path2D**. Move its Bézier handles to shape the channel, vary the width along the path, and click the surface to send ripples across the current.

[中文安装与参数说明](addons/river_2d/README.md) · [Example scene](addons/river_2d/example.tscn)

![Two rivers in the example scene with a ripple in the upper stream](docs/rivers.png)

## Try the demo

Import the repository's `project.godot` in Godot 4.6 and press **F5**. Click either stream to make a splash. The example uses two independent rivers with different widths, colors, and flow directions.

## Install in an existing project

1. Copy [`addons/river_2d`](addons/river_2d) into your project's `addons` directory. Check that `res://addons/river_2d/plugin.cfg` exists.
2. Wait for Godot to finish importing textures. Open **Project → Project Settings → Plugins** and enable **Creeklight 2D**.
3. Add a **River2D** node to a 2D scene. Edit its path with Godot's curve tools. Water flows from the first point to the last by default.

## Tune the river

| Inspector setting | Effect |
| --- | --- |
| River Width, Width Profile | Set the base width and vary it along the path. |
| Vertex Spacing | Reduce the distance between cross sections for smoother bends. |
| Flow Speed | Set the speed in local pixels per second. Use a negative value to reverse direction. |
| Bank Width | Set this to zero when the background already has painted banks. |
| Depth, Shallow Color, Deep Color | Adjust the visual depth and tint. |
| Foam, Sparkle, Refraction | Adjust the shoreline, highlights and distortion. Draw the background first. |
| Show Grid | Inspect how the UVs follow the curve. |
| Enable Splashes | Allow interactive ripples. Buffers are created on the first splash. |

## Use from GDScript

Attach this script to a Node2D in a new scene.

```gdscript
extends Node2D

const River = preload("res://addons/river_2d/river_2d.gd")
var stream = River.new()

func _ready() -> void:
    add_child(stream)
    stream.set_points(PackedVector2Array([
        Vector2(-60, 150), Vector2(300, 340),
        Vector2(640, 190), Vector2(1220, 380)
    ]))
    stream.river_width = 118
    stream.flow_speed = 52

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        var point := get_global_mouse_position()
        if stream.contains_point(point):
            stream.splash(point, 1.0, 9.0)
            print(stream.flow_at(point))
```

`set_points()` takes local coordinates. `contains_point()`, `splash()`, and `flow_at()` take global coordinates. The velocity estimate is useful for moving floating objects.

## Scope

Use one continuous open path per node. Tight turns can make the ribbon overlap itself. Reduce the width or soften the bend if that happens. The current follows the curve. Obstacles, flooding, buoyancy, and collisions require separate gameplay logic.

Keep both bundled PNG files in selective exports. All scripts, shaders, and data textures needed at runtime are inside `addons/river_2d`.

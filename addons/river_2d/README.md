# River2D · Godot 4.6 河流插件

用 Path2D 画一条中心线，插件根据曲线弧长和宽度生成三角网格、沿河 UV 和切向流动方向。节点在编辑器和游戏中都能预览。插件自带波纹、焦散与云影数据，无需主工程的河床插画、流场图或 Python。

## 安装与试用

1. 把整个 `addons/river_2d` 文件夹放到项目根目录的 `addons` 下。路径应为 `res://addons/river_2d/plugin.cfg`。等待编辑器完成资源导入。
2. 在「项目 → 项目设置 → 插件」启用 **Creeklight 2D**。新建 **River2D** 节点。也可以给普通 Path2D 挂上 `river_2d.gd`。
3. 选择节点，用原生曲线工具移动顶点和贝塞尔手柄。河水从第一个点流向最后一个点。已有手绘岸线时，把 Bank Width 设为 0。
4. 打开 `addons/river_2d/example.tscn` 后按 F6，可观察两条独立的河流，点击水面测试涟漪。示例场景按 1152 × 648 排布。
5. 从溪光实验室保存的 `.tscn` 可直接复制到装好本插件的项目中。场景仅保存河流节点、曲线和参数，不会包含实验室的草地和按钮。

## 参数

| 检查器字段 | 用途 |
| --- | --- |
| River Width | 本地坐标下的水面总宽度 |
| Width Profile | 可选 Curve，横轴是全长比例，纵轴是宽度倍数，空值表示等宽 |
| Vertex Spacing | 相邻断面的间距。急弯适合缩小间距 |
| Bank Width | 两侧额外生成的砂石边缘宽度，设为 0 即关闭 |
| Flow Speed | 本地像素每秒，负数反向，0 停止纵向平移 |
| Depth、Shallow Color、Deep Color | 视觉水深与两级水色 |
| Opacity、Refraction | 控制水色占比和背景取样偏移，背景应先于水面绘制 |
| Foam、Sparkle、Wave Scale | 白边强度、波光强度、纹理尺度 |
| Animate In Editor、Paused、Show Grid | 编辑器预览、冻结时间、显示沿河网格 |
| Enable Splashes | 是否接收新的扰动。首次点水时按需创建两张高度缓冲 |

## 脚本接入

```gdscript
extends Node2D

const River = preload("res://addons/river_2d/river_2d.gd")
var creek = River.new()

func _ready() -> void:
    add_child(creek)
    creek.set_points(PackedVector2Array([
        Vector2(-70, 185), Vector2(270, 350),
        Vector2(640, 200), Vector2(1250, 440)
    ]))
    creek.river_width = 118
    creek.flow_speed = 52

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.pressed:
        var point := get_global_mouse_position()
        if creek.contains_point(point):
            creek.splash(point, 1.0, 9.0)
            print(creek.flow_at(point))
```

`set_points` 使用节点本地坐标。查询与涟漪接口使用全局坐标。`flow_at` 返回近似水流速度向量，适合驱动落叶、漂浮物。河道外返回零向量。`splash` 支持强度和本地半径参数，返回是否接受本次激励。

## 边界与性能

- 适合一条连续的开放河道。多个节点能并存。过急的折返、强烈自交或河宽超过局部转弯直径可能造成内侧三角形重叠。请减小局部宽度或放缓曲线。
- 曲线确定流向和两侧减速，内部没有针对地形或石头自动求解的绕障流场。交叉河流不会自动合并水量。浮力和碰撞由宿主游戏决定。
- 涟漪在沿河二维网格上传播和反射，最大 1024 × 256，空闲约 3.4 秒后停止更新。流速查询基于中心线，不包含波动。大幅修改路径长度后可重新实例化以匹配新的波纹分辨率。
- 使用屏幕纹理折射已绘制的背景。多个透明水面叠在同一位置时需考虑绘制顺序。使用选择性导出时，把本目录的两张 PNG 也包含到导出资源中。

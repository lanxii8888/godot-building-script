@tool
extends Resource
class_name AncientBuildingSpec

enum Style { INN, SHOP, PAVILION, RESIDENCE, HALL, EURO_CLASSICAL, EURO_DOMED, EURO_GOTHIC }
const FIELDS = [&"building_name",&"style",&"width",&"depth",&"height",&"floors",&"bays",
    &"roof_upturn",&"eave_overhang",&"balcony_depth",&"show_sign",&"show_lanterns",
    &"show_foundation",&"seed_value",&"tile_pitch",&"curvature",&"column_width",&"collision",
    &"roof_form",&"window_shape",&"roof_ratio",&"tower_ratio",&"dome_radius",&"ornament",
    &"window_ratio",&"wall_color",&"roof_color",&"trim_color",&"show_dormers",
    &"show_balustrade",&"show_pediment",&"facade_projection",&"column_style",&"show_chimneys"]

@export var building_name := "青崖客栈"
@export_enum("客栈","商铺","楼阁","民居","厅堂","欧式古典宫馆","欧式穹顶公共建筑","欧式哥特市政建筑") var style := 0
@export_range(5,24,.1) var width := 11.0
@export_range(5,22,.1) var depth := 8.0
@export_range(4.55,80,.05) var height := 8.0
@export_range(1,5) var floors := 2
@export_range(3,9,2) var bays := 5
@export_range(0,1.25,.01) var roof_upturn := .5
@export_range(.25,1.35,.01) var eave_overhang := .92
@export_range(0,1,.01) var balcony_depth := .62
@export var show_sign := true
@export var show_lanterns := true
@export var show_foundation := true
@export_range(0,1000000) var seed_value := 2377
@export_range(.16,.48,.01) var tile_pitch := .236
@export_range(1,2.4,.01) var curvature := 1.63
@export_range(.09,.27,.01) var column_width := .17
@export var collision := true

# European settings are ignored by the original five Chinese building types.
@export_enum("四坡屋顶","孟莎屋顶","双坡屋顶","平屋顶") var roof_form := 1
@export_enum("矩形窗","圆拱窗","尖拱窗") var window_shape := 1
@export_range(.08,.32,.01) var roof_ratio := .18
@export_range(0,.65,.01) var tower_ratio := .0
@export_range(.12,.28,.01) var dome_radius := .20
@export_range(0,2,1) var ornament := 1
@export_range(.30,.68,.01) var window_ratio := .50
@export var wall_color := Color("c7b69a")
@export var roof_color := Color("3d625e")
@export var trim_color := Color("e0d3b9")
@export var show_dormers := true
@export var show_balustrade := true
@export var show_pediment := true
@export_range(0,.8,.01) var facade_projection := .32
@export_enum("壁柱","多立克式简化柱","科林斯式简化柱") var column_style := 2
@export var show_chimneys := true

func is_european() -> bool:
    return style >= Style.EURO_CLASSICAL

func values() -> Dictionary:
    var data := {}
    for key in FIELDS:
        data[key] = get(key)
    return data

func apply(data: Dictionary):
    for key in FIELDS:
        if data.has(key):
            set(key,data[key])
    return self

func normalized():
    var s = duplicate()
    s.width = clampf(width,5,24)
    s.depth = clampf(depth,5,22)
    s.style = clampi(style,0,7)
    s.floors = clampi(floors,1,5)
    s.bays = mini(clampi(bays,3,9)|1, int((s.width-.72)/.85))
    if s.bays % 2 == 0: s.bays -= 1
    s.height = clampf(height,2.8*s.floors+1.75,80 if s.is_european() else 26)
    s.eave_overhang = clampf(eave_overhang,.25,1.35)
    s.roof_upturn = clampf(roof_upturn,0,1.25)
    s.balcony_depth = clampf(balcony_depth,0,1)
    s.tile_pitch = clampf(tile_pitch,.16,.48)
    s.curvature = clampf(curvature,1,2.4)
    s.column_width = clampf(column_width,.09,.27)
    s.seed_value = clampi(seed_value,0,1000000)
    s.roof_form = clampi(roof_form,0,3)
    s.window_shape = clampi(window_shape,0,2)
    s.roof_ratio = clampf(roof_ratio,.08,.32)
    s.tower_ratio = clampf(tower_ratio,0,.65)
    s.dome_radius = clampf(dome_radius,.12,.28)
    s.ornament = clampi(ornament,0,2)
    s.window_ratio = clampf(window_ratio,.30,.68)
    s.facade_projection = clampf(facade_projection,0,.8)
    s.column_style = clampi(column_style,0,2)
    s.wall_color = Color(clampf(wall_color.r,0,1),clampf(wall_color.g,0,1),clampf(wall_color.b,0,1),1)
    s.roof_color = Color(clampf(roof_color.r,0,1),clampf(roof_color.g,0,1),clampf(roof_color.b,0,1),1)
    s.trim_color = Color(clampf(trim_color.r,0,1),clampf(trim_color.g,0,1),clampf(trim_color.b,0,1),1)
    # Reserve enough facade height for a dome or tower, including small five-floor buildings.
    if s.is_european():
        if s.style == Style.EURO_DOMED: s.tower_ratio = maxf(.25,s.tower_ratio)
        var reserve: float = s.tower_ratio if s.tower_ratio > .01 else s.roof_ratio
        s.height = maxf(s.height,(s.floors * 2.5 + .7) / (1.0-reserve))
    s.building_name = building_name.strip_edges().left(30)
    if s.building_name.is_empty(): s.building_name = "新建筑"
    return s
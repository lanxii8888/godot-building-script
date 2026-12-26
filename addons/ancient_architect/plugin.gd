@tool
extends EditorPlugin

const Spec = preload("building_spec.gd")
const Gen = preload("building_generator.gd")
const PRESETS = ["inn","shop","tower","house","hall","euro_classical","euro_domed","euro_gothic"]
const TYPES = ["客栈","商铺","楼阁","民居","厅堂","欧式古典宫馆","欧式穹顶公共建筑","欧式哥特市政建筑"]
const LABELS = ["建筑名称","建筑类型","面宽 (m)","进深 (m)","总高 (m)","层数","开间","飞檐起翘","檐口出挑","回廊深度","招牌","灯笼","台基","材质种子","瓦垄间距","屋面曲率","柱宽","占地碰撞","欧式屋顶","欧式窗型","屋顶高度比例","塔楼高度比例","穹顶半径比例","装饰等级","窗宽比例","墙体颜色","屋顶颜色","线脚颜色","老虎窗","女儿墙栏杆","入口山花","立面出挑","柱式","烟囱"]
const RANGES = {
    "width":[5,24,.1],"depth":[5,22,.1],"height":[4.55,80,.05],"floors":[1,5,1],
    "bays":[3,9,2],"roof_upturn":[0,1.25,.01],"eave_overhang":[.25,1.35,.01],
    "balcony_depth":[0,1,.01],"seed_value":[0,1000000,1],"tile_pitch":[.16,.48,.01],
    "curvature":[1,2.4,.01],"column_width":[.09,.27,.01],
    "roof_ratio":[.08,.32,.01],"tower_ratio":[0,.65,.01],"dome_radius":[.12,.28,.01],
    "ornament":[0,2,1],"window_ratio":[.30,.68,.01],"facade_projection":[0,.8,.01]
}
const OPTIONS = {
    "roof_form":["四坡屋顶","孟莎屋顶","双坡屋顶","平屋顶"],
    "window_shape":["矩形窗","圆拱窗","尖拱窗"],
    "column_style":["壁柱","多立克式简化柱","科林斯式简化柱"]
}
var captions := {}
var dock: ScrollContainer
var panel: VBoxContainer
var fields := {}
var status: Label
var live: CheckBox
var timer: Timer
var dialog: EditorFileDialog
var action := ""
var loading := false
var current: Node3D
var recipe_target: Node3D

func _enter_tree():
    dock = ScrollContainer.new()
    dock.name = "Ancient Architect"
    dock.custom_minimum_size = Vector2(270,250)
    dock.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel = VBoxContainer.new()
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    dock.add_child(panel)
    var title := Label.new()
    title.text = "建筑工坊   /   0.4"
    title.add_theme_font_size_override("font_size",18)
    panel.add_child(title)
    var presets := MenuButton.new()
    presets.text = "载入内置预设 ▾"
    for i in TYPES.size(): presets.get_popup().add_item(TYPES[i],i)
    presets.get_popup().id_pressed.connect(_preset)
    panel.add_child(presets)
    var controls := GridContainer.new()
    controls.columns = 2
    panel.add_child(controls)
    _button(controls,"读取配方",_file.bind("read"))
    _button(controls,"保存配方",_file.bind("write"))
    var grid := GridContainer.new()
    grid.columns = 2
    panel.add_child(grid)
    for i in Spec.FIELDS.size():
        var key: StringName = Spec.FIELDS[i]
        var caption := Label.new()
        caption.text = LABELS[i]
        grid.add_child(caption)
        captions[key] = caption
        var control
        if key == &"building_name":
            control = LineEdit.new()
            control.text_changed.connect(_changed)
        elif key == &"style":
            control = OptionButton.new()
            for t in TYPES: control.add_item(t)
            control.item_selected.connect(_changed)
        elif OPTIONS.has(key):
            control = OptionButton.new()
            for option in OPTIONS[key]: control.add_item(option)
            control.item_selected.connect(_changed)
        elif key in [&"wall_color",&"roof_color",&"trim_color"]:
            control = ColorPickerButton.new()
            control.edit_alpha = false
            control.color_changed.connect(_changed)
        elif RANGES.has(key):
            var limits: Array = RANGES[key]
            control = SpinBox.new()
            control.min_value = limits[0]
            control.max_value = limits[1]
            control.step = limits[2]
            control.value_changed.connect(_changed)
        else:
            control = CheckButton.new()
            control.toggled.connect(_changed)
        control.name = key
        control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        fields[key] = control
        grid.add_child(control)
    live = CheckBox.new()
    live.text = "实时更新选中建筑"
    panel.add_child(live)
    timer = Timer.new()
    timer.one_shot = true
    timer.wait_time = .32
    timer.timeout.connect(_rebuild)
    panel.add_child(timer)
    _button(panel,"生成到当前场景",_generate)
    _button(panel,"更新选中建筑",_rebuild)
    _button(panel,"烘焙独立场景…",_file.bind("bake"))
    status = Label.new()
    status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    panel.add_child(status)
    dialog = EditorFileDialog.new()
    dialog.access = EditorFileDialog.ACCESS_RESOURCES
    dialog.file_selected.connect(_selected_file)
    dock.add_child(dialog)
    add_control_to_dock(DOCK_SLOT_RIGHT_UL,dock)
    EditorInterface.get_selection().selection_changed.connect(_selection)
    _preset(0)
    _selection()

func _button(parent: Control,title: String,fn: Callable):
    var button := Button.new()
    button.text = title
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(fn)
    parent.add_child(button)

func _exit_tree():
    EditorInterface.get_selection().selection_changed.disconnect(_selection)
    remove_control_from_docks(dock)
    dock.queue_free()

func _selection():
    timer.stop()
    var nodes := EditorInterface.get_selection().get_selected_nodes()
    var node: Node = nodes[0] if nodes.size()==1 else null
    while node and not node.has_meta(Gen.META): node = node.get_parent()
    if node == current and is_instance_valid(node): return
    current = node
    if current:
        _fill(current.get_meta(Gen.META))
        status.text = "选中 %s · 可更新或烘焙" % current.name
    else:
        status.text = "选择一个建筑或构件可读取其配方。"

func _fill(data: Dictionary):
    loading = true
    var values: Dictionary = Spec.new().apply(data).normalized().values()
    for key in fields:
        var item = fields[key]
        if item is SpinBox: item.value = values[key]
        elif item is LineEdit: item.text = values[key]
        elif item is OptionButton: item.select(values[key])
        elif item is ColorPickerButton: item.color = values[key]
        else: item.button_pressed = values[key]
    loading = false
    _visibility()

func _preset(id: int):
    _fill(load("res://addons/ancient_architect/presets/"+PRESETS[id]+".tres").values())
    _changed(null)

func _visibility():
    var european: bool = fields[&"style"].selected >= 5
    fields[&"height"].max_value = 80 if european else 26
    for key in fields:
        var is_extra: bool = Spec.FIELDS.find(key) >= 18
        var chinese_only: bool = key in [&"roof_upturn",&"eave_overhang",&"balcony_depth",&"tile_pitch",&"curvature",&"column_width"]
        var show_field: bool = (european if is_extra else not (european and chinese_only))
        fields[key].visible = show_field
        captions[key].visible = show_field

func _changed(_value):
    _visibility()
    if not loading and live.button_pressed and is_instance_valid(current):
        timer.start()

func _read() -> Spec:
    var s := Spec.new()
    for key in fields:
        var item = fields[key]
        if item is SpinBox: s.set(key,item.value)
        elif item is LineEdit: s.set(key,item.text)
        elif item is OptionButton: s.set(key,item.selected)
        elif item is ColorPickerButton: s.set(key,item.color)
        else: s.set(key,item.button_pressed)
    return s.normalized()

func _generate():
    timer.stop()
    var scene := EditorInterface.get_edited_scene_root()
    if not scene is Node3D:
        status.text = "请先打开一个 Node3D 根场景。"
        return
    var house := Gen.generate(_read())
    if not house:
        status.text = "原生库未就绪，请检查安装并重新加载工程。"
        return
    var history := get_undo_redo()
    history.create_action("生成古建筑",UndoRedo.MERGE_DISABLE,scene)
    history.add_do_method(scene,"add_child",house,true)
    history.add_do_method(self,"_own",house,scene)
    history.add_do_reference(house)
    history.add_undo_method(scene,"remove_child",house)
    history.commit_action()
    _select(house)
    status.text = "%s · %d 个网格" % [house.name,house.find_children("*","MeshInstance3D",true,false).size()]

func _select(node: Node):
    var selection := EditorInterface.get_selection()
    selection.clear()
    selection.add_node(node)
    EditorInterface.edit_node(node)
    _selection()

func _own(node: Node,scene: Node):
    node.owner = scene
    for child in node.get_children(): _own(child,scene)

func _rebuild():
    timer.stop()
    var scene := EditorInterface.get_edited_scene_root()
    if not is_instance_valid(current) or current.owner != scene or not current.scene_file_path.is_empty():
        status.text = "请选中当前场景内由工坊生成的建筑。"
        return
    var house := current
    var s := _read()
    if house.get_meta(Gen.META) == s.values(): return
    var fresh := Gen.generate(s)
    if not fresh: return
    Gen.preserve_edits(house,fresh)
    _select(house)
    var history := get_undo_redo()
    history.create_action("更新建筑参数",UndoRedo.MERGE_DISABLE,scene)
    for key in ["Architecture","Structure"]:
        var prior := house.get_node_or_null(key)
        var next := fresh.get_node_or_null(key)
        if prior:
            history.add_do_method(house,"remove_child",prior)
            history.add_undo_reference(prior)
        if next:
            _own(next,null)
            fresh.remove_child(next)
            history.add_do_method(house,"add_child",next)
            history.add_do_method(self,"_own",next,scene)
            history.add_do_reference(next)
            history.add_undo_method(house,"remove_child",next)
        if prior:
            history.add_undo_method(house,"add_child",prior)
            history.add_undo_method(self,"_own",prior,scene)
    history.add_do_method(self,"_update_recipe",house,s.values())
    history.add_undo_method(self,"_update_recipe",house,house.get_meta(Gen.META))
    history.commit_action()
    fresh.free()

func _update_recipe(node: Node,data: Dictionary):
    node.set_meta(Gen.META,data)
    if current == node: _fill(data)

func _file(mode: String):
    action = mode
    recipe_target = current
    if mode=="bake" and not is_instance_valid(current):
        status.text = "请先选中要烘焙的建筑。"
        return
    dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE if mode=="read" else EditorFileDialog.FILE_MODE_SAVE_FILE
    dialog.filters = PackedStringArray(["*.scn ; Godot Scene"] if mode=="bake" else ["*.tres ; Godot Resource"])
    dialog.current_file = "" if mode=="read" else _read().building_name.validate_filename()+(".scn" if mode=="bake" else ".tres")
    dialog.popup_centered_ratio(.65)

func _selected_file(path: String):
    if action=="read":
        var recipe = ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)
        if recipe is Spec:
            _fill(recipe.values())
            _changed(null)
            status.text = "已载入 "+path
        else: status.text = "请选择 AncientBuildingSpec 资源。"
        return
    var err := ERR_INVALID_DATA
    if action=="write": err = ResourceSaver.save(_read(),path)
    elif is_instance_valid(recipe_target): err = Gen.bake(recipe_target,path)
    status.text = "已保存 "+path if err==OK else error_string(err)
    if err==OK: EditorInterface.get_resource_filesystem().update_file(path)

@tool
extends RefCounted
class_name AncientBuildingGenerator

const Spec = preload("building_spec.gd")
const GROUPS = ["Base","Wall","Post","Window","Door","Bracket","Deck","Rail","Roof","Tile","Edge","Ridge","Gable","Sign","Lantern","Awning","Pot","Beam","Finial","Arch","Cornice","Column","Dome","Spire","Dormer","Chimney","Baluster","Pediment","Trim","Glass"]
const META = &"_architect_recipe"
const DEFAULTS = &"_architect_defaults"
static var surfaces := {}

static func _rgb24(color: Color) -> float:
    return float(roundi(color.r * 255.0) << 16 | roundi(color.g * 255.0) << 8 | roundi(color.b * 255.0))

static func _material(kind: int) -> StandardMaterial3D:
    var category := "timber"
    match GROUPS[kind]:
        "Base", "Arch", "Cornice", "Column", "Baluster", "Pediment", "Trim": category = "stone"
        "Wall", "Gable": category = "plaster"
        "Window": category = "paper"
        "Roof", "Tile", "Edge", "Ridge": category = "tile"
        "Lantern": category = "lantern"
        "Pot": category = "ceramic"
        "Finial", "Dome", "Spire": category = "metal"
        "Glass": category = "glass"
    if surfaces.has(category): return surfaces[category]
    var tex := Image.create(64,64,true,Image.FORMAT_RGB8)
    var rng := RandomNumberGenerator.new()
    rng.seed = 2304
    for y in 64:
        for x in 64:
            var tone := rng.randf_range(.96,1.0)
            match category:
                "timber":
                    tone -= .06 * sin(x * 1.4 + sin(y * .14))
                    if x % 23 == 0: tone *= .92
                "stone":
                    tone = rng.randf_range(.89,1.0)
                    if y % 16 == 0 or (x + int(y / 16) * 16) % 32 == 0: tone *= .78
                "plaster":
                    tone = rng.randf_range(.94,1.0)
                "paper", "lantern":
                    if x % 8 == 0 or y % 8 == 0: tone *= .96
                "tile":
                    tone = rng.randf_range(.90,1.0)
                    if y % 16 == 0: tone *= .80
                    if y % 16 == 1: tone = 1.0
                "ceramic", "metal":
                    tone = rng.randf_range(.98,1.0)
            tex.set_pixel(x,y,Color(tone,tone,tone))
    tex.generate_mipmaps()
    var m := StandardMaterial3D.new()
    m.resource_name = "Architect_" + category
    m.vertex_color_use_as_albedo = true
    m.vertex_color_is_srgb = true
    m.albedo_texture = ImageTexture.create_from_image(tex)
    m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
    m.roughness = .30 if category == "glass" else (.48 if category == "metal" else (.64 if category == "ceramic" else .86))
    surfaces[category] = m
    return m

static func generate(recipe: Spec) -> Node3D:
    if not ClassDB.class_exists("AncientNativeGenerator"):
        push_error("Ancient Architect 加载失败，请检查当前平台的原生库并重新导入项目。")
        return null
    var s: Spec = recipe.normalized()
    var data: PackedFloat32Array = ClassDB.class_call_static("AncientNativeGenerator","build",
        s.width,s.depth,s.height,float(s.floors),float(s.bays),s.roof_upturn,s.eave_overhang,
        s.balcony_depth,float(s.style),float(s.show_foundation),float(s.show_lanterns),
        float(s.show_sign),float(s.seed_value),s.tile_pitch,s.curvature,s.column_width,
        float(s.roof_form),float(s.window_shape),s.roof_ratio,s.tower_ratio,s.dome_radius,
        float(s.ornament),s.window_ratio,_rgb24(s.wall_color),
        _rgb24(s.roof_color),_rgb24(s.trim_color),
        float(s.show_dormers),float(s.show_balustrade),float(s.show_pediment),
        s.facade_projection,float(s.column_style),float(s.show_chimneys))
    if data.size() < 40: return null
    var root := Node3D.new()
    root.name = s.building_name.validate_node_name()
    if root.name == &"": root.name = "Building"
    root.set_meta(META,s.values())
    var structure := Node3D.new()
    structure.name = "Architecture"
    root.add_child(structure)
    structure.owner = root
    var cursor := 0
    while cursor < data.size():
        var kind := int(data[cursor])
        var level := int(data[cursor+1])
        var serial := int(data[cursor+2])
        var count := int(data[cursor+3])
        cursor += 4
        var label: String = GROUPS[kind]
        var folder := structure.get_node_or_null(NodePath(label))
        if not folder:
            folder = Node3D.new()
            folder.name = label
            structure.add_child(folder)
            folder.owner = root
        var v := PackedVector3Array()
        var n := PackedVector3Array()
        var uv := PackedVector2Array()
        var colors := PackedColorArray()
        v.resize(count)
        n.resize(count)
        uv.resize(count)
        colors.resize(count)
        var lo := Vector3.INF
        var hi := -Vector3.INF
        for i in count:
            var k := cursor+i*3
            v[i] = Vector3(data[k],data[k+1],data[k+2])
            hi = hi.max(v[i])
            lo = lo.min(v[i])
            k += count*3
            n[i] = Vector3(data[k],data[k+1],data[k+2])
            k = cursor+count*6+i*2
            uv[i] = Vector2(data[k],data[k+1])
            k = cursor+count*8+i*4
            colors[i] = Color(data[k],data[k+1],data[k+2])
        cursor += count*12
        var center := (hi+lo)*.5
        for i in count: v[i] -= center
        var arrays := []
        arrays.resize(Mesh.ARRAY_MAX)
        arrays[Mesh.ARRAY_VERTEX] = v
        arrays[Mesh.ARRAY_NORMAL] = n
        arrays[Mesh.ARRAY_TEX_UV] = uv
        arrays[Mesh.ARRAY_COLOR] = colors
        var mesh := ArrayMesh.new()
        mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
        mesh.surface_set_material(0,_material(kind))
        var node := MeshInstance3D.new()
        node.mesh = mesh
        node.name = "%s_L%d_%03d" % [label,level+1,serial]
        node.position = center
        node.set_meta(&"_original_center",center)
        folder.add_child(node)
        node.owner = root
        if label == "Sign":
            var text := Label3D.new()
            text.name = "Inscription"
            text.text = s.building_name
            text.font_size = 72
            text.pixel_size = minf(.0057,(hi.x-lo.x-.24)/maxi(1,text.text.length())/74)
            text.modulate = Color("ffe098")
            text.outline_size = 4
            text.position.z = (hi.z-lo.z)*.5+.012
            node.add_child(text)
            text.owner = root
    if s.collision:
        var body := StaticBody3D.new()
        body.name = "Structure"
        root.add_child(body)
        body.owner = root
        var hit := CollisionShape3D.new()
        hit.name = "Footprint"
        var box := BoxShape3D.new()
        box.size = Vector3(s.width,s.height,s.depth)
        hit.shape = box
        hit.position.y = s.height/2
        body.add_child(hit)
        hit.owner = root
    for node in root.find_children("*","Node3D",true,false):
        var defaults := {"transform":node.transform,"visible":node.visible}
        if node is GeometryInstance3D:
            for key in [&"material_override",&"cast_shadow",&"layers"]: defaults[key] = node.get(key)
        if node is Label3D:
            for key in [&"text",&"font",&"font_size",&"pixel_size",&"modulate",&"outline_modulate",&"outline_size",&"billboard"]:
                defaults[key] = node.get(key)
        if node is CollisionShape3D:
            defaults[&"disabled"] = node.disabled
            defaults[&"shape_size"] = node.shape.size
            defaults[&"shape_margin"] = node.shape.margin
        node.set_meta(DEFAULTS,defaults)
    return root

## Reapply local edits to matching generated nodes. Fresh geometry keeps its new dimensions.
static func preserve_edits(source: Node3D,target: Node3D):
    for old in source.find_children("*","Node3D",true,false):
        var next = target.get_node_or_null(source.get_path_to(old))
        if not next is Node3D: continue
        if not old.has_meta(DEFAULTS):
            # Buildings saved by 0.2 only stored a pivot on individual meshes.
            if old is MeshInstance3D and old.has_meta(&"_original_center"):
                next.position += old.position - old.get_meta(&"_original_center")
                next.basis = old.basis
                next.visible = old.visible
                next.material_override = old.material_override
            continue
        var defaults: Dictionary = old.get_meta(DEFAULTS)
        var original: Transform3D = defaults["transform"]
        next.position += old.position - original.origin
        next.basis = next.basis * original.basis.inverse() * old.basis
        for key in defaults:
            if key in ["transform",&"shape_size",&"shape_margin"]: continue
            if old.get(key) != defaults[key]: next.set(key,old.get(key))
        if old is CollisionShape3D and next is CollisionShape3D:
            if old.shape is BoxShape3D and next.shape is BoxShape3D:
                if old.shape.size != defaults[&"shape_size"]: next.shape.size = old.shape.size
                if old.shape.margin != defaults[&"shape_margin"]: next.shape.margin = old.shape.margin
            elif old.shape:
                next.shape = old.shape.duplicate(true)
        for child in old.get_children():
            if not child.has_meta(DEFAULTS) and not next.has_node(NodePath(child.name)):
                next.add_child(child.duplicate(),true)

static func bake(source: Node3D,path: String) -> Error:
    if not is_instance_valid(source) or not source.has_meta(META) or not path.ends_with(".scn"):
        return ERR_INVALID_PARAMETER
    var copy := source.duplicate(0)
    copy.transform = Transform3D.IDENTITY
    copy.remove_meta(META)
    for child in copy.find_children("*","",true,false):
        child.owner = copy
        if child.has_meta(&"_original_center"): child.remove_meta(&"_original_center")
        if child.has_meta(DEFAULTS): child.remove_meta(DEFAULTS)
    var packed := PackedScene.new()
    var result := packed.pack(copy)
    if result == OK: result = ResourceSaver.save(packed,path)
    copy.free()
    return result

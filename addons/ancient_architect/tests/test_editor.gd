@tool
extends SceneTree
const Gen = preload("../building_generator.gd")
func _initialize():
    call_deferred("run")

func run():
    for frame in 240:
        await process_frame
        if frame>30 and not EditorInterface.get_resource_filesystem().is_scanning(): break
    var panel := EditorInterface.get_base_control().find_child("Ancient Architect",true,false)
    if not panel:
        push_error("Missing dock")
        quit(1)
        return
    EditorInterface.open_scene_from_path("res://addons/ancient_architect/samples/demo.tscn")
    for frame in 20: await process_frame
    var scene := EditorInterface.get_edited_scene_root()
    var button: Button
    for b in panel.find_children("*","Button",true,false):
        if b.text=="生成到当前场景": button = b
    var plugin = button.pressed.get_connections()[0].callable.get_object()
    button.pressed.emit()
    await process_frame
    var house = plugin.current
    assert(house and house.owner==scene)
    var meshes := house.find_children("*","MeshInstance3D",true,false) as Array
    for m in meshes: assert(m.owner==scene)
    house.position = Vector3(3,1,7)
    var part := NodePath("Architecture/Post/Post_L1_001")
    var moved: Node3D = house.get_node(part)
    moved.position.y += .125
    moved.hide()
    moved.rotation_degrees.y = 12
    moved.scale = Vector3(1.1,.9,1.05)
    var changed_basis := moved.basis
    var material := StandardMaterial3D.new()
    material.albedo_color = Color("9aa4aa")
    moved.material_override = material
    var group: Node3D = house.get_node("Architecture/Window")
    group.position.x = .18
    group.hide()
    var sign := house.find_child("Inscription",true,false) as Label3D
    sign.text = "自定义匾额"
    sign.position.y += .07
    sign.modulate = Color("ffd177")
    var extra := Marker3D.new()
    extra.name = "UserAnchor"
    extra.position = Vector3(.1,.2,.3)
    group.add_child(extra)
    extra.owner = scene
    house.get_node("Structure/Footprint").disabled = true
    plugin.live.button_pressed = true
    plugin.fields["width"].value = 13
    await create_timer(.6).timeout
    assert(house.get_node("Structure/Footprint").shape.size.x==13)
    assert(house.position==Vector3(3,1,7))
    assert(not house.get_node(part).visible)
    assert(is_equal_approx(house.get_node(part).position.y-house.get_node(part).get_meta("_original_center").y,.125))
    assert(house.get_node(part).basis.is_equal_approx(changed_basis))
    assert(house.get_node(part).material_override == material)
    assert(is_equal_approx(house.get_node("Architecture/Window").position.x,.18))
    assert(not house.get_node("Architecture/Window").visible)
    assert(house.get_node("Architecture/Window/UserAnchor").owner == scene)
    assert(house.find_child("Inscription",true,false).text == "自定义匾额")
    assert(house.get_node("Structure/Footprint").disabled)
    var history = plugin.get_undo_redo()
    var stack = history.get_history_undo_redo(history.get_object_history_id(scene))
    assert(stack.undo())
    assert(house.get_node("Structure/Footprint").shape.size.x==11)
    assert(stack.redo())
    assert(house.get_node("Structure/Footprint").shape.size.x==13)
    assert(house.find_child("Inscription",true,false).text == "自定义匾额")
    assert(not house.get_node(part).visible)
    plugin.fields["depth"].value = 9
    await create_timer(.6).timeout
    assert(is_equal_approx(house.get_node(part).position.y-house.get_node(part).get_meta("_original_center").y,.125))
    assert(is_equal_approx(house.get_node("Architecture/Window").position.x,.18))
    assert(house.find_child("Inscription",true,false).modulate == Color("ffd177"))
    assert(house.get_node("Architecture/Window/UserAnchor").position == Vector3(.1,.2,.3))
    assert(house.get_node("Structure/Footprint").shape.size == Vector3(13,8,9))
    var pack := PackedScene.new()
    assert(pack.pack(scene)==OK)
    var saved := pack.instantiate()
    assert(saved.get_node(NodePath(house.name)).get_node(part).visible==false)
    saved.free()
    var baked_path := "user://standalone_baked.scn"
    assert(Gen.bake(house,baked_path)==OK)
    assert(ResourceSaver.save(pack,"user://editable_roundtrip.tscn")==OK)
    var restored = load("user://editable_roundtrip.tscn").instantiate()
    var reloaded = restored.get_node(NodePath(house.name))
    assert(reloaded.has_meta(Gen.META))
    assert(reloaded.get_node(part).has_meta(Gen.DEFAULTS))
    var fresh = Gen.generate(Gen.Spec.new().apply(reloaded.get_meta(Gen.META)))
    Gen.preserve_edits(reloaded,fresh)
    assert(not fresh.get_node(part).visible)
    assert(fresh.find_child("Inscription",true,false).text == "自定义匾额")
    assert(fresh.get_node("Architecture/Window/UserAnchor").position == Vector3(.1,.2,.3))
    restored.free()
    fresh.free()
    plugin.fields["collision"].button_pressed = false
    await create_timer(.6).timeout
    assert(not house.has_node("Structure"))
    assert(stack.undo())
    assert(house.get_node("Structure/Footprint").disabled)
    plugin._preset(6)
    assert(plugin.fields[&"style"].selected==6)
    assert(plugin.fields[&"roof_form"].visible and not plugin.fields[&"roof_upturn"].visible)
    button.pressed.emit()
    await process_frame
    var domed = plugin.current
    assert(domed and domed.has_node("Architecture/Dome"))
    assert(domed.has_node("Architecture/Glass"))
    plugin._preset(7)
    button.pressed.emit()
    await process_frame
    var gothic = plugin.current
    assert(gothic and gothic.has_node("Architecture/Spire"))
    assert(gothic.has_node("Architecture/Arch"))
    print("EDITOR PASS create, live, root/part/group transforms, materials, text, custom children, collision, undo, redo, disk roundtrip, bake, European presets")
    for i in 10: await process_frame
    quit()

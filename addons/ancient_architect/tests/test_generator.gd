extends SceneTree
const Gen = preload("../building_generator.gd")

func _initialize():
    call_deferred("run")

func run():
    assert(ClassDB.class_exists("AncientNativeGenerator"))
    for id in ["inn","shop","tower","house","hall"]:
        var spec = load("res://addons/ancient_architect/presets/"+id+".tres")
        var building := Gen.generate(spec)
        assert(building and building.get_node("Structure/Footprint").shape.size==Vector3(spec.width,spec.height,spec.depth))
        var meshes := building.find_children("*","MeshInstance3D",true,false)
        var bounds := AABB()
        var triangles := 0
        for m in meshes:
            assert(m.owner == building and m.position.is_finite())
            var box: AABB = m.transform*m.get_aabb()
            bounds = bounds.merge(box)
            var a: Array = m.mesh.surface_get_arrays(0)
            var count: int = a[Mesh.ARRAY_VERTEX].size()
            assert(count>0 and count%3==0)
            triangles += int(count/3)
            for field in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV]:
                assert(a[field].size()==count)
            for n in a[Mesh.ARRAY_NORMAL]: assert(n.length_squared()>.98)
        assert(absf(bounds.end.y-spec.height)<.025 and bounds.position.y>=-.002)
        assert(building.has_node("Architecture/Sign")==spec.show_sign)
        assert(building.has_node("Architecture/Lantern")==spec.show_lanterns)
        assert(building.has_node("Architecture/Awning")==(id=="shop"))
        assert(building.has_node("Architecture/Rail")==(spec.floors>1))
        print("NATIVE PASS ",id," parts=",meshes.size()," triangles=",triangles," height=",bounds.end.y)
        if id=="inn":
            assert(Gen.bake(building,"user://standalone.scn")==OK)
            print("AA saved ",ProjectSettings.globalize_path("user://standalone.scn"))
        building.free()
    var custom = Gen.Spec.new()
    custom.width=5
    custom.bays=9
    custom.height=2
    custom.floors=5
    custom.collision=false
    custom.show_foundation=false
    var small := Gen.generate(custom)
    assert(not small.has_node("Structure") and not small.has_node("Architecture/Base"))
    assert(small.has_node("Architecture/Wall/Wall_L5_001"))
    assert(small.get_meta(Gen.META).bays==5)
    small.free()
    print("LIMITS PASS 5 floors, narrow facade, no base or collision")
    quit()
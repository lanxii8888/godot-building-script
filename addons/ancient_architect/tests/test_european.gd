extends SceneTree
const Gen = preload("../building_generator.gd")
var cases := 0

func _initialize():
    call_deferred("run")

func inspect(s, id: String):
    var building = Gen.generate(s)
    assert(building, "generation failed: "+id)
    var normalized = s.normalized()
    var bounds := AABB()
    var triangles := 0
    var meshes = building.find_children("*","MeshInstance3D",true,false)
    assert(meshes.size()>50)
    for m in meshes:
        assert(m.owner==building)
        var box: AABB = m.transform*m.get_aabb()
        bounds = bounds.merge(box)
        var arrays: Array = m.mesh.surface_get_arrays(0)
        var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
        assert(vertices.size()>0 and vertices.size()%3==0)
        for vertex in vertices: assert(vertex.is_finite())
        for key in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_COLOR]:
            assert(arrays[key].size()==vertices.size())
        for normal in arrays[Mesh.ARRAY_NORMAL]:
            assert(normal.is_finite() and normal.length_squared()>.98, "bad normal: "+id+" / "+m.name)
        triangles += vertices.size()/3
    if bounds.position.y < -.002:
        for mesh in meshes:
            var mesh_box: AABB = mesh.transform*mesh.get_aabb()
            if mesh_box.position.y < -.002: print("BELOW PART ",id," ",mesh.name," ",mesh_box.position," ",mesh_box.end)
        push_error("below ground: "+id+" "+str(bounds.position.y))
        building.free()
        return null
    assert(bounds.end.y<=normalized.height+.025,"too tall: "+id+" "+str(bounds.end.y)+" expected "+str(normalized.height))
    assert(bounds.end.y>=normalized.height-.17,"too short: "+id+" "+str(bounds.end.y))
    if normalized.roof_form != 3:
        var roof_meshes = building.get_node("Architecture/Roof").get_children()
        assert(roof_meshes.size()==(2 if normalized.roof_form==2 else 4),"missing roof planes: "+id)
        var peak_y := -INF
        var eave_y := INF
        for roof in roof_meshes:
            var roof_bounds: AABB = roof.transform * roof.get_aabb()
            peak_y = maxf(peak_y,roof_bounds.end.y)
            eave_y = minf(eave_y,roof_bounds.position.y)
            for normal in roof.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
                assert(normal.y>.001,"roof faces inward: "+id)
        assert(peak_y-eave_y>.09,"roof is flat: "+id+" rise="+str(peak_y-eave_y))
        var top_roof := AABB()
        var peak_points := PackedVector3Array()
        for roof in roof_meshes:
            for vertex in roof.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
                var point: Vector3 = roof.transform * vertex
                if point.y >= peak_y-.001: peak_points.append(point)
        assert(not peak_points.is_empty(),"missing roof peak: "+id)
        top_roof=AABB(peak_points[0],Vector3.ZERO)
        for point in peak_points: top_roof=top_roof.expand(point)
        for ridge in building.get_node("Architecture/Ridge").get_children():
            var ridge_bounds: AABB = ridge.transform * ridge.get_aabb()
            var tolerance: float=.09 if normalized.roof_form==2 else .02
            assert(ridge_bounds.position.x>=top_roof.position.x-tolerance,"ridge overhang: "+id+" "+str(ridge_bounds.position)+" peak="+str(top_roof))
            assert(ridge_bounds.end.x<=top_roof.end.x+tolerance,"ridge overhang: "+id+" "+str(ridge_bounds.end)+" peak="+str(top_roof))
            assert(ridge_bounds.position.z>=top_roof.position.z-.08,"ridge depth overhang: "+id)
            assert(ridge_bounds.end.z<=top_roof.end.z+.08,"ridge depth overhang: "+id)
    if normalized.roof_form == 2:
        var gables = building.get_node("Architecture/Gable").get_children()
        assert(gables.size()==2,"missing gable end: "+id)
        for gable in gables:
            var gable_bounds: AABB = gable.transform * gable.get_aabb()
            assert(gable_bounds.size.z < .001,"gable crosses the roof: "+id)
            assert(is_equal_approx(absf(gable_bounds.position.z),(normalized.depth-.73)/2),"gable faces the wrong elevation: "+id)
            assert(gable_bounds.position.z>0 or gable_bounds.end.z<0,"front/rear gable crosses the center: "+id)
            var expected_normal: float=signf(gable_bounds.position.z)
            for normal in gable.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
                assert(normal.z*expected_normal>.99,"gable faces inward: "+id)
    assert(building.has_node("Architecture/Arch"))
    assert(building.has_node("Architecture/Glass"))
    assert(building.has_node("Architecture/Cornice"))
    assert(building.has_node("Architecture/Sign")==s.show_sign)
    assert(building.has_node("Architecture/Lantern")==s.show_lanterns)
    assert(building.has_node("Architecture/Baluster")==s.show_balustrade)
    if normalized.tower_ratio>.01:
        assert(building.has_node("Architecture/Spire") if s.style==7 else building.has_node("Architecture/Dome"))
    cases += 1
    print("EURO PASS ",id," parts=",meshes.size()," triangles=",triangles," height=",bounds.end.y)
    return building

func run():
    for id in ["euro_classical","euro_domed","euro_gothic"]:
        var s = load("res://addons/ancient_architect/presets/"+id+".tres")
        var building = inspect(s,id)
        assert(Gen.bake(building,"user://"+id+"_baked.scn")==OK)
        # Stable paths must retain user edits after a dimension change.
        var path := NodePath("Architecture/Window/Window_L1_001")
        var window = building.get_node(path)
        window.position.x += .13
        window.rotation_degrees.z = 4
        window.visible = false
        var mat := StandardMaterial3D.new()
        mat.albedo_color = Color("903060")
        window.material_override = mat
        var new_spec = s.duplicate()
        new_spec.width += .7
        var updated = Gen.generate(new_spec)
        Gen.preserve_edits(building,updated)
        var next = updated.get_node(path)
        assert(not next.visible and next.material_override==mat)
        assert(is_equal_approx(next.position.x-next.get_meta(Gen.DEFAULTS).transform.origin.x,.13))
        assert(is_equal_approx(next.rotation_degrees.z,4))
        updated.free()
        building.free()
    for form in 4:
        for shape in 3:
            var s = load("res://addons/ancient_architect/presets/euro_classical.tres").duplicate()
            s.roof_form=form
            s.window_shape=shape
            s.show_balustrade=false
            s.show_dormers=false
            s.show_chimneys=false
            var b = inspect(s,"roof%d_window%d"%[form,shape])
            b.free()
    for style in [5,6,7]:
        for floors in [1,5]:
            var s = Gen.Spec.new()
            s.style=style
            s.width=5
            s.depth=5
            s.height=4.55
            s.floors=floors
            s.bays=9
            s.tower_ratio=.65 if style!=5 else 0
            s.roof_ratio=.08
            s.show_foundation=false
            s.collision=false
            s.ornament=0
            s.show_pediment=false
            var b = inspect(s,"boundary_style%d_floors%d"%[style,floors])
            if not b: quit(1); return
            assert(not b.has_node("Structure") and not b.has_node("Architecture/Base"))
            b.free()
    for style in [5,7]:
        for tower in [.02,.10]:
            var s = Gen.Spec.new()
            s.style=style
            s.width=8
            s.depth=6
            s.height=10
            s.roof_form=2
            s.tower_ratio=tower
            var b = inspect(s,"small_tower_style%d_ratio%.2f"%[style,tower])
            if not b: quit(1); return
            b.free()
    for form in 4:
        var s = Gen.Spec.new()
        s.style=5
        s.width=5
        s.depth=5
        s.height=4.55
        s.floors=1
        s.roof_ratio=.08
        s.roof_form=form
        var b = inspect(s,"shallow_roof%d_with_chimneys"%form)
        if not b: quit(1); return
        b.free()
    print("EURO SUITE PASS ",cases," cases, geometry, bounds, roof ridges, front-facing gables, edit preservation, bake")
    quit()

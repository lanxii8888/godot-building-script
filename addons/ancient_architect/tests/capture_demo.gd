extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var scene = load("res://addons/ancient_architect/samples/demo.tscn").instantiate()
    root.add_child(scene)
    var dir := "res://addons/ancient_architect/screenshots/"
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
    for i in scene.PRESETS.size():
        scene.angle = .12 if scene.PRESETS[i] == "euro_gothic" else .39
        scene.show_preset(i)
        if not scene.building:
            quit(1)
            return
        for frame in 6: await RenderingServer.frame_post_draw
        var img := root.get_texture().get_image()
        var path: String = dir + ("first-render" if i==0 else scene.PRESETS[i]) + ".png"
        if img.save_png(path) != OK:
            quit(1)
            return
        print("CAPTURE ",path)
    quit()

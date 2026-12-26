extends Node3D

const Generator = preload("../building_generator.gd")
const PRESETS = ["inn","shop","tower","house","hall","euro_classical","euro_domed","euro_gothic"]
var current := 0
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var building: Node3D
var angle := .39

func _ready():
    add_child(camera)
    camera.current = true
    camera.fov = 25
    sun.rotation_degrees = Vector3(-46,-36,0)
    sun.light_color = Color("fff0da")
    sun.light_energy = .96
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 65
    add_child(sun)
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("c6d4ce")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("dfebff")
    env.ambient_light_energy = .65
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    env.tonemap_exposure = .92
    camera.environment = env
    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(600,600)
    ground.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color("819593")
    ground.material_override = mat
    ground.position.y = -.015
    add_child(ground)
    show_preset(0)

func show_preset(index: int):
    if building: building.free()
    current = posmod(index,PRESETS.size())
    var spec = load("res://addons/ancient_architect/presets/"+PRESETS[current]+".tres")
    building = Generator.generate(spec)
    if not building: return
    add_child(building)
    frame()

func frame():
    var s: Dictionary = building.get_meta(Generator.META)
    var target: Vector3 = Vector3.UP * s.height * .46
    var distance := maxf(s.height*3.24+s.depth*.34, (s.width+3.)*1.82)
    camera.position = target + Vector3(sin(angle),.33,cos(angle)).normalized()*distance
    camera.look_at(target)

func _unhandled_input(event):
    if event is InputEventKey and event.pressed:
        match event.keycode:
            KEY_RIGHT,KEY_SPACE: show_preset(current+1)
            KEY_LEFT: show_preset(current-1)
            KEY_A: angle -= .15
            KEY_D: angle += .15
        frame()
    if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
        angle += event.relative.x*.009
        frame()

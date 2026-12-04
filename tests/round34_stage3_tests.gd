class_name Round34Stage3Tests
extends RefCounted
## Round 34, stage 3: the title screen's world of surfing slimes that runs only while it is seen, the logo
## in the icon's colours, and the Nye Studios boot splash.

var t: TestRunner
var player: Player


func _init(runner: TestRunner) -> void:
	t = runner
	player = t.player


func run() -> void:
	await _test_title_world()
	_test_sliders()
	_test_logo()
	_test_splash()


## The world behind the title runs in a viewport of its own while the title shows, and stops when it hides.
func _test_title_world() -> void:
	var start: StartMenu = player.get_parent().get_node("StartMenu") as StartMenu
	var was_open: bool = start.visible
	start.open()
	await t.step(2)
	var viewport: SubViewport = start._world.get_child(0) as SubViewport
	var world: TitleWorld = viewport.get_child(0) as TitleWorld
	var slider: TitleSlider = world.get_node("Sphere") as TitleSlider
	var at: Vector3 = slider.global_position
	await t.step(10)
	t.check("the title shows slimes surfing in a world of their own, and the map's picture is not drawn meanwhile",
		viewport.own_world_3d and world != null and slider.global_position.distance_to(at) > 0.5
		and start.get_viewport().disable_3d, [viewport.own_world_3d, slider.global_position.distance_to(at)])
	start.visible = false
	await t.step(2)
	at = slider.global_position
	await t.step(10)
	t.check("hidden, it stands still and the map is drawn again", slider.global_position == at
		and not start.get_viewport().disable_3d, [slider.global_position.distance_to(at), start.get_viewport().disable_3d])
	start.visible = was_open


## A slime's way round the ramps never jumps, it rides on each ramp's face, upright to it, and squashes
## when it lands.
func _test_sliders() -> void:
	var world: TitleWorld = (load("res://scenes/ui/title_world.tscn") as PackedScene).instantiate() as TitleWorld
	world.process_mode = Node.PROCESS_MODE_DISABLED
	player.get_parent().add_child(world)
	var slider: TitleSlider = world.get_node("Cone") as TitleSlider
	var step: float = 0.02
	var last: Vector3 = slider.global_position
	var largest: float = 0.0
	var off_face: float = 0.0
	var ridden: Dictionary[int, bool] = {}
	var tilted: float = 1.0
	var squashed: bool = false
	for i: int in ceili(slider._loop / step) + 1:
		slider._follow(step)
		largest = maxf(largest, slider.global_position.distance_to(last))
		last = slider.global_position
		if slider._flight < 0.0:
			var ramp: MeshInstance3D = _ramp_under(slider)
			ridden[ramp.get_index()] = true
			var face: Plane = Plane(slider._normal(ramp), slider._on_face(ramp, 0.5, 0.5))
			off_face = maxf(off_face, absf(face.distance_to(slider.global_position)))
			slider._show_pose()
			tilted = minf(tilted, slider._pose.basis.y.normalized().dot(slider._normal(ramp)))
			squashed = squashed or slider._pose.basis.y.length() < 0.8
	t.check("a surfing slime's way round all six ramps never jumps, even where the loop begins again",
		ridden.size() == 6 and largest < slider.speed * step * 3.0, [ridden.size(), largest])
	t.check("on a ramp it rides on the face, upright to it, and squashes as it lands", off_face < 0.01
		and tilted > 0.99 and squashed, [off_face, tilted, squashed])
	world.free()


func _ramp_under(slider: TitleSlider) -> MeshInstance3D:
	var nearest: MeshInstance3D = null
	for ramp: MeshInstance3D in slider._ramps:
		if nearest == null or ramp.global_position.distance_to(slider.global_position) < nearest.global_position.distance_to(slider.global_position):
			nearest = ramp
	return nearest


func _test_logo() -> void:
	var logo: TitleLogo = TitleLogo.new()
	var found: Dictionary[Color, bool] = {}
	for letter: String in TitleLogo.LETTERS:
		var rows: PackedStringArray = letter.split("|")
		for y: int in range(-1, TitleLogo.ROWS + 1):
			for x: int in range(-1, rows[0].length() + 1):
				found[logo._color_of(rows, x, y, rows[1].find("#"))] = true
	var colors: Array[Color] = [TitleLogo.OUTLINE, TitleLogo.BODY, TitleLogo.SHADE, TitleLogo.LIGHT, TitleLogo.SHINE]
	t.check("the logo is drawn in the icon's five colours", colors.all(func(shade: Color) -> bool: return found.has(shade)), found.keys())
	t.check("six letters of seven rows, 41 pixels wide with outlines", TitleLogo.LETTERS.size() == 6
		and logo.logo_size().x == 41.0 * logo.pixel, logo.logo_size())
	logo.free()


func _test_splash() -> void:
	var path: String = ProjectSettings.get_setting("application/boot_splash/image")
	var image: Image = Image.new()
	if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
		image = null
	var around: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	t.check("the boot splash is Nye Studios' logo, on its own green to the edges of any screen", image != null
		and image.get_pixel(5, 5).is_equal_approx(Color(around.r, around.g, around.b, 1.0)), [path, around])

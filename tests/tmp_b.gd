extends TestRunner


func _run_all() -> void:
	await Round13Tests.new(self).run()

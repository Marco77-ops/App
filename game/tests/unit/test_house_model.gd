extends GutTest
## Unit-Tests für die Modelle aus Klötzen (P5-01): Das Haus muss mit jedem Brett sichtbar wachsen, und jede Holzart hat
## ihr eigenes Möbelstück.


func test_every_board_and_every_furniture_shows() -> void:
	var before := HouseModel.pieces(0, 0)
	assert_eq(before, 0, "Vor dem ersten Brett ist der Hof leer")
	for boards in range(1, HouseSim.total("boards") + 1):
		var now := HouseModel.pieces(boards, 0)
		assert_gt(now, before, "Brett %d ist zu sehen" % boards)
		before = now
	for furniture in range(1, HouseSim.total("furniture") + 1):
		var now := HouseModel.pieces(HouseSim.total("boards"), furniture)
		assert_gt(now, before, "Möbelstück %d ändert das Haus" % furniture)
		before = now


func test_the_model_shows_what_is_built() -> void:
	var house := HouseModel.new()
	add_child_autofree(house)
	house.show_progress(20, 0)
	assert_eq(house.blocks.multimesh.visible_instance_count, HouseModel.pieces(20, 0))
	house.show_progress(60, 4)
	assert_eq(house.blocks.multimesh.visible_instance_count, house.blocks.multimesh.instance_count)


func test_two_houses_grow_on_their_own() -> void:
	var one := HouseModel.new()
	var other := HouseModel.new()
	add_child_autofree(one)
	add_child_autofree(other)
	one.show_progress(5, 0)
	other.show_progress(60, 4)
	assert_eq(one.blocks.multimesh.visible_instance_count, HouseModel.pieces(5, 0))


func test_every_wood_has_its_own_furniture() -> void:
	var seen: Array[MultiMesh] = []
	for kind: String in Balance.TREE_KINDS:
		var mesh := FurnitureModel.mesh(kind)
		assert_gt(mesh.instance_count, 3)
		assert_false(seen.has(mesh))
		assert_same(FurnitureModel.mesh(kind), mesh, "Wird nur einmal gebaut")
		seen.append(mesh)


func test_a_beam_reaches_from_one_end_to_the_other() -> void:
	var blocks := Blocks.new()
	blocks.beam(Vector3(1.0, 0.0, 0.0), Vector3(1.0, 4.0, 0.0), 0.2, Color.RED)
	var beam := blocks.place(0)
	assert_almost_eq(beam * Vector3(0.0, 0.0, -0.5), Vector3(1.0, 4.0, 0.0), Vector3.ONE * 0.01)
	assert_almost_eq(beam * Vector3(0.0, 0.0, 0.5), Vector3(1.0, 0.0, 0.0), Vector3.ONE * 0.01)

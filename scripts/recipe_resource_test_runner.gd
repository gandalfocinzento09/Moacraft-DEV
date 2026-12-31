## Valida os campos serializados das receitas, além de carregar os arquivos.
## Execute: godot --headless --path . -s res://scripts/recipe_resource_test_runner.gd
extends SceneTree

const RecipeScript = preload("res://scripts/crafting_recipe.gd")

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var cases := [
		{"path": "res://resources/recipes/recipe_stone_brick.tres", "id": "stone_brick", "inputs": {"stone": 4}, "outputs": {"stone_brick": 1}},
		{"path": "res://resources/recipes/recipe_stone_paver.tres", "id": "stone_paver", "inputs": {"stone": 1, "wood": 1}, "outputs": {"stone_paver": 1}},
		{"path": "res://resources/recipes/recipe_wood_block.tres", "id": "wood_block", "inputs": {"wood": 4}, "outputs": {"wood_block": 1}},
	]
	for path in OS.get_cmdline_user_args():
		cases.append({"path": path, "id": "", "inputs": {}, "outputs": {}})
	var failed := 0
	for test_case in cases:
		var recipe = load(test_case.path)
		if recipe == null or recipe.get_script() != RecipeScript:
			failed += 1
			print("FALHA: receita não carregou com CraftingRecipe: " + test_case.path)
		elif not test_case.id.is_empty() and (recipe.id != test_case.id or recipe.inputs != test_case.inputs or recipe.outputs != test_case.outputs):
			failed += 1
			print("FALHA: dados da receita divergentes: " + test_case.path + " -> " + str(recipe.id))
		else:
			print("PASS: " + test_case.path)
	print("RESULTADO: " + str(cases.size() - failed) + "/" + str(cases.size()) + " receitas válidas.")
	quit(0 if failed == 0 else 1)

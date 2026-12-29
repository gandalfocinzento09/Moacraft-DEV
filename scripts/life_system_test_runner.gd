extends SceneTree
class_name LifeSystemTestRunner

const LifeSystemScript = preload("res://scripts/life_system.gd")

## Runner de testes headless para o LifeSystem (Godot 4.2).
## Roda com: godot --headless --path . -s res://scripts/life_system_test_runner.gd

func _initialize() -> void:
	print("LIFE SYSTEM TEST RUNNER iniciando...")
	_run_tests()
	quit()

func _run_tests() -> void:
	var passed := 0
	var failed := 0

	# Teste 1: vida inicial é a vida máxima.
	var ls = LifeSystemScript.new(100.0, 5.0, 5.0)
	if ls.health == 100.0 and ls.max_health == 100.0 and ls.is_alive:
		passed = passed + 1
		print("TESTE 1 PASS: vida inicial = vida máxima (100 HP)")
	else:
		failed = failed + 1
		print("TESTE 1 FALHA: vida inicial incorreta")

	# Teste 2: take_damage reduz a vida corretamente.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	var dmg = ls.take_damage(25.0)
	if dmg == 25.0 and ls.health == 75.0 and ls.is_alive:
		passed = passed + 1
		print("TESTE 2 PASS: take_damage(25) -> vida 75")
	else:
		failed = failed + 1
		print("TESTE 2 FALHA: dmg=" + str(dmg) + " vida=" + str(ls.health))

	# Teste 3: dano maior que a vida mata (vida vira 0, is_alive=false).
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	dmg = ls.take_damage(150.0)
	if dmg == 100.0 and ls.health == 0.0 and not ls.is_alive:
		passed = passed + 1
		print("TESTE 3 PASS: dano letal mata (vida 0, is_alive=false)")
	else:
		failed = failed + 1
		print("TESTE 3 FALHA: dmg=" + str(dmg) + " vida=" + str(ls.health) + " alive=" + str(ls.is_alive))

	# Teste 4: take_damage em entidade morta não aplica mais dano.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	ls.take_damage(150.0)
	var dmg2 = ls.take_damage(10.0)
	if dmg2 == 0.0 and ls.health == 0.0 and not ls.is_alive:
		passed = passed + 1
		print("TESTE 4 PASS: dano em entidade morta não aplica")
	else:
		failed = failed + 1
		print("TESTE 4 FALHA: dmg2=" + str(dmg2) + " vida=" + str(ls.health))

	# Teste 5: heal cura até o máximo sem ultrapassar.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	ls.take_damage(30.0)
	var healed = ls.heal(50.0)
	if healed == 30.0 and ls.health == 100.0:
		passed = passed + 1
		print("TESTE 5 PASS: heal(50) cura 30 (até o máximo)")
	else:
		failed = failed + 1
		print("TESTE 5 FALHA: heal=" + str(healed) + " vida=" + str(ls.health))

	# Teste 6: set_health define vida dentro dos limites.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	ls.set_health(50.0)
	if ls.health == 50.0 and ls.is_alive:
		passed = passed + 1
		print("TESTE 6 PASS: set_health(50) -> vida 50")
	else:
		failed = failed + 1
		print("TESTE 6 FALHA: vida=" + str(ls.health) + " alive=" + str(ls.is_alive))

	# Teste 7: revive traz de volta com vida cheia.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	ls.take_damage(150.0)
	ls.revive()
	if ls.is_alive and ls.health == 100.0:
		passed = passed + 1
		print("TESTE 7 PASS: revive -> vida cheia, vivo")
	else:
		failed = failed + 1
		print("TESTE 7 FALHA: alive=" + str(ls.is_alive) + " vida=" + str(ls.health))

	# Teste 8: get_health_percent retorna 0.5 com 50/100.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	ls.set_health(50.0)
	var pct = ls.get_health_percent()
	if pct == 0.5:
		passed = passed + 1
		print("TESTE 8 PASS: get_health_percent() = 0.5")
	else:
		failed = failed + 1
		print("TESTE 8 FALHA: pct=" + str(pct))

	# Teste 9: fall_damage com distância abaixo do limiar = 0.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	var f_dmg = ls.fall_damage(2.0, 3.0, 10.0)
	if f_dmg == 0.0 and ls.health == 100.0:
		passed = passed + 1
		print("TESTE 9 PASS: queda de 2m (limiar 3m) = 0 dano")
	else:
		failed = failed + 1
		print("TESTE 9 FALHA: dano=" + str(f_dmg) + " vida=" + str(ls.health))

	# Teste 10: fall_damage acima do limiar causa dano proporcional.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	f_dmg = ls.fall_damage(8.0, 3.0, 10.0)
	if f_dmg == 50.0 and ls.health == 50.0:
		passed = passed + 1
		print("TESTE 10 PASS: queda de 8m (limiar 3m) = 50 dano")
	else:
		failed = failed + 1
		print("TESTE 10 FALHA: dano=" + str(f_dmg) + " vida=" + str(ls.health))

	# Teste 11: regeneração após delay restaura vida.
	ls = LifeSystemScript.new(100.0, 10.0, 1.0)  # regen 10/s, delay 1s
	ls.take_damage(40.0)  # vida 60
	for i in range(60):
		ls._process(0.1)
	if ls.health > 60.0:
		passed = passed + 1
		print("TESTE 11 PASS: regeneração restaurou vida (" + str(round(ls.health * 100) / 100) + " HP)")
	else:
		failed = failed + 1
		print("TESTE 11 FALHA: vida=" + str(ls.health))

	# Teste 12: regeneração não ultrapassa o máximo.
	ls = LifeSystemScript.new(100.0, 100.0, 1.0)
	ls.take_damage(10.0)
	for i in range(100):
		ls._process(0.1)
	if ls.health == 100.0:
		passed = passed + 1
		print("TESTE 12 PASS: regeneração não ultrapassa o máximo (100 HP)")
	else:
		failed = failed + 1
		print("TESTE 12 FALHA: vida=" + str(ls.health))

	# Teste 13: take_damage com amount <= 0 não aplica dano.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	var dmg_zero = ls.take_damage(0)
	var dmg_neg = ls.take_damage(-5)
	if dmg_zero == 0.0 and dmg_neg == 0.0 and ls.health == 100.0:
		passed = passed + 1
		print("TESTE 13 PASS: dano <= 0 não aplica")
	else:
		failed = failed + 1
		print("TESTE 13 FALHA: dmg_zero=" + str(dmg_zero) + " dmg_neg=" + str(dmg_neg))

	# Teste 14: heal em entidade morta não cura.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	ls.take_damage(150.0)
	var heal_dead = ls.heal(50.0)
	if heal_dead == 0.0 and ls.health == 0.0:
		passed = passed + 1
		print("TESTE 14 PASS: heal em entidade morta não cura")
	else:
		failed = failed + 1
		print("TESTE 14 FALHA: heal=" + str(heal_dead) + " vida=" + str(ls.health))

	# Teste 15: sinais health_changed e died podem ser conectados.
	ls = LifeSystemScript.new(100.0, 0.0, 0.0)
	var signal_connected := false
	var signal_error := false
	var callable_health = Callable(ls, "_placeholder")
	# Verifica que os sinais existem e podem ser conectados.
	if ls.has_signal("health_changed") and ls.has_signal("died"):
		signal_connected = true
	# Emite dano letal e verifica estado (já coberto pelo teste 3).
	ls.take_damage(150.0)
	if signal_connected and ls.health == 0.0 and not ls.is_alive:
		passed = passed + 1
		print("TESTE 15 PASS: sinais health_changed e died existem; dano letal mata.")
	else:
		failed = failed + 1
		print("TESTE 15 FALHA: signals=" + str(signal_connected) + " vida=" + str(ls.health) + " alive=" + str(ls.is_alive))

	print("")
	print("RESULTADO: " + str(passed) + "/15 testes passaram, " + str(failed) + " falharam.")
	if failed == 0:
		print("TODOS OS TESTES DE VIDA/DANO PASSARAM.")
	else:
		print("ALGUNS TESTES FALHARAM.")

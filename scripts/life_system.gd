extends Node
class_name LifeSystem

## Sinal emitido quando a vida muda (vida_atual, vida_maxima).
signal health_changed(health_current, health_max)
## Sinal emitido quando o entidade morre.
signal died()

## Vida máxima da entidade.
var max_health: float = 100.0
## Vida atual da entidade.
var health: float = 100.0
## Se a entidade está viva.
var is_alive: bool = true
## Taxa de regeneração por segundo (0 = sem regeneração).
var regen_rate: float = 5.0
## Delay em segundos após receber dano antes de começar a regenerar.
var regen_delay: float = 5.0
## Tempo desde o último dano recebido.
var time_since_damage: float = 0.0

func _init(p_max_health: float = 100.0, p_regen_rate: float = 5.0, p_regen_delay: float = 5.0) -> void:
	max_health = p_max_health
	health = p_max_health
	regen_rate = p_regen_rate
	regen_delay = p_regen_delay
	is_alive = true
	time_since_damage = 0.0

## Processa a regeneração de vida (chamar a cada frame).
func _process(delta: float) -> void:
	if not is_alive:
		return
	time_since_damage += delta
	if health < max_health and time_since_damage >= regen_delay:
		var regen_amount = regen_rate * delta
		heal(regen_amount)

## Aplica dano à entidade. Retorna o dano efetivamente aplicado.
func take_damage(amount: float) -> float:
	if not is_alive or amount <= 0:
		return 0.0
	var actual_damage = min(amount, health)
	health = health - actual_damage
	time_since_damage = 0.0
	health_changed.emit(health, max_health)
	if health <= 0:
		health = 0.0
		is_alive = false
		died.emit()
	return actual_damage

## Cura a entidade. Retorna a cura efetivamente aplicada.
func heal(amount: float) -> float:
	if not is_alive or amount <= 0:
		return 0.0
	var missing = max_health - health
	var actual_heal = min(amount, missing)
	health = health + actual_heal
	health_changed.emit(health, max_health)
	return actual_heal

## Define a vida diretamente (mantida dentro de 0..max_health).
func set_health(value: float) -> void:
	if not is_alive and value > 0:
		return  # não revive aqui; use revive()
	health = clampf(value, 0.0, max_health)
	if health <= 0:
		health = 0.0
		is_alive = false
		died.emit()
	else:
		is_alive = true
	health_changed.emit(health, max_health)

## Revive a entidade com vida cheia.
func revive() -> void:
	if is_alive:
		return
	health = max_health
	is_alive = true
	time_since_damage = 0.0
	health_changed.emit(health, max_health)

## Retorna a porcentagem de vida (0.0 a 1.0).
func get_health_percent() -> float:
	if max_health <= 0:
		return 0.0
	return clampf(health / max_health, 0.0, 1.0)

## Aplica dano por queda baseado na distância caindo (em metros).
## Modelo simples: dano = (distancia - limiar) * fator.
func fall_damage(distance: float, threshold: float = 3.0, factor: float = 10.0) -> float:
	if distance <= threshold:
		return 0.0
	var damage = (distance - threshold) * factor
	return take_damage(damage)

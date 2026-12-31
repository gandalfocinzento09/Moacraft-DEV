extends Resource
class_name BiomeData

## Dados de um bioma do MOACRAFT com identidade própria.
## Cada bioma define cor da grama, cor da terra, umidade, temperatura
## e uma função de altura para geração procedural de terreno.

@export var type_id: String = ""
@export var name: String = "bioma"
@export var grass_color: Color = Color(0.28, 0.62, 0.22)
@export var dirt_color: Color = Color(0.38, 0.25, 0.14)
@export var stone_color: Color = Color(0.42, 0.44, 0.47)
@export var humidity: float = 0.5  # 0.0 (árido) a 1.0 (úmido)
@export var temperature: float = 0.5  # 0.0 (frio) a 1.0 (quente)
@export var sea_level: int = 0

## Altura base do terreno neste bioma (em blocos).
@export var base_height: int = 0
## Amplitude da variação de altura (0 = plano, maior = mais acidentado).
@export var height_amplitude: float = 2.0
## Frequência da ondulação do terreno (maior = mais ondulado).
@export var height_frequency: float = 0.3

func _init(
    p_type_id: String = "",
    p_name: String = "",
    p_grass_color: Color = Color(0.28, 0.62, 0.22),
    p_dirt_color: Color = Color(0.38, 0.25, 0.14),
    p_stone_color: Color = Color(0.42, 0.44, 0.47),
    p_humidity: float = 0.5,
    p_temperature: float = 0.5,
    p_sea_level: int = 0,
    p_base_height: int = 0,
    p_height_amplitude: float = 2.0,
    p_height_frequency: float = 0.3,
) -> void:
	type_id = p_type_id
	name = p_name
	grass_color = p_grass_color
	dirt_color = p_dirt_color
	stone_color = p_stone_color
	humidity = p_humidity
	temperature = p_temperature
	sea_level = p_sea_level
	base_height = p_base_height
	height_amplitude = p_height_amplitude
	height_frequency = p_height_frequency

## Calcula a altura do terreno (em blocos) para a coordenada (x, z).
## Usa senos/cossenos combinados para gerar ondulações sem biblioteca de ruído.
func height_at(x: float, z: float) -> int:
	var h: float = base_height
	h += sin(x * height_frequency) * height_amplitude * 0.5
	h += cos(z * height_frequency) * height_amplitude * 0.5
	h += sin((x + z) * height_frequency * 0.5) * height_amplitude * 0.3
	return roundi(clampf(h, 0, 12))

## Retorna uma cópia dos dados para evitar mutação acidental do registro.
func copy():
	var c = new()
	c.type_id = type_id
	c.name = name
	c.grass_color = grass_color
	c.dirt_color = dirt_color
	c.stone_color = stone_color
	c.humidity = humidity
	c.temperature = temperature
	c.sea_level = sea_level
	c.base_height = base_height
	c.height_amplitude = height_amplitude
	c.height_frequency = height_frequency
	return c

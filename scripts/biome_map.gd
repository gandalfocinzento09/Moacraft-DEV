extends RefCounted
class_name BiomeMap

## Mapa de biomas do mundo do MOACRAFT.
## Seleciona biomas por coordenadas de chunk com campos climáticos contínuos,
## sem depender de biblioteca de ruído externo.

## Escala espacial dos campos de clima (em chunks).
const BIOME_CLIMATE_SCALE_CHUNKS: int = 8

## Biomas registrados: type_id -> BiomeData.
var biomes: Dictionary = {}

## Mapa de chunk -> type_id do bioma.
var chunk_biomes: Dictionary = {}

## Bioma padrão quando nenhum está registrado.
var default_biome_type_id: String = "planicie"

func _init() -> void:
	biomes = {}
	chunk_biomes = {}

## Registra um bioma no mapa.
func register_biome(biome: BiomeData) -> void:
	if biome == null or biome.type_id == "":
		return
	biomes[biome.type_id] = biome
	chunk_biomes.clear()

## Retorna o BiomeData pelo type_id, ou null se não existir.
func get_biome(type_id: String) -> BiomeData:
	return biomes.get(type_id, null)

## Retorna o type_id do bioma para o chunk (cx, cz).
func get_biome_for_chunk(cx: int, cz: int) -> String:
	var cached = chunk_biomes.get(Vector2i(cx, cz), null)
	if cached != null:
		return cached
	var biome_id = _compute_biome(cx, cz)
	chunk_biomes[Vector2i(cx, cz)] = biome_id
	return biome_id

## Retorna o BiomeData para o chunk (cx, cz).
func get_biome_data_for_chunk(cx: int, cz: int) -> BiomeData:
	var type_id = get_biome_for_chunk(cx, cz)
	return get_biome(type_id)

## Calcula o bioma para um chunk baseado em suas coordenadas.
## Usa senos/cossenos para criar regiões suaves e contínuas.
func _compute_biome(cx: int, cz: int) -> String:
	if biomes.is_empty():
		return default_biome_type_id
	# Escala coordenadas do chunk para variar o clima gradualmente.
	var region_x = cx / BIOME_CLIMATE_SCALE_CHUNKS
	var region_z = cz / BIOME_CLIMATE_SCALE_CHUNKS
	# Combina senos para criar um "mapa" de biomas pseudo-aleatório mas contínuo.
	var nx := sin(region_x * 0.7) * 0.5 + 0.5
	var nz := cos(region_z * 0.7) * 0.5 + 0.5
	# Compara o clima calculado com a temperatura e umidade de cada bioma.
	var best_id: String = ""
	var best_score: float = -1.0
	for id in biomes.keys():
		var biome = biomes.get(id)
		if biome == null:
			continue
		var temp_diff = abs(nx - biome.temperature)
		var hum_diff = abs(nz - biome.humidity)
		var score = 1.0 - (temp_diff + hum_diff) / 2.0
		if score > best_score:
			best_score = score
			best_id = id
	if best_id == "":
		# Fallback: primeiro bioma registrado.
		var keys = biomes.keys()
		if keys.size() > 0:
			best_id = keys[0]
	return best_id

## Retorna todos os type_ids de bioma registrados.
func get_all_biome_ids() -> Array:
	return biomes.keys()

# MOACRAFT

MOACRAFT é um jogo sandbox voxel 3D inspirado na liberdade de exploração, mineração e construção dos clássicos do gênero, com identidade visual, criaturas, blocos e mundo próprios.

## Estado do projeto

**Fase atual:** protótipo voxel em desenvolvimento.

**Engine validada:** Godot 4.2 (GL Compatibility)

**Linguagem:** GDScript

**Plataformas planejadas:** Windows, Linux e Android

O projeto já contém mundo procedural por chunks e biomas, movimentação, hotbar/inventário, mineração, regras de crafting e vida/dano. Ainda não é uma versão jogável completa: crafting e seleção de ferramentas não têm fluxo de interface, edições no mundo não persistem após descarregar chunks e a interação visual completa continua pendente de validação.

## Começando

1. Instale o Godot 4.2 (versão validada neste projeto).
2. Clone este repositório.
3. Abra o Godot e importe a pasta do projeto, selecionando o arquivo `project.godot`.
4. Execute o projeto com **F6** para a cena atual ou **F5** para a cena principal.

## Estrutura

- `scenes/` — cenas do jogo.
- `scripts/` — scripts GDScript.
- `docs/` — planejamento e documentação.
- `assets/` — recursos visuais e de áudio (a adicionar).

## Direção do jogo

- Modos Sobrevivência e Criativo.
- Mundo voxel 3D com geração procedural por chunks.
- Mineração e colocação de blocos.
- Hotbar de 9 espaços, inventário e crafting.
- Biomas, exploração, criaturas e multiplayer em etapas futuras.

## Plataformas Linux

O alvo Linux prioritário é Debian x86_64 (64 bits). Os formatos considerados são executável Linux, pacote `.deb` e AppImage. A compatibilidade com Debian 12/13 ainda precisa ser validada em builds reais.

## Desenvolvimento

Consulte [docs/ROADMAP.md](docs/ROADMAP.md) para as etapas planejadas. Decisões técnicas e contribuições devem preservar a identidade própria do MOACRAFT.

### Testes locais (Godot 4.2)

Na raiz do projeto, execute cada runner com `godot --headless --path . -s res://scripts/NOME_test_runner.gd`, substituindo `NOME` por `crafting`, `life_system`, `chunk_mesh`, `inventory_hotbar`, `biome`, `world_regression`, `item_resource` ou `recipe_resource`. Cada runner deve terminar com código 0; examine também os diagnósticos do motor. Para um smoke de renderização em Linux sem display, execute `xvfb-run -a godot --path . --quit-after 60` (Xvfb e OpenGL software devem estar disponíveis). Um smoke de 60 quadros não substitui testar os controles no editor.

## Licença

A licença do projeto ainda será definida.

# Roteiro de desenvolvimento do MOACRAFT

Este roteiro é incremental. Cada etapa deverá terminar com uma versão executável e verificável antes de avançar.

## Etapa 1 — Fundação
- [x] Criar projeto Godot 4 e cena principal.
- [x] Definir estrutura inicial de pastas.
- [ ] Validar abertura e execução no Godot 4.
- [ ] Definir convenções de código, assets e versionamento.

## Etapa 2 — Mundo voxel
- [ ] Definir representação de blocos e coordenadas.
- [ ] Criar geração procedural de terreno.
- [ ] Implementar chunks e atualização de malhas.
- [ ] Testar carregamento e descarregamento de chunks.

## Etapa 3 — Interação com blocos
- [ ] Seleção de bloco por raycast.
- [ ] Quebrar e colocar blocos.
- [ ] Definir ferramentas e tempos de mineração.

## Etapa 4 — Interface e inventário
- [ ] Hotbar de 9 espaços.
- [ ] Inventário.
- [ ] Sistema inicial de crafting.

## Etapa 5 — Vida no mundo
- [ ] Criaturas passivas.
- [ ] Criaturas hostis.
- [ ] NPCs e interações.

## Etapa 6 — Sobrevivência e combate
- [ ] Vida, dano e regeneração.
- [ ] Fome e recursos de sobrevivência.
- [ ] Combate e equipamentos.

## Etapa 7 — Exploração
- [ ] Biomas com identidade própria.
- [ ] Estruturas e pontos de interesse.
- [ ] Dimensões e progressão.

## Etapa 8 — Multiplayer e otimização
- [ ] Definir arquitetura de rede.
- [ ] Sincronizar jogadores e mundo.
- [ ] Otimizar CPU, GPU e memória.
- [ ] Testar em Windows, Debian x86_64 e Android.

## Prioridade imediata

O primeiro marco jogável será um pequeno mundo de teste no qual seja possível caminhar, olhar ao redor, quebrar e colocar blocos. Depois disso, entram hotbar, inventário e expansão do sistema de chunks.

## Regras de qualidade

- Manter uma identidade própria: não copiar nomes, texturas, criaturas ou interface de outros jogos.
- Preferir sistemas pequenos, testáveis e desacoplados.
- Não marcar uma tarefa como concluída sem executar um teste correspondente.
- Registrar limitações de desempenho e compatibilidade por plataforma.

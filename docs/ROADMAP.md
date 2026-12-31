# Roteiro de desenvolvimento do MOACRAFT

Este roteiro é incremental. Cada etapa deverá terminar com uma versão executável e verificável antes de avançar.

## Etapa 1 — Fundação
- [x] Criar projeto Godot 4 e cena principal.
- [x] Definir estrutura inicial de pastas.
- [x] Validar abertura e execução no Godot 4.2 (headless e smoke Xvfb; interação visual humana pendente).
- [x] Definir convenções de código, assets e versionamento (`AGENTS.md` e `CONTRIBUTING.md`).

## Etapa 2 — Mundo voxel
- [x] Definir representação de blocos e coordenadas (chunks de 16³ blocos).
- [x] Criar geração procedural de terreno (cinco biomas; mudanças de geração ainda sem versão de save).
- [x] Implementar chunks e atualização de malhas combinadas.
- [x] Testar carregamento e descarregamento de chunks com regressão estacionária (edições ainda não persistem após descarga).

## Etapa 3 — Interação com blocos
- [ ] Validar seleção de bloco por raycast no fluxo real do jogador (implementação existente).
- [ ] Validar quebra e colocação no fluxo real do jogador (implementação existente).
- [ ] Disponibilizar ferramentas e tempos de mineração ao jogador (núcleo implementado; seleção de ferramentas pendente).

## Etapa 4 — Interface e inventário
- [x] Hotbar de 9 espaços sincronizada com inventário (teste headless).
- [x] Inventário de 36 slots (teste headless).
- [ ] Tornar o crafting acessível pela interface (regras e três receitas testadas; interface ausente).

## Etapa 5 — Vida no mundo
- [ ] Criaturas passivas.
- [ ] Criaturas hostis.
- [ ] NPCs e interações.

## Etapa 6 — Sobrevivência e combate
- [x] Vida, dano por queda e regeneração (testes headless e pouso integrado).
- [ ] Fome e recursos de sobrevivência.
- [ ] Combate e equipamentos.

## Etapa 7 — Exploração
- [x] Cinco biomas com cores e alturas próprias (testes headless).
- [ ] Estruturas e pontos de interesse.
- [ ] Dimensões e progressão.

## Etapa 8 — Multiplayer e otimização
- [ ] Definir arquitetura de rede.
- [ ] Sincronizar jogadores e mundo.
- [ ] Otimizar CPU, GPU e memória.
- [ ] Testar em Windows, Debian x86_64 e Android.

## Prioridade imediata

O núcleo do mundo, da hotbar, do inventário, do crafting e da vida já existe. Antes de declarar o primeiro marco jogável, persistir as edições de blocos após descarga, tornar crafting/ferramentas acessíveis e validar o fluxo completo com controle e imagem. A otimização da colisão por chunk exige medição; exportações e criaturas continuam posteriores.

## Regras de qualidade

- Manter uma identidade própria: não copiar nomes, texturas, criaturas ou interface de outros jogos.
- Preferir sistemas pequenos, testáveis e desacoplados.
- Não marcar uma tarefa como concluída sem executar um teste correspondente.
- Registrar limitações de desempenho e compatibilidade por plataforma.

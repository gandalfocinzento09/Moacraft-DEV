# Moacraft — Instruções para agentes

Este é um projeto de jogo voxel (Minecraft-like) desenvolvido do zero e personalizado, usando Godot 4 e GDScript.

## Stack

- Godot 4 (GL Compatibility)
- GDScript

## Estrutura

```
Moacraft-DEV-main/
├── project.godot
├── .gitignore
├── README.md
├── scenes/
│   └── main.tscn
├── scripts/
│   ├── main.gd
│   ├── player.gd
│   └── voxel_world.gd
└── docs/
    ├── ROADMAP.md
    └── CONTRIBUTING.md
```

## Como executar

1. Instale o Godot 4.
2. Abra o Godot e importe a pasta selecionando `project.godot`.
3. Execute com F6 (cena atual) ou F5 (cena principal).
4. Controles: WASD = mover · Espaço = pular · Mouse = olhar · Clique esquerdo = quebrar bloco · Clique direito = colocar bloco · ESC = soltar mouse.

## Convenções

- `snake_case` para funções e variáveis.
- `PascalCase` para classes e nós.
- Tipagem estática quando melhorar a clareza.
- Prefixos de commit: `feat:`, `fix:`, `docs:`, `chore:`, `refactor:`.
- Comentários e mensagens ao usuário em português.
- Não commitar segredos ou credenciais.
- Documentar decisões técnicas no vault (`04-Decisoes.md`) antes de implementar.

## Caminhos

- Projeto: `/run/media/murdoc/3f4b6b26-a798-4ec1-b902-29319461080e/home/gandalf/Projetos/Moacraft-DEV-main/`
- Vault: `/run/media/murdoc/Backup2/Kali-backup/c3bol4-vault/09-Projetos-DEV/Moacraft-DEV-Vault/`

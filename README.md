# Arena de Veyrion

Jogo de arena 3D 1v1 com temática de fantasia medieval, feito em **Godot 4.7 (GDScript)**.

## Visão geral

- Arena 3D com assets KayKit.
- Modos locais e **MVP online 1v1** por sala/código.
- Seleção de personagens 3D, HUD de combate, pausa e tela de vitória/derrota.
- Personagens jogáveis: **Guerreiro**, **Mago** e **Arqueiro**.

## Como baixar o jogo

### Opção 1 — Baixar release (recomendado)
- Acesse a página de **Releases** do repositório: [Veyrion-Arena Releases](https://github.com/SoloLF17/Veyrion-Arena/releases)
- Baixe o arquivo da sua plataforma:
  - **Windows:** `ArenaDeVeyrion.exe` (ou `.zip` da release)
  - **Linux:** `ArenaDeVeyrion.x86_64` (ou `.zip` da release)
- Extraia (se estiver compactado) e execute o jogo.

> No Linux, pode ser necessário dar permissão de execução: `chmod +x ArenaDeVeyrion.x86_64`

### Opção 2 — Rodar pelo Godot (desenvolvimento)
- [Godot Engine 4.7](https://godotengine.org/)
1. Abra o Godot 4.7.
2. Importe a pasta do projeto (`arena_de_veyron_3d`).
3. Execute a cena principal (`F5`) ou abra `res://scenes/menu.tscn`.

## Controles (padrão)

- **Movimento:** `WASD`
- **Pulo:** `Espaço`
- **Ataque:** Botão esquerdo do mouse (LMB)
- **Especial / Defesa (Guerreiro):** Botão direito do mouse (RMB)
- **Cura:** `E`
- **Pausar:** `ESC`

> As configurações de tela/mira/controles podem ser ajustadas no menu de opções.

## Modos de jogo

- **1 Jogador (vs CPU)**
- **2 Jogadores local**
- **1v1 Online (MVP):** host cria sala, cliente entra por código/endereço. A partida começa quando ambos confirmam.

## Jogar online com Radmin VPN (redes diferentes)

Do jeito atual, já funciona com Radmin **sem mexer no código**.

1. Host e cliente instalam e abrem o [Radmin VPN](https://www.radmin-vpn.com/).
2. Ambos entram na mesma rede do Radmin.
3. No jogo, o **host** cria a sala online.
4. O **cliente** entra informando o endereço do host no formato:

   ```text
   IP_DO_RADMIN_DO_HOST:8910
   ```

   Exemplo: `26.x.x.x:8910`

5. Se necessário, libere a porta **8910** no firewall do host (especialmente na interface do Radmin).

### Observações

- O código/IP gerado automaticamente pode mostrar um IP de outra interface (Wi-Fi/LAN). Nesse caso, use manualmente o **IP do Radmin** do host com `:8910`.
- O jogo aceita `ip:porta` direto no campo de código.
- Em redes diferentes pela internet sem VPN, normalmente é preciso configurar port forwarding/IP público no host.

## Estrutura do projeto (resumo)

- `scenes/` — Cenas do jogo (menu, seleção, lobby, arena 3D).
- `scripts/` — Lógica em GDScript (combate, HUD, rede, UI, sessão).
- `assets/` — Modelos, áudio, sprites e recursos visuais.
- `addons/` — Addons usados no projeto.
- `shaders/` — Shaders.

## Créditos

- **Engine:** Godot 4.7
- **Assets 3D:** KayKit (conforme assets incluídos no projeto)

### PulseLite UI SFX (free sample)
- Sons em `addons/pulselite_ui/sounds/`
- **Licença dos sons:** CC BY 4.0 (atribuição obrigatória)
- **Licença dos scripts:** MIT (`addons/pulselite_ui/LICENSE_SCRIPTS.txt`)
- **Atribuição:** PulseLite UI SFX by Bigshadex (https://bigshadex.itch.io/pulselite-ui-sfx-free), CC BY 4.0

### Controller Icons (GDScript)
- Addon em `addons/controller_icons/` (rsubtil/controller_icons, Godot 4 GDScript)
- Fornece ícones de teclado/mouse/controle com remapeamento automático.
- Verifique `addons/controller_icons/LICENSE` e as licenças dos assets incluídos no addon antes de redistribuir comercialmente.

Consulte também a `LICENSE` do projeto e as licenças dos assets/addons incluídos.

# Last Explorer

Jogo indie de **exploração urbana em primeira pessoa** com terror psicológico discreto, feito em **Godot 4.7.2 (GDScript, Forward+)**. Você explora livremente um trecho abandonado de cidade, sem missões obrigatórias, escolhendo o horário antes de entrar. Os cenários foram baseados nos dois vídeos de referência da Urbex Hill (Cleveland e o banco de Washington); veja `docs/REFERENCE_ANALYSIS.md`.

## Como jogar

| Arquivo | O que faz |
|---|---|
| `dist/LastExplorer_Setup_0.2.1.exe` | **Instalador** (Inno Setup): assistente em português, atalhos no Menu Iniciar/Área de Trabalho, desinstalador. Instala na pasta do usuário sem pedir administrador (`/ALLUSERS` para todos). Saves não são apagados ao desinstalar. |
| `Jogar.bat` | Roda a build de teste (`build/LastExplorer.exe` + `build/LastExplorer.pck`). |
| `Jogar (codigo-fonte).bat` | Roda direto da pasta `game/`, sem exportar. Útil depois de editar código. |
| `Abrir no editor.bat` | Abre o projeto no editor do Godot (incluído em `tools/godot`). |
| `tools/exportar.bat` | Gera de novo `build/LastExplorer.pck` a partir de `game/`. |
| `installer/gerar_instalador.bat` | Gera de novo o instalador em `dist/` a partir de `build/` (cerca de 3,5 min). |

Para pular o menu: `build\LastExplorer.exe -- start=H,P`, onde H é o horário (0 Manhã, 1 Meio-dia, 2 Tarde, 3 Entardecer, 4 Noite, 5 Madrugada) e P o ponto de partida (0 rua, 1 banco, 2 Arcade, 3 bosque). Acrescente `home=1` para começar pelo prólogo em casa.

A build usa o executável oficial do Godot 4.7.2 renomeado para `LastExplorer.exe`. O Godot carrega automaticamente o `.pck` de mesmo nome ao lado dele. Assim não é preciso baixar os templates de exportação (1,28 GB). Para uma build "oficial" com ícone próprio e executável menor, instale os templates no editor e use *Projeto → Exportar* (o preset "Windows Desktop" já está em `game/export_presets.cfg`).

### Controles

| Ação | Tecla |
|---|---|
| Andar | W A S D / setas |
| Correr (abaixa a câmera, se erguida) / agachar / pular | Shift / Ctrl ou C / Espaço |
| Interagir (portas, gavetas, armários, objetos, interruptores) | E ou botão esquerdo |
| Lanterna liga/desliga | F |
| Trocar as pilhas da lanterna | R |
| Foco do feixe da lanterna (largo ↔ concentrado) | roda do mouse |
| Câmera fotográfica: erguer/abaixar | Q ou botão direito |
| Fotografar (com a câmera erguida) | E ou botão esquerdo |
| Inventário / Diário de descobertas e pauta | Tab ou I / J |
| Salvar rápido / Carregar rápido | F5 / F9 |
| Pausa (salvar, carregar, configurações) | Esc |

## O que existe no jogo

- **Mundo por setores com streaming.** Setores são carregados e descarregados conforme a distância. A construção de cada um é distribuída entre quadros, para não travar o jogo.
  - **Avenida Superior:** pista, calçadas, postes com fiação, terrenos com mato e lixo, ponto de ônibus, estacionamento Ameritrust com guarita e loja de esquina queimada.
  - **Banco Van Blarcom:** fachada de esquina em tijolo; salão com balcão gradeado; cofre trancado; corredores, escada e dois andares superiores; porão.
  - **Edifício Arcade:**
    - átrio de 4 andares com claraboia, galerias com balaústres e lojas com vitrines
    - escada vermelha de serviço até a cobertura e escada de incêndio externa
    - porão com o cofre 2, caixas de depósito e casa de máquinas
  - **Casas da Rua 79:** duas casas de madeira com térreo, andar superior e porão, mais uma sala escondida.
  - **Avenida Superior (leste):**
    - galpão da Cuyahoga Steel com mezanino
    - pátio de contêineres
    - rua sem saída e entrada da trilha do antigo ramal
  - **Bosque:** terreno com relevo, ferrovia abandonada, túnel de 1909 desabado e um motorhome abandonado.
- **Horário escolhido antes de explorar** (Manhã, Meio-dia, Tarde, Entardecer, Noite, Madrugada). O horário controla sol ou lua, céu, neblina e exposição. Os postes acendem ao entardecer, e parte deles está queimada ou piscando. Interiores recebem só a luz que entra pelas aberturas: cada cômodo é uma zona com ambiente próprio, proporcional ao tamanho das janelas, e porões ficam escuros mesmo ao meio-dia.
- **Prólogo em casa** (`scenes/home.tscn`, `scripts/home.gd`): você é um streamer de urbex. Antes de sair:
  - o PC abre o painel da live (iniciar a live, chat, escolher o destino, ler a pauta da noite);
  - a geladeira serve para comer: quem sai sem comer corre menos depois de 15 minutos explorando;
  - é preciso pegar a lanterna e a câmera para sair (as pilhas extras são opcionais);
  - a opção "Começar em casa" fica no painel de nova exploração e vem marcada.
- **Lanterna** realista: não é potente demais, tem foco ajustável, sombras e cookie de lente.
- **Pilhas:** uma carga dura cerca de 10 minutos de lanterna acesa. Abaixo de 25% o feixe amarela e enfraquece; abaixo de 10% pisca; em 0 apaga. R troca pelas pilhas de reserva (cerca de 2 s). Há pilhas espalhadas: em casa, na mesa e no 3º andar do banco, na casa de máquinas do Arcade, na cozinha da casa 1, no escritório do galpão, no motorhome e na entrada do túnel. A barra de carga aparece no canto inferior esquerdo.
- **Interação:**
  - portas (algumas trancadas por chave, outras emperradas)
  - gavetas, armários e interruptores de cordinha
  - objetos coletáveis (chaves, bilhetes, fitas, fotos)
  - inventário
  - diário que registra lugares, documentos e fotos
- **Câmera fotográfica:** fotografar pontos de interesse registra descobertas no diário.
- **Pauta de fotos** (`scripts/pauta.gd`): cada nova exploração sorteia 6 fotos:
  - 1 do banco, 1 do Arcade, 1 da rua ou das casas, 1 do bosque, 1 livre e 1 anomalia
  - lista com dicas no diário (J) e no canto da tela com a câmera erguida
  - completar tudo libera a foto final, no fundo do túnel
  - saves antigos sem pauta recebem uma ao carregar
- **Aparição na foto** (`Horror.photo_apparition`): em lugares escuros, cada foto tem uma chance crescente de capturar uma silhueta que existe só nos quadros da captura. Ela aparece na miniatura (maior e por mais tempo), não no mundo. A foto final sempre tem uma.
- **Terror psicológico que escala** (`autoload/horror_director.gd`). Os eventos dependem do contexto (escuridão, interior, tempo sem eventos) e de um **estágio** que sobe com o tempo explorando, os eventos já vividos e as anomalias registradas:
  - **estágio 0** (começo, intervalo mínimo de 150 s): sons distantes, passos no andar de cima, sussurros, luz piscando, porta que mudou de estado, objeto movido, cômodo que "troca", silhueta fugaz;
  - **estágio 1:** batidas secas na parede ao lado do jogador e apito de trem ao longe, perto do bosque;
  - **estágio 2** (também a partir da foto final liberada): passos que seguem logo atrás e param quando você se vira; porta aberta batendo perto; a lanterna morre por alguns segundos e alguém respira atrás de você; uma silhueta que só se aproxima enquanto você não olha;
  - **estágio 3:** sustos diretos e raros (no mínimo 7 min entre eles): a luz falha e, quando volta, há alguém a um passo.

  O intervalo entre eventos encurta a cada estágio, e um batimento cardíaco acompanha os sustos.
- **Som com o tamanho do lugar:** reverberação no barramento principal, seca na rua, curta nas salas e longa nos porões.
- **Atualização pelo próprio jogo** (`scripts/ui/updater.gd`): ao abrir o menu, o jogo baixa um manifesto JSON. Se houver versão mais nova, mostra "JOGO DESATUALIZADO" com o botão "Atualizar agora", que baixa o instalador novo, roda em modo silencioso e reabre o jogo. **Sem endereço configurado, o atualizador não acessa a rede** (veja "Publicar uma atualização").
- **Salvamento** em JSON (`user://saves/slot_N.json`). Guarda posição, horário, inventário, diário, portas, objetos coletados e anomalias.
- **Configurações gráficas:**
  - Seis presets: Muito baixo, Baixo, Médio, Alto, Ultra e Cinematográfico.
  - Detecção automática de hardware na primeira execução: a GPU integrada Intel HD 530 cai em "Muito baixo".
  - Mais de 20 ajustes manuais: escala 3D, sombras, SSAO, SSIL, SSR, SDFGI, névoa volumétrica, TAA/FXAA, distância, vegetação, entulho, decalques, profundidade de campo e outros.

## Estrutura de pastas

```
Last Explorer/
  game/                 projeto Godot (abra esta pasta no editor)
    autoload/           Settings, Mats (biblioteca de materiais PBR), GameState (salvamento), Horror
    scripts/world/      BuildKit (geometria procedural), Sector, SectorStreamer, WorldRegistry, TimeOfDay, Urban, Props
    scripts/sectors/    um script por região do mapa
    scripts/interact/   Door, Drawer, Furniture, Pickup, LightToggle, Usable
    scripts/home.gd     prólogo (casa do streamer); cena em scenes/home.tscn
    scripts/player/     controle em primeira pessoa, lanterna, câmera, zonas
    scripts/ui/         menu, HUD, pausa, configurações
    shaders/            céu procedural, lente da câmera
    assets/             texturas e modelos Poly Haven (CC0), sons e texturas geradas
    dev/                ferramentas de teste (não entram na build)
  build/                build de teste (LastExplorer.exe com ícone próprio + .pck)
  installer/            script do Inno Setup, ícone, imagens do assistente, LEIA-ME
  dist/                 instalador gerado
  docs/                 créditos/licenças, análise das referências
  references/           os dois vídeos de referência (cópias) e quadros extraídos
  tools/                Godot, Blender, FFmpeg, Inno Setup e rcedit portáteis + scripts de pipeline
  backups/              backups compactados do projeto
  screenshots/          capturas automáticas dos testes
```

## Arquitetura

- **Geometria.** Prédios e ruas são gerados em código pelo `BuildKit` (paredes com aberturas, lajes com furos, escadas, arcos, telhados, guarda-corpos, entulho, decalques). Tudo é agrupado por (grupo, material) num único mesh por grupo. Grupos `int*` recebem *visibility range*, para que interiores distantes não custem nada. Os modelos 3D da Poly Haven entram via `Props.spawn` (cache e colisão por AABB). Grama e mato usam MultiMesh em células de 14 m.
- **Streaming** (`SectorStreamer`):
  1. carrega primeiro os modelos de que o setor precisa, um por quadro (o carregamento em thread travava o Vulkan/D3D12 no Godot 4.7);
  2. instancia o script do setor;
  3. o setor constrói sua geometria respeitando um orçamento de ms por quadro (`Sector.step()`).
- **Luz em interiores.** Cada `add_zone` cria uma ReflectionProbe interior com cor ambiente própria e informa ao `TimeOfDay` quanto o lugar é aberto. Isso reduz a luz do céu e a neblina lá dentro. É o que mantém porões escuros de dia sem filtros artificiais.
- **Para adicionar uma região:**
  1. crie `scripts/sectors/minha_regiao.gd` estendendo `Sector` (ou `StreetSector` para trechos de rua);
  2. liste os modelos em `required_models()`;
  3. construa em `_build()` com `new_kit()`, chamando `await step()` periodicamente e `kit.finalize()` no fim;
  4. registre em `world_registry.gd` (centro, meia-extensão e distância de carga);
  5. se houver porão, adicione o retângulo em `FOOTPRINTS`, para que o terreno da rua tenha um furo.

## Ferramentas de desenvolvimento

Todos os comandos abaixo são executados na raiz do projeto.

- Verificar todos os scripts com os autoloads ativos:
  `tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path game res://dev/check.tscn`
- Capturas automáticas na GPU, numa janela no canto da tela, sem foco e quase toda fora da área visível (não atrapalha quem está usando o PC):
  `powershell -File tools\render.ps1 time=1 shots=arcade`
  - posições livres: `"at=x,y,z,yaw,pitch;..."`; casa: `scene=home`; preset: `preset=0`; foto com aparição: `photo=1`.
  - Conjuntos disponíveis: street, center, bank, arcade, houses, east, woods.
  - As imagens vão para `screenshots/`, e o log mostra fps, draw calls e tempo de GPU.
  - Opções de diagnóstico: `debug=N` (modo de depuração do viewport), `nosun=1`, `noprobe=1`, `noamb=1`.
- `dev/perf.tscn` desliga recursos um a um e mede o custo de GPU de cada um.
- Testes sem janela (`--headless --path game res://dev/<teste>.tscn`):
  - `audit.tscn`: procura portas obstruídas;
  - `props_audit.tscn`: procura modelos flutuando, atravessando paredes ou soltos do teto;
  - `pauta_test.tscn`: lógica da pauta;
  - `horror_test.tscn`: dispara cada evento de terror e testa pilhas;
  - `home_test.tscn`: fluxo do prólogo até a exploração;
  - `updater_test.tscn`: comparação de versões do atualizador.
- Os scripts de pipeline ficam em `tools/scripts`:
  - `fetch_polyhaven.py` baixa os assets e registra os créditos;
  - `fix_alpha_models.py` corrige a transparência da vegetação e das cercas;
  - `blender_optimize_tree.py` otimiza a árvore no Blender;
  - `gen_audio.py`, `gen_audio_horror.py` e `gen_textures.py` geram os sons e as texturas próprias.

## Publicar uma atualização

1. Suba a versão em `game/project.godot` (`config/version`) e em `installer/LastExplorer.iss` (`AppVersion`).
2. Exporte (`tools/exportar.bat`) e gere o instalador (`installer/gerar_instalador.bat`).
3. Hospede o instalador num endereço **https** público (por exemplo, um *release* do GitHub).
4. Atualize `installer/versao.json`: versão, endereço do instalador no release e `sha256` do instalador (`Get-FileHash dist\LastExplorer_Setup_X.exe`). Sem o hash o jogo não oferece a atualização, e se o arquivo baixado não conferir ele não é executado. O jogo lê esse arquivo direto do ramo `main` no GitHub, então suba o release **antes** de enviar o `versao.json` novo.
5. Coloque o endereço do `versao.json` em `game/project.godot`, `[last_explorer] update/manifest_url`, e gere a build. Também dá para usar um `update.cfg` ao lado do `LastExplorer.exe`: `[update]` + `manifest_url="https://..."`.

As cópias já instaladas, ao abrir o menu, comparam a própria versão com a do manifesto.

## Novidades da 0.2.1

- Paredes e tetos com shader próprio que quebra a repetição das texturas e varia o tom em áreas grandes.
- Escadas sólidas, com laterais e parte de baixo fechadas.
- Lustres, bocais e luminárias pendurados de verdade no teto.
- Cozinha das casas com portas, gavetas, puxadores, cuba e geladeira antiga.
- Cômoda e armário com tampo, pés e acabamento.
- Manchas, mofo, rachaduras e pichações mais naturais.
- Postes de luz não ficam mais na frente das portas.
- Menu, configurações, HUD e bilhetes com visual novo: câmera de vídeo, bilhetes em papel datilografado ou escritos à mão.
- Custo do novo shader medido na HD 530 (preset Muito baixo): 20 a 32 ms de GPU por quadro à noite, sem diferença clara com a quebra de repetição desligada.

## Desempenho medido (i5-6500T + Intel HD 530, preset Muito baixo, 1280×720)

Medido na versão 0.1.0 (antes dos ajustes de preset da 0.2.0, que ainda não foram medidos nesse hardware), com o fps instantâneo no momento de cada captura:

- Meio-dia: de 32 a 60 fps conforme o ponto (rua e bosque perto de 50 a 60; interior do Arcade e casas de 36 a 53).
- Noite: de 26 a 58 fps. O ponto mais pesado é o estacionamento com vários postes acesos.

## Limitações conhecidas

- **Iluminação e áreas:**
  - A iluminação global em tempo real (SDFGI/SSIL) fica desligada nos presets baixos. Interiores recebem luz ambiente aproximada por zona, não rebatida de verdade.
  - Interiores não têm luz rebatida colorida.
  - O mundo termina em limites invisíveis. Além deles há só terreno plano e a silhueta distante da cidade.
- **Nem tudo das especificações tem prédio próprio ainda.**
  - Existem: banco, prédio comercial/escritórios (Arcade), casas, galpão, estacionamento, túnel, ferrovia e bosque.
  - Faltam: hospital, escola, fábrica grande, hotel, shopping, estação e área rural. A arquitetura de setores foi feita para recebê-los.
- **Atualizador:** ainda não há endereço de hospedagem configurado, então nesta versão ele fica inativo. O download e a instalação automática só foram testados até a etapa de "sem endereço"; o caminho completo precisa de um servidor https.
- **Sons e personagens:**
  - Os sons são sintetizados por código. Ficam convincentes como ambiente, mas são mais simples que gravações reais.
  - A silhueta de terror é estilizada (forma escura), sem animação de esqueleto.
- **Build e controle de versão:**
  - A build de teste usa o executável do editor (cerca de 180 MB). Uma exportação com templates gera um executável menor.
  - O código fica no GitHub: https://github.com/fabiomarcos2058-ship-it/Last-Explorer. O repositório não inclui as ferramentas pesadas (Godot, Blender, ffmpeg, Inno Setup), as builds, os backups nem o material de referência; veja `.gitignore`.
  - Além do Git, continuam os backups datados em `backups/`:
    - `powershell -ExecutionPolicy Bypass -File tools\backup.ps1` gera um zip de código, cenas, docs e scripts (cerca de 3 MB);
    - com `-Full`, inclui também os assets (cerca de 500 MB).

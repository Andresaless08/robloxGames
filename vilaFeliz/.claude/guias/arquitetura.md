# Arquitetura do Vila Feliz (mapa para quem vai mexer no código)

Confirme sempre no Studio antes de confiar neste mapa (os nomes podem ter mudado): `search_game_tree` e `script_read`. Para listar os scripts do lugar:

```lua
for _, d in ipairs(game:GetDescendants()) do
  if d:IsA("LuaSourceContainer") then print(d.ClassName, d:GetFullName()) end
end
```

## Onde fica cada coisa

**ServerScriptService** (lógica e dados, a parte que o servidor manda):
- `Economia/` — `Moedas` (criar, adicionar, gastar, get; `leaderstats.Moedas`), `Familia` (XP, nível, vagas, `gastou`), `Loja` (estoque diário), `Metas`, `Filhos` (adoção, fases, status), `Salvamento` (DataStore `VilaFeliz_Casa_v1`, chave `User_<UserId>`).
- `Construcao/` — `Construir` (colocar peça: lote, preço, sobreposição), `Casa` (lajes), `Telhado` (telhados, exige paredes em volta), `Terrenos` (dono do lote, `doJogador`), `Persistencia` (3 casas salvas, `entrar`/`sair`/`guardar`, escolha de casa), `ServidorPersistencia`, `ServidorCasas`, `ServidorTerrenos`, `ServidorMoveis`, `ServidorTelhado`.
- Scripts soltos: `ServidorToque`, `StatusJogador`, `Frutas`, `LuzesNoite`, `BarcoCapitao`, `ServidorFilhos`.

**ServerStorage**: `Construcao/` (geradores `GeradorParede`, `GeradorPorta`, `GeradorJanela`, `GeradorPiso`, usados por `ProceduralModel`), `ModelosFilhos` (BebeMenino, BebeMenina), `Objetos/Arvores`, `Predios`, backups (`Backup*`).

**ReplicatedStorage**: `Tema` (ModuleScript do visual, com `Tema.Hud`), `Remotes` (RemoteEvents/Functions: ConstruirColocar, ConstruirResultado, CasasAcao, EscolhaCasaAbrir, FilhosAtualizar, FilhosAcao, FilhosAdotar, LojaPedir, MoveisColocar, PedirTelhado, ToqueAcao, BarcoViagem…), `AcaoToque` (BindableEvent: botões de toque disparam a mesma tecla do teclado; também aceita o texto `"colocar"`), `MenuAbrir` (abre uma tela: "loja", "familia", "empregos", "moveis", "arrumar"), `PainelAbrir` (um painel aberto por vez).

**StarterPlayer/StarterPlayerScripts** (interface e entrada): `BarraXP` (coluna da esquerda: moedas, relógio, nível, status, família, missão), `BotoesToque` (tudo à direita: em volta do minimapa e, embaixo dele, Construir e Trabalhos; ações do lugar embaixo), `LojaCliente`, `FamiliaCliente`, `TrabalhosCliente` (telas cheias; não existe mais menu principal), `ConfigCliente` (Configurações: Casas, Moradores, Jogo), `PainelMoveis`, `EscolhaCasa`, `EscolherLote`, `FerramentaConstruir`, `FerramentaTelhado`, `RitmoCliente`, `BarcoCliente`.

**Modo construção (2026-12-22)**: `ObraHud` é o único que abre, fecha e troca de ferramenta; `FerramentaConstruir`, `FerramentaTelhado` e `PainelMoveis` só miram e pedem ao servidor, e registram funções em `ReplicatedStorage.ObraEstado` (`E.fer`). Desenho em `Tema.Obra`. Peças e preços em `PecasObra` (servidor e cliente). Outras telas somem com o atributo `ModoObra`. Toda ação nova de construção deve registrar em `Construcao.Historico`. Nunca `PivotTo` num ProceduralModel antes de ele nascer (fica 6,5 studs acima). Não usar `Highlight` para algo essencial: some em gráfico baixo.

**Loja e Família (2026-12-22)**: telas cheias `LojaCliente` e `FamiliaCliente`, feitas com `Tema.Telas` (janela, palco 3D, item, ação, medidor) e `Tema.Obra`. Abrem por `MenuAbrir:Fire("loja", categoria)` e `MenuAbrir:Fire("familia", "filhos"|"metas"|"adotar")`. Com uma aberta, o atributo `TelaMenu` tem o nome dela; HUD some por `Tema.telaCheia()`. A Loja entrega um móvel guardado à construção por `ObraEstado.fer.hud.colocar(id, p, s)`.

**Trabalhos (2026-12-22)**: lista em `ReplicatedStorage.TrabalhosLista`; vagas ocupadas em atributos de `TrabalhosVagas`. Cada tipo tem um script de servidor (`Economia.ServidorGarcom`) e um de cliente (`GarcomCliente`). Trabalhando: atributos do jogador `Trabalho`, `TrabalhoLugar`, `TrabalhoGanho`. Remotes `TrabalhoMsg`, `TrabalhoSair`. "Ir até lá" = `ToqueAcao("ir_trabalho", id)`. Clientes e pratos nascem em `workspace.TrabalhoGarcom`. **Trabalho novo**: usar `Economia.Turno` (entrar, premiar, sair, uniforme, placa) no servidor e `Tema.FaixaTrabalho` no cliente, como em `ServidorPesca`/`PescaCliente`; ação principal em botão grande + E, não em ProximityPrompt.

**Workspace**: `Terrenos/Terreno1..20` (lotes de 60×60, atributo `Dono` = UserId em texto), `Casas/TerrenoN` (peças da casa; `ProceduralModel` com `Generator`), `Mapa/` (Ruas, Predios, Postes, Arvores, Pier, CaisIlha, Barco…), `Cidade/`.

## Convenções

- **Servidor manda.** Cliente só pede; o servidor valida (dono do lote, preço, limites, sobreposição). Nunca confiar em número vindo do cliente.
- Eixos: X leste, Z sul, mar ao norte. Chão em Y 0. Grade da construção: 2 studs a partir da borda do lote; peças: parede 4×13×0,5; porta 4×9×1; janela 4×13×1; piso 4×0,4×4; coluna 1,5×13×1,5. Telhado: quadrados de 4×4.
- Visual só via `Tema` (cores, `Tema.painel`, `Tema.botao`, `Tema.toast`, `Tema.criarTela`, `Tema.areaBaixo`). Não crie estilo novo fora do `Tema`.
- Interface e lógica ficam separadas: o artista-2d mexe no visual, o codificador na lógica; se uma tela precisar de dado novo do servidor, o codificador cria o remote.
- Preferir APIs novas do Roblox: carregue `get_best_practices` e as skills (`list_roblox_skills`) antes de escrever sistema novo.
- Edição ao vivo: o Studio aplica o `Source` direto; confira rascunhos pendentes (Ver → Rascunhos) antes de publicar.
- Toda mudança tem nome em português simples, sem acento em nome de instância/variável quando possível (já é o padrão do projeto).

**Carros de trabalho e policial (v61)**: `Economia.Carros` cria, entra, sai e tira o carro (modelos em `ServerStorage.VeiculosTrabalho`, pasta `workspace.CarrosTrabalho`, tag `CarroTrabalho`, remote `CarroAcao`); `CarroCliente` dirige (LinearVelocity + AlignOrientation no cliente do dono, altura por raycast). Nunca usar `VehicleSeat.Disabled = true`: derruba o motorista. `Economia.MalhaRuas` tem os pontos e ligações das ruas (`sortear`). Posição de alvo longe vai por atributo Vector3 (`ReplicatedStorage.PoliciaAlvos`), porque o StreamingEnabled esconde o modelo. Peça que fica entre a câmera e o carro precisa de `CanCollide = true`, senão a câmera entra nela.

**Bombeiro (v62)**: regras em `Economia.ServidorBombeiro`; o cliente (`BombeiroCliente`) só avisa que está segurando a água (`BombeiroAcao` "agua") e desenha jato e chamas para todos, lendo atributos: caminhão `Agua` e `AguaEm`, fogo `Vida`. Medidas por carro em atributos do modelo: `Altura`, `VelMax`, `Eixo`, `RaioRoda`, `ZoomMin`, `Sai`. Carro novo: copiar esse padrão.

**Sons (v66)**: `ReplicatedStorage.Sons` tem a lista (`Sons.lista`: id, volume, início, fim) e as funções `tocar`, `em` (3D), `laco` (contínuo), `ligar`. `SonsCliente` decide quando. Som novo: procurar com `AssetService:SearchAudio` (AudioSubType SoundEffect, artista Pro Sound Effects), medir com `AudioPlayer:GetWaveformAsync` e acertar o volume pela medida. Não usar áudio de outros usuários (direitos autorais).

**Veículos da família (v91)**: `VeiculosLista` (tipos, preços, cores), `ModelosVeiculos` (Chassi, Volante_Assento, Carona1.., Guidao/Volante com MaoLeft/MaoRight), `Economia.Veiculos` (dados), `Economia.ServidorVeiculos` (regras), `VeiculoGui` (garagem), `VeiculoCliente` (botões, poses, seta). Veículo novo: modelo com esses nomes e atributos (Altura, VelMax, Eixo, RaioRoda, ZoomMin, Sai, Inclina) e uma linha em `VeiculosLista`. `Carros.criar(j, nome, chao, molde)` recebe o modelo pronto.

**Direção (v94)**: o jeito de dirigir está nos atributos do modelo (lista no topo do `CarroCliente`); o tamanho da curva sai da distância entre as soldas `Eixo` da frente e de trás. Soldas com nome especial, todas do Chassi para a peça: `Eixo` (roda), `Guidao` (tudo que vira com a frente; precisa do atributo CFrame `EixoDir` no modelo), `Volante` (atributo `EixoVol`), `Pedal` (atributo `Pedal` = altura, frente, tamanho; pontos `PeLeft`, `PeRight` e `Joelho` no Chassi). Duas rodas deita para dentro; quatro balança para fora.

**De qual filho é o botão (v96)**: `ReplicatedStorage.FilhoPerto` decide para `CuidarCliente` e `ColoCliente`. Botão novo que age num filho: usar `FilhoPerto.novo():escolher(lista, pos)` em vez de escolher na hora, senão pisca. Alturas do bebê ficam em `BebesNoLote` (`ALT_SENTADO`, `ALT_DEITADO`, HipHeight): mudou o modelo do bebê, medir de novo na malha e conferir todos os móveis.

**Colisão e portas da cidade (v97)**: peça nova de prédio nasce com `CanCollide=true` (menos flor, folha e assento); malha redonda ou fundida ganha bloco invisível em `Mapa.Batentes97` (`CanQuery=false`). Vidro de porta não pode ser sólido: usar a etiqueta `PortaCidade`. Depois de mexer em colisão, testar o caminho do início até todos os `Seat` e `ProximityPrompt` com `PathfindingService` (pegou 5 prédios fechados). `ObraHud`: em Telhado no toque a câmera é `Scriptable` (`FerramentaTelhado.prender/soltar`).

## Telhado (v98)
- Um jeito por casa: atributo `Jeito` da pasta `Workspace.Casas.TerrenoN` = modelo|altura|telha|cor|beiral|lado; ler e escrever só por `TelhadoForma.ler/escrever` (sempre devolve algo válido).
- Pago = quadrados 4x4 invisíveis em `Telhado_Telha` (salvar, apagar, desfazer). Visto = pasta `TelhadoForma`, refeita por `Casa.agendarForma` quando quadrados, paredes ou jeito mudam (não refaz se nada mudou).
- O que pode ser coberto: `TelhadoRegras.faltam(pasta, lote, area)` (inundação em malha de 2 studs); cliente e servidor usam a mesma conta.
- Modelo novo: entra em `Forma.MODELOS` + alturas em SOBE/TETO; a função só precisa dar a altura dos 4 cantos de cada quadradinho em degraus inteiros, o resto (juntar cunhas, lados em pé, beiral) é automático.

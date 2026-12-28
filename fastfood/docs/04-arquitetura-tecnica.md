# 04. Arquitetura técnica

Conferido na documentação oficial da Roblox em 12/12/2026. Os pontos marcados com **[testar]** são dedução, não confirmação.

## Como o lobby funciona, em linguagem simples

O Roblox abre várias cópias do jogo, chamadas **servidores**. O lobby é um servidor público com muita gente. Quando a equipe começa, o jogo cria um **servidor reservado**: uma cópia vazia onde só entra quem foi enviado. No fim, todos voltam para um lobby.

## Decisão: um único place

O lobby e a partida ficam no **mesmo arquivo** (`game.rbxl`). Ao iniciar, o servidor descobre qual papel tem e carrega o mapa certo.

- **Por quê:** um só arquivo para salvar e publicar, sem copiar scripts de um lado para o outro.
- **Custo:** os dois mapas ocupam o arquivo. Eles ficam guardados em `ServerStorage`, e só o necessário é colocado no mundo.
- **[testar] na Etapa 2:** o teleporte para o mesmo place. Os exemplos oficiais usam `game.PlaceId` como destino com servidor reservado, mas a documentação não afirma isso em texto. Se não funcionar, crie um segundo place na mesma experiência e use Packages para o código comum.

```lua
-- Papel deste servidor
local RunService = game:GetService("RunService")
local ehPartida = game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0
if RunService:IsStudio() then
    ehPartida = Config.Teste.IniciarComoPartida -- no Studio, escolha manual
end
```

`PrivateServerOwnerId == 0` importa: um servidor VIP pago por um jogador também tem `PrivateServerId`, mas deve abrir como lobby.

## Enviar a equipe

```lua
local id = HttpService:GenerateGUID(false)
-- 1. Guardar os dados da equipe ANTES de enviar
MemoryStoreService:GetHashMap("Partidas"):SetAsync(id, dadosDaEquipe, 3 * 60 * 60)
-- 2. Enviar
local opcoes = Instance.new("TeleportOptions")
opcoes.ReservedServerId = id
TeleportService:TeleportAsync(game.PlaceId, jogadores, opcoes)
-- Na partida, game.PrivateServerId é igual a esse id: use-o para ler os dados
```

- **Não use** `ReserveServerAsync`, `ReserveServer` nem `TeleportPartyAsync`: estão descontinuados.
- Use só **um** campo de destino em `TeleportOptions`. Dois juntos dão erro.
- Os dados enviados por `SetTeleportData` podem ser falsificados por trapaceiros. Use-os só para coisas visuais. Profissão e melhorias são lidas do perfil salvo, no servidor.
- Envolva com `pcall`, tente até 3 vezes e trate `TeleportInitFailed`.
- **Testar o teleporte de verdade exige publicar** o jogo. A documentação atual diz que o teste do Studio também teleporta, mas lá `PrivateServerId` vem vazio, e sem publicação o `PlaceId` é 0. Por isso, no Studio o projeto **não teleporta**: o "Começar" troca o lobby pela partida no mesmo servidor.

**Limite da volta após cair:** o servidor reservado fecha quando fica vazio. Só dá para voltar se **pelo menos um colega continuou** na partida. Quem joga solo e cai perde a partida.

**Voltar após cair:** sem prazo, enquanto a partida estiver no ar. Ao entrar, grava `jogador → id` no MemoryStore; a cada 30 s a partida renova os recados da equipe (sem passar por cima de uma partida mais nova da pessoa). Os recados expiram 2 min depois do último aviso. O lobby oferece "Voltar para a partida", confere de novo no clique e usa o mesmo `ReservedServerId`. A partida só aceita quem está na lista da equipe.

## Organização

A pasta `src/` é ligada ao Studio pelo **Script Sync**, o recurso oficial que espelha scripts em arquivos no computador. Ele sincroniza só scripts e pastas. Mapa, modelos e interface moram no `game.rbxl`.

Estão sincronizados os serviços inteiros `ReplicatedStorage` e `ServerScriptService` (ligado e testado em 12/12/2026). Todo o código fica dentro deles. O do cliente também fica em `ReplicatedStorage`, como `.client.luau`, que roda no aparelho do jogador.

```
src/
├─ ReplicatedStorage/
│  ├─ Compartilhado/
│  │  ├─ Config.luau             todos os números do jogo
│  │  ├─ Formulas.luau           pedidos, contas, fama (sem efeitos, fácil de testar)
│  │  ├─ Profissoes.luau
│  │  ├─ Eventos.luau
│  │  ├─ Textos.luau             português e inglês
│  │  └─ Remotos.luau            lista única dos RemoteEvents
│  └─ Cliente/
│     ├─ Inicio.client.luau
│     ├─ Interacao.luau
│     ├─ Visual.luau             clientes, gado e plantas animados
│     ├─ Som.luau
│     └─ telas/                  uma por tela do documento 03
└─ ServerScriptService/
   └─ Servidor/
      ├─ Inicio.server.luau      decide: lobby ou partida
      ├─ Dados.luau              perfil salvo
      ├─ lobby/
      │  ├─ Equipes.luau
      │  ├─ Loja.luau
      │  └─ Ranking.luau
      └─ partida/
         ├─ Partida.luau         relógio do dia, derrota, resultado
         ├─ Economia.luau        dinheiro, contas, empréstimo
         ├─ Fazenda.luau         terrenos, plantio, gado
         ├─ Cozinha.luau
         ├─ Clientes.luau
         ├─ Funcionarios.luau
         ├─ Carregar.luau        o que cada jogador leva
         └─ EventosDoDia.luau
```

**Como ficou na Etapa 1** (a árvore acima é o plano completo):
- `partida/` tem `Estado` (publica os números como atributos em `ReplicatedStorage.Estado`), `Partida`, `Economia`, `Fazenda`, `Cozinha`, `Clientes`, `Carregar`, `Rotulos` (placas e botões), `Plantas` (trigo e milho crescendo), `Canteiros` (chão dos campos), `Postes` (lampiões), `Pasto` (lugar dos animais), `Cocho`, `Moveis` (balcão, montagem, armário e câmara fria), `Fritadeira`, `Salao` (mesas: compra, lugares e limpeza), `Frigorifico`, `Pecas`, `Modelos`, `Forno`, `Figurantes` e `VacaArte`.
- Desde 13/12/2026: `partida/Transporte` (os dois caminhões, soldados e movidos por rota; a conta do caminho está em `Compartilhado/Rotas` e quem desenha é `Cliente/Caminhoes`), `Servidor/Oficina` (melhorias e compras em Robux) e `Servidor/Perfil` (dados salvos com `DataStoreService` e `UpdateAsync`, no lugar do ProfileStore por enquanto).
- O cliente tem `Inicio.client`, `Ui`, `Interacao` e `telas/` (`Hud`, `Manha`, `Relatorio`, `Testes`).
- Vacas e clientes são movidos **pelo servidor**. Passar a animação para o cliente (`Visual.luau`) fica para a Etapa 5, junto com os modelos finais.
- Os mapas estão em `ServerStorage.Mapas` (`MapaPartida` e `MapaLobby`), montados por `ferramentas/montar-mapa.luau` e `montar-lobby.luau`. Cada mapa tem o próprio `SpawnLocation`.

**Acrescentado na Etapa 2:**
- `Servidor/`: `Inicio` (decide o papel), `Envio` (teleporte com novas tentativas), `Reservas` (MemoryStore), `Mapas`, `Seguranca` (ritmo e distância).
- `Servidor/lobby/Lobby`: caminhonetes, equipes e envio. `Servidor/partida/Servico`: chegada da equipe, pedidos, volta ao lobby.
- O papel do servidor vai para os jogadores no atributo `ReplicatedStorage.Papel`; o cliente monta as telas do lobby ou da partida (`telas/Lobby`, `telas/Aviso`).
- Testes com vários jogadores podem ser automatizados com `StudioTestService:ExecuteMultiplayerTestAsync(4, {papel = "lobby"})`.
- Testes por fora: no modo Play, `ServerStorage.ComandoTeste:Invoke("pularDia")` (ou `"comprar", "bezerro"`).

**Nomes de arquivo do Script Sync:** `.luau` = ModuleScript, `.server.luau` = Script de servidor, `.local.luau` = LocalScript, `.client.luau` = Script com contexto de cliente. Não use atributos nem tags em scripts sincronizados. Itens no mapa podem usar.

## Estado da partida

O servidor guarda uma única tabela. Os clientes recebem cópias das mudanças.

```lua
estado = {
  dia = 1, fase = "Manha", fimDaFase = 0, -- workspace:GetServerTimeNow()
  dinheiro = 200, fama = 50,
  diasNoVermelho = 0, emprestimo = nil,   -- { venceNoDia = 6, valor = 180 }
  estoque = { trigo = 0, milho = 0, pao = 0, carne = 0, sanduiche = 0 },
  terrenos = { trigo = {1,0,0,0,0}, milho = {1,0,0,0,0}, pasto = {1,0,0,0,0} }, -- nível por lote
  vacas = { { id = 1, diasComida = 2 } }, -- pronta com 2
  funcionarios = {}, jogadores = {},
  hoje = { pedidos = 0, atendidos = 0, perdidos = { pao = 0, carne = 0, demora = 0 } },
}
```

## Interação
- `ProximityPrompt` para colher, pegar, soltar e entregar. Funciona no celular, teclado e controle sem trabalho extra.
- Objetos do mapa recebem **tags** (`CollectionService`): `LoteTrigo`, `LoteMilho`, `LotePasto`, `Forno`, `Cocho`, `Doca` (curral de embarque), `DocaCarne` (câmara fria), `Armario`, `Fritadeira`, `Cozinha` (montagem), `Balcao`, `Nascimento`, `Quadro`. Paredes, vigas e luminárias usam `ParedeSome` (atributos `Eixo`, `Plano`, `De`, `Ate`): o cliente `Paredes` as deixa transparentes quando ficam entre a câmera e o personagem. Os botões usam `Botao`, e quem os mostra ou esconde é o cliente `Interacao`. Os lugares das mesas são os pontos `Mesa1` a `Mesa8`. Os pontos por onde os clientes andam (`Entrada`, `Porta`, `Fila1` a `Fila12`, `Saida`) ficam na pasta `Pontos`. Assim o mapa pode ser refeito sem mexer nos scripts.

## Segurança
O servidor confere, em **todo** pedido do cliente:
1. O tipo e os limites dos valores recebidos.
2. Se a fase do dia permite a ação.
3. A distância até o objeto.
4. Se há dinheiro, estoque e espaço.
5. O ritmo: no máximo 10 pedidos por segundo por jogador.

O cliente nunca envia preço, quantidade ganha ou resultado. Ele envia "quero comprar o bezerro", e o servidor calcula.

## Dados salvos

Usar **ProfileStore** (biblioteca da comunidade, evita que dois servidores gravem o mesmo perfil). Conferir a versão atual na Etapa 3.

```lua
{
  versao = 1,
  fichas = 0, xpChef = 0,
  profissao = "Fazendeiro",
  profissoes = { Fazendeiro = { xp = 0 } },
  melhorias = { mochila = 0, botas = 0, maos = 0, poupanca = 0 },
  recorde = { solo = 0, dupla = 0, trio = 0, quarteto = 0 },
  marcos = {}, visuais = {}, tutorialVisto = false,
  ultimoBonusDiario = 0,
  config = { musica = 0.5, efeitos = 0.8 },
}
```

- **Fichas são gravadas ao fim de cada dia**, não só no fim da partida. Se o servidor cair, perde-se no máximo um dia.
- A categoria do recorde é o **maior** número de jogadores que a equipe teve na partida.
- Ranking (`Servidor/Ranking.luau`): `OrderedDataStore` `RankDias_v1` (recorde de dias) e `RankFichas_v1` (total de Fichas ganhas jogando, campo `ganhas` do perfil), gravados pelo `Perfil`; no Studio usam o final `_Studio`. Lista geral, relida a cada `Config.Ranking.atualizar` segundos. O recorde em cima da cabeça é `Servidor/Etiqueta.luau`; quadros e pódio, `lobby/Mural.luau`. Falta separar por tamanho de equipe e marcar partidas com dinheiro comprado.
- `versao` permite converter perfis antigos quando o formato mudar.

## Testes
- **Fórmulas:** comparar `Formulas.luau` com o simulador em JavaScript nos dias 1 a 15, com 1 e 4 jogadores. Se um mudar, mude o outro.
- **No Studio:** "Start Server and Clients" com 4 jogadores.
- **Comandos de teste** (só no Studio): pular dia, dar dinheiro, mudar a fama, forçar evento, acelerar o tempo.
- **Pelo conector MCP:** iniciar e parar o teste, ler o console, executar Luau, capturar a tela e andar com o personagem.

# Como testar de verdade (obrigatório antes de dizer "pronto")

Ler código ou chamar funções do servidor **não é teste** de interface nem de construção. O usuário já reclamou muito disso. Teste o que o jogador faz: passar o mouse, clicar, olhar o resultado no mundo, olhar o console.

## Regras

1. Todo trabalho termina com um teste que prova o pedido do usuário, com números (posição esperada x obtida, contagem antes x depois).
2. Sempre olhar `get_console_output` ao fim. Erros do jogo contam; ruído de ferramenta (aviso de câmera do execute_luau) não.
3. Dizer no relatório o que **não** foi testado e por quê (ex.: toque no celular real).
4. Parar só o Play que você iniciou. Deixar o simulador de dispositivo em `default`.
5. Depois do teste, nada de teste fica no mapa: sem lote com dono, sem peças, sem `BebeTeste`, sem atributos de depuração, sem `BindToRenderStep` pendurado.

## Receita (computador, mouse real)

Estúdio: `list_roblox_studios` (o id muda quando o Studio reinicia).

1. `start_stop_play` (is_start true). Esperar uns 8 s.
2. No `Server` (`execute_luau`), dar um lote ao jogador (some ao parar o Play) e moedas:
   ```lua
   local j = game.Players:GetPlayers()[1]
   workspace.Terrenos.Terreno4:SetAttribute("Dono", tostring(j.UserId))
   require(game.ServerScriptService.Economia.Moedas).adicionar(j, 5000)
   ```
3. No `Client`, prender a câmera sobre o lote (o jogo recoloca a câmera a cada quadro) e ligar o que for testar:
   ```lua
   local RunService = game:GetService("RunService")
   local cam = workspace.CurrentCamera
   local c = workspace.Terrenos.Terreno4.Position
   RunService:BindToRenderStep("foto", Enum.RenderPriority.Camera.Value + 1, function()
     cam.CameraType = Enum.CameraType.Scriptable
     cam.CFrame = CFrame.lookAt(c + Vector3.new(0, 45, 40), c)
   end)
   ```
   Ao terminar: `RunService:UnbindFromRenderStep("foto")`.
4. Descobrir onde clicar: `cam:WorldToViewportPoint(posMundo)` dá a posição **com** a barra de cima; o mouse da ferramenta usa a posição **sem** ela: `y_mouse = v.Y - GuiService:GetGuiInset().Y`. Para um botão da tela use `AbsolutePosition + AbsoluteSize/2`.
5. `user_mouse_input` com `x`,`y` explícitos: `moveTo` (esperar 200–500 ms), depois `mouseButtonClick`. `instance_path` pode dar timeout. Esperar ~1,5 s depois do clique.
6. Conferir no `Client`: contar peças, ler posição do que nasceu, ler textos de aviso visíveis, ler a cor do fantasma, etc. Comparar com o esperado.
7. Também testar o **caso ruim**: clicar fora do lote, no mesmo lugar duas vezes, sem moedas, sem lote.

## Armadilhas já pagas (não repetir)

- `local painel = Tema.painel({ aoFechar = function() painel.Visible = false end })`: dentro da função `painel` ainda não existe (é global nil). Declare a variável **antes** (`local painel` e depois `painel = ...`).
- `UserInputService.LastInputType` não existe; use `UIS:GetLastInputType()`.
- `input.Position` (evento de entrada) vem **sem** a barra de cima; `UIS:GetMouseLocation()` vem **com**. Para raio use `cam:ScreenPointToRay(input.Position)` e `cam:ViewportPointToRay(GetMouseLocation())`. Misturar dá erro de ~58 px.
- Fantasma/mira e clique devem usar a **mesma conta**.
- `GetPivot` não existe em `Folder`; confira `IsA("ProceduralModel")` ao percorrer `workspace.Casas.TerrenoN`.
- Câmera `Scriptable` fora de `BindToRenderStep` volta para `Custom` sozinha.
- Mouse em cima de um botão que está desenhado sobre o lote: o mouse ainda "está" no lote; trate a mira (use a última mira parada).
- O salvamento funciona no Studio, num banco separado (`VilaFeliz_Teste_v1`). Nunca teste com o banco de verdade.
- Para entrar como jogador novo no Studio: em Edit, `ServerStorage:SetAttribute("TesteJogadorNovo", true)` antes do Play. Remova o atributo no fim.
- `require` no `execute_luau` cria uma cópia separada do módulo: variáveis internas (cache, inventário, moedas provisórias) aparecem vazias. Leia atributos, `leaderstats`, o mundo ou a tela.
- Estúdio com viewport 1×1 = mouse e foto não funcionam. Causa mais comum: o monitor dormiu (ninguém no PC). Acorde com um movimento de mouse (`mouse_event`) e segure a tela ligada com `SetThreadExecutionState(0x80000003)` enquanto testa. Só se não voltar: reinicie o Studio (salve antes) e confirme `workspace.CurrentCamera.ViewportSize` maior que 1×1.
- Toque de celular não dá para simular aqui. Marque "toque sem teste" e peça ao usuário um teste curto (diga exatamente o que apertar).
- Screenshot em Play: a janela do Studio precisa estar em primeiro plano (`SetForegroundWindow` via PowerShell) e o Studio em Play; uma foto com o widget "Back" é do editor, não do jogo.
- Pôs algo na frente de um objeto com botão E? Confira `RequiresLineOfSight` do ProximityPrompt e aperte E de verdade.

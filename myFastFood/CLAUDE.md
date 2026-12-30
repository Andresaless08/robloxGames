# My Fast Food (Roblox)

Tycoon/simulador de restaurante para até 6 jogadores por servidor. Cada um constrói o próprio restaurante, produz o hambúrguer do campo ao balcão, sobe a fama de 0.1 a 5.0 e automatiza.

Responda ao dono em **português do Brasil**, em linguagem simples: ele não conhece os sistemas internos do Roblox.

## Estado
- 28/12/2026: **etapas 1, 2 e 3 prontas** (`MyFastFood.rbxlx`): lote, construção, hambúrguer do campo ao balcão, clientes, fama, melhorias, funcionários, skills, 3 objetos e salvamento. Rodou no Play do Studio com 1 jogador.
- 28/12/2026, também pronto e publicado: móveis iguais aos do Último Hambúrguer, 18 cores, grid (1 quadrado = 1 personagem), telas novas, cartão ao clicar na máquina, fila única no caixa e um funcionário por máquina (9 ao todo).
- Todos começam com $60 e sem funcionário. **O salvamento na nuvem ainda não foi conferido na versão publicada**: no Studio ele só vale na memória; a regra foi testada com uma nuvem simulada.
- **Publicado em 28/12/2026 (etapas 1, 2 e 3, visual novo e um funcionário por máquina), privado** (só o dono e colaboradores): lugar 97794129170079, experiência 10796212683. Publicar só quando o dono pedir, em "Publicar como" → My Fast Food → marcar o lugar "My Fast Food" (não "novo lugar") → Substituir; nunca por cima de outro jogo. Nunca tornar público sem ele pedir.
- 28/12/2026, republicado no mesmo lugar, privado: o pão sai do forno mesmo sem o armário e, no celular, cada máquina mostra o seu botão. Falta conferir em celular de verdade.
- Falta no site da Roblox: limite de 6 jogadores por servidor.
- Não testado: celular de verdade (só o simulador do Studio, iPhone 17 Pro), vários jogadores.
- Tentativa de conferir o salvamento em 28/12/2026: o aplicativo Roblox do PC pediu login (só o dono pode entrar) e "Jogar no navegador" deu erro 279 três vezes, sem causa descoberta. No Play do Studio, a versão publicada abriu sem erro.
- 28/12/2026, **etapas 4, 6 e 7 publicadas (privado) às 21:18 e enviadas ao GitHub, com a segunda ferramenta de cada tipo**: primeiros 10 minutos, amigo ajudando, delivery, veículos, pedidos urgentes, ranking, 27 objetos, 16 enfeites, cardápio, eventos, Burger Factory com robôs e a casa mais alta. Conferido no Play do Studio com 1 jogador, no computador e no simulador de iPhone 14. Falta: 2 jogadores de verdade, nuvem (salvamento e ranking) e celular de verdade.
- 29/12/2026, **corrigido e ainda NÃO publicado**: o dono jogou com um amigo e os clientes sumiram. Causa provável, reproduzida no Studio: um avatar que chega incompleto ao aparelho parava o desenho de todos os clientes. Conferido com 2 jogadores no Studio (cada um no seu lote, visitando e voltando).
- Próximo passo: o dono joga, sai e volta para conferir o salvamento; depois, teste com crianças (etapa 5).

## Regras do dono
- Layout bonito desde o começo, com a arte que já existe. Sem fase de blocos.
- Itens, ícones e sons: primeiro os do Último Hambúrguer (`fastfood`); se faltar, os do Vila Feliz.
- **Os jogos vizinhos (`fastfood`, `vilaFeliz`) só podem ser lidos e copiados.** Antes de rodar algo no Studio, confira qual jogo está aberto.
- Jogo em inglês, com tradução para português. Todo texto tem código em `Textos.luau`; nada de texto fixo no código nem dentro de imagem.
- Móveis iguais aos do Último Hambúrguer, com cores para escolher, como no Vila Feliz.
- Construção em grid: **1 quadrado = 1 personagem**. Parede, janela e porta têm versão de 1 e de 2 quadrados. Mesa com 4 cadeiras = 5 quadrados, em cruz.
- Clicar numa máquina, campo ou curral abre o cartão: tempo de agora, tempo depois, preço e botão.
- Proporções da casa como no Brookhaven, só o tamanho (aprovado): parede 14, porta 9, janela do 2 ao 11,4, forro claro. `Planta.ALTURA` tem de ser igual a `ALT` em `moldes.luau`.
- Um andar só. Só o dono constrói no lote; o amigo ajuda com as skills dele.
- Nenhuma árvore na área de construir (o montador confere).
- Um só do grupo vai ao caixa; os amigos já sentam. O caixa é o item onde se faz a fila e se entrega o pedido. Não existe limpar mesa.
- Cada máquina pode ter um funcionário, parado de frente para ela. Com ele, só ele a usa, e o que faz já vai para a máquina seguinte. A máquina não tem nível: quem evolui é o funcionário. O 1º de cada ferramenta custa $150; dá para ter uma 2ª ferramenta igual, e o funcionário dela custa $1.500.
- Cliente não desiste por demora: fica triste (metade da fama) e depois furioso (nenhuma fama, rosto vermelho e fumaça), e paga sempre.
- Nada se vende nem se troca. Nada que o jogador construiu é apagado.
- Sem abate à vista. Sem nome ou cara de rede de verdade.
- Não copiar a curva nem o visual de outros jogos.

## Regras técnicas
- **Números:** o simulador é a fonte. Mude lá e rode `node ferramentas/gerar-numeros.js`. Não edite `Numeros.luau`.
- **Mapa e código:** mude em `ferramentas/` ou `src/` e rode `lune run ferramentas/montar-mapa.luau`; ele regrava o arquivo do jogo.
- **Lugares:** use `Mapa.lote(n)`. Tudo é por lote e os lotes são girados; nunca procure "o primeiro forno do mapa".
- **Veículos:** todo veículo dirigível leva a etiqueta `Vehicle`; sem ela, ele atravessa a barreira do lote. Paredes invisíveis: `VehicleWall` (só veículos) e `FenceWall` (todos).
- **Construção:** as regras (o que cabe, o que bloqueia) ficam só em `Planta.luau`, usado pelo servidor e pelo aparelho. Mudou lá, rode `lune run ferramentas/testar-planta.luau`.
- **Grid:** um quadrado só, `Planta.PASSO` (4 studs), para tudo. Largura e fundo de item no `Catalogo` são sempre múltiplos de 4; `cruz` = cantos livres (a mesa), e quem mede espaço usa `Planta.areas`, não o retângulo.
- **Parede dupla:** a 1ª linha guarda o id (`door2_brick`) e a 2ª, `door2_brick_`. Ponha e tire só com `Planta.porParede` e `tirarParede`. Mudou o tamanho de um item, o salvamento antigo reencaixa sozinho (`Salvo.lerPlanta`).
- **Cores:** o número da cor vai para o salvamento: em `Cores.PALETA`, só acrescente no fim. Quais peças mudam de cor: `PINTA`, em `aparelhos.luau`.
- **Clientes:** o servidor só decide (`Salao`) e manda "cenas"; cada aparelho cria e anima os bonecos (`Gente`). Não crie clientes no servidor. Mudou `Salao`, `Caminho` ou `Planta`, rode `lune run ferramentas/testar-salao.luau` (dá para rodar as partes 1 a 7 ao mesmo tempo).
- **Um erro não pode parar o resto:** em `Gente`, cada boneco roda protegido; avatar sem todas as peças (atributo `Pecas`, posto por `Figurantes`) espera 3 s e vira pessoa comum. `Trabalho` também é protegido.
- **Testar com 2 jogadores:** no Studio, `StudioTestService:ExecuteMultiplayerTestAsync(2)`. Os jogadores de teste não são amigos: libere com o pedido `amigos_pode`. A tecla E só responde se o lugar aparece na câmera.
- **Fila do caixa:** é uma linha do caixa até a rua, pelo caminho de quem entra (`Salao:_linhaDaFila`). Paga-se ao receber o pedido completo.
- **Produção:** o que o botão faz em cada lugar fica só em `Tarefas.luau` (servidor e aparelho). O servidor conta (`Cozinha`); o aparelho desenha (`Producao`). Peça que muda no jogo tem nome com número no molde (`Bun1`, `Wheat7`). Mudou algo, rode `lune run ferramentas/testar-cozinha.luau` (partes 1 a 7).
- **Funcionário de máquina:** a área tem o mesmo nome do item (`oven`, `mill`...; o caixa é `salon`). `Cozinha:passo` conta o trabalho, `Equipe` só escolhe onde ele fica, e `Tarefas.qual` tira o botão do jogador. A segunda máquina igual tem a área com "2" no fim (`oven2`), também salva: a segunda é a de maior `uid` (`Progresso.lugar`), `k.assa` soma as duas e `k.assa2` é só a parte dela (`Tarefas.dentro`). Todas as áreas: `Progresso.TODAS`. Máquina nova: `MAQUINAS` (Cozinha), `Tarefas.DENTRO`, `Progresso.AREAS` e `POSTOS`.
- **A seta (`Tarefas.guia`) decide a fama de quem está começando:** se ela mandar repor tarde, todos ficam furiosos. Mudou, confira quantos o robô atende na parte 5 de `testar-cozinha`.
- **Dia e noite é só enfeite [Dono]:** `Relogio.luau` (regra) e `Ceu.luau` (luz). Nada do jogo pode depender da hora. Mudou, rode `lune run ferramentas/testar-relogio.luau`.
- **Fama, melhorias, equipe e skills:** as contas ficam só em `Progresso.luau` (servidor e aparelho). Mudou algo disso, de `Equipe`, `Salvo` ou `Perfil`, rode `lune run ferramentas/testar-equipe.luau` (partes 1 a 7).
- **Salvamento:** `Salvo` diz o que se guarda e confere na volta; `Perfil` fala com a nuvem. Sem ter lido, nunca grava. Campo novo precisa de valor padrão em `Salvo.ler`. Não ligue o acesso do Studio à nuvem sem o dono pedir.
- O `id` de cada item, a `chave` de cada melhoria e a `area` de cada funcionário vão para o salvamento: nunca mude nem reaproveite (já usados: `kitchen`, `forno`, `frita`, `moedor`).
- **Novidades (etapas 4, 6 e 7):** cada uma tem `Regras<Nome>` (Compartilhado), `Modulo<Nome>` (Servidor), `Tela<Nome>` (Cliente) e, se tem peça, `ferramentas/mapa/novo/<nome>.luau`. A lista é `Extras.NOMES`, e a ordem dela é a ordem da seta. O que o módulo pode fazer está em "novidades", em `Lotes.server.luau`. Salva em `d.extra.<nome>`. Código de texto repetido entre novidades não deixa o jogo começar. Item novo na mão precisa de `Modulo<Nome>.devolver`; o `urgente` não tem, de propósito.
- **Amigos:** os nomes em `PASSOS` vão para o salvamento. A seta acha os botões da tela pelo nome.
- **Delivery:** as contas ficam só em `RegrasEntregas`; `Frota` desenha os veículos no aparelho, o servidor nunca os move. As medidas de `VEICULOS` têm de bater com `novo/entregas.luau`; o montador para se uma peça tapa o caminho deles.
- **Equilíbrio da cozinha:** `testar-ritmo` confere se sobra hambúrguer para os veículos nas famas 2, 3 e 4. O que mais trava é a carne: o funcionário do gado repõe bezerro e milho antes de buscar carne.
- **Veículos do jogador:** `id` e número da cor são salvos; cor nova só no fim. Ranking: `Ranking_Vida_v1` e `Ranking_Semana_v1_<semana>_<faixa>` (`_Studio` no Studio), com 55 s ou mais entre gravações.
- **Objetos:** objeto novo = linha em `PADRAO.extras` ou `PADRAO.decoracao`, no `Catalogo`, desenho em `novo/objetos.luau`, texto em `RegrasObjetos` e id no fim da lista de `testar-objetos`. `camada` = tapete ou teto, `fixo` = lugar certo. O que se mexe fica em `VIVOS`, em `TelaObjetos`.
- **Eventos:** um por vez, e nunca tiram nada do jogador. Cardápio: linha em `RegrasEventos.CARDAPIO`, texto `menu.<item>`, molde `menu_<item>`. No alto da tela cabe só um aviso embaixo da dica (atributos `Urgente` e `Evento`).
- **Robôs:** o trabalho deles entra por `Cozinha:comRobos`, `Equipe:porRobo` e `Salao.robo`. No Catalogo, `serve` = conta como outro item e `premio` = não se compra.
- O servidor decide dinheiro, estoque, fama e compras. O cliente pede e mostra.
- Nome interno de item (salvo) é separado do nome na tela.
- Celular deitado primeiro: botões de 44 px ou mais. No celular não há tecla E: cada lugar ao alcance mostra o seu botão de toque em cima dele (`Trabalho.mostrarBaloes`), e o botão grande fica ao lado do pulo. A foto da ferramenta do Studio não mostra esses botões; fotografe a janela.

## Arquivos
| Arquivo | Conteúdo |
|---|---|
| `docs/01-design-do-jogo.md` | Regras, fama, economia, delivery, robôs |
| `docs/02-visual-e-arte.md` | Estilo, origem de cada peça, ordem da arte |
| `docs/03-checklist.md` | O que falta fazer. Marque `[x]` só depois de testado; decisões novas do dono entram lá |
| `ferramentas/simulador.html` | Simulador para o dono mexer |
| `ferramentas/montar-maquete.py` | Gera a maquete de medidas |
| `ferramentas/montar-mapa.luau` + `ferramentas/mapa/` | Montam o mapa inteiro (como usar: `docs/02`) |
| `MyFastFood.rbxlx` | O jogo. **Gerado**: não edite à mão |
| `ferramentas/testar-planta.luau` | Testa as regras de construção |
| `ferramentas/testar-salao.luau` | Simula clientes, fila e caixa em 6 plantas e durante obras |
| `ferramentas/testar-cozinha.luau` | Um jogador robô segue as dicas e faz o hambúrguer; confere estoque e dinheiro de 2 restaurantes |
| `ferramentas/testar-equipe.luau` | Funcionários trabalhando sozinhos, começo com $60, obras, salvar e voltar, salvamento estragado, dois servidores |
| `ferramentas/teste-base.luau` | O que os testes de cozinha e de equipe têm em comum |
| `ferramentas/testar-ritmo.luau` | Quantos hambúrgueres por minuto a equipe faz nas famas 2, 3 e 4, e onde trava |
| `ferramentas/testar-amigos`, `-entregas`, `-veiculos`, `-ranking`, `-objetos`, `-eventos`, `-robos` | Um por novidade; os demorados aceitam o número da parte |
| `ferramentas/teste-servidor.luau` | Roda o `Lotes.server` de verdade sem abrir o Studio |
| `ferramentas/testar-relogio.luau` | Confere a hora, a noite das 8pm às 5am e o caminho do sol |
| `arte/fotos/` | Fotos do jogo |
| `arte/arvores.rbxm` | Árvores realistas |
| `src/ReplicatedStorage/Compartilhado/` | `Numeros` (gerado), `Mapa`, `Textos`, `Catalogo` (itens e preços), `Planta` (regras de construção), `Caminho` (por onde se anda), `Cores` (paleta e pintura), `Tarefas` (o que se faz em cada lugar, e a dica do próximo passo), `Relogio` (hora do dia), `Progresso` (fama, melhorias, equipe e skills) |
| `src/ReplicatedStorage/Cliente/` | `Jogo` (liga as telas), `Hud` (tela de jogar), `TelaObra` (tela de construir), `Construir` (mira, grid e pedidos), `Ui` e `Vidro` (peças de tela), `Cenario` (traduz placas, gira o moinho, abre as portas), `Ceu` (dia e noite), `Gente` (desenha clientes e funcionários), `Producao` (desenha plantas, gado, máquinas e o que se carrega), `Trabalho` (botão, etiquetas e seta), `Painel` (melhorias, equipe e habilidades), `Detalhe` (cartão que abre ao clicar na máquina), `Carga` (pilha nas costas), `Canal` (recebe o que o servidor conta), `Sons`, `Gestos` e `Ferramentas` (copiados do Último Hambúrguer), `Janela` (molde das janelas) e as telas das novidades: `Tela<Nome>`, `Frota`, `Dirigir`, `Cardapio`, `Robos` |
| `src/ServerScriptService/Servidor/` | `Lotes` (dono, dinheiro, pedidos, compras, quando salvar, relógio), `Salao` (clientes, fila e caixa), `Cozinha` (produção e estoque), `Equipe` (campo, gado e quem fica nas máquinas), `Salvo` e `Perfil` (salvamento), `Figurantes` (avatares), `Obra` (desenha a planta), `Barreiras` (veículo não passa do estacionamento), `Garagem` (veículos do jogador) e os `Modulo<Nome>` das novidades |

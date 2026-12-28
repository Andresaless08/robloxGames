# My Fast Food (Roblox)

Tycoon/simulador de restaurante para até 6 jogadores por servidor. Cada um constrói o próprio restaurante, produz o hambúrguer do campo ao balcão, sobe a fama de 0.1 a 5.0 e automatiza.

Responda ao dono em **português do Brasil**, em linguagem simples: ele não conhece os sistemas internos do Roblox.

## Estado
- 28/12/2026: design, simulador e **mapa e construção prontos** (`MyFastFood.rbxlx`): o jogador pega um lote livre, recebe a lanchonete do começo e constrói. Rodou no Play do Studio com 1 jogador, no computador e no simulador de celular.
- **Nada é salvo ainda** e nada se produz: sem clientes, sem hambúrguer. Na versão de teste todos começam com $5.000; quando houver clientes, ponha `TESTE = false` em `Lotes.server.luau`.
- **Publicado em 28/12/2026, privado** (só o dono e colaboradores): lugar 97794129170079, experiência 10796212683. Publicar só quando o dono pedir, em "Publicar como" → My Fast Food; nunca por cima de outro jogo. Nunca tornar público sem ele pedir.
- Falta no site da Roblox: limite de 6 jogadores por servidor.
- Não testado: celular de verdade, vários jogadores.
- Próximo passo: clientes e um garçom andando na planta do jogador (etapa 1 de `docs/01`).

## Regras do dono
- Layout bonito desde o começo, com a arte que já existe. Sem fase de blocos.
- **Os jogos vizinhos (`fastfood`, `vilaFeliz`) só podem ser lidos e copiados.** Antes de rodar algo no Studio, confira qual jogo está aberto.
- Jogo em inglês, com tradução para português. Todo texto tem código em `Textos.luau`; nada de texto fixo no código nem dentro de imagem.
- Um andar só. Só o dono constrói no lote; o amigo ajuda com as skills dele.
- Nenhuma árvore na área de construir (o montador confere).
- Nada se vende nem se troca. Nada que o jogador construiu é apagado.
- Sem abate à vista. Sem nome ou cara de rede de verdade.
- Não copiar a curva nem o visual de outros jogos.

## Regras técnicas
- **Números:** o simulador é a fonte. Mude lá e rode `node ferramentas/gerar-numeros.js`. Não edite `Numeros.luau`.
- **Mapa e código:** mude em `ferramentas/` ou `src/` e rode `lune run ferramentas/montar-mapa.luau`; ele regrava o arquivo do jogo.
- **Lugares:** use `Mapa.lote(n)`. Tudo é por lote e os lotes são girados; nunca procure "o primeiro forno do mapa".
- **Veículos:** todo veículo dirigível leva a etiqueta `Vehicle`; sem ela, ele atravessa a barreira do lote. Paredes invisíveis: `VehicleWall` (só veículos) e `FenceWall` (todos).
- **Construção:** as regras (o que cabe, o que bloqueia) ficam só em `Planta.luau`, usado pelo servidor e pelo aparelho. Mudou lá, rode `lune run ferramentas/testar-planta.luau`.
- O `id` de cada item vai para o salvamento: nunca mude nem reaproveite.
- O servidor decide dinheiro, estoque, fama e compras. O cliente pede e mostra.
- Nome interno de item (salvo) é separado do nome na tela.
- Celular deitado primeiro: botões de 44 px ou mais.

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
| `arte/fotos/` | Fotos do jogo |
| `arte/arvores.rbxm` | Árvores realistas |
| `src/ReplicatedStorage/Compartilhado/` | `Numeros` (gerado), `Mapa`, `Textos`, `Catalogo` (itens e preços), `Planta` (regras de construção) |
| `src/ReplicatedStorage/Cliente/` | `Jogo` (tela), `Construir` (mira e pedidos), `Ui` (peças de tela), `Cenario` (traduz placas, gira o moinho) |
| `src/ServerScriptService/Servidor/` | `Lotes` (dono, dinheiro, pedidos), `Obra` (desenha a planta), `Barreiras` (veículo não passa do estacionamento) |

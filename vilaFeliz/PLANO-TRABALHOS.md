# Plano dos trabalhos (2026-12-22)

**Usuário tirou a hamburgueria** (não existe o prédio): ignorar tudo sobre ela abaixo. Pacote 1 (pizzaria e restaurante) em andamento. Terrenos da delegacia e do quartel: autorizados pelo usuário em 2026-12-22. Garçom publicado (v59). Pescador publicado (v60). Policial publicado (v61). Bombeiro publicado (v63). Os 5 trabalhos estão feitos.

Pedido do usuário: hamburgueria, pizzaria e restaurante (até 2 pessoas em cada, pega o trabalho lá dentro, serve pratos, ganha por prato); policial (carro, bandidos pelo mapa, um toque prende, nascem só na rua ou praça); bombeiro (caminhão joga água, apaga fogo); pescador. "Essas profissões só por enquanto."

## Regras comuns
- Pega o trabalho no lugar dele (E ou toque). Ganha chapéu ou uniforme na hora; tira ao sair. Botão "Sair do trabalho" sempre na tela. Sair não tira nada do que já ganhou.
- Um trabalho por vez. Pagamento na hora, moeda subindo na tela. Tudo conferido no servidor (distância, tempo mínimo entre entregas, quem está no turno).
- Sem castigo: errar não tira moeda. Seta mostra sempre o próximo passo.
- Conta para metas ("primeiro emprego", "10 turnos"): 5 entregas, capturas ou fogos = 1 turno. Dá XP de família por turno.
- Parado 2 min: sai do trabalho sozinho e libera a vaga (aviso antes).
- Com bebê no colo não entra em trabalho.
- Meta de ganho: 80 a 100 moedas por minuto jogando bem (hoje: rápido 25/min; ritmo 45 a 90/min). Ajustar depois de jogar.

## 1 e 2. Garçom (pizzaria e restaurante) - um sistema só, dois cardápios
- Até 2 por estabelecimento. Placa na entrada: "Vagas: 1 de 2".
- Cliente (boneco) entra, senta e mostra num balão a FOTO do prato. A cozinha põe o prato no balcão. A criança pega (fica na mão) e entrega na mesa certa.
- 15 moedas por prato; +5 de gorjeta se for rápido. Prato errado: cliente balança a cabeça e continua esperando. Cliente nunca vai embora bravo.
- Com 2 trabalhando vêm mais clientes: ninguém disputa.
- Pizzaria: pizza, refrigerante, sobremesa. Restaurante: macarrão, salada, frango.
- Pratos na mão: reaproveitar o jeito de ObjetosMao. Animação de carregar com pernas livres: mesmo método do ColoAndando.
- Já existem: VilaPizza (32 lugares, balcão, forno), Restaurante (24 lugares, balcão, cozinha).

## 4. Policial - até 2 (uma viatura cada)
- Delegacia nova. Pega a viatura na porta; seta e ponto no minimapa mostram o bandido mais perto.
- Bandido de desenho: máscara, camisa listrada, saco de moedas. Sem arma, sem sangue. Nasce só em pontos marcados de rua, calçada e praça.
- Encostou o carro ou tocou nele a pé: estrelinhas e ele vai para a cela da delegacia. Um toque só. Não é atropelado. Foge devagar.
- 40 moedas cada. 2 bandidos no mapa por policial. Sem policial, não há bandido.

## 5. Bombeiro - até 2 (um caminhão cada)
- Quartel novo. Fogo em lugares próprios perto da rua: lixeira, arbusto, barraquinha, fogueira da praça. Nunca em casa de jogador, nunca com pessoa ferida; some sozinho sem estragar nada.
- Chega perto, segura o botão de água, a barra do fogo desce em uns 3 s. 40 moedas cada.
- Dois caminhões no mesmo fogo: os dois ganham.

## 6. Pescador - sem limite de pessoas
- Píer da praia e cais da ilha. Vara na mão; joga a linha, a boia afunda, aperta na hora certa (barra grande e fácil).
- Peixes com valores: comum 15, colorido 30, dourado 80 (raro), bota velha 2 (piada). Álbum "Meus peixes" para completar.
- É de graça e não usa Robux, então não é sorteio pago.

## Carro
O jogo ainda não tem nenhum carro. Fazer um sistema só (dirigir no celular com botões grandes, não machuca nem empurra ninguém, volta sozinho se cair ou virar) e usar em viatura e caminhão. Serve depois para "Chamar veículo".

## Prédios novos (terrenos hoje vazios no mapa aprovado; ruas e lotes não mudam)
- Delegacia: vaga de Utilidades (X -227..-172, Z -137..-85).
- Bombeiros: antiga vaga da Escola (X -227..-172, Z 15..67), perto do quadro.
Medir de novo antes de construir (a Loja de Móveis tem estacionamento perto).

## Quadro e tela Trabalhos
Passam a mostrar os 5 trabalhos, com vagas livres e "Ir até lá". "Rápido" e "No ritmo" saem quando o pacote 1 estiver pronto (o usuário quer só estas profissões).

## Pacotes
1. Base comum + pizzaria + restaurante + tela e quadro novos.
2. Pescador.
3. Carro + delegacia + policial.
4. Quartel + caminhão + bombeiro.
Maior risco: dirigir no celular e a disputa de vagas com 2 jogadores (precisa do teste do usuário).

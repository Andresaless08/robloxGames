# Vila Feliz: o que melhorar no mapa (revisão de 2026-12-20)

Feita pelo orquestrador com fotos de dentro de cada prédio no Studio. A ordem segue o que a criança mais vê e usa.

## Problemas que valem para o mapa inteiro
1. **Banquetas e cadeiras feias**: discos chatos, cubos pretos, vermelhos ou verde-escuros. Trocar tudo pelo kit novo (`ServerStorage.MoveisCidade`: Banqueta, CadeiraCafe, mesas, Vaso).
2. **Luminárias**: bolas brancas soltas ou cúpulas gigantes muito baixas. Fazer um kit de luminária (pendente pequena e arandela) e trocar.
3. **Móveis em forma de caixa**: balcões e prateleiras sem detalhe. Precisam de borda, tampo de outra cor e puxador.
4. **Interiores escuros ou vazios**: Biblioteca, Cinema, Loja de Surf, Escola, Banco e Prefeitura. Precisam de luz mais clara, tapete, quadros, plantas e móveis da função.
5. **Assentos**: feito. 189 lugares para sentar em todo o mapa. Os móveis novos também precisam ter o seu.
6. **Bicicleta dos Correios** (perto de -148, 2, 134): ridícula. Trocar pela bicicleta do kit.

## Prédio por prédio (prioridade)
| # | Prédio | O que está ruim | O que fazer |
|---|---|---|---|
| 1 | Padaria | feia, banquetas ruins | **FEITO 2026-12-20** (v35) `Padaria.InteriorNovo`; Cinema e Biblioteca também FEITOS (v35, `InteriorNovo`, tela do cinema trazida para frente da moldura). Cópias em `ServerStorage.Backups`. Lição: Seat precisa de CanTouch=true (50 estavam sem) |
| 2 | Café | cadeiras pretas em bloco, peça flutuando perto do teto, lâmpadas grandes | kit de café, tirar a peça solta |
| 3 | Sorveteria | cúpulas gigantes e baixas, banquetas de disco | kit, luminárias menores, balcão de sorvete colorido |
| 4 | Mercadinho | produtos são cubos lisos | **FEITO 2026-12-20** (v34): `Mercadinho.InteriorNovo`, cópia em `ServerStorage.Backups.Mercadinho_antes_2026_12_20` |
| 5 | Correios | branco e azul sem graça, caixas toscas, disco preto no chão, bicicleta | caixas de papelão, balcão, bicicleta nova, tirar o disco |
| 6 | Cinema | poltronas em cubo vermelho, paredes cinzas, escuro, tela não aparece | poltronas de verdade com assento, tela grande clara, carpete |
| 7 | Biblioteca | muito escura, cadeiras verdes em bloco, meio vazio | luz clara, mesas de leitura, tapete, pufes |
| 8 | Papelaria | sala grande vazia, teto roxo escuro, banquetas de disco | teto claro, prateleiras com cadernos coloridos |
| 9 | Restaurante e Clube | cadeiras em bloco vermelhas | kit de cadeira e mesa |
| 10 | Escola | térreo vazio, só piso e paredes | carteiras, lousa, armários, quadros |
| 11 | Banco e Prefeitura | cinza e vazio por dentro | balcão de atendimento, sofá de espera, plantas, bandeira |
| 12 | Loja de Surf | quase vazia e escura | pranchas na parede, araras, luz |
| 13 | Hotel | saguão escuro, cinza, vazio, sofá verde em bloco | recepção, sofás, tapete, plantas, luz (próxima rodada) |
| 14 | VilaPizza | cadeiras em bloco marrons, bola branca gigante perto do teto | kit de cadeira, luminárias do kit (próxima rodada) |
| 15 | Quiosques | ainda não fotografados por dentro | revisar |

FEITOS v36 (2026-12-20): Café (8 lugares), Sorveteria (10 lugares), Correios (bicicleta nova), todos com `InteriorNovo` e cópia em Backups; 18/18 lugares testados no Play.
FEITOS v37: Papelaria (teto clareado para lilás pastel; ainda escura e vazia no meio, precisa de 2ª passada), Restaurante (16 lugares), Clube (24 lugares, 24/24 testados; 2 mesas que estavam sobre a escada mudadas para o meio; vitrine de troféus tirada de trás da cortina do palco).
FEITOS v38: Banco (cofre redondo, guichês, sofá; 3/3 lugares), Prefeitura (térreo: balcão "Adoção e Lotes", mesa do prefeito, bandeiras; 6/6; o 2º andar antigo ficou), Escola (só Sala A refeita, 9/9 carteiras; Sala B falta), Loja de Surf (araras, pranchas, caixa; ainda meio vazia).
FEITOS v39: Hotel (saguão: recepção, quadro de chaves, 2 sofás, carrinho de malas; 5/5; bola branca antiga ficou invisível com a luz), VilaPizza (salão: 6 mesas vermelhas, 24/24; terraço manteve as 2 mesas antigas), Papelaria 2ª passada (luz quente, tapete, ilha, estante, cartazes, mural).
FEITOS v40: Escola Sala B (`Escola.InteriorSalaB`, 9/9), Loja de Surf (adições: expositor de pranchas, mesa de óculos, boias), 3 quiosques (balcão novo, banquetas baixas, coqueiro; 4/4 cada; seats antigos estavam virados errado e saíram).
Falta depois: 2º andar da Escola (carteiras antigas), terraço da Pizza, sofás do Hotel com mais detalhe. Observação: em Edit os pisos parecem azulados e as paredes oliva por causa da Atmosphere (densidade 0,3) — conferir no Play antes de mexer na luz global.
Em andamento (antigo): Papelaria, Restaurante, Clube (artista B); Banco, Prefeitura, Escola, Loja de Surf (artista C). Todos como rascunho fora do mapa; o orquestrador faz a troca com cópia em `ServerStorage.Backups` (usuário autorizou apagar os móveis velhos e colocar os novos).

Ruas (foto de -60 Z): estão boas, com árvores, calçadas e faixas. Sem prioridade.

## Fora dos prédios (próxima rodada)
- Ruas, calçadas, postes e placas: revisar de dia e de noite.
- Praça: os bancos já sentam. Falta conferir lixeiras e flores.

## Como vamos fazer
Um prédio por vez, com o kit da Padaria. Cada um com foto de frente e de perto antes de entregar, e com assentos funcionando.

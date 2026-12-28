// Plano completo (docs/09) contando a CAMINHADA no mapa novo, mesas, refrigerante e contratacao no dia 1.
// Uso: node ferramentas/simulador-mapa.js [--dias] [--comparar] [--refri] [--busca=N]
// ESTIMATIVA: nada disto esta no jogo. As distancias (studs) saem da maquete arte/plantas/maquete.
// Quem joga: h = aproveitamento do tempo; evo = classe e melhorias permanentes (0 nada .. 3 tudo).
const dist = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]);
const media = l => l.reduce((s, x) => s + x, 0) / l.length;
const MESAS = [[-31.7, 46.6], [-31.7, 36], [-31.7, 57.2], [-42.2, 46.6], [-42.2, 36], [-42.2, 57.2], [-31.7, 25.4], [-42.2, 25.4], [-52.6, 46.6], [-52.6, 36], [-52.6, 57.2], [-52.6, 25.4], [-63, 46.6], [-63, 36], [-63, 25.4], [-21.4, 25.4]];
const campos = (l, p) => l.map(x => dist(x, p));
const MAPAS = {
  // trigo: cada campo ate o moinho; milho: cada campo ate o cocho; farinha: moinho -> mesa de massa;
  // paes: forno -> armario; fritar: montagem -> fritadeira; bandeja: montagem -> balcao;
  // carne: caminhao -> moedor (ou camara); pasto: cozinha -> pasto
  hoje: { trigo: campos([[-24, -80], [-44, -80], [-64, -80], [-84, -80], [-104, -80]], [-45, -6]), milho: campos([[24, -80], [44, -80], [64, -80], [84, -80], [104, -80]], [79, -18]),
    farinha: 30, paes: 12, fritar: 15, bandeja: 14, carne: 8, pasto: 72 },
  novo: { trigo: campos([[-20, -24], [-20, -44], [-40, -24], [-40, -44], [-60, -24], [-60, -44], [-80, -24], [-80, -44]], [-2, 2]), milho: campos([[66, -46], [46, -46], [86, -46], [26, -46], [106, -46]], [92, -9]),
    farinha: 27, paes: 6, fritar: 10, bandeja: 15, carne: 11, pasto: 64 },
};
MAPAS.longe = { ...MAPAS.novo, trigo: MAPAS.hoje.trigo.map(x => x + 12), milho: MAPAS.hoje.milho }; // campos onde estao hoje
const MAQUINAS = [[-17.5, 33], [-65.5, 41]]; // refrigerante: ao lado da cozinha e no fundo do salao
const PADRAO = {
  base: [5, 6, 8, 11, 14, 18, 20, 23, 28, 31], cresce: 1.06, cresce2: 1.06, virada: 20, // hamburgueres pedidos
  contas: [30, 30, 35, 40, 50, 60, 75, 90, 110, 130], cresceContas: 1.12,
  equipe: { 1: [1.03, 0.93, 200], 2: [1.42, 1.2, 280], 3: [1.86, 1.6, 360], 4: [1.84, 2.62, 440] }, // pedidos, contas, caixa inicial
  rampa: [0, 0, 0.2, 0.4, 0.6, 0.8], cresceEquipe: 0.008,
  porPessoa: [[1, 1], [8, 1.5], [14, 2], [22, 2.5]], // a partir do dia: hamburgueres por pessoa
  boi: 25, porBoi: 7, minutosBoi: 4, preco: 12, gorjeta: 2,
  moedor: [3, 2, 1, 0.7], forno: [4, 8, 12], precoMaquina: [80, 160, 320], ciclo: 9,
  // depois do dia 10 pedidos e contas vao subindo ate o dia `teto` e ai param, iguais para 1 a 4 jogadores
  teto: 30, pedidosTeto: 180, contasTeto: { 1: 1200, 2: 1200, 3: 1200, 4: 1200 }, curva: { 1: 1.5, 2: 1, 3: 1.5, 4: 1.5 }, ultimo: 60,
  maxFunc: { campo: 5, gado: 3, cozinha: 5, salao: 4 }, comprarBoi: 1.5, sumir: 0, resto: 0, // segundos do jogador por bezerro (so ele compra); sumir = dia em que os jogadores passam a trabalhar so `resto` do tempo (0 = largaram)
  mapa: 'novo', milhoPor10: 3.8, // 1 milho a cada 90 s de boi
  mesa: i => 40 + 10 * i, comendo: [14, 12], porMesa: 2, // preco da i-esima mesa comprada; segundos comendo o 1o hamburguer e cada um a mais; pessoas por grupo
  refri: { 1: [50, 150], 2: [100, 300], 3: [100, 300], 4: [100, 300] }, contasTarde: { 1: 0.06, 2: 0.08, 3: 0.04, 4: 0 } /* contas a mais por dia depois do dia 7 */, maxRefri: 2, precoRefri: 5, querRefri: 0.5, selfDia: 0, sozinho: 1, // melhoria self-service: TODO cliente paga o copo no pedido e se serve, sem funcionario; selfDia forca a compra num dia
  encher: 4, porViagem: 2, // a maquina enche sozinha 1 copo a cada 4 s; copos levados por viagem
  contrataNoDia: 1, forcar: 0,
  segundosDia: 110, camposTrigo: 8,
  // jogador que chega em `sumir` some do jogo: serve para testar se da para largar tudo com os funcionarios
  // funcionario de area (niveis 1 a 5): quanto leva, rapidez e quanto do dia de fato trabalha
  leva: [2, 3, 4, 5, 7], rapidez: [1, 1.1, 1.2, 1.3, 1.5], velFunc: 10, rendeFunc: 0.4, segFunc: 145,
  troca: 0.85, // jogador: parte do tempo que sobra depois de ir de uma area para outra
  multDiaria: [0.8, 1, 1.2, 1.4, 1.6], subir: [60, 100, 150, 300],
  diaria: { campo: 35, gado: 35, cozinha: 40, salao: 40 }, vez: [1, 1.25, 1.5, 1.75, 2],
  parte: [0.5, 0.5, 0.5, 0.6, 0.7, 0.8, 0.9],
  cartas: [7, 10, 13], carta: 0.08, // cada carta: +8% de trabalho da equipe inteira
  evoTrabalho: [1, 1.06, 1.13, 1.19], evoVel: [1, 1.04, 1.08, 1.12], evoLeva: [5, 6, 7, 8], evoPreco: [0, 1, 2, 3], evoCartas: [0, 0, 1, 2], // cartas extras (dias 17 e 21)
};
const AREAS = ['campo', 'gado', 'cozinha', 'salao'];

function partida(n, h, evo, extra = {}, log = false) {
  const c = { ...PADRAO, ...extra }, [mC, mB, dinheiro] = c.equipe[n];
  let $ = dinheiro, fama = 50, bois = [4, 4, 2, 2], carne = 0, pao = 0, trigo = 1, milho = 1, pasto = 1, nm = 0, nf = 0, usou = false, divida = null, ritmo = 0;
  if (!Array.isArray(c.refri)) c.refri = c.refri[n]; // preco por numero de jogadores
  const g = { campo: 0, gado: 0, cozinha: 0, salao: 0 }, nv = { campo: 0, gado: 0, cozinha: 0, salao: 0 };
  const lista = (l, r, d) => d <= l.length ? l[d - 1] : l[l.length - 1] * r ** (d - l.length);
  const peso = d => c.rampa[d - 1] ?? 1;
  const D_ = (d, f, r) => {
    const dia = Math.min(d, 10); let b = lista(c.base, 1, dia) * (1 + (mC - 1) * peso(dia));
    if (d > 10) b *= (c.pedidosTeto / 1.5 / b) ** (Math.min(d, c.teto) - 10 > 0 ? (Math.min(d, c.teto) - 10) / (c.teto - 10) : 0);
    return Math.max(Math.round(b * (0.5 + f / 100)), Math.round(r * 0.7));
  };
  const contas = d => { const v = lista(c.contas, 1, Math.min(d, 10)) * (1 + (mB - 1) * peso(Math.min(d, 10))) * (1 + c.contasTarde[n] * Math.max(0, Math.min(d, 10) - 7));
    return Math.round(d <= 10 ? v : v * (c.contasTeto[n] / v) ** (((Math.min(d, c.teto) - 10) / (c.teto - 10)) ** c.curva[n])); };
  const pp = d => c.porPessoa.filter(x => d >= x[0]).pop()[1];
  const nCartas = d => c.cartas.filter(x => d >= x).length + [17, 21].slice(0, c.evoCartas[evo]).filter(x => d >= x).length;
  const M = MAPAS[c.mapa], guarda = {}, uma = (k, f) => guarda[k] ??= f(); let nr = 0, mesas = 4;
  const player = { v: 16 * c.evoVel[evo], L: c.evoLeva[evo], m: 1 };
  const func = V => ({ v: c.velFunc * c.rapidez[V], L: c.leva[V], m: 1 / c.rapidez[V] });
  const ir = (x, q) => 2 * x / q.v; // ida e volta
  const limpar = (q, mm) => (1.7 * q.m + mm / q.v) / c.porMesa; // por pessoa; opcional: mesa suja recebe gente, mas sem fama nem gorjeta
  const seg = (a, d, q, suja) => { // segundos por hamburguer
    if (a === 'campo') return (10 / q.L * (ir(uma('t' + trigo, () => media(M.trigo.slice(0, trigo))), q) + 3 * q.m) + c.milhoPor10 / q.L * (ir(uma('m' + milho, () => media(M.milho.slice(0, milho))), q) + 2 * q.m + 0.4 * q.L)) / 10;
    if (a === 'gado') return (10 / q.L * (ir(M.carne, q) + 2.2 * q.m) + 10 / c.porBoi * (ir(M.pasto, q) / 3 + q.m)) / 10;
    if (a === 'cozinha') return (10 / q.L * (ir(M.farinha, q) + q.m) + 10 / c.forno[nf] * q.m + 10 / q.L * (ir(M.paes, q) + 2.2 * q.m) + 2.5 * (ir(M.fritar, q) + 1.1 * q.m) + 10 * q.m) / 10;
    const mm = uma('s' + mesas, () => media(MESAS.slice(0, mesas).map(x => dist(x, [-18, 45]))));
    return (3 * q.m + ir(M.bandeja, q) / 2 + (suja ? 0 : limpar(q, mm))) / pp(d);
  };
  // um copo: da mesa ate a maquina mais perto e de volta; a segunda encurta o caminho e dobra os copos
  const segRefri = q => uma('r' + mesas + '/' + nr, () => media(MESAS.slice(0, mesas).map(x => Math.min(...MAQUINAS.slice(0, c.sozinho ? 1 : nr).map(y => dist(x, y)))))) * 2 / q.v / c.porViagem + q.m;
  const bonusDe = d => 1 + nCartas(d) * c.carta;
  const sobra = (q, d, G, V, suja) => { // tempo de jogador que sobra (ou falta) fazendo q hamburgueres
    let falta = 0, folga = 0; for (const a of AREAS) { const f = func(V[a]), t = G[a] * c.segFunc * c.rendeFunc * bonusDe(d), faz = t / seg(a, d, f, suja); if (faz < q) falta += (q - faz) * seg(a, d, player, suja); else if (a === 'salao') folga = (faz - q) * seg(a, d, f, suja); }
    return [(c.sumir && d >= c.sumir ? c.resto * c.segundosDia : c.segundosDia * h) * c.troca * n * c.evoTrabalho[evo] * bonusDe(d) - falta - (c.sumir && d >= c.sumir && !c.resto ? 0 : q / c.porBoi * c.comprarBoi), folga];
  };
  const cap = (d, G = g, V = nv, suja = false) => { let de = 0, ate = 500; while (de < ate) { const q = (de + ate + 1) >> 1; if (sobra(q, d, G, V, suja)[0] < 0) ate = q - 1; else de = q; } return de; };
  const porMesas = d => Math.floor(mesas * 90 / (c.comendo[0] + c.comendo[1] * (pp(d) - 1) + 6 + (nr > 1 && c.sozinho ? 3 : 0)) * c.porMesa * pp(d)); // lugar para sentar
  const custoDe = (a, i, nivel, d) => c.diaria[a] * c.vez[i] * c.multDiaria[nivel] * (c.parte[d - 1] ?? 1);
  const folha = d => { let s = 0; for (const a of AREAS) for (let i = 0; i < g[a]; i++) s += custoDe(a, i, nv[a], d); return Math.round(s); };
  const quando = []; let ganhoRefri = 0; const ganhos = [], caixas = [];
  const copos = (d, q = Math.min(cap(d), porMesas(d), D_(d, fama, ritmo))) => { if (!nr) return 0; const [eu, sal] = sobra(q, d, g, nv); const L = Math.max(0, eu) / segRefri(player) + sal / segRefri(func(nv.salao)); const quer = q / pp(d) * c.querRefri; if (nr > 1 && c.sozinho) return Math.floor(q / pp(d)); return Math.floor(Math.min(quer, L, nr * 90 / c.encher)); };
  const preco = c.preco + c.evoPreco[evo], gorja = d => c.gorjeta / pp(d);

  for (let d = 1; d <= c.ultimo; d++) {
    const D = D_(d, fama, ritmo), D2 = D_(d + 2, Math.min(100, fama + 10), D);
    const lucro = preco + gorja(d) - c.boi / c.porBoi;
    // crescer a equipe so quando a proxima pessoa (ou nivel) se paga com o que se deixa de vender
    if (c.selfDia === d && nr < 2) { $ -= (nr ? 0 : c.refri[0]) + c.refri[1]; nr = 2; quando.push(d); }
    if (d === 1) for (let i = 0; i < c.forcar; i++) g[AREAS[i % 4]]++;
    for (let v = 0; d >= c.contrataNoDia && !(c.sumir && d >= c.sumir) && v < 16 && cap(d) < D; v++) {
      let melhor = null, ganho = 0; const agora = Math.min(D, cap(d));
      for (const a of AREAS) {
        if (g[a] < c.maxFunc[a]) { const G = { ...g, [a]: g[a] + 1 }, x = (Math.min(D, cap(d, G)) - agora) * lucro - custoDe(a, g[a], nv[a], d); if (x > ganho) { ganho = x; melhor = () => { g[a]++; }; } }
        if (g[a] > 0 && nv[a] < 4 && $ > c.subir[nv[a]] + 60) {
          const V = { ...nv, [a]: nv[a] + 1 }; let dif = 0; for (let i = 0; i < g[a]; i++) dif += custoDe(a, i, nv[a] + 1, d) - custoDe(a, i, nv[a], d);
          const x = (Math.min(D, cap(d, g, V)) - agora) * lucro - dif - c.subir[nv[a]] / 4; if (x > ganho) { ganho = x; melhor = () => { $ -= c.subir[nv[a]]; nv[a]++; }; }
        }
      }
      // com caixa folgado, contrata ou melhora mesmo sem lucro no dia, para nao perder clientes (e fama)
      if (!melhor && $ > 4 * (contas(d) + folha(d))) for (const a of AREAS) {
        const G = { ...g, [a]: g[a] + 1 }, V = { ...nv, [a]: nv[a] + 1 };
        let x = g[a] < c.maxFunc[a] ? cap(d, G) - agora : 0; if (x > ganho) { ganho = x; melhor = () => { g[a]++; }; }
        x = g[a] > 0 && nv[a] < 4 ? cap(d, g, V) - agora : 0; if (x > ganho) { ganho = x; melhor = () => { $ -= c.subir[nv[a]]; nv[a]++; }; }
      }
      if (!melhor) break; melhor();
    }
    if (nr && d >= 3 && g.salao < c.maxFunc.salao) { const antes = copos(d); g.salao++; const x = (copos(d) - antes) * c.precoRefri; if (x < 1.3 * custoDe('salao', g.salao - 1, nv.salao, d)) g.salao--; }
    const total = () => Math.min(cap(d, g, nv, true), porMesas(d)); let K = total(); const noite = d === 1 ? 90 : 40, dia = noite + 90; // fila que sobra ao fechar vai embora
    let vend = 0, tm = 0, tf = 0, crua = 0; const falta = { carne: 0, moedor: 0, pao: 0, trabalho: 0 };
    const investir = () => {
      if (c.sumir && d >= c.sumir && !c.resto) return;
      const livre = () => $ - Math.max(0, contas(d) + folha(d) - (Math.min(D, K) - vend) * lucro * 0.8);
      const alvo = Math.min(D2, K * 1.3), comprar = (p, f) => livre() >= p && (($ -= p), f(), true);
      while (mesas < 16 && porMesas(d) < Math.min(alvo, cap(d) * 1.2) && comprar(c.mesa(mesas - 4), () => mesas++)); K = Math.max(K, total());
      if (trigo < c.camposTrigo && trigo * 24 + pao < alvo) comprar(100, () => trigo++);
      if (nm < 3 && 145 / c.moedor[nm] * 0.85 < alvo) comprar(c.precoMaquina[nm], () => nm++);
      if (nf < 2 && (145 / c.ciclo * c.forno[nf] * 0.85 < alvo || (D > K && $ > 300))) comprar(c.precoMaquina[nf], () => nf++);
      if (nr < c.maxRefri && d >= (c.refriDia ?? 2)) { const antes = copos(d); nr++; const x = (copos(d) - antes) * c.precoRefri; nr--;  if (x * 5 >= c.refri[nr] && comprar(c.refri[nr] + 60, () => { $ += 60; nr++; quando.push(d); })) ; }
      const querem = Math.ceil((alvo * 1.15 - carne * 0.5) / (c.porBoi / (c.minutosBoi / (145 / 60))));
      while (bois.length < querem) {
        if (bois.length >= pasto * 12) { if (pasto < 5 && comprar(125, () => { pasto++; bois.push(0); })) continue; break; }
        if (bois.length >= milho * 9) { if (milho < 5 && comprar(125, () => { milho++; bois.push(0); })) continue; break; }
        if (!comprar(c.boi, () => bois.push(0))) break;
      }
    };
    for (let t = 0; t < dia + 15; t++) {
      if (t % 30 === 0) investir();
      const antes = bois.length; bois = bois.map(b => b + 1 / 60).filter(b => b < c.minutosBoi); crua += (antes - bois.length) * c.porBoi;
      if (crua > 0) { tm++; while (crua > 0 && tm >= c.moedor[nm]) { tm -= c.moedor[nm]; crua--; carne++; } } else tm = 0;
      if (++tf >= c.ciclo) { tf = 0; if (pao < Math.max(12, D2)) pao += Math.min(c.forno[nf], trigo * 20 / 120 * c.ciclo); }
      if (t < noite || t >= dia) continue;
      const chegaram = Math.min(D, Math.ceil(D * (t - noite + 1) / 75));
      if (chegaram > vend) {
        const pode = Math.floor(K * Math.min(1, (t - noite + 15) / 95));
        if (vend >= pode) falta.trabalho++; else if (carne < 1) falta[crua > 0 ? 'moedor' : 'carne']++; else if (pao < 1) falta.pao++;
        else { const k = Math.min(chegaram - vend, pode - vend, carne, Math.floor(pao)); vend += k; carne -= k; pao -= k; $ += k * preco; }
      }
    }
    carne += crua; const cp = copos(d, vend); $ += cp * c.precoRefri; ganhoRefri += cp * c.precoRefri; ganhos.push(cp * c.precoRefri);
    const kl = cap(d), ks = cap(d, g, nv, true), limpas = vend <= kl ? 1 : Math.max(0, 1 - (vend - kl) / Math.max(1, ks - kl)); $ += Math.round(vend * limpas * gorja(d));
    $ -= contas(d) + folha(d); if (divida === d) { $ -= 180; divida = null; }
    ritmo = vend; const lim = v => Math.max(0, Math.min(100, v));
    fama = lim(fama + Math.round(vend * limpas) - 2 * (D - vend));
    if ($ < 0 && !usou) { $ += 150; usou = true; divida = d + 3; } else if ($ < 0) fama = lim(fama - Math.min(20, Math.ceil(-$ / 10)));
    caixas.push(Math.round($));
    if (log) console.log(`dia ${String(d).padStart(2)} pedidos ${String(D).padStart(3)} pessoas ${String(Math.round(D / pp(d))).padStart(3)} vendidos ${String(vend).padStart(3)} ${(vend < D ? Object.entries(falta).sort((a, b) => b[1] - a[1])[0][0] : 'ok').padEnd(8)} contas ${contas(d)} folha ${folha(d)} caixa ${Math.round($)} fama ${fama} equipe ${AREAS.map(a => g[a] + '/' + (nv[a] + 1)).join(' ')} moedor ${c.moedor[nm]} forno ${c.forno[nf]} pasto ${pasto} trigo ${trigo} mesas ${mesas} refri ${nr} copos ${cp} limpas ${Math.round(limpas * 100)}%`);
    if (fama <= 0) { partida.info = { quando, ganhoRefri, mesas, trigo, dia: d, ganhos, caixas }; return d; }
  }
  partida.info = { quando, ganhoRefri, mesas, trigo, pasto, milho, g, nv, dia: 99, ganhos, caixas };
  return 99; // nao perdeu ate o ultimo dia simulado
}

const PERFIS = [['novato', 0.4, 0], ['medio', 0.6, 0], ['bom, meio evoluido', 0.75, 1], ['muito bom, evoluido', 0.85, 2], ['profissional, tudo', 1, 3], ['(profissional sem evoluir)', 1, 0]];
const META = [8, 13, 17, 21, 29, 20];
const tabela = e => PERFIS.map(p => [1, 2, 3, 4].map(n => partida(n, p[1], p[2], e)));
const erroDe = t => META.reduce((s, m, i) => s + t[i].reduce((r, x) => r + (x - m) ** 2, 0), 0);
const exagero = e => [1, 2, 3, 4].map(n => partida(n, 0.75, 1, { ...e, forcar: 8 }));
if (require.main === module) {
  const busca = process.argv.find(a => a.startsWith('--busca='));
  if (busca) { // --busca=semente: procura por 45 s os numeros que chegam mais perto da META
    let r = Number(busca.slice(8)) * 7919 + 1; const sorte = () => (r = (r * 48271) % 2147483647) / 2147483647;
    const faixa = { cresce: [1.02, 1.12], cresce2: [1.02, 1.15], cresceContas: [1.02, 1.12], inicio: [1, 1.8], cresceEquipe: [0, 0.1], m1: [0.5, 1.1], m2: [1, 2], m3: [1.2, 2.8], m4: [1.4, 3.6], b1: [0.7, 1.2], b2: [1, 1.8], b3: [1, 2.4], b4: [1.2, 3.4], carta: [0.03, 0.12], evo: [0.05, 0.6], rendeFunc: [0.4, 0.9] };
    const montar = x => ({ cresce: x.cresce, cresce2: x.cresce2, cresceContas: x.cresceContas, rendeFunc: x.rendeFunc, cresceEquipe: x.cresceEquipe, carta: x.carta,
      base: PADRAO.base.map((v, i) => Math.round(v * (1 + (x.inicio - 1) * Math.min(1, i / 5)))),
      evoTrabalho: [1, 1 + x.evo / 3, 1 + x.evo * 2 / 3, 1 + x.evo],
      equipe: { 1: [x.m1, x.b1, 200], 2: [x.m2, x.b2, 280], 3: [x.m3, x.b3, 360], 4: [x.m4, x.b4, 440] } });
    let x = {}, melhor = null, fim = Date.now() + 45000;
    const semente = process.argv.find(a => a.startsWith('--de='));
    for (const k in faixa) x[k] = faixa[k][0] + sorte() * (faixa[k][1] - faixa[k][0]);
    if (semente) x = JSON.parse(require('fs').readFileSync(semente.slice(5), 'utf8')).x;
    const torto = y => 300 * [['m2', 'm3'], ['m3', 'm4'], ['b2', 'b3'], ['b3', 'b4']].reduce((s, [a, b]) => s + Math.max(0, y[a] * 1.08 - y[b]), 0);
    let e = 1e9, voltas = 0;
    while (Date.now() < fim) {
      const y = { ...x }; if (voltas++ > 0) for (const k in faixa) if (sorte() < 0.25) y[k] = Math.max(faixa[k][0], Math.min(faixa[k][1], y[k] + (sorte() + sorte() - 1) * (semente ? 0.18 : 0.35) * (faixa[k][1] - faixa[k][0])));
      const t = tabela(montar(y)), v = erroDe(t) + torto(y);
      if (v <= e) { x = y; e = v; melhor = { erro: v, x: y, t, cfg: montar(y) }; }
    }
    console.log(JSON.stringify({ voltas, ...melhor }));
  } else if (process.argv.includes('--comparar')) {
    const mostra = (nome, e) => { const t = tabela(e); console.log(nome.padEnd(44), t.map(l => l.join('/')).join('  '), ' media', media(t.flat()).toFixed(1)); };
    console.log(''.padEnd(44), PERFIS.map(p => p[0]).join('  '), '(1/2/3/4 jogadores)');
    mostra('mapa novo (padrao)', {}); mostra('campos onde estao hoje', { mapa: 'longe' });
    mostra('contratar so a partir do dia 2', { contrataNoDia: 2 }); mostra('contratar 4 no dia 1', { forcar: 4 }); mostra('contratar 8 no dia 1', { forcar: 8 }); mostra('contratar 12 no dia 1', { forcar: 12 });
    for (const m of [0, 1]) mostra(m ? 'so a primeira maquina' : 'sem refrigerante', { maxRefri: m });
    for (const p of [[50, 150], [100, 200], [100, 300], [100, 400]]) mostra('maquinas a ' + p.join(' e '), { refri: p });
    for (const x of [2, 3, 5, 7, 10, 13]) mostra('self-service forcado no dia ' + x, { maxRefri: 0, selfDia: x });
    mostra('segunda comum (alguem leva)', { sozinho: 0 }); mostra('mesa sempre a $40', { mesa: () => 40 }); mostra('mesa subindo $20', { mesa: i => 40 + 20 * i });
  } else if (process.argv.includes('--refri')) {
    const o = process.argv.find(a => a.startsWith('--copo=')); if (o) { const [p, q] = o.slice(7).split(',').map(Number); PADRAO.precoRefri = p; PADRAO.querRefri = q; } // quanto cada maquina traz por dia, com preco 0 no dia 2
    const faixa = (g, a, b) => { const l = g.slice(a - 1, b); return l.length ? media(l).toFixed(0) : '-'; };
    for (const [nome, h, evo] of PERFIS.slice(1, 5)) for (const n of [1, 2, 4]) for (const m of [1, 2]) {
      const d = partida(n, h, evo, { maxRefri: m, refri: [0, 0] }), g = partida.info?.ganhos ?? [];
      console.log(nome.padEnd(22), n + ' jog', m + ' maq', 'dias ' + d, '$ por dia: dias 3-7', faixa(g, 3, 7), ' 8-13', faixa(g, 8, 13), ' 14-20', faixa(g, 14, 20));
    }
  } else {
    console.log('dias sobrevividos'.padEnd(30), '1 jog 2 jog 3 jog 4 jog');
    tabela({}).forEach((l, i) => console.log(PERFIS[i][0].padEnd(30), l.map(x => String(x).padStart(5)).join(' ')));
    if (process.argv.includes('--dias')) for (const [n, i] of [[1, 2], [4, 3], [4, 4]]) { console.log(`\n== ${n} jogador(es), ${PERFIS[i][0]}`); partida(n, PERFIS[i][1], PERFIS[i][2], {}, true); }
  }
}
module.exports = { MAPAS, partida, PADRAO, PERFIS, tabela };

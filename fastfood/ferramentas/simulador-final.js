// Plano completo (docs/09): areas, pedidos maiores por pessoa, cartas e melhorias permanentes.
// Uso: node ferramentas/simulador-final.js [--dias] [--busca=N]. ESTIMATIVA: nada disto esta no jogo.
// Quem joga: h = aproveitamento do tempo; evo = classe e melhorias permanentes (0 nada .. 3 tudo).
const PADRAO = {
  base: [5, 6, 7, 10, 12, 15, 17, 19, 23, 26], cresce: 1.07, cresce2: 1.10, virada: 20, // hamburgueres pedidos
  contas: [30, 30, 35, 40, 50, 60, 75, 90, 110, 130], cresceContas: 1.12,
  equipe: { 1: [0.7, 1, 200], 2: [1.15, 1.7, 280], 3: [1.55, 2.25, 360], 4: [1.9, 2.75, 440] }, // pedidos, contas, caixa inicial
  rampa: [0, 0, 0.2, 0.4, 0.6, 0.8], cresceEquipe: 0,
  porPessoa: [[1, 1], [8, 1.5], [14, 2], [20, 2.5], [25, 3]], // a partir do dia: hamburgueres por pessoa
  boi: 25, porBoi: 7, minutosBoi: 4, preco: 12, gorjeta: 2,
  moedor: [3, 2, 1], forno: [4, 8, 12], precoMaquina: [80, 160], ciclo: 9, padeiro: [30, 22, 18],
  // segundos de trabalho por 10 hamburgueres
  campo: 30, gado: 15, fritar: 10, montar: 14, atender: 30, limpar: 14,
  segundosDia: 110, camposTrigo: 8,
  // funcionario de area: segundos de trabalho por dia em cada nivel, diaria e preco de subir a area
  rende: [37, 48, 62, 74], multDiaria: [0.8, 1, 1.2, 1.4], subir: [60, 100, 150],
  diaria: { campo: 35, gado: 35, cozinha: 40, salao: 40 }, vez: [1, 1.25, 1.5],
  parte: [0.5, 0.5, 0.5, 0.6, 0.7, 0.8, 0.9],
  cartas: [7, 10, 13], carta: 0.05, // cada carta: +5% de trabalho da equipe inteira
  evoTrabalho: [1, 1.1, 1.2, 1.3], evoPreco: [0, 1, 2, 3], evoCartas: [0, 0, 1, 2], // cartas extras (dias 17 e 21)
};
const AREAS = ['campo', 'gado', 'cozinha', 'salao'];

function partida(n, h, evo, extra = {}, log = false) {
  const c = { ...PADRAO, ...extra }, [mC, mB, dinheiro] = c.equipe[n];
  let $ = dinheiro, fama = 50, bois = [4, 4, 2, 2], carne = 0, pao = 0, trigo = 1, milho = 1, pasto = 1, nm = 0, nf = 0, usou = false, divida = null, ritmo = 0;
  const g = { campo: 0, gado: 0, cozinha: 0, salao: 0 }, nv = { campo: 0, gado: 0, cozinha: 0, salao: 0 };
  const lista = (l, r, d) => d <= l.length ? l[d - 1] : l[l.length - 1] * r ** (d - l.length);
  const peso = d => c.rampa[d - 1] ?? 1;
  const D_ = (d, f, r) => {
    let b = lista(c.base, c.cresce, Math.min(d, c.virada)) * c.cresce2 ** Math.max(0, d - c.virada);
    const p = peso(d) + (n > 1 ? c.cresceEquipe * Math.max(0, Math.min(d, 16) - 6) : 0);
    return Math.max(Math.round(b * (1 + (mC - 1) * p) * (0.5 + f / 100)), Math.round(r * 0.7));
  };
  const contas = d => Math.round(lista(c.contas, c.cresceContas, d) * (1 + (mB - 1) * peso(d)));
  const pp = d => c.porPessoa.filter(x => d >= x[0]).pop()[1];
  const nCartas = d => c.cartas.filter(x => d >= x).length + [17, 21].slice(0, c.evoCartas[evo]).filter(x => d >= x).length;
  const seg = (a, d) => (a === 'campo' ? c.campo : a === 'gado' ? c.gado : a === 'cozinha' ? c.padeiro[nf] + c.fritar + c.montar
    : (c.atender + c.limpar) / pp(d)) / 10; // atender e limpar sao por pessoa, nao por hamburguer
  const cap = (d, G = g, V = nv) => { // hamburgueres por dia: cada area tem os seus, o jogador cobre o que faltar
    const bonus = 1 + nCartas(d) * c.carta, eu = c.segundosDia * h * n * c.evoTrabalho[evo] * bonus;
    let de = 0, ate = 600; while (de < ate) { const q = (de + ate + 1) >> 1; let falta = 0; for (const a of AREAS) falta += Math.max(0, q * seg(a, d) - G[a] * c.rende[V[a]] * bonus); if (falta > eu) ate = q - 1; else de = q; }
    return de;
  };
  const custoDe = (a, i, nivel, d) => c.diaria[a] * c.vez[i] * c.multDiaria[nivel] * (c.parte[d - 1] ?? 1);
  const folha = d => { let s = 0; for (const a of AREAS) for (let i = 0; i < g[a]; i++) s += custoDe(a, i, nv[a], d); return Math.round(s); };
  const preco = c.preco + c.gorjeta + c.evoPreco[evo];

  for (let d = 1; d <= 40; d++) {
    const D = D_(d, fama, ritmo), D2 = D_(d + 2, Math.min(100, fama + 10), D);
    const lucro = preco - c.boi / c.porBoi;
    // crescer a equipe so quando a proxima pessoa (ou nivel) se paga com o que se deixa de vender
    for (let v = 0; d >= 2 && v < 16 && cap(d) < D; v++) {
      let melhor = null, ganho = 0; const agora = Math.min(D, cap(d));
      for (const a of AREAS) {
        if (g[a] < 3) { const G = { ...g, [a]: g[a] + 1 }, x = (Math.min(D, cap(d, G)) - agora) * lucro - custoDe(a, g[a], nv[a], d); if (x > ganho) { ganho = x; melhor = () => { g[a]++; }; } }
        if (g[a] > 0 && nv[a] < 3 && $ > c.subir[nv[a]] + 60) {
          const V = { ...nv, [a]: nv[a] + 1 }; let dif = 0; for (let i = 0; i < g[a]; i++) dif += custoDe(a, i, nv[a] + 1, d) - custoDe(a, i, nv[a], d);
          const x = (Math.min(D, cap(d, g, V)) - agora) * lucro - dif - c.subir[nv[a]] / 4; if (x > ganho) { ganho = x; melhor = () => { $ -= c.subir[nv[a]]; nv[a]++; }; }
        }
      }
      if (!melhor) break; melhor();
    }
    const K = cap(d), noite = d === 1 ? 90 : 40, dia = noite + 90; // fila que sobra ao fechar vai embora
    let vend = 0, tm = 0, tf = 0, crua = 0; const falta = { carne: 0, moedor: 0, pao: 0, trabalho: 0 };
    const investir = () => {
      const livre = () => $ - Math.max(0, contas(d) + folha(d) - (Math.min(D, K) - vend) * lucro * 0.8);
      const alvo = Math.min(D2, K * 1.3), comprar = (p, f) => livre() >= p && (($ -= p), f(), true);
      if (trigo < c.camposTrigo && trigo * 24 + pao < alvo) comprar(100, () => trigo++);
      if (nm < 2 && 145 / c.moedor[nm] * 0.85 < alvo) comprar(c.precoMaquina[nm], () => nm++);
      if (nf < 2 && (145 / c.ciclo * c.forno[nf] * 0.85 < alvo || (D > K && $ > 300))) comprar(c.precoMaquina[nf], () => nf++);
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
      if (crua > 0 && ++tm >= c.moedor[nm]) { tm = 0; crua--; carne++; }
      if (++tf >= c.ciclo) { tf = 0; if (pao < Math.max(12, D2)) pao += Math.min(c.forno[nf], trigo * 20 / 120 * c.ciclo); }
      if (t < noite || t >= dia) continue;
      const chegaram = Math.min(D, Math.ceil(D * (t - noite + 1) / 75));
      if (chegaram > vend) {
        const pode = Math.floor(K * Math.min(1, (t - noite + 15) / 95));
        if (vend >= pode) falta.trabalho++; else if (carne < 1) falta[crua > 0 ? 'moedor' : 'carne']++; else if (pao < 1) falta.pao++;
        else { const k = Math.min(chegaram - vend, pode - vend, carne, Math.floor(pao)); vend += k; carne -= k; pao -= k; $ += k * preco; }
      }
    }
    carne += crua;
    $ -= contas(d) + folha(d); if (divida === d) { $ -= 180; divida = null; }
    ritmo = vend; const lim = v => Math.max(0, Math.min(100, v));
    fama = lim(fama + vend - 2 * (D - vend));
    if ($ < 0 && !usou) { $ += 150; usou = true; divida = d + 3; } else if ($ < 0) fama = lim(fama - Math.min(20, Math.ceil(-$ / 10)));
    if (log) console.log(`dia ${String(d).padStart(2)} pedidos ${String(D).padStart(3)} pessoas ${String(Math.round(D / pp(d))).padStart(3)} vendidos ${String(vend).padStart(3)} ${(vend < D ? Object.entries(falta).sort((a, b) => b[1] - a[1])[0][0] : 'ok').padEnd(8)} contas ${contas(d)} folha ${folha(d)} caixa ${Math.round($)} fama ${fama} equipe ${AREAS.map(a => g[a] + '/' + (nv[a] + 1)).join(' ')} moedor ${c.moedor[nm]} forno ${c.forno[nf]} pasto ${pasto} trigo ${trigo}`);
    if (fama <= 0) return d;
  }
  return 41;
}

const PERFIS = [['novato', 0.4, 0], ['medio', 0.6, 0], ['bom, meio evoluido', 0.75, 1], ['muito bom, evoluido', 0.85, 2], ['profissional, tudo', 1, 3], ['(profissional sem evoluir)', 1, 0]];
const META = [8, 13, 17, 21, 29, 20];
const tabela = e => PERFIS.map(p => [1, 2, 3, 4].map(n => partida(n, p[1], p[2], e)));
const erroDe = t => META.reduce((s, m, i) => s + t[i].reduce((r, x) => r + (x - m) ** 2, 0), 0);
if (require.main === module) {
  const busca = process.argv.find(a => a.startsWith('--busca='));
  if (busca) { // --busca=semente: procura por 45 s os numeros que chegam mais perto da META
    let r = Number(busca.slice(8)) * 7919 + 1; const sorte = () => (r = (r * 48271) % 2147483647) / 2147483647;
    const faixa = { cresce: [1.02, 1.12], cresce2: [1.02, 1.15], cresceContas: [1.02, 1.12], inicio: [1, 1.8], cresceEquipe: [0, 0.1], m1: [0.5, 1.1], m2: [1, 2], m3: [1.2, 2.8], m4: [1.4, 3.6], b1: [0.7, 1.2], b2: [1, 1.8], b3: [1, 2.4], b4: [1.2, 3], carta: [0.05, 0.2], evo: [0.3, 0.9] };
    const montar = x => ({ cresce: x.cresce, cresce2: x.cresce2, cresceContas: x.cresceContas, cresceEquipe: x.cresceEquipe, carta: x.carta,
      base: PADRAO.base.map((v, i) => Math.round(v * (1 + (x.inicio - 1) * Math.min(1, i / 5)))),
      evoTrabalho: [1, 1 + x.evo / 3, 1 + x.evo * 2 / 3, 1 + x.evo],
      equipe: { 1: [x.m1, x.b1, 200], 2: [x.m2, x.b2, 280], 3: [x.m3, x.b3, 360], 4: [x.m4, x.b4, 440] } });
    let x = {}, melhor = null, fim = Date.now() + 45000;
    for (const k in faixa) x[k] = faixa[k][0] + sorte() * (faixa[k][1] - faixa[k][0]);
    let e = 1e9, voltas = 0;
    while (Date.now() < fim) {
      const y = { ...x }; if (voltas++ > 0) for (const k in faixa) if (sorte() < 0.25) y[k] = Math.max(faixa[k][0], Math.min(faixa[k][1], y[k] + (sorte() + sorte() - 1) * 0.35 * (faixa[k][1] - faixa[k][0])));
      const t = tabela(montar(y)), v = erroDe(t);
      if (v <= e) { x = y; e = v; melhor = { erro: v, x: y, t, cfg: montar(y) }; }
    }
    console.log(JSON.stringify({ voltas, ...melhor }));
  } else {
    console.log('dias sobrevividos'.padEnd(30), '1 jog 2 jog 3 jog 4 jog');
    tabela({}).forEach((l, i) => console.log(PERFIS[i][0].padEnd(30), l.map(x => String(x).padStart(5)).join(' ')));
    if (process.argv.includes('--dias')) for (const [n, i] of [[1, 2], [4, 3], [4, 4]]) { console.log(`\n== ${n} jogador(es), ${PERFIS[i][0]}`); partida(n, PERFIS[i][1], PERFIS[i][2], {}, true); }
  }
}
module.exports = { partida, PADRAO, PERFIS, tabela };

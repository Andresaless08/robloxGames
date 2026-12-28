// Calibragem do plano novo (docs/09): boi que engorda, moedor e forno com melhorias.
// Uso: node ferramentas/simulador-plano.js [--dias]. Nada disto esta no jogo ainda.
// Anda de segundo em segundo; pedidos, contas, trabalho e funcionarios vem de simulador-economia.js.
const fs = require('fs'), path = require('path');
const base = fs.readFileSync(path.join(__dirname, 'simulador-economia.js'), 'utf8').split('function partida(')[0];
const { CFG, NIVEL, clientesDoDia, contasDoDia, diaria } =
  new Function('require', 'process', base + '\nreturn { CFG, NIVEL, clientesDoDia, contasDoDia, diaria };')(require, { argv: [], exit() {} });

const PADRAO = {
  boi: 25, curva: [[1, 1], [2, 2], [3, 4], [4, 7]], venderCom: 4, // minutos comendo -> carnes
  milhoPorMinuto: 2 / 3, // como hoje: 1 milho a cada 90 s
  moedor: [3, 2, 1], precoMoedor: [150, 300], // segundos por carne
  forno: [4, 8, 12], precoForno: [150, 300], ciclo: 9, // 5 s assando + abrir, sovar e recolher
  caminhao: 25, trigo: 20,
  // segundos de trabalho por 10 sanduiches que mudam no plano (ESTIMATIVA, medir quando existir):
  // fritar pega sozinho da geladeira; forno maior = menos massas a sovar; pratos dao mais limpeza
  seg: { chapeiro: 10, limpeza: 14 }, padeiro: [30, 22, 18],
};
const carnes = (c, min) => { let r = 0; for (const [m, q] of c.curva) if (min >= m - 1e-9) r = q; return r; };

function partida(n, h, extra = {}, log = false) {
  const c = { ...PADRAO, ...extra };
  let $ = CFG.equipe[n].dinheiro, fama = 50, trigo = 1, milho = 1, pasto = 1, nm = 0, nf = 0, ritmo = 0, usou = false, divida = null;
  let bois = [c.venderCom, c.venderCom, c.venderCom / 2, c.venderCom / 2], crua = 0, moida = 0, pao = 0, estrada = [];
  const seg10 = k => k === 'padeiro' ? c.padeiro[nf] : c.seg[k] ?? CFG.tarefas[k].seg;
  const func = Object.fromEntries(Object.keys(CFG.tarefas).map(k => [k, 0]));
  const quando = {};
  const capacidade = () => {
    const total = CFG.segundosDia * h * n; let feito = 0, seg = 0;
    while (feito < 400) {
      let s = 0; for (const k in CFG.tarefas) if (feito >= func[k] * NIVEL.atende * (c.equipe ?? 1)) s += seg10(k) / 10;
      if (seg + s > total) break; seg += s; feito++;
    }
    return feito;
  };
  const folha = d => Object.keys(func).reduce((s, k) => s + func[k] * diaria(k, d), 0);
  for (let d = 1; d <= 60; d++) {
    const D = clientesDoDia(d, n, fama, ritmo), D2 = clientesDoDia(d + 2, n, Math.min(100, fama + 10), D);
    if (d >= 2) for (let i = 0; i < 12 && capacidade() < D; i++) {
      const k = Object.keys(CFG.tarefas).sort((a, b) => func[a] * 100 - seg10(a) - (func[b] * 100 - seg10(b)))[0];
      if (folha(d) + diaria(k, d) > D * 4) break; func[k]++;
    }
    const cap = capacidade(), noite = d === 1 ? 90 : 40, dia = noite + 105;
    let vend = 0, tm = 0, tf = 0; const falta = { carne: 0, moedor: 0, pao: 0, trabalho: 0 };
    const investir = t => {
      const resta = Math.min(D, cap) - vend, reserva = Math.max(0, contasDoDia(d, n) + folha(d) - resta * 14 * 0.8);
      const livre = () => $ - reserva;
      const alvo = Math.min(D2, cap * 1.3);
      const comprar = (p, f) => { if (livre() >= p) { $ -= p; f(); return true; } return false; };
      if (trigo < 5 && trigo * c.trigo / 120 * 145 + pao < alvo) comprar(100, () => trigo++);
      if (nm < 2 && 145 / c.moedor[nm] * 0.85 < alvo) comprar(c.precoMoedor[nm], () => { nm++; (quando.moedor ??= []).push(d); });
      if (nf < 2 && (145 / c.ciclo * c.forno[nf] * 0.85 < alvo || (c.fornoCedo && D > cap))) comprar(c.precoForno[nf], () => { nf++; (quando.forno ??= []).push(d); });
      const porDia = carnes(c, c.venderCom) / (c.venderCom / (145 / 60)); // carnes por boi por dia
      const rebanho = Math.ceil((alvo * 1.15 - (crua + moida) * 0.5) / porDia);
      while (bois.length < rebanho) {
        if (bois.length >= pasto * 12) { if (pasto < 5 && comprar(100 + c.boi, () => { pasto++; bois.push(0); })) continue; break; }
        if (bois.length >= milho * 6 / c.milhoPorMinuto) { if (milho < 5 && comprar(100 + c.boi, () => { milho++; bois.push(0); })) continue; break; }
        if (!comprar(c.boi, () => bois.push(0))) break;
      }
    };
    for (let t = 0; t < dia; t++) {
      if (t % 30 === 0) investir(t);
      bois = bois.map(b => b + 1 / 60);
      const ficam = []; for (const b of bois) if (b >= c.venderCom) estrada.push({ t: c.caminhao, q: carnes(c, b) }); else ficam.push(b);
      bois = ficam;
      // aperto: gente na fila, nada de carne a caminho -> vende o mais gordo que ja rende algo
      const chegaram = t < noite ? 0 : Math.min(D, Math.ceil(D * (t - noite + 1) / 62));
      if (c.aperto && chegaram > vend && crua + moida + estrada.length === 0 && bois.length) {
        const i = bois.indexOf(Math.max(...bois)); if (bois[i] >= c.aperto) { estrada.push({ t: c.caminhao, q: carnes(c, bois[i]) }); bois.splice(i, 1); }
      }
      for (const e of estrada) if (--e.t <= 0) crua += e.q; estrada = estrada.filter(e => e.t > 0);
      if (crua > 0) { if (++tm >= c.moedor[nm]) { tm = 0; crua--; moida++; } }
      if (++tf >= c.ciclo) { tf = 0; if (pao < Math.max(12, D2)) pao += Math.min(c.forno[nf], trigo * c.trigo / 120 * c.ciclo); }
      if (chegaram > vend) {
        const pode = Math.floor(cap * Math.min(1, (t - noite + 20) / 100));
        if (vend >= pode) falta.trabalho++; else if (moida < 1) falta[crua > 0 ? 'moedor' : 'carne']++; else if (pao < 1) falta.pao++;
        else { const k = Math.min(chegaram - vend, pode - vend, moida, Math.floor(pao)); vend += k; moida -= k; pao -= k; $ += k * (CFG.preco + CFG.gorjeta); }
      }
    }
    const fo = folha(d); $ -= contasDoDia(d, n) + fo;
    if (divida === d) { $ -= CFG.devolve; divida = null; }
    ritmo = vend;
    const lim = v => Math.max(0, Math.min(100, v));
    fama = lim(fama + vend - 2 * (D - vend));
    if ($ < 0 && !usou) { $ += CFG.emprestimo; usou = true; divida = d + CFG.prazo; }
    else if ($ < 0) fama = lim(fama - Math.min(20, Math.ceil(-$ / 10)));
    if (log) console.log(`dia ${d} pedidos ${D} vendidos ${vend} falta ${vend < D ? Object.entries(falta).sort((a, b) => b[1] - a[1])[0][0] : '-'} | caixa ${Math.round($)} fama ${fama} | bois ${bois.length} pasto ${pasto} milho ${milho} trigo ${trigo} moedor ${c.moedor[nm]}s forno ${c.forno[nf]} equipe ${Object.values(func).reduce((a, b) => a + b)}`);
    if (fama <= 0) return { d, quando };
  }
  return { d: 60, quando };
}

const H = [0.4, 0.55, 0.7, 0.85, 1];
const linha = extra => [1, 2, 3, 4].map(n => H.map(h => partida(n, h, extra).d).join(' ')).join(' | ');
const media = extra => { let s = 0; for (const n of [1, 2, 3, 4]) for (const h of H) s += partida(n, h, extra).d; return (s / 20).toFixed(1); };
if (require.main === module) {
  console.log('dias: 1 | 2 | 3 | 4 jogadores, cada um com 40 55 70 85 100% de aproveitamento\n');
  const antigo = { boi: 20, curva: [[3, 5]], venderCom: 3, moedor: [0.1], forno: [99], precoMoedor: [], precoForno: [], seg: {}, padeiro: [30, 30, 30] };
  const ver = (nome, e) => console.log(nome.padEnd(38), media(e), ' ', linha(e));
  ver('regras de hoje', { ...antigo, moedor: [0.1, 0.1, 0.1], forno: [99, 99, 99], precoMoedor: [9e9, 9e9], precoForno: [9e9, 9e9] });
  ver('plano novo', {});
  console.log('\nvender sempre com'); for (const v of [2, 3, 4]) ver(`  ${v} min`, { venderCom: v });
  ver('  4 min, e com 2 no aperto', { aperto: 2 }); ver('  4 min, e com 3 no aperto', { aperto: 3 });
  console.log('\ncurvas'); for (const [nm, cu] of [['1 2 4 6', [1, 2, 4, 6]], ['1 2 4 7', [1, 2, 4, 7]], ['1 2 5 8', [1, 2, 5, 8]], ['1 2 4 8', [1, 2, 4, 8]]]) ver('  ' + nm, { curva: cu.map((q, i) => [i + 1, q]) });
  console.log('\nprecos das melhorias (as duas maquinas)'); for (const p of [[0, 0], [80, 160], [120, 240], [150, 300], [200, 400], [300, 600]]) ver('  ' + p.join(' e '), { precoMoedor: p, precoForno: p });
  console.log('  comprando o forno assim que o trabalho aperta:');
  for (const p of [[80, 160], [120, 240], [150, 300], [200, 400], [300, 600]]) ver('  forno ' + p.join(' e '), { precoForno: p, fornoCedo: true });
  ver('  sem melhorar nada', { precoMoedor: [9e9, 9e9], precoForno: [9e9, 9e9] });
  ver('  sem melhorar o moedor', { precoMoedor: [9e9, 9e9] }); ver('  sem melhorar o forno', { precoForno: [9e9, 9e9] });
  console.log('\nequipe por area rendendo mais (ninguem parado); N = nenhuma melhoria de maquina');
  for (const e of [1.5, 2, 2.5]) {
    ver(`  x${e} N`, { equipe: e, precoMoedor: [9e9, 9e9], precoForno: [9e9, 9e9] });
    for (const p of [[80, 160], [150, 300], [200, 400], [300, 600]]) ver(`  x${e} ${p.join(' e ')}`, { equipe: e, precoMoedor: p, precoForno: p });
    ver(`  x${e} 150/300 so moedor`, { equipe: e, precoForno: [9e9, 9e9] }); ver(`  x${e} 150/300 so forno`, { equipe: e, precoMoedor: [9e9, 9e9] });
    console.log('    quando (4 jog, 70%)', JSON.stringify(partida(4, 0.7, { equipe: e }).quando), '(1 jog, 70%)', JSON.stringify(partida(1, 0.7, { equipe: e }).quando));
  }
  console.log('\ndia de cada melhoria (70% e 100%)'); for (const n of [1, 2, 3, 4]) console.log(' ', n, JSON.stringify(partida(n, 0.7, { fornoCedo: true }).quando), JSON.stringify(partida(n, 1, { fornoCedo: true }).quando));
  if (process.argv.includes('--dias')) for (const n of [1, 4]) { console.log(`\n== ${n} jogador(es), 85%`); partida(n, 0.85, { fornoCedo: true }, true); }
}

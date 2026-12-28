// Simulador da economia da hamburgueria. Uso: node ferramentas/simulador-economia.js [--dias] [--nivel=N] [--cedo=N] [--cfg=arquivo.json]
// Serve para testar numeros ANTES de colocar no jogo. Modelo simplificado:
// nao simula caminhada nem fila, so producao, trabalho disponivel, dinheiro e fama.

const CFG = {
  clientesBase: [5, 6, 7, 9, 11, 13, 15, 17, 20, 23], crescClientes: 1.10, // Config.Pedidos; o crescimento vale depois do dia 10
  contasBase: [30, 30, 35, 40, 50, 60, 75, 90, 110, 130], crescContas: 1.15,
  equipe: { // jogadores: multiplicadores
    1: { clientes: 0.7, contas: 0.9, dinheiro: 200 },
    2: { clientes: 1.2, contas: 1.15, dinheiro: 280 },
    3: { clientes: 1.5, contas: 1.25, dinheiro: 360 },
    4: { clientes: 1.7, contas: 1.35, dinheiro: 440 },
  },
  rampa: [0, 0, 0.2, 0.4, 0.6, 0.8], // quanto do multiplicador de equipe vale nos dias 1-6 (depois = 1)
  gorjeta: 2, // por quem come sentado; o simulador supoe que todos sentam
  cresceEquipe: 0.06, desdeODia: 6, // em equipe, o ajuste de clientes cresce por dia (Config.Pedidos.equipeCresce)
  limite: { dia: 16, crescimento: 1.15 }, // daqui em diante os clientes disparam para todos (Config.Pedidos.limite)
  metaDoRitmo: 0.7, // os clientes do dia nunca ficam abaixo desta parte do que se vendeu ontem
  preco: 12, bezerro: 20, carnePorVaca: 5,
  // Crescimento por tempo. Um dia tem 145 s em que se trabalha (15 de fechamento + 40 de noite + 90 aberto):
  // vaca de 180 s fica pronta no dia seguinte; campo de 120 s rende 145/120 colheitas por dia.
  diasCrescer: 1,
  // campo e pasto vêm completos; `alimenta` = vacas que o campo de milho sustenta (2 milhos por vaca)
  trigo: { custo: 100, rende: 24 }, milho: { custo: 100, alimenta: 7.2 }, pasto: { custo: 100, vagas: 12 },
  famaInicial: 50, famaMax: 100, porAtendido: 1, porPerdido: 2, // Config.Fama, por sanduiche
  dividaPasso: 10, dividaTeto: 20, // caixa negativo no fim do dia: -1 de fama a cada $10, no maximo 20
  emprestimo: 150, devolve: 180, prazo: 3,
  // segundos de trabalho humano por 10 sanduiches, e o funcionario que elimina cada parte
  segundosDia: 110, // o restaurante aberto dura 90 s
  // salarios = Config.Funcionarios.papeis. O trigo inclui o deposito (farinha) e o padeiro o forno.
  tarefas: {
    atendente: { seg: 30, salario: 35 }, limpeza: { seg: 10, salario: 15 },
    trigo: { seg: 20, salario: 25 }, padeiro: { seg: 30, salario: 30 },
    milho: { seg: 10, salario: 20 }, vaqueiro: { seg: 15, salario: 35 },
    chapeiro: { seg: 20, salario: 25 }, montador: { seg: 14, salario: 30 }, // 1 s por sanduiche na mao (Config.Gestos.montar)
  },
  parteDaDiaria: [0.5, 0.5, 0.5, 0.6, 0.7, 0.8, 0.9], // Config.Funcionarios.parteDaDiaria
  // Config.Funcionarios.niveis: sanduiches por dia que cada um cobre e quanto multiplica a diaria.
  // Use --nivel=N (1 a 4). O custo de melhorar nao entra.
  niveis: [{ atende: 10, diaria: 0.8 }, { atende: 13, diaria: 1 }, { atende: 17, diaria: 1.2 }, { atende: 20, diaria: 1.4 }],
  liberaFuncionario: { 1: 2, 2: 2, 3: 2, 4: 2 },
};

const extra = process.argv.find(a => a.startsWith('--cfg='));
if (extra) { const o = JSON.parse(require('fs').readFileSync(extra.slice(6), 'utf8')); for (const k in o) CFG[k] = (typeof o[k] === 'object' && !Array.isArray(o[k])) ? { ...CFG[k], ...o[k] } : o[k]; }

const NIVEL = CFG.niveis[Number((process.argv.find(a => a.startsWith('--nivel=')) || '--nivel=1').slice(8)) - 1];

const CEDO = Number((process.argv.find(a => a.startsWith('--cedo=')) || '--cedo=0').slice(7));

const daLista = (l, cresc, d) => d <= l.length ? l[d - 1] : l[l.length - 1] * cresc ** (d - l.length);
// Mesmas contas de src/ReplicatedStorage/Compartilhado/Formulas.luau. Se um mudar, mude o outro.
const pesoEquipe = (chave, n, d) => {
  let peso = CFG.rampa[d - 1] ?? 1;
  if (chave === 'clientes' && n > 1) peso += CFG.cresceEquipe * Math.max(0, d - CFG.desdeODia);
  return 1 + (CFG.equipe[n][chave] - 1) * peso;
};
const limite = d => CFG.limite.crescimento ** Math.max(0, d - CFG.limite.dia);
const pedidosDoDia = (d, n, f) => Math.round(daLista(CFG.clientesBase, CFG.crescClientes, d) * limite(d) * pesoEquipe('clientes', n, d) * (0.5 + f / 100));
// mesma conta de Formulas.faixa (sem marketing): ritmo = quanto foi vendido ontem
const clientesDoDia = (d, n, f, ritmo) => Math.max(pedidosDoDia(d, n, f), Math.round(ritmo * CFG.metaDoRitmo));
const diaria = (k, d) => Math.round(CFG.tarefas[k].salario * NIVEL.diaria * (CFG.parteDaDiaria[d - 1] ?? 1)); // Formulas.diaria
const contasDoDia = (d, n) =>Math.round(daLista(CFG.contasBase, CFG.crescContas, d) * pesoEquipe('contas', n, d));

// --sem-funcionarios: como o jogo está antes da Etapa 4
if (process.argv.includes('--sem-funcionarios')) CFG.liberaFuncionario = { 1: 999, 2: 999, 3: 999, 4: 999 };

// --tabela: pedidos e contas dos dias 1 a 15 com fama 50, para conferir o jogo
if (process.argv.includes('--tabela')) {
  for (const n of [1, 2, 3, 4]) {
    const dias = Array.from({ length: 15 }, (_, i) => i + 1);
    console.log(`${n} pedidos ${dias.map(d => pedidosDoDia(d, n, 50)).join(' ')}`);
    console.log(`${n} contas ${dias.map(d => contasDoDia(d, n)).join(' ')}`);
  }
  process.exit(0);
}

function partida(n, habilidade, log) {
  const eq = CFG.equipe[n];
  let $ = eq.dinheiro, fama = CFG.famaInicial, trigo = 1, milho = 1, pasto = 1;
  let vacas = [1, 1, 2, 2], carne = 0, pao = 0, divida = null, usou = false;
  const func = Object.fromEntries(Object.keys(CFG.tarefas).map(k => [k, 0]));
  let ritmo = 0;
  const clientes = (d, f) => clientesDoDia(d, n, f, ritmo);
  const contasDia = d => contasDoDia(d, n);
  // capacidade de trabalho: cada sanduiche consome segundos das tarefas sem funcionario
  const capacidade = f => {
    const total = CFG.segundosDia * habilidade * n;
    let feito = 0, seg = 0;
    while (feito < 400) {
      let s = 0;
      for (const k in CFG.tarefas) {
        const gratis = f[k] * NIVEL.atende;
        if (feito >= gratis) s += CFG.tarefas[k].seg / 10;
      }
      if (seg + s > total) break;
      seg += s; feito++;
    }
    return feito;
  };

  for (let d = 1; d <= 60; d++) {
    const prontas = vacas.filter(x => x <= d).length;
    vacas = vacas.filter(x => x > d); carne += prontas * CFG.carnePorVaca;
    // contratar se o trabalho nao cobre os clientes de hoje
    // ninguem e dispensado (regra do jogo): quem foi contratado continua nos dias seguintes
    const precisa = Math.min(clientes(d, fama), carne);
    if (d >= CFG.liberaFuncionario[n]) {
      for (let i = 0; i < 12 && capacidade(func) < precisa; i++) {
        const k = Object.keys(CFG.tarefas)
          .sort((a, b) => func[a] * 100 - CFG.tarefas[a].seg - (func[b] * 100 - CFG.tarefas[b].seg))[0];
        const folha = Object.keys(func).reduce((s, j) => s + func[j] * diaria(j, d), 0);
        if (folha + diaria(k, d) > precisa * 4) break;
        func[k]++;
      }
    }
    // --cedo=N: contrata N funcoes no primeiro dia possivel e (o jogador que nao faz conta)
    if (CEDO > 0) for (const [i, k] of Object.keys(func).entries()) func[k] = d >= CFG.liberaFuncionario[n] && i < CEDO ? 1 : 0;
    // trigo rende no mesmo dia: cobrir primeiro o que da para vender hoje
    const vendavel = () => Math.min(clientes(d, fama), carne, capacidade(func));
    while (pao + trigo * CFG.trigo.rende < vendavel() && $ >= CFG.trigo.custo) { $ -= CFG.trigo.custo; trigo++; }
    // investir olhando 2 dias a frente
    const alvo = clientes(d + 2, Math.min(100, fama + 12));
    const jaVem = vacas.length;
    const folhaHoje = Object.keys(func).reduce((s, j) => s + func[j] * diaria(j, d), 0);
    const receita = Math.min(vendavel(), pao + trigo * CFG.trigo.rende) * (CFG.preco + CFG.gorjeta);
    const livre = () => Math.min($, $ + receita - contasDia(d) - folhaHoje);
    const chegaAmanha = vacas.filter(x => x === d + 1).length * CFG.carnePorVaca;
    const sobra = Math.max(0, carne + chegaAmanha - clientes(d, fama) - clientes(d + 1, fama)); // carne que resta ate d+2
    let compra = Math.max(0, Math.ceil((alvo - sobra) / CFG.carnePorVaca));
    while (compra > 0) {
      if (jaVem + compra > pasto * CFG.pasto.vagas) {
        if (livre() >= CFG.pasto.custo + CFG.bezerro) { $ -= CFG.pasto.custo; pasto++; continue; }
        compra--; continue;
      }
      if (jaVem + compra > milho * CFG.milho.alimenta) {
        if (livre() >= CFG.milho.custo + CFG.bezerro) { $ -= CFG.milho.custo; milho++; continue; }
        compra--; continue;
      }
      if (livre() < compra * CFG.bezerro) { compra--; continue; }
      break;
    }
    $ -= compra * CFG.bezerro;
    for (let i = 0; i < compra; i++) vacas.push(d + CFG.diasCrescer);
    pao += trigo * CFG.trigo.rende;

    const D = clientes(d, fama), cap = capacidade(func);
    const vend = Math.min(D, carne, pao, cap);
    const motivo = vend === D ? 'ok' : vend === cap ? 'trabalho' : vend === carne ? 'carne' : 'pao';
    carne -= vend; pao = Math.min(pao - vend, 20);
    const folha = Object.keys(func).reduce((s, j) => s + func[j] * diaria(j, d), 0);
    $ += vend * (CFG.preco + CFG.gorjeta) - contasDia(d) - folha;
    if (divida && d === divida) { $ -= CFG.devolve; divida = null; }
    ritmo = vend;
    const limitar = v => Math.max(0, Math.min(CFG.famaMax, v));
    fama = limitar(fama + CFG.porAtendido * vend - CFG.porPerdido * Math.max(0, D - vend));
    if ($ < 0 && !usou) { $ += CFG.emprestimo; usou = true; divida = d + CFG.prazo; } // no dia da oferta nao ha castigo
    else if ($ < 0) fama = limitar(fama - Math.min(CFG.dividaTeto, Math.ceil(-$ / CFG.dividaPasso)));
    if (log) console.log(`dia ${String(d).padStart(2)} | clientes ${String(D).padStart(3)} atendidos ${String(vend).padStart(3)} (${motivo.padEnd(8)}) | contas ${contasDia(d)} folha ${folha} | $${Math.round($)} | fama ${Math.round(fama)} | trigo ${trigo} milho ${milho} pasto ${pasto}`);
    if (fama <= 0) return { d, causa: 'fama' };
  }
  return { d: 60, causa: 'nao perdeu' };
}

console.log('Dias sobrevividos (linha = jogadores, coluna = aproveitamento do tempo)');
const niveis = [0.4, 0.55, 0.7, 0.85, 1.0];
console.log('      ' + niveis.map(h => `${Math.round(h * 100)}%`.padStart(14)).join(''));
for (const n of [1, 2, 3, 4])
  console.log(`${n} jog ` + niveis.map(h => { const r = partida(n, h); return `${r.d} ${r.causa}`.padStart(14); }).join(''));
if (process.argv.includes('--dias')) for (const n of [1, 4]) { console.log(`\n== ${n} jogador(es), 70%`); partida(n, 0.7, true); }

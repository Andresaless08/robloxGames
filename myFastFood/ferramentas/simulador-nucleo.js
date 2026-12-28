// Contas do simulador do My Fast Food. Usado pela pagina simulador.html e pelo Node:
//   node ferramentas/simulador-nucleo.js
// Tudo por minuto, em hamburgueres. Um pedido = 1 hamburguer.
// "Fama" nas listas = nota que libera cada melhoria (0.1 a 5.0).
(function (raiz) {
  const PADRAO = {
    // fama: cada cliente feliz da XP, mais XP quanto maior a fama; quem espera demais atrapalha
    famaInicial: 0.1, famaXp: [10, 12, 15, 20, 25], famaPrimeiro: 200, famaAumento: 13.2, famaPerda: 0.5,
    // humor (so no jogo): segundos de espera ate ficar triste e ate ficar furioso, com fama 0, 1, 2, 3 e 4
    esperaTriste: [120, 75, 60, 50, 40], esperaFurioso: [240, 150, 120, 100, 80], famaTriste: 50,
    chegamComeco: 5, chegamMaximo: 55,
    valorPedido: [14, 20, 32, 60, 120],
    dinheiroInicial: 60,
    // salao
    mesasPreco: [100, 100, 300, 300, 2000, 2000, 2000, 2000, 2000], // fixo por fase: uns 2 a 4 min de renda
    mesasPorFama: [3, 5, 10, 10, 10],
    pessoasPorMesa: 2.5,
    segundosNaMesa: 60,
    // delivery: bicicleta, van, caminhao
    veiculoPedidos: [5, 10, 25], veiculoPreco: [3500, 40000, 250000], veiculoFama: [2, 3, 4],
    // plantacoes: quanto cada campo guarda em cada nivel
    trigoCampos: 3, trigoValores: [12, 20, 45, 60, 100], trigoPrecos: [400, 12000, 60000, 300000], trigoFama: [1, 2, 3, 4],
    milhoCampos: 2, milhoValores: [12, 20, 45, 60], milhoPrecos: [2500, 20000, 200000], milhoFama: [2, 3, 4],
    segundosCrescer: 240, porColhida: 5, milhoPorBoi: 2,
    // gado
    currais: 2, boisValores: [3, 5, 8], boisPrecos: [600, 5000], boisFama: [1, 2],
    carnesValores: [5, 7, 10, 14], carnesPrecos: [15000, 80000, 300000], carnesFama: [2, 3, 4],
    segundosBoi: 180, precoBezerro: 20,
    comprarBoiSegundos: 4, comprarBoiFama: 1, // a partir desta fama o funcionario compra sozinho
    // maquinas
    fornoValores: [2, 4, 8, 12, 16], fornoPrecos: [500, 9000, 60000, 250000], fornoFama: [1, 2, 3, 4], segundosForno: 10,
    moedorValores: [6, 3, 1.5, 1, 0.7], moedorPrecos: [600, 10000, 60000, 250000], moedorFama: [1, 2, 3, 4],
    fritaValores: [2, 4, 8, 12, 16], fritaPrecos: [700, 12000, 60000, 250000], fritaFama: [1, 2, 3, 4], segundosFritar: 8,
    // funcionarios
    contratarPreco: [150, 600, 2500, 12000], contratarFama: [0.1, 0.1, 1, 2],
    funcCarrega: [3, 3, 4, 5, 6, 8, 10, 12, 16, 20],
    funcPrecos: [150, 330, 730, 1600, 3500, 7700, 17000, 37000, 82000],
    funcNivelPorFama: [2, 4, 6, 8, 10],
    funcVelocidade: 20, funcAproveita: 38,
    // skills sobem jogando, cada nivel pede um pouco mais de XP que o anterior
    jogCarregaInicial: 5, forcaNiveisPorItem: 4, agilidadePorNivel: 1,
    xpPorMinuto: 200, xpPrimeiroNivel: 300, xpAumento: 12, nivelMaximo: 50, jogAproveita: 75,
    // amigo ajuda com as skills dele, mas nao constroi
    amigos: 0, amigoNivel: 15,
    // objetos entre as famas: nome; fama que libera; preco; quanto aumenta a renda (%)
    extrasRetorno: 60,
    extras: `Lixeira; 0.3; 60; 2
Placa na calçada; 0.6; 80; 2
Caixa registradora; 0.8; 100; 2
Máquina de refrigerante; 1.2; 400; 5
Luminárias; 1.4; 200; 2
Rádio com música; 1.6; 230; 2
Toldo na entrada; 1.8; 260; 2
Vasos de planta; 2.1; 350; 2
Ventilador de teto; 2.3; 450; 2
Máquina de sorvete; 2.5; 1500; 5
Uniforme novo; 2.7; 600; 2
Letreiro luminoso; 2.9; 700; 2
Bancos na calçada; 3.1; 1300; 2
Aquário; 3.3; 1500; 2
Parquinho; 3.5; 4500; 5
Quadros na parede; 3.6; 2000; 2
Fonte na entrada; 3.8; 2300; 2
Tapete vermelho; 3.9; 2500; 2
Máquina de milk-shake; 4.1; 13000; 5
Painel de pedidos; 4.2; 5500; 2
Jardim; 4.3; 5800; 2
Fliperama; 4.4; 6000; 2
Telão; 4.5; 6500; 2
Cobertura das vagas; 4.6; 7000; 2
Hambúrguer gigante no telhado; 4.7; 20000; 5
Fogos na entrada; 4.8; 8000; 2
Estátua do dono; 4.9; 8500; 2`,
    // a compra enorme, em partes: nome; fama que libera; preco; producao a mais das maquinas (%); pedidos de delivery a mais por minuto
    // parte com producao maior que zero e um robo: trabalha como um funcionario de nivel maximo, mas para de vez em quando (bateria ou defeito)
    roboParaMin: 8, roboParaMax: 13, trocarSegundos: 12, // a conta usa a media do sorteio
    projeto: `Segundo caminhão; 4.5; 250000; 0; 25
Robô do campo; 4.6; 300000; 10; 0
Robô do gado; 4.7; 400000; 10; 0
Robô da cozinha; 4.8; 500000; 10; 5
Robô do salão e delivery; 4.9; 600000; 10; 5`,
    // caminhada de ida e volta, em segundos
    andarCampo: 6, andarCozinha: 3, andarSalao: 3,
  };
  const VEICULOS = ["Bicicleta do delivery", "Van do delivery", "Caminhão do delivery"];
  const ETAPAS = ["clientes", "trigo", "milho", "gado", "forno", "moedor", "fritadeira", "trabalho"];
  const NOMES = { clientes: "clientes", trigo: "trigo", milho: "milho", gado: "gado", forno: "forno", moedor: "moedor", fritadeira: "fritadeira", trabalho: "mão de obra" };
  const QUASE = 1e-6;

  function lerProjeto(texto) {
    return texto.split("\n").map((l) => l.trim()).filter(Boolean).map((l) => {
      const [nome, ...n] = l.split(";").map((t) => t.trim());
      const [fama, preco, producao, pedidos] = n.map(Number);
      return nome && n.length === 4 && n.every((t) => t !== "" && Number(t) >= 0) ? { nome, fama, preco, producao, pedidos } : null;
    });
  }
  function lerExtras(texto) {
    return texto.split("\n").map((l) => l.trim()).filter(Boolean).map((l) => {
      const [nome, fama, preco, bonus] = l.split(";").map((t) => t.trim());
      const item = { nome, fama: Number(fama), preco: Number(preco), bonus: Number(bonus) };
      return nome && bonus !== undefined && [item.fama, item.preco, item.bonus].every((n) => isFinite(n) && n >= 0) ? item : null;
    });
  }

  function nivelDaSkill(p, minuto) {
    let resta = p.xpPorMinuto * minuto, pede = p.xpPrimeiroNivel, n = 1;
    while (n < p.nivelMaximo && resta >= pede) { resta -= pede; pede *= 1 + p.xpAumento / 100; n++; }
    return n;
  }
  const carregaNo = (p, nivel) => p.jogCarregaInicial + Math.floor((nivel - 1) / p.forcaNiveisPorItem);
  const fase = (e) => Math.min(4, Math.floor(e.fama + QUASE));
  const chegam = (p, fama) => p.chegamComeco + (p.chegamMaximo - p.chegamComeco) * (fama - p.famaInicial) / (5 - p.famaInicial);
  const noSalao = (p, e) => Math.min(e.mesas * p.pessoasPorMesa * 60 / p.segundosNaMesa, chegam(p, e.fama));
  const noDelivery = (p, e) => p.veiculoPedidos.slice(0, e.veiculos).reduce((a, b) => a + b, 0) + (e.pedidosMais || 0);

  // Segundos de trabalho para um hamburguer sair, levando `carga` itens por viagem.
  function trabalho(p, carga, e, passo) {
    const campo = p.andarCampo / passo, cozinha = p.andarCozinha / passo, salao = p.andarSalao / passo;
    const colher = 2 / Math.min(p.porColhida, carga);
    const carnes = p.carnesValores[e.carnes];
    const parteSalao = noSalao(p, e) / (noSalao(p, e) + noDelivery(p, e));
    return colher + (campo + 1.5 + cozinha + 1) / carga                                   // trigo e moinho
      + p.milhoPorBoi / carnes * (colher + (campo + 1) / carga)                           // milho
      + (e.fama + QUASE < p.comprarBoiFama ? p.comprarBoiSegundos / carnes : 0)            // comprar bezerro na mao
      + 1.5 / carnes + (campo + 2) / carga                                                // boi e carne
      + 2 / p.fornoValores[e.forno] + (4 + cozinha) / p.fritaValores[e.frita] + 1         // cozinha
      + parteSalao * (3.2 + 2 * salao) / p.pessoasPorMesa                                 // servir e limpar
      + (1 - parteSalao) * (cozinha + 2) / carga;                                         // embalar e levar a doca
  }

  function capacidades(p, e) {
    const crescer = p.segundosCrescer / 60, carnes = p.carnesValores[e.carnes];
    const baterias = (e.robos || 0) * p.trocarSegundos / ((p.roboParaMin + p.roboParaMax) / 2); // segundos por minuto
    const pessoa = (nivel, ocupado = 0) => Math.max(0, 60 * p.jogAproveita / 100 - ocupado) / trabalho(p, carregaNo(p, nivel), e, 1 + p.agilidadePorNivel / 100 * (nivel - 1));
    const melhor = p.funcCarrega.length - 1;
    const equipe = [...e.func, ...Array(e.robos || 0).fill(melhor)].reduce((t, nivel) => t +
      60 * p.funcAproveita / 100 * (1 + p.funcVelocidade / 100 * nivel) / trabalho(p, p.funcCarrega[nivel], e, 1), 0);
    const c = {
      clientes: noSalao(p, e) + noDelivery(p, e),
      trigo: p.trigoCampos * p.trigoValores[e.trigo] / crescer,
      milho: p.milhoCampos * p.milhoValores[e.milho] / crescer * carnes / p.milhoPorBoi,
      gado: p.currais * p.boisValores[e.bois] * carnes * 60 / p.segundosBoi,
      forno: p.fornoValores[e.forno] * 60 / (p.segundosForno + 2.5),
      moedor: 60 / p.moedorValores[e.moedor],
      fritadeira: p.fritaValores[e.frita] * 60 / (p.segundosFritar + 2),
      trabalho: pessoa(nivelDaSkill(p, e.minuto), baterias) + p.amigos * pessoa(p.amigoNivel) + equipe,
      soEquipe: equipe,
    };
    for (const k in c) if (!["clientes", "trabalho", "soEquipe"].includes(k)) c[k] *= 1 + (e.producaoMais || 0) / 100;
    return c;
  }
  const ritmo = (c) => Math.min(...ETAPAS.map((k) => c[k]));
  const maisFraco = (c) => ETAPAS.reduce((a, b) => (c[b] < c[a] - 1e-9 ? b : a));

  function opcoes(p, e, falta) {
    const lista = [];
    const por = (nome, preco, libera, faz) => {
      if (preco !== undefined && e.fama + QUASE >= (libera || 0)) lista.push({ nome, preco, faz });
    };
    const subir = (chave, campo, nome) => {
      const n = e[campo], v = p[chave + "Valores"];
      if (n < v.length - 1) por(`${nome}: ${v[n]} → ${v[n + 1]}`, p[chave + "Precos"][n], p[chave + "Fama"][n], (x) => x[campo]++);
    };
    if (falta === "clientes") {
      if (e.mesas < p.mesasPorFama[fase(e)]) por(`${e.mesas + 1}ª mesa`, p.mesasPreco[e.mesas - 1], 0, (x) => x.mesas++);
      if (e.veiculos < p.veiculoPedidos.length)
        por(VEICULOS[e.veiculos] || `${e.veiculos + 1}º veículo`, p.veiculoPreco[e.veiculos], p.veiculoFama[e.veiculos], (x) => x.veiculos++);
    }
    if (falta === "trigo") subir("trigo", "trigo", "Trigo por campo");
    if (falta === "milho") subir("milho", "milho", "Milho por campo");
    if (falta === "milho" || falta === "gado") subir("carnes", "carnes", "Carnes por boi");
    if (falta === "gado") subir("bois", "bois", "Bois por curral");
    if (falta === "forno") subir("forno", "forno", "Pães por fornada");
    if (falta === "moedor") subir("moedor", "moedor", "Moedor (segundos)");
    if (falta === "fritadeira") subir("frita", "frita", "Carnes na fritadeira");
    if (falta === "trabalho") {
      const n = e.func.length;
      if (n < p.contratarPreco.length) por(`Contratar o ${n + 1}º funcionário`, p.contratarPreco[n], p.contratarFama[n], (x) => x.func.push(0));
      if (n) {
        const i = e.func.indexOf(Math.min(...e.func)), nivel = e.func[i];
        if (nivel + 1 < Math.min(p.funcNivelPorFama[fase(e)], p.funcCarrega.length))
          por(`${i + 1}º funcionário: nível ${nivel + 1} → ${nivel + 2}`, p.funcPrecos[nivel], 0, (x) => x.func[i]++);
      }
    }
    return lista;
  }

  // Joga minuto a minuto: junta dinheiro para o que esta faltando e ganha fama atendendo.
  function simular(p) {
    const e = { fama: p.famaInicial, mesas: 1, veiculos: 0, trigo: 0, milho: 0, bois: 0, carnes: 0, forno: 0, moedor: 0, frita: 0, minuto: 0, func: [], producaoMais: 0, pedidosMais: 0, robos: 0 };
    const partes = lerProjeto(p.projeto).filter(Boolean);
    const PASSO = 0.25, LIMITE = 60 * 300, compras = [], fases = [];
    const extras = lerExtras(p.extras).filter(Boolean);
    let bonus = 0;
    const copia = (o) => JSON.parse(JSON.stringify(o));
    const passos = Math.round((5 - p.famaInicial) * 10);
    let minuto = 0, caixa = p.dinheiroInicial, pontos = 0, ponto = 0, inicio = 0, gasto = 0, maior = 0, ultima = 0, parado = 0, contadas = 0, cincoEm = null;
    const lucro = () => p.valorPedido[fase(e)] * (1 + bonus / 100) - p.precoBezerro / p.carnesValores[e.carnes];
    const erro = (texto) => ({ erro: texto, compras, fases, minuto });

    const escolher = (c, falta) => opcoes(p, e, falta).map((o) => {
      const x = copia(e); o.faz(x);
      return { ...o, nota: (capacidades(p, x)[falta] - c[falta]) / Math.max(1, o.preco) };
    }).filter((o) => o.nota > QUASE * QUASE).sort((a, b) => b.nota - a.nota)[0];

    const fecharFase = () => {
      const c = capacidades(p, e), skill = nivelDaSkill(p, minuto);
      fases.push({ fase: fase(e), minutos: minuto - inicio, gasto, maior: Math.max(maior, minuto - ultima), novas: compras.length - contadas, parado, caixa, cap: c, ritmo: ritmo(c), renda: ritmo(c) * lucro(),
        delivery: noDelivery(p, e) / c.clientes, equipe: Math.min(1, c.soEquipe / ritmo(c)), skill, carrega: carregaNo(p, skill), nivel: copia(e) });
      inicio = minuto; gasto = 0; maior = 0; parado = 0; ultima = minuto; contadas = compras.length + 1; // o marco da fama tambem e novidade
    };

    while (minuto < LIMITE) {
      const c = capacidades(p, e), falta = maisFraco(c), atende = ritmo(c);
      const parte = partes[0];
      const alvo = escolher(c, falta) || (parte && e.fama + QUASE >= parte.fama ? {
        nome: `◆ ${parte.nome}`, preco: parte.preco, projeto: true,
        faz: (x) => { x.producaoMais += parte.producao; x.pedidosMais += parte.pedidos; if (parte.producao > 0) x.robos++; partes.shift(); },
      } : undefined);
      const i = extras.findIndex((x) => e.fama + QUASE >= x.fama && caixa >= x.preco
        && x.preco <= p.extrasRetorno * atende * p.valorPedido[fase(e)] * x.bonus / 100);
      if (i >= 0) {
        const [x] = extras.splice(i, 1), espera = minuto - ultima;
        caixa -= x.preco; gasto += x.preco; maior = Math.max(maior, espera); ultima = minuto; bonus += x.bonus;
        compras.push({ minuto, fama: e.fama, nome: x.nome, preco: x.preco, espera, motivo: "objeto novo", ritmo: atende, renda: atende * lucro(), extra: true });
        continue;
      }
      if (alvo && caixa >= alvo.preco) {
        const espera = minuto - ultima;
        caixa -= alvo.preco; gasto += alvo.preco; maior = Math.max(maior, espera); ultima = minuto;
        alvo.faz(e);
        const novo = ritmo(capacidades(p, e));
        compras.push({ minuto, fama: e.fama, nome: alvo.nome, preco: alvo.preco, espera, motivo: alvo.projeto ? "grande compra" : NOMES[falta], ritmo: novo, renda: novo * lucro() });
        continue;
      }
      if (cincoEm !== null && !alvo) break;
      const dinheiro = atende * lucro(), fama = p.famaXp[fase(e)] * (atende - p.famaPerda * Math.max(0, c.clientes - e.pedidosMais - atende));
      if (!(dinheiro > 0)) return erro("O restaurante não ganha dinheiro com estes números.");
      if (!alvo) {
        parado += PASSO;
        if (!(fama > 0) && parado > 600) return erro(`A fama parou em ${e.fama.toFixed(1)}: muita gente fica sem atendimento e não há o que comprar para resolver.`);
      }
      minuto += PASSO; e.minuto = minuto; caixa += dinheiro * PASSO;
      if (cincoEm !== null) continue;
      pontos = Math.max(0, pontos + fama * PASSO);
      for (let pede; cincoEm === null && pontos >= (pede = p.famaPrimeiro * (1 + p.famaAumento / 100) ** ponto);) {
        pontos -= pede; ponto++;
        const nova = ponto >= passos ? 5 : Math.round((p.famaInicial + ponto / 10) * 10) / 10;
        if (nova >= 5 || Math.floor(nova + QUASE) > fase(e)) {
          fecharFase();
          compras.push({ minuto, fama: nova, nome: `★ Fama ${nova.toFixed(1)}`, preco: 0, espera: 0, motivo: "clientes atendidos", ritmo: atende, renda: dinheiro, marco: true });
        }
        e.fama = nova;
        if (nova >= 5) cincoEm = minuto;
      }
    }
    if (cincoEm === null) return erro("A fama não chega a 5.0 em 300 horas com estes números.");
    const c = capacidades(p, e);
    return { compras, fases, minuto: cincoEm, horas: cincoEm / 60, tudoComprado: Math.max(cincoEm, minuto), caixa, semBateria: ritmo(capacidades(p, { ...e, robos: 0, producaoMais: 0 })), final: { cap: c, ritmo: ritmo(c), renda: ritmo(c) * lucro(), equipe: Math.min(1, c.soEquipe / ritmo(c)), nivel: copia(e) } };
  }

  const api = { PADRAO, simular, capacidades, nivelDaSkill, lerExtras, lerProjeto, ETAPAS, NOMES };
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  else raiz.Simulador = api;

  if (typeof require !== "undefined" && typeof module !== "undefined" && require.main === module) {
    const r = simular(PADRAO);
    for (const c of r.compras)
      console.log(String(Math.round(c.minuto)).padStart(5), c.fama.toFixed(1), c.nome.padEnd(34), String(c.preco).padStart(7), `espera ${c.espera.toFixed(0)}`.padEnd(11), c.motivo.padEnd(18), c.ritmo.toFixed(1), Math.round(c.renda));
    for (const s of r.fases)
      console.log(`fama ${s.fase}.x: ${(s.minutos / 60).toFixed(1)}h gasto ${s.gasto} espera ${s.maior.toFixed(0)} parado ${s.parado.toFixed(0)} caixa ${Math.round(s.caixa)} compras ${s.novas} mesas ${s.nivel.mesas} equipe ${(s.equipe * 100).toFixed(0)}% |`, ETAPAS.map((k) => k + " " + s.cap[k].toFixed(0)).join(", "));
    if (r.final) console.log("final:", ETAPAS.map((k) => k + " " + r.final.cap[k].toFixed(0)).join(", "), "renda", Math.round(r.final.renda));
    console.log(r.erro || `fama 5.0 em ${r.horas.toFixed(1)}h; tudo comprado em ${(r.tudoComprado / 60).toFixed(1)}h, sobra $${Math.round(r.caixa)}; producao sem trocar bateria ${r.semBateria && r.semBateria.toFixed(1)}; equipe no fim ${r.final && Math.round(r.final.equipe * 100)}%`);
  }
})(typeof window !== "undefined" ? window : globalThis);

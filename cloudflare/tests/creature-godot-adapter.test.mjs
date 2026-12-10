import test from "node:test";
import assert from "node:assert/strict";
import { adaptarCriaturaParaGodot, autenticarServidorComLease, raridadeParaGodot } from "../worker.js";

test("normaliza todas as raridades do gerador para o catálogo Godot", () => {
  const casos = {
    COMUM: "comum",
    INCOMUM: "incomum",
    RARO: "raro",
    "ÉPICO": "epico",
    "LENDÁRIO": "lendario",
    "MÍTICO": "mitico",
    MUNDO: "divino"
  };
  for (const [entrada, esperado] of Object.entries(casos)) {
    assert.equal(raridadeParaGodot(entrada), esperado, entrada);
  }
});

test("adapta criatura gerada ao contrato do catálogo sem perder dados originais", () => {
  const origem = {
    id: "criatura_teste_001",
    nome: "Guardião da Clareira",
    raridade: "ÉPICO",
    ecologia: {
      papelEcologico: "herbivoro", dieta: "vegetais",
      populacao: { quantidadeInicial: 4, minima: 2, maxima: 10, nascimentosPorDia: 0.2, mortesPorDia: 0.1 },
      habitatsAlternativos: [], habitatsPredacao: [], especiesPresas: [], especiesPredadoras: [],
      especiesNecrófagas: [], consumoCarcacaPorIndividuoDia: 0,
      recursosAmbientais: [], carcaca: {}, rotasMigracao: [], territorio: {}
    },
    habilidades: ["Brasa viva", "Olhos arcanos"],
    drops: [{
      itemId: "escama_arcana",
      nome: "Escama arcana",
      tipo: "MATERIAL",
      familiaMaterialId: "escama",
      parteCorporal: "escamas",
      raridade: "LENDÁRIO",
      chancePercentual: 12.5,
      quantidadeMinima: 1,
      quantidadeMaxima: 2
    }]
  };
  const contexto = {
    ecosystemId: "floresta_arcana",
    biome: "clareira_inicial",
    habitat: "clareira",
    isBoss: false
  };

  const adaptada = adaptarCriaturaParaGodot(origem, contexto);

  assert.equal(adaptada.id, origem.id);
  assert.equal(adaptada.raridade, "epico");
  assert.deepEqual(adaptada.ecologia, origem.ecologia);
  assert.equal(adaptada.ecossistemaId, "floresta_arcana");
  assert.equal(adaptada.bioma, "clareira_inicial");
  assert.equal(adaptada.habitat, "clareira");
  assert.deepEqual(adaptada.habilidadesTexto, ["Brasa viva", "Olhos arcanos"]);
  assert.deepEqual(adaptada.habilidades, [
    { id: "habilidade_1_brasa_viva", nome: "Brasa viva" },
    { id: "habilidade_2_olhos_arcanos", nome: "Olhos arcanos" }
  ]);
  assert.equal(adaptada.tabelaDrops[0].raridade, "lendario");
  assert.equal(adaptada.tabelaDrops[0].familiaMaterialId, "escama");
  assert.equal(adaptada.tabelaDrops[0].parteCorporal, "escamas");
  assert.equal(adaptada.tabelaDrops[0].chance, 0.125);
  assert.equal(adaptada.tabelaDrops[0].quantidadeMinima, 1);
  assert.equal(adaptada.tabelaDrops[0].quantidadeMaxima, 2);
  assert.equal(adaptada.chefe, false);
  assert.equal(adaptada.iconePath, "");
  assert.equal(adaptada.detalhePath, "");
  assert.equal(origem.raridade, "ÉPICO");
  assert.deepEqual(origem.habilidades, ["Brasa viva", "Olhos arcanos"]);
});

test("preserva drops de equipamento no formato de tabela aceito pelo catálogo", () => {
  const origem = {
    id: "criatura_teste_equipamento",
    raridade: "MÍTICO",
    habilidades: ["Corte ancestral"],
    ataques: [{ id: "corte", danoBase: 12 }],
    drops: [{
      itemId: "lamina_guardiao",
      nome: "Lâmina do guardião",
      tipo: "EQUIPAMENTO",
      raridade: "ÉPICO",
      chancePercentual: 100,
      quantidadeMinima: 1,
      quantidadeMaxima: 1,
      tipoEquipamento: "WEAPON",
      raridadeEquipamento: "EPIC",
      rankEquipamento: "A",
      nivelRequerido: 40,
      atributos: { strength: 10 },
      efeitoEspecial: "Corte de energia"
    }]
  };
  const contexto = {
    ecosystemId: "floresta_arcana",
    biome: "clareira_inicial",
    habitat: "clareira",
    isBoss: true
  };

  const adaptada = adaptarCriaturaParaGodot(origem, contexto);
  const drop = adaptada.tabelaDrops[0];

  assert.equal(adaptada.raridade, "mitico");
  assert.deepEqual(adaptada.ataques, origem.ataques);
  assert.equal(drop.itemId, "lamina_guardiao");
  assert.equal(drop.categoria, "equipamento");
  assert.equal(drop.raridade, "epico");
  assert.equal(drop.chance, 1);
  assert.equal(drop.quantidadeMinima, 1);
  assert.equal(drop.quantidadeMaxima, 1);
  assert.equal(drop.tipoEquipamento, "WEAPON");
  assert.equal(drop.raridadeEquipamento, "EPIC");
  assert.equal(drop.rankEquipamento, "A");
  assert.equal(drop.nivelRequerido, 40);
  assert.deepEqual(drop.atributos, { strength: 10 });
  assert.equal(drop.efeitoEspecial, "Corte de energia");
});

test("não inventa ecologia nem população para espécies geradas", () => {
  const origem = {
    id: "criatura_sem_ecologia",
    nome: "Vigia Nebuloso",
    raridade: "RARO",
    habilidades: ["Véu de névoa"],
    drops: []
  };
  const contexto = {
    ecosystemId: "floresta_arcana",
    biome: "clareira_inicial",
    habitat: "clareira",
    isBoss: false
  };

  const adaptada = adaptarCriaturaParaGodot(origem, contexto);

  assert.equal(adaptada.ecossistemaId, contexto.ecosystemId);
  assert.equal(adaptada.bioma, contexto.biome);
  assert.equal(adaptada.habitat, contexto.habitat);
  assert.equal(Object.hasOwn(adaptada, "ecologia"), false);
  assert.equal(Object.hasOwn(adaptada, "populacao"), false);
  assert.equal(Object.hasOwn(adaptada, "territorio"), false);
});


test("valida limites de equipamentos e recompensa obrigatória de chefes", async () => {
  const { validGeneratedCreature } = await import("../worker.js");
  const atributos = {
    strength: 0, intelligence: 0, agility: 0, vitality: 0,
    spirit: 0, physicalDamage: 0, magicalDamage: 0, defense: 0
  };
  const ataque = {
    id: "ataque_teste", nome: "Golpe", descricao: "Golpe de teste",
    tipoDano: "fisico", elemento: "neutro", danoBase: 10, multiplicador: 1,
    custoMana: 0, custoManaMinimo: 0, custoManaMaximo: 0,
    efeitos: [], duracaoTurnos: 0, chanceAplicacao: 0, chanceUso: 100,
    turnosCarregamento: 0, turnosRecarga: 1, podeSerInterrompida: true
  };
  const material = {
    itemId: "fibra_teste", nome: "Fibra", descricao: "Material de teste",
    tipo: "MATERIAL", familiaMaterialId: "tecido", parteCorporal: "pele", raridade: "COMUM", chancePercentual: 50, garantido: false,
    quantidadeMinima: 1, quantidadeMaxima: 2, tipoEquipamento: "",
    raridadeEquipamento: "", rankEquipamento: "E", nivelRequerido: 1,
    atributos: { ...atributos }, efeitoEspecial: ""
  };
  const material2 = { ...material, itemId: "osso_teste", nome: "Osso", familiaMaterialId: "osso", parteCorporal: "ossos" };
  const material3 = { ...material, itemId: "garra_teste", nome: "Garra", familiaMaterialId: "garra", parteCorporal: "garras" };
  const criatura = {
    nome: "Sentinela", descricao: "Criatura de teste", rank: "E", nivel: 1,
    vidaMaxima: 20, ataque: 3, defesa: 1, manaMaxima: 0, agilidade: 2,
    poderMagico: 0, experienciaBase: 5, perigo: 1, bioma: "clareira_inicial",
    habitat: "clareira", raridade: "COMUM",
    anatomia: { partesCorporais: ["pele", "ossos", "presas", "garras", "glandulas"] },
    ecologia: {
      papelEcologico: "herbivoro", dieta: "vegetais",
      populacao: { quantidadeInicial: 4, minima: 2, maxima: 12, nascimentosPorDia: 0.2, mortesPorDia: 0.1 },
      habitatsAlternativos: [], habitatsPredacao: [], especiesPresas: [], especiesPredadoras: [],
      especiesNecrófagas: [], consumoCarcacaPorIndividuoDia: 0,
      recursosAmbientais: [], carcaca: {}, rotasMigracao: [], territorio: {}
    },
    habilidades: ["Investida"], ataques: [{ ...ataque }], drops: [{ ...material }, material2, material3]
  };
  const contexto = { rank: "E", biome: "clareira_inicial", habitat: "clareira", variationSlot: "fauna_herbivoro_00", ecosystemId: "floresta_arcana", isBoss: false };

  assert.equal(validGeneratedCreature(criatura, contexto), true);
  assert.equal(validGeneratedCreature({
    ...criatura,
    ecologia: { ...criatura.ecologia, papelEcologico: "predador", dieta: "carne" }
  }, contexto), false);
  assert.equal(validGeneratedCreature({
    ...criatura, habitat: "agua_doce"
  }, { ...contexto, habitat: "agua_doce", variationSlot: "fauna_herbivoro_00" }), false);
  assert.equal(validGeneratedCreature(criatura, {
    ...contexto, variationSlot: "fauna_aquatico_00"
  }), false);
  assert.equal(validGeneratedCreature({
    ...criatura, habitat: "agua_doce",
    ecologia: { ...criatura.ecologia, papelEcologico: "aquatico", dieta: "recursos_aquaticos" }
  }, { ...contexto, habitat: "agua_doce", variationSlot: "fauna_aquatico_00" }), true);
  assert.equal(validGeneratedCreature({
    ...criatura, habitat: "mar_aberto",
    ecologia: { ...criatura.ecologia, papelEcologico: "aquatico", dieta: "recursos_aquaticos" }
  }, { ...contexto, ecosystemId: "mar_eternal", habitat: "mar_aberto", variationSlot: "fauna_pelagico_00" }), true);
  assert.equal(validGeneratedCreature(criatura, {
    ...contexto, ecosystemId: "mar_eternal", habitat: "mar_aberto", variationSlot: "fauna_herbivoro_00"
  }), false);
  assert.equal(validGeneratedCreature({
    ...criatura,
    ecologia: { ...criatura.ecologia, populacao: { ...criatura.ecologia.populacao, maxima: 25 } }
  }, contexto), false);
  assert.equal(validGeneratedCreature({
    ...criatura,
    ecologia: { ...criatura.ecologia, populacao: { ...criatura.ecologia.populacao, quantidadeInicial: 7 } }
  }, contexto), false);
  assert.equal(validGeneratedCreature({
    ...criatura,
    ecologia: { ...criatura.ecologia, populacao: { ...criatura.ecologia.populacao, quantidadeInicial: 13 } }
  }, contexto), false);
  assert.equal(validGeneratedCreature({
    ...criatura,
    ecologia: { ...criatura.ecologia, papelEcologico: "predador", dieta: "vegetais" }
  }, contexto), false);
  assert.equal(validGeneratedCreature({
    ...criatura,
    ecologia: { ...criatura.ecologia, territorio: { centro: { x: 1200, y: 800 }, raio: 300 } }
  }, contexto), false);
  assert.equal(validGeneratedCreature(criatura, { ...contexto, isBoss: true }), false);

  // A raridade do material não pode ultrapassar o teto do rank da criatura.
  const materialIncomum = { ...material, raridade: "INCOMUM" };
  assert.equal(validGeneratedCreature({ ...criatura, drops: [materialIncomum, material2, material3] }, contexto), false);
  assert.equal(validGeneratedCreature(
    { ...criatura, rank: "D", drops: [materialIncomum, material2, material3] },
    { ...contexto, rank: "D" }
  ), true);

  const materialRaro = { ...material, raridade: "RARO" };
  assert.equal(validGeneratedCreature(
    { ...criatura, rank: "D", drops: [materialRaro, material2, material3] },
    { ...contexto, rank: "D" }
  ), false);
  assert.equal(validGeneratedCreature(
    { ...criatura, rank: "C", drops: [materialRaro, material2, material3] },
    { ...contexto, rank: "C" }
  ), true);

  const materialLendario = { ...material, raridade: "LENDÁRIO" };
  assert.equal(validGeneratedCreature(
    { ...criatura, rank: "B", drops: [materialLendario, material2, material3] },
    { ...contexto, rank: "B" }
  ), false);
  assert.equal(validGeneratedCreature(
    { ...criatura, rank: "A", drops: [materialLendario, material2, material3] },
    { ...contexto, rank: "A" }
  ), true);

  const materialMitico = { ...material, raridade: "MÍTICO" };
  assert.equal(validGeneratedCreature(
    { ...criatura, rank: "S", drops: [materialMitico, material2, material3] },
    { ...contexto, rank: "S" }
  ), true);
  assert.equal(validGeneratedCreature(
    { ...criatura, rank: "A", drops: [materialMitico, material2, material3] },
    { ...contexto, rank: "A" }
  ), false);

  const materialMundo = { ...material, raridade: "MUNDO" };
  assert.equal(validGeneratedCreature(
    { ...criatura, rank: "SS", drops: [materialMundo, material2, material3] },
    { ...contexto, rank: "SS" }
  ), true);
  assert.equal(validGeneratedCreature(
    { ...criatura, rank: "S", drops: [materialMundo, material2, material3] },
    { ...contexto, rank: "S" }
  ), false);

  const equipamentoChefe = {
    ...material, itemId: "lamina_chefe", nome: "Lâmina do Chefe",
    tipo: "EQUIPAMENTO", familiaMaterialId: "", parteCorporal: "", chancePercentual: 100, garantido: true,
    quantidadeMinima: 1, quantidadeMaxima: 1, tipoEquipamento: "WEAPON",
    raridadeEquipamento: "COMMON", efeitoEspecial: "Corte ancestral"
  };
  const chefe = {
    ...criatura, rank: "B", drops: [{ ...equipamentoChefe, rankEquipamento: "B" }, material2, { ...material, itemId: "veneno_teste", familiaMaterialId: "veneno", parteCorporal: "glandulas" }, { ...material, itemId: "garra_chefe_teste", familiaMaterialId: "garra", parteCorporal: "garras" }]
  };
  assert.equal(validGeneratedCreature(chefe, { rank: "B", biome: "clareira_inicial", habitat: "clareira", isBoss: true }), true);

  const semEfeito = { ...chefe, drops: [{ ...chefe.drops[0], efeitoEspecial: "" }, ...chefe.drops.slice(1)] };
  assert.equal(validGeneratedCreature(semEfeito, { rank: "B", biome: "clareira_inicial", habitat: "clareira", isBoss: true }), false);

  const rankAcima = { ...chefe, drops: [{ ...chefe.drops[0], rankEquipamento: "SSS" }, ...chefe.drops.slice(1)] };
  assert.equal(validGeneratedCreature(rankAcima, { rank: "B", biome: "clareira_inicial", habitat: "clareira", isBoss: true }), false);
});


test("rejeita criatura que troca o bioma canônico solicitado", async () => {
  const { validGeneratedCreature } = await import("../worker.js");
  const atributos = {
    strength: 0, intelligence: 0, agility: 0, vitality: 0,
    spirit: 0, physicalDamage: 0, magicalDamage: 0, defense: 0
  };
  const ataque = {
    id: "ataque", nome: "Golpe", descricao: "Ataque de teste",
    tipoDano: "fisico", elemento: "neutro", danoBase: 1, multiplicador: 1,
    custoMana: 0, custoManaMinimo: 0, custoManaMaximo: 0,
    efeitos: [], duracaoTurnos: 0, chanceAplicacao: 0, chanceUso: 100,
    turnosCarregamento: 0, turnosRecarga: 0, podeSerInterrompida: true
  };
  const criatura = {
    nome: "Criatura", descricao: "Teste", rank: "E", nivel: 1,
    vidaMaxima: 1, ataque: 1, defesa: 0, manaMaxima: 0, agilidade: 1,
    poderMagico: 0, experienciaBase: 1, perigo: 1, bioma: "floresta_arcana",
    habitat: "clareira", raridade: "COMUM",
    anatomia: { partesCorporais: ["pele", "ossos", "garras"] },
    ecologia: {
      papelEcologico: "herbivoro", dieta: "vegetais",
      populacao: { quantidadeInicial: 3, minima: 1, maxima: 8, nascimentosPorDia: 0.1, mortesPorDia: 0.1 },
      habitatsAlternativos: [], habitatsPredacao: [], especiesPresas: [], especiesPredadoras: [],
      especiesNecrófagas: [], consumoCarcacaPorIndividuoDia: 0,
      recursosAmbientais: [], carcaca: {}, rotasMigracao: [], territorio: {}
    },
    habilidades: ["Golpe"], ataques: [ataque],
    drops: [
      { itemId: "fibra", nome: "Fibra", descricao: "Fibra", tipo: "MATERIAL", familiaMaterialId: "tecido", parteCorporal: "pele", raridade: "COMUM", chancePercentual: 50, garantido: false, quantidadeMinima: 1, quantidadeMaxima: 1, tipoEquipamento: "", raridadeEquipamento: "", rankEquipamento: "E", nivelRequerido: 1, atributos: { ...atributos }, efeitoEspecial: "" },
      { itemId: "osso", nome: "Osso", descricao: "Osso", tipo: "MATERIAL", familiaMaterialId: "osso", parteCorporal: "ossos", raridade: "COMUM", chancePercentual: 50, garantido: false, quantidadeMinima: 1, quantidadeMaxima: 1, tipoEquipamento: "", raridadeEquipamento: "", rankEquipamento: "E", nivelRequerido: 1, atributos: { ...atributos }, efeitoEspecial: "" },
      { itemId: "garra", nome: "Garra", descricao: "Garra", tipo: "MATERIAL", familiaMaterialId: "garra", parteCorporal: "garras", raridade: "COMUM", chancePercentual: 50, garantido: false, quantidadeMinima: 1, quantidadeMaxima: 1, tipoEquipamento: "", raridadeEquipamento: "", rankEquipamento: "E", nivelRequerido: 1, atributos: { ...atributos }, efeitoEspecial: "" }
    ]
  };
  const contexto = { rank: "E", biome: "clareira_inicial", habitat: "clareira", isBoss: false };
  assert.equal(validGeneratedCreature(criatura, contexto), false);
  const biomaCorreto = { ...criatura, bioma: "clareira_inicial" };
  assert.equal(validGeneratedCreature(biomaCorreto, contexto), true);
  assert.equal(validGeneratedCreature({ ...biomaCorreto, habitat: "mata_fechada" }, contexto), false);
  assert.equal(validGeneratedCreature(biomaCorreto, { ...contexto, habitat: "mata_fechada" }), false);
});

test("geração interna exige token de servidor e lease ativa no D1", async () => {
  const token = "s".repeat(48);
  const leaseToken = "a".repeat(64);
  const ownerId = "server_" + "b".repeat(32);
  let consultouD1 = false;
  const env = {
    WORLD_STORAGE_TOKEN: token,
    WORLD_STATE: {
      prepare(sql) {
        assert.match(sql, /world_server_lease/);
        return {
          bind(worldId, owner, lease, now) {
            assert.equal(worldId, "ascensao_global");
            assert.equal(owner, ownerId);
            assert.equal(lease, leaseToken);
            assert.ok(Number.isFinite(now));
            return {
              async first() {
                consultouD1 = true;
                return { owner_id: ownerId };
              }
            };
          }
        };
      }
    }
  };
  const request = new Request("https://example.test/api/server/creatures/generate", {
    method: "POST",
    headers: {
      Authorization: "Bearer " + token,
      "X-World-Server-ID": ownerId,
      "X-World-Lease-Token": leaseToken
    }
  });
  const result = await autenticarServidorComLease(request, env);
  assert.deepEqual(result, { valid: true });
  assert.equal(consultouD1, true);
});

test("geração interna rejeita lease expirada ou ausente", async () => {
  const token = "s".repeat(48);
  const ownerId = "server_" + "b".repeat(32);
  const env = {
    WORLD_STORAGE_TOKEN: token,
    WORLD_STATE: {
      prepare() {
        return { bind() { return { async first() { return null; } }; } };
      }
    }
  };
  const request = new Request("https://example.test/api/server/creatures/generate", {
    method: "POST",
    headers: {
      Authorization: "Bearer " + token,
      "X-World-Server-ID": ownerId,
      "X-World-Lease-Token": "a".repeat(64)
    }
  });
  const result = await autenticarServidorComLease(request, env);
  assert.deepEqual(result, { valid: false, status: 409, error: "WORLD_LEASE_NOT_ACTIVE" });
});

test("rejeita catálogo de drops repetidos ou pouco diverso", async () => {
  const { validGeneratedCreature } = await import("../worker.js");
  const attrs = { strength: 0, intelligence: 0, agility: 0, vitality: 0, spirit: 0, physicalDamage: 0, magicalDamage: 0, defense: 0 };
  const attack = { id: "a", nome: "Golpe", descricao: "Teste", tipoDano: "fisico", elemento: "neutro", danoBase: 1, multiplicador: 1, custoMana: 0, custoManaMinimo: 0, custoManaMaximo: 0, efeitos: [], duracaoTurnos: 0, chanceAplicacao: 0, chanceUso: 100, turnosCarregamento: 0, turnosRecarga: 0, podeSerInterrompida: true };
  const partePorFamilia = { couro: "pele", tecido: "pele", osso: "ossos", presa: "presas", garra: "garras", escama: "escamas", chifre: "chifres", carapaca: "carapaca", essencia_arcana: "nucleo", essencia_elemental: "nucleo", veneno: "glandulas", cristal: "cristais" };
  const mat = (itemId, familiaMaterialId) => ({ itemId, nome: itemId, descricao: "Material", tipo: "MATERIAL", familiaMaterialId, parteCorporal: partePorFamilia[familiaMaterialId], raridade: "COMUM", chancePercentual: 30, garantido: false, quantidadeMinima: 1, quantidadeMaxima: 2, tipoEquipamento: "", raridadeEquipamento: "", rankEquipamento: "E", nivelRequerido: 1, atributos: { ...attrs }, efeitoEspecial: "" });
  const creature = { nome: "Rastejante", descricao: "Teste", rank: "E", nivel: 1, vidaMaxima: 10, ataque: 1, defesa: 0, manaMaxima: 0, agilidade: 1, poderMagico: 0, experienciaBase: 1, perigo: 1, bioma: "clareira_inicial", habitat: "clareira", raridade: "COMUM",
    anatomia: { partesCorporais: ["pele", "ossos", "presas", "garras", "glandulas"] },
    ecologia: {
      papelEcologico: "herbivoro", dieta: "vegetais",
      populacao: { quantidadeInicial: 3, minima: 1, maxima: 8, nascimentosPorDia: 0.1, mortesPorDia: 0.1 },
      habitatsAlternativos: [], habitatsPredacao: [], especiesPresas: [], especiesPredadoras: [],
      especiesNecrófagas: [], consumoCarcacaPorIndividuoDia: 0,
      recursosAmbientais: [], carcaca: {}, rotasMigracao: [], territorio: {}
    },
    habilidades: ["Investida"], ataques: [attack], drops: [mat("pele_rastejante", "couro"), mat("dente_rastejante", "presa"), mat("secrecao_rastejante", "veneno")] };
  const ctx = { rank: "E", biome: "clareira_inicial", habitat: "clareira", isBoss: false };
  assert.equal(validGeneratedCreature(creature, ctx), true);
  assert.equal(validGeneratedCreature({ ...creature, drops: creature.drops.slice(0, 2) }, ctx), false);
  assert.equal(validGeneratedCreature({ ...creature, drops: creature.drops.map((drop) => ({ ...drop, familiaMaterialId: "couro" })) }, ctx), false);
  assert.equal(validGeneratedCreature({ ...creature, drops: [creature.drops[0], creature.drops[1], { ...creature.drops[2], itemId: creature.drops[0].itemId }] }, ctx), false);
  assert.equal(validGeneratedCreature({ ...creature, anatomia: { partesCorporais: ["pele", "ossos"] } }, ctx), false);
  assert.equal(validGeneratedCreature({ ...creature, anatomia: { partesCorporais: ["pele", "ossos", "garras"] }, drops: [mat("pele", "couro"), mat("osso", "osso"), mat("toxina", "veneno")] }, ctx), false);
  const semOrigem = creature.drops.map((drop) => ({ ...drop }));
  delete semOrigem[0].parteCorporal;
  assert.equal(validGeneratedCreature({ ...creature, drops: semOrigem }, ctx), false);
  assert.equal(validGeneratedCreature({ ...creature, drops: [{ ...mat("couro_garras", "couro"), parteCorporal: "garras" }, mat("osso", "osso"), mat("toxina", "veneno")] }, ctx), false);
  assert.equal(validGeneratedCreature({ ...creature, drops: [mat("pele", "couro"), mat("osso", "osso"), { ...mat("toxina", "veneno"), parteCorporal: "asa_inexistente" }] }, ctx), false);
  assert.equal(validGeneratedCreature({ ...creature, drops: [mat("pele", "couro"), mat("osso", "osso"), { ...mat("toxina", "veneno"), parteCorporal: "glandulas" }] }, ctx), true);
  assert.equal(validGeneratedCreature({
    ...creature,
    ecologia: { ...creature.ecologia, formacaoCombate: { tipo: "matilha", minimo: 2, maximo: 6 } }
  }, ctx), true);
  assert.equal(validGeneratedCreature({
    ...creature,
    ecologia: { ...creature.ecologia, formacaoCombate: { minimo: 2, maximo: 6 } }
  }, ctx), false);
  assert.equal(validGeneratedCreature({
    ...creature,
    ecologia: { ...creature.ecologia, formacaoCombate: { tipo: "enxame", minimo: 2, maximo: 11 } }
  }, ctx), false);
});

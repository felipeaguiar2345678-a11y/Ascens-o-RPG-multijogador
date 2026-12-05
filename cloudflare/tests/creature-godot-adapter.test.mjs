import test from "node:test";
import assert from "node:assert/strict";
import { adaptarCriaturaParaGodot, raridadeParaGodot } from "../worker.js";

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
    habilidades: ["Brasa viva", "Olhos arcanos"],
    drops: [{
      itemId: "escama_arcana",
      nome: "Escama arcana",
      tipo: "MATERIAL",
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
  assert.equal(adaptada.ecossistemaId, "floresta_arcana");
  assert.equal(adaptada.bioma, "clareira_inicial");
  assert.equal(adaptada.habitat, "clareira");
  assert.deepEqual(adaptada.habilidadesTexto, ["Brasa viva", "Olhos arcanos"]);
  assert.deepEqual(adaptada.habilidades, [
    { id: "habilidade_1_brasa_viva", nome: "Brasa viva" },
    { id: "habilidade_2_olhos_arcanos", nome: "Olhos arcanos" }
  ]);
  assert.equal(adaptada.tabelaDrops[0].raridade, "lendario");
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

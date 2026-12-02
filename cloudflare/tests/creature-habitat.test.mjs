import test from "node:test";
import assert from "node:assert/strict";
import { resolverHabitatGeracao } from "../creature-habitat.js";

test("deriva habitats canônicos das sete regiões quando chamadas antigas omitem habitat", () => {
  const casos = [
    ["montanhas_gelidas", "cordilheira", "", "altitude"],
    ["floresta_arcana", "bosque", undefined, "floresta"],
    ["imperio", "aurelia", "", "urbano"],
    ["central", "planicie", "", "planicie"],
    ["central", "lago_agua_doce", "", "agua_doce"],
    ["central", "rio", "", "rio"],
    ["sombras", "pantano", "", "lama"],
    ["deserto_ancestral", "dunas", "", "areia"],
    ["mar_eternal", "oceano", "", "mar_aberto"],
  ];
  for (const [ecossistema, bioma, habitat, esperado] of casos) {
    assert.equal(resolverHabitatGeracao(ecossistema, bioma, habitat), esperado);
  }
});

test("preserva os sub-habitats aquáticos do pântano quando o servidor os informa", () => {
  assert.equal(resolverHabitatGeracao("sombras", "pantano", "agua_pantanosa"), "agua_pantanosa");
  assert.equal(resolverHabitatGeracao("sombras", "pantano", "lama"), "lama");
});

test("não permite habitat de outra região ou um habitat inventado", () => {
  assert.equal(resolverHabitatGeracao("floresta_arcana", "bosque", "rio"), null);
  assert.equal(resolverHabitatGeracao("central", "rio", "agua_doce"), null);
  assert.equal(resolverHabitatGeracao("mar_eternal", "oceano", "planicie"), null);
  assert.equal(resolverHabitatGeracao("bioma_falso", "bioma_falso", "floresta"), null);
  assert.equal(resolverHabitatGeracao("central", "rio", 123), null);
});

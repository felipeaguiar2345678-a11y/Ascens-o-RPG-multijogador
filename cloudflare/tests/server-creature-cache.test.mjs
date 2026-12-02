import test from "node:test";
import assert from "node:assert/strict";
import worker from "../worker.js";
import { calcularChaveCacheCriatura } from "../creature-cache.js";

const secret = "teste-seguro-com-mais-de-trinta-e-dois-caracteres";
const ownerId = "server_teste_001";
const leaseToken = "a".repeat(64);

const parametros = {
  ecosystemId: "floresta_arcana",
  biome: "bosque",
  habitat: "floresta",
  variationSlot: "fauna_001",
  rank: "C",
  danger: 25,
  isBoss: false,
  bossChance: 0,
};

function makeEnv(cacheRows = new Map()) {
  const lease = {
    owner_id: ownerId,
    lease_token: leaseToken,
    expires_at: Date.now() + 30_000,
  };
  const db = {
    prepare(sql) {
      return {
        bind(...values) {
          return {
            async first() {
              if (sql.startsWith("SELECT owner_id, lease_token, expires_at")) return { ...lease };
              if (sql.startsWith("SELECT state, lease_until, payload")) {
                const row = cacheRows.get(values[0]);
                return row ? { ...row } : null;
              }
              return null;
            },
          };
        },
      };
    },
  };
  return { WORLD_STATE: db, WORLD_STORAGE_TOKEN: secret };
}

function makeRequest(body, token = secret, owner = ownerId, lease = leaseToken) {
  return new Request("https://api.example.test/api/server/creature-cache", {
    method: "POST",
    headers: {
      ...(token ? { Authorization: "Bearer " + token } : {}),
      ...(owner ? { "X-World-Server-ID": owner } : {}),
      ...(lease ? { "X-World-Lease-Token": lease } : {}),
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
  });
}

test("host com lease consulta espécie pronta sem chamar IA", async () => {
  const key = await calcularChaveCacheCriatura(parametros);
  const creature = {
    id: "criatura_floresta_001",
    nome: "Guardião do Bosque",
    ecosystemId: "floresta_arcana",
    bioma: "bosque",
    habitat: "floresta",
    chefe: false,
  };
  const rows = new Map([[key, {
    state: "ready",
    lease_until: 0,
    payload: JSON.stringify(creature),
  }]]);
  const response = await worker.fetch(makeRequest(parametros), makeEnv(rows));
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { cacheStatus: "hit", creature });
});

test("cache ausente retorna miss e nunca tenta gerar espécie ou reservar orçamento", async () => {
  const response = await worker.fetch(makeRequest(parametros), makeEnv());
  assert.equal(response.status, 404);
  assert.deepEqual(await response.json(), { cacheStatus: "miss" });
});

test("espécie em geração informa espera sem iniciar outra geração", async () => {
  const key = await calcularChaveCacheCriatura(parametros);
  const rows = new Map([[key, {
    state: "generating",
    lease_until: Date.now() + 15_000,
    payload: null,
  }]]);
  const response = await worker.fetch(makeRequest(parametros), makeEnv(rows));
  assert.equal(response.status, 202);
  const result = await response.json();
  assert.equal(result.cacheStatus, "generating");
  assert.ok(result.retryAfterSeconds > 0);
});

test("consulta exige credencial e lease do host dedicado", async () => {
  const env = makeEnv();
  const semToken = await worker.fetch(makeRequest(parametros, ""), env);
  assert.equal(semToken.status, 401);
  const leaseErrada = await worker.fetch(makeRequest(parametros, secret, ownerId, "b".repeat(64)), env);
  assert.equal(leaseErrada.status, 423);
});

test("consulta recusa habitat que não pertence ao bioma", async () => {
  const response = await worker.fetch(makeRequest({ ...parametros, habitat: "agua_doce" }), makeEnv());
  assert.equal(response.status, 400);
});

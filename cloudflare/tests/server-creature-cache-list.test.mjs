import test from "node:test";
import assert from "node:assert/strict";
import worker from "../worker.js";

const secret = "teste-seguro-com-mais-de-trinta-e-dois-caracteres";
const ownerId = "server_teste_001";
const leaseToken = "a".repeat(64);

function makeEnv(rows = []) {
  const lease = {
    owner_id: ownerId,
    lease_token: leaseToken,
    expires_at: Date.now() + 30_000,
  };
  return {
    WORLD_STORAGE_TOKEN: secret,
    WORLD_STATE: {
      prepare(sql) {
        return {
          bind(...values) {
            return {
              async first() {
                if (sql.startsWith("SELECT owner_id, lease_token, expires_at")) return { ...lease };
                return null;
              },
              async all() {
                if (!sql.startsWith("SELECT ecosystem_id, biome, habitat, rank, danger, is_boss, state, payload, updated_at")) {
                  throw new Error("Consulta D1 inesperada.");
                }
                const zonas = [];
                for (let i = 0; i < values.length; i += 3) {
                  zonas.push({ ecosystem_id: values[i], biome: values[i + 1], habitat: values[i + 2] });
                }
                return {
                  results: rows.filter(row => zonas.some(z =>
                    row.ecosystem_id === z.ecosystem_id &&
                    row.biome === z.biome &&
                    row.habitat === z.habitat &&
                    row.state === "ready"
                  )).slice(0, 32)
                };
              }
            };
          }
        };
      }
    }
  };
}

function makeRequest(zones, token = secret, owner = ownerId, lease = leaseToken) {
  return new Request("https://api.example.test/api/server/creature-cache/list", {
    method: "POST",
    headers: {
      ...(token ? { Authorization: "Bearer " + token } : {}),
      ...(owner ? { "X-World-Server-ID": owner } : {}),
      ...(lease ? { "X-World-Lease-Token": lease } : {}),
      "Content-Type": "application/json",
    },
    body: JSON.stringify({ zones }),
  });
}

const floresta = { ecosystemId:"floresta_arcana", biome:"bosque", habitat:"floresta" };

function row(id, overrides = {}) {
  const creature = {
    id,
    nome: "Guardião do Bosque",
    ecosystemId: "floresta_arcana",
    bioma: "bosque",
    habitat: "floresta",
    chefe: false,
  };
  return {
    ecosystem_id: "floresta_arcana",
    biome: "bosque",
    habitat: "floresta",
    rank: "C",
    danger: 25,
    is_boss: 0,
    state: "ready",
    payload: JSON.stringify(creature),
    updated_at: Date.now(),
    ...overrides,
  };
}

test("host com lease lista espécies prontas apenas das zonas solicitadas", async () => {
  const rows = [
    row("criatura_floresta_001"),
    row("criatura_rio_001", {
      ecosystem_id:"central",
      biome:"rio",
      habitat:"rio",
      payload:JSON.stringify({
        id:"criatura_rio_001",
        nome:"Serpente do Rio",
        ecosystemId:"central",
        bioma:"rio",
        habitat:"rio",
        chefe:false,
      }),
    }),
  ];
  const response = await worker.fetch(makeRequest([floresta]), makeEnv(rows));
  assert.equal(response.status, 200);
  const result = await response.json();
  assert.equal(result.cacheStatus, "ready");
  assert.deepEqual(result.creatures.map(c => c.id), ["criatura_floresta_001"]);
});

test("cache sem espécies devolve lista vazia sem iniciar geração paga", async () => {
  const response = await worker.fetch(makeRequest([floresta]), makeEnv());
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { cacheStatus:"miss", creatures:[] });
});

test("fichas corrompidas ou incompatíveis com a chave persistida são descartadas", async () => {
  const rows = [
    row("id_correto"),
    row("id_incompativel", {
      payload:JSON.stringify({
        id:"id_incompativel",
        nome:"Peixe",
        ecosystemId:"floresta_arcana",
        bioma:"bosque",
        habitat:"rio",
        chefe:false,
      }),
    }),
    row("id_corrompido", { payload:"{json inválido" }),
  ];
  const response = await worker.fetch(makeRequest([floresta]), makeEnv(rows));
  const result = await response.json();
  assert.deepEqual(result.creatures.map(c => c.id), ["id_correto"]);
});

test("listagem exige autenticação do servidor e lease global vigente", async () => {
  const env = makeEnv([row("criatura_floresta_001")]);
  const semToken = await worker.fetch(makeRequest([floresta], ""), env);
  assert.equal(semToken.status, 401);
  const leaseErrada = await worker.fetch(makeRequest([floresta], secret, ownerId, "b".repeat(64)), env);
  assert.equal(leaseErrada.status, 423);
});

test("habitat inventado ou zona excessiva é recusado", async () => {
  const habitatInvalido = await worker.fetch(makeRequest([
    { ...floresta, habitat:"agua_doce" }
  ]), makeEnv());
  assert.equal(habitatInvalido.status, 400);
  const zonasExcessivas = await worker.fetch(makeRequest(Array(17).fill(floresta)), makeEnv());
  assert.equal(zonasExcessivas.status, 400);
});

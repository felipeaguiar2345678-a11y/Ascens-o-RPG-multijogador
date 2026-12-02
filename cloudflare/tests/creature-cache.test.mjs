import test from "node:test";
import assert from "node:assert/strict";
import {
  calcularChaveCacheCriatura,
  concluirCacheCriatura,
  consultarCacheCriatura,
  liberarCacheCriatura,
  reservarCacheCriatura,
  validarParametrosCacheCriatura,
} from "../creature-cache.js";

class MemoryCacheD1 {
  constructor() { this.rows = new Map(); }
  prepare(sql) {
    return {
      bind: (...values) => ({
        first: async () => {
          if (!sql.startsWith("SELECT state, lease_until, payload")) throw new Error("Consulta não prevista.");
          const row = this.rows.get(values[0]);
          return row ? { state: row.state, lease_until: row.lease_until, payload: row.payload } : null;
        },
        all: async () => {
          if (sql.startsWith("INSERT INTO generated_creature_cache")) {
            const [key, ecosystem, biome, habitat, slot, rank, danger, boss, token, leaseUntil, createdAt, updatedAt, now] = values;
            const current = this.rows.get(key);
            if (!current) {
              this.rows.set(key, {
                cache_key:key, ecosystem_id:ecosystem, biome, habitat, variation_slot:slot,
                rank, danger, is_boss:boss, state:"generating", lock_token:token,
                lease_until:leaseUntil, payload:null, created_at:createdAt, updated_at:updatedAt
              });
              return { results:[{cache_key:key}] };
            }
            if (current.state === "generating" && current.lease_until <= now) {
              current.lock_token = token;
              current.lease_until = leaseUntil;
              current.updated_at = updatedAt;
              return { results:[{cache_key:key}] };
            }
            return { results:[] };
          }
          if (sql.startsWith("UPDATE generated_creature_cache")) {
            const [payload, updatedAt, key, token] = values;
            const current = this.rows.get(key);
            if (!current || current.state !== "generating" || current.lock_token !== token) return { results:[] };
            current.state = "ready";
            current.lock_token = null;
            current.lease_until = 0;
            current.payload = payload;
            current.updated_at = updatedAt;
            return { results:[{cache_key:key}] };
          }
          if (sql.startsWith("DELETE FROM generated_creature_cache")) {
            const [key, token] = values;
            const current = this.rows.get(key);
            if (!current || current.state !== "generating" || current.lock_token !== token) return { results:[] };
            this.rows.delete(key);
            return { results:[{cache_key:key}] };
          }
          throw new Error("Comando não previsto no teste.");
        }
      })
    };
  }
}

const perfil = {
  ecosystemId:"floresta_arcana",
  biome:"bosque",
  habitat:"floresta",
  variationSlot:"fauna_001",
  rank:"C",
  danger:25,
  isBoss:false,
  bossChance:0
};

test("a chave global é determinística e muda quando o slot de espécie muda", async () => {
  assert.equal(validarParametrosCacheCriatura(perfil), true);
  const primeira = await calcularChaveCacheCriatura(perfil);
  const repetida = await calcularChaveCacheCriatura({ ...perfil });
  const proximaVariacao = await calcularChaveCacheCriatura({ ...perfil, variationSlot:"fauna_002" });
  assert.match(primeira, /^[a-f0-9]{64}$/);
  assert.equal(primeira, repetida);
  assert.notEqual(primeira, proximaVariacao);
});

test("a mesma solicitação reserva uma única geração e depois reutiliza a espécie global", async () => {
  const db = new MemoryCacheD1();
  const key = await calcularChaveCacheCriatura(perfil);
  assert.equal(await reservarCacheCriatura(db, perfil, key, "a".repeat(32), 1000), true);
  assert.deepEqual(await consultarCacheCriatura(db, key, 1001), { state:"generating", retryAfterSeconds:90 });
  assert.equal(await reservarCacheCriatura(db, perfil, key, "b".repeat(32), 1002), false);

  const criatura = { id:"criatura_floresta_001", nome:"Guardião do Bosque", habitat:"floresta" };
  assert.equal(await concluirCacheCriatura(db, key, "a".repeat(32), criatura, 1100), true);
  const cache = await consultarCacheCriatura(db, key, 1200);
  assert.equal(cache.state, "ready");
  assert.deepEqual(cache.payload, criatura);
  assert.equal(await reservarCacheCriatura(db, perfil, key, "c".repeat(32), 1300), false);
});

test("uma trava expirada pode ser retomada, mas o dono antigo não pode gravar nem liberar a nova geração", async () => {
  const db = new MemoryCacheD1();
  const key = await calcularChaveCacheCriatura(perfil);
  assert.equal(await reservarCacheCriatura(db, perfil, key, "a".repeat(32), 1000), true);
  assert.equal(await reservarCacheCriatura(db, perfil, key, "b".repeat(32), 91_001), true);
  assert.equal(await concluirCacheCriatura(db, key, "a".repeat(32), { id:"antiga" }, 91_002), false);
  assert.equal(await liberarCacheCriatura(db, key, "a".repeat(32)), false);
  assert.equal(await concluirCacheCriatura(db, key, "b".repeat(32), { id:"nova" }, 91_003), true);
  assert.equal((await consultarCacheCriatura(db, key, 91_004)).payload.id, "nova");
});

test("falha antes da conclusão libera a chave e permite uma nova tentativa", async () => {
  const db = new MemoryCacheD1();
  const key = await calcularChaveCacheCriatura(perfil);
  assert.equal(await reservarCacheCriatura(db, perfil, key, "d".repeat(32), 1000), true);
  assert.equal(await liberarCacheCriatura(db, key, "d".repeat(32)), true);
  assert.equal((await consultarCacheCriatura(db, key, 1001)).state, "missing");
  assert.equal(await reservarCacheCriatura(db, perfil, key, "e".repeat(32), 1002), true);
});

test("a resposta corrompida bloqueia reutilização silenciosa", async () => {
  const db = new MemoryCacheD1();
  const key = await calcularChaveCacheCriatura(perfil);
  assert.equal(await reservarCacheCriatura(db, perfil, key, "f".repeat(32), 1000), true);
  const row = db.rows.get(key);
  row.state = "ready";
  row.payload = "{";
  assert.equal((await consultarCacheCriatura(db, key, 1001)).state, "corrupt");
});

test("slots e limites inválidos não podem criar chaves de cache", () => {
  assert.equal(validarParametrosCacheCriatura({ ...perfil, variationSlot:"slot com espaço" }), false);
  assert.equal(validarParametrosCacheCriatura({ ...perfil, danger:101 }), false);
  assert.equal(validarParametrosCacheCriatura({ ...perfil, habitat:"" }), false);
  assert.equal(validarParametrosCacheCriatura({ ...perfil, bossChance:50.001 }), false);
  assert.equal(validarParametrosCacheCriatura({ ...perfil, rank:"Z" }), false);
  assert.equal(validarParametrosCacheCriatura({ ...perfil, ecosystemId:"x".repeat(101) }), false);
});

test("um registro pronto que não corresponde ao habitat solicitado é recusado", async () => {
  const db = new MemoryCacheD1();
  const key = await calcularChaveCacheCriatura(perfil);
  assert.equal(await reservarCacheCriatura(db, perfil, key, "9".repeat(32), 1000), true);
  const outraRegiao = {
    id:"criatura_outra_regiao",
    ecosystemId:"central",
    bioma:"rio",
    habitat:"rio",
    chefe:false
  };
  assert.equal(await concluirCacheCriatura(db, key, "9".repeat(32), outraRegiao, 1100), true);
  assert.equal((await consultarCacheCriatura(db, key, 1200, perfil)).state, "corrupt");
});

const TEMPO_TRAVA_GERACAO_MS = 90_000;

export function validarParametrosCacheCriatura(parametros) {
  return Boolean(
    parametros &&
    typeof parametros.ecosystemId === "string" && parametros.ecosystemId.trim() && parametros.ecosystemId.length <= 100 &&
    typeof parametros.biome === "string" && parametros.biome.trim() && parametros.biome.length <= 100 &&
    typeof parametros.habitat === "string" && parametros.habitat.trim() && parametros.habitat.length <= 80 &&
    ["E", "D", "C", "B", "A", "S", "SS", "SSS"].includes(parametros.rank) &&
    Number.isInteger(parametros.danger) && parametros.danger >= 1 && parametros.danger <= 100 &&
    typeof parametros.isBoss === "boolean" &&
    Number.isFinite(parametros.bossChance) && parametros.bossChance >= 0 && parametros.bossChance <= parametros.danger &&
    Math.abs(parametros.bossChance * 100 - Math.round(parametros.bossChance * 100)) <= 1e-7 &&
    typeof parametros.variationSlot === "string" &&
    /^[a-zA-Z0-9_-]{1,64}$/.test(parametros.variationSlot)
  );
}

export async function calcularChaveCacheCriatura(parametros) {
  if (!validarParametrosCacheCriatura(parametros)) {
    throw new TypeError("Parâmetros inválidos para a chave de cache da criatura.");
  }
  const identidade = {
    ecosystemId: parametros.ecosystemId.trim(),
    biome: parametros.biome.trim(),
    habitat: parametros.habitat.trim(),
    variationSlot: parametros.variationSlot,
    rank: parametros.rank,
    danger: parametros.danger,
    isBoss: parametros.isBoss,
    bossChance: Number(parametros.bossChance.toFixed(2)),
  };
  const bytes = new TextEncoder().encode(JSON.stringify(identidade));
  const digest = await crypto.subtle.digest("SHA-256", bytes);
  return [...new Uint8Array(digest)].map((byte) => byte.toString(16).padStart(2, "0")).join("");
}

export async function consultarCacheCriatura(db, cacheKey, agora = Date.now(), parametrosEsperados = null) {
  if (!db || typeof cacheKey !== "string" || !/^[a-f0-9]{64}$/.test(cacheKey)) {
    return { state: "invalid" };
  }
  let row;
  try {
    row = await db.prepare(
      "SELECT state, lease_until, payload FROM generated_creature_cache WHERE cache_key = ?"
    ).bind(cacheKey).first();
  } catch {
    return { state: "unavailable" };
  }
  if (!row) return { state: "missing" };
  if (row.state === "ready") {
    try {
      const payload = JSON.parse(row.payload);
      if (!payload || typeof payload !== "object" || Array.isArray(payload) || typeof payload.id !== "string") {
        return { state: "corrupt" };
      }
      if (parametrosEsperados) {
        const corresponde =
          payload.ecosystemId === parametrosEsperados.ecosystemId &&
          payload.bioma === parametrosEsperados.biome &&
          payload.habitat === parametrosEsperados.habitat &&
          payload.chefe === parametrosEsperados.isBoss;
        if (!corresponde) return { state: "corrupt" };
      }
      return { state: "ready", payload };
    } catch {
      return { state: "corrupt" };
    }
  }
  if (row.state === "generating" && Number(row.lease_until) > agora) {
    return { state: "generating", retryAfterSeconds: Math.max(1, Math.ceil((Number(row.lease_until) - agora) / 1000)) };
  }
  return { state: "expired" };
}

export async function reservarCacheCriatura(db, parametros, cacheKey, lockToken, agora = Date.now()) {
  if (!validarParametrosCacheCriatura(parametros) || !/^[a-f0-9]{64}$/.test(cacheKey) ||
      typeof lockToken !== "string" || !/^[a-f0-9-]{32,64}$/i.test(lockToken)) {
    return false;
  }
  try {
    const resultado = await db.prepare(
      "INSERT INTO generated_creature_cache " +
      "(cache_key, ecosystem_id, biome, habitat, variation_slot, rank, danger, is_boss, state, lock_token, lease_until, payload, created_at, updated_at) " +
      "VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'generating', ?, ?, NULL, ?, ?) " +
      "ON CONFLICT(cache_key) DO UPDATE SET lock_token = excluded.lock_token, lease_until = excluded.lease_until, " +
      "updated_at = excluded.updated_at WHERE generated_creature_cache.state = 'generating' " +
      "AND generated_creature_cache.lease_until <= ? RETURNING cache_key"
    ).bind(
      cacheKey,
      parametros.ecosystemId.trim(),
      parametros.biome.trim(),
      parametros.habitat.trim(),
      parametros.variationSlot,
      parametros.rank,
      parametros.danger,
      parametros.isBoss ? 1 : 0,
      lockToken,
      agora + TEMPO_TRAVA_GERACAO_MS,
      agora,
      agora,
      agora
    ).all();
    return Boolean(resultado.results?.length);
  } catch {
    return false;
  }
}

export async function concluirCacheCriatura(db, cacheKey, lockToken, criatura, agora = Date.now()) {
  if (!criatura || typeof criatura !== "object" || Array.isArray(criatura) || typeof criatura.id !== "string") {
    return false;
  }
  let serializado;
  try {
    serializado = JSON.stringify(criatura);
    if (new TextEncoder().encode(serializado).byteLength > 64_000) return false;
    const resultado = await db.prepare(
      "UPDATE generated_creature_cache SET state = 'ready', lock_token = NULL, lease_until = 0, payload = ?, updated_at = ? " +
      "WHERE cache_key = ? AND state = 'generating' AND lock_token = ? RETURNING cache_key"
    ).bind(serializado, agora, cacheKey, lockToken).all();
    return Boolean(resultado.results?.length);
  } catch {
    return false;
  }
}

export async function liberarCacheCriatura(db, cacheKey, lockToken) {
  try {
    const resultado = await db.prepare(
      "DELETE FROM generated_creature_cache WHERE cache_key = ? AND state = 'generating' AND lock_token = ? RETURNING cache_key"
    ).bind(cacheKey, lockToken).all();
    return Boolean(resultado.results?.length);
  } catch {
    return false;
  }
}

-- Cache global e idempotente de espécies geradas por ambiente.
-- Uma chave única representa região + habitat + dificuldade + slot de variação.
-- A trava temporária evita que duas requisições simultâneas paguem pela mesma espécie.
CREATE TABLE IF NOT EXISTS generated_creature_cache (
  cache_key TEXT PRIMARY KEY CHECK (length(cache_key) = 64),
  ecosystem_id TEXT NOT NULL,
  biome TEXT NOT NULL,
  habitat TEXT NOT NULL,
  variation_slot TEXT NOT NULL,
  rank TEXT NOT NULL,
  danger INTEGER NOT NULL CHECK (danger BETWEEN 1 AND 100),
  is_boss INTEGER NOT NULL CHECK (is_boss IN (0, 1)),
  state TEXT NOT NULL CHECK (state IN ('generating', 'ready')),
  lock_token TEXT,
  lease_until INTEGER NOT NULL,
  payload TEXT CHECK (payload IS NULL OR json_valid(payload)),
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  CHECK (state <> 'ready' OR payload IS NOT NULL),
  CHECK (
    (state = 'generating' AND lock_token IS NOT NULL AND lease_until > 0) OR
    (state = 'ready' AND lock_token IS NULL AND lease_until = 0)
  )
);

CREATE INDEX IF NOT EXISTS idx_generated_creature_cache_habitat
  ON generated_creature_cache (ecosystem_id, biome, habitat, variation_slot);

CREATE INDEX IF NOT EXISTS idx_generated_creature_cache_state_lease
  ON generated_creature_cache (state, lease_until);

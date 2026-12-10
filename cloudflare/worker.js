import {
  calcularChaveCacheCriatura,
  concluirCacheCriatura,
  consultarCacheCriatura,
  liberarCacheCriatura,
  reservarCacheCriatura,
} from "./creature-cache.js";

import { resolverHabitatGeracao } from "./creature-habitat.js";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, PUT, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type, Authorization, X-World-Server-ID, X-World-Lease-Token",
  "Cache-Control": "no-store",
  "X-Content-Type-Options": "nosniff",
  "Referrer-Policy": "no-referrer",
  "X-Frame-Options": "DENY",
};

const FIREBASE_PROJECT_ID = "ascensao-do-soberano";
const FIREBASE_CERT_URL =
  "https://www.googleapis.com/robot/v1/metadata/x509/securetoken@system.gserviceaccount.com";

let cachedCertificates = null;
let certificatesExpireAt = 0;

function jsonResponse(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json; charset=utf-8",
    },
  });
}


async function readJsonBodyLimited(request, maxBytes) {
  if (!request.body) return { ok: false, tooLarge: false };

  const reader = request.body.getReader();
  const chunks = [];
  let totalBytes = 0;

  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;

      totalBytes += value.byteLength;
      if (totalBytes > maxBytes) {
        await reader.cancel();
        return { ok: false, tooLarge: true };
      }
      chunks.push(value);
    }
  } catch {
    return { ok: false, tooLarge: false };
  }

  const combined = new Uint8Array(totalBytes);
  let offset = 0;
  for (const chunk of chunks) {
    combined.set(chunk, offset);
    offset += chunk.byteLength;
  }

  try {
    return {
      ok: true,
      value: JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(combined))
    };
  } catch {
    return { ok: false, tooLarge: false };
  }
}


function matchesImageSignature(bytes, contentType) {
  if (contentType === "image/png") {
    return bytes.length >= 8 &&
      bytes[0] === 0x89 && bytes[1] === 0x50 && bytes[2] === 0x4e && bytes[3] === 0x47 &&
      bytes[4] === 0x0d && bytes[5] === 0x0a && bytes[6] === 0x1a && bytes[7] === 0x0a;
  }
  if (contentType === "image/jpeg") {
    return bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff;
  }
  if (contentType === "image/webp") {
    return bytes.length >= 12 &&
      bytes[0] === 0x52 && bytes[1] === 0x49 && bytes[2] === 0x46 && bytes[3] === 0x46 &&
      bytes[8] === 0x57 && bytes[9] === 0x45 && bytes[10] === 0x42 && bytes[11] === 0x50;
  }
  return false;
}

function decodeBase64Url(value) {
  const normalized = value.replace(/-/g, "+").replace(/_/g, "/");
  const padded = normalized + "=".repeat((4 - (normalized.length % 4)) % 4);
  return Uint8Array.from(atob(padded), (character) => character.charCodeAt(0));
}

function decodeBase64(value) {
  return Uint8Array.from(atob(value), (character) => character.charCodeAt(0));
}

async function getFirebaseCertificates() {
  if (cachedCertificates && Date.now() < certificatesExpireAt) {
    return cachedCertificates;
  }

  const response = await fetch(FIREBASE_CERT_URL);
  if (!response.ok) {
    throw new Error("Não foi possível consultar os certificados do Firebase.");
  }

  const certificates = await response.json();
  const cacheControl = response.headers.get("Cache-Control") || "";
  const maxAgeMatch = cacheControl.match(/max-age=(\d+)/);
  const maxAgeSeconds = maxAgeMatch ? Number(maxAgeMatch[1]) : 300;

  cachedCertificates = certificates;
  certificatesExpireAt = Date.now() + maxAgeSeconds * 1000;
  return certificates;
}

function extractSubjectPublicKeyInfo(certificateBytes) {
  const der = certificateBytes;
  let offset = 0;

  function readLength() {
    const first = der[offset++];
    if (first < 0x80) return first;
    const count = first & 0x7f;
    let length = 0;
    for (let i = 0; i < count; i++) {
      length = (length * 256) + der[offset++];
    }
    return length;
  }

  function skipElement() {
    offset++;
    offset += readLength();
  }

  if (der[offset++] !== 0x30) throw new Error("Certificado X.509 inválido.");
  readLength();
  if (der[offset++] !== 0x30) throw new Error("Certificado X.509 inválido.");
  readLength();

  if (der[offset] === 0xa0) skipElement();
  skipElement();
  skipElement();
  skipElement();
  skipElement();
  skipElement();

  const spkiStart = offset;
  if (der[offset++] !== 0x30) throw new Error("Chave pública inválida.");
  const spkiLength = readLength();
  const headerLength = offset - spkiStart;
  return der.slice(spkiStart, spkiStart + headerLength + spkiLength);
}

async function verifyFirebaseToken(request) {
  const authorization = request.headers.get("Authorization") || "";
  const tokenMatch = authorization.match(/^Bearer\s+(.+)$/i);

  if (!tokenMatch) return { valid: false, reason: "TOKEN_AUSENTE" };
  if (tokenMatch[1].length > 8192) return { valid: false, reason: "TOKEN_INVALIDO" };

  try {
    const parts = tokenMatch[1].split(".");
    if (parts.length !== 3) return { valid: false, reason: "TOKEN_INVALIDO" };

    const header = JSON.parse(new TextDecoder().decode(decodeBase64Url(parts[0])));
    const payload = JSON.parse(new TextDecoder().decode(decodeBase64Url(parts[1])));

    if (header.alg !== "RS256" || typeof header.kid !== "string") {
      return { valid: false, reason: "ASSINATURA_INVALIDA" };
    }

    const now = Math.floor(Date.now() / 1000);
    if (
      payload.aud !== FIREBASE_PROJECT_ID ||
      payload.iss !== `https://securetoken.google.com/${FIREBASE_PROJECT_ID}` ||
      typeof payload.sub !== "string" ||
      payload.sub.length === 0 ||
      payload.sub !== payload.user_id ||
      !Number.isFinite(payload.exp) ||
      payload.exp <= now ||
      !Number.isFinite(payload.iat) ||
      payload.iat > now + 60 ||
      payload.iat > payload.exp ||
      !Number.isFinite(payload.auth_time) ||
      payload.auth_time > now + 60 ||
      payload.auth_time > payload.iat
    ) {
      return { valid: false, reason: "TOKEN_EXPIRADO_OU_INVALIDO" };
    }

    const certificates = await getFirebaseCertificates();
    const certificate = certificates[header.kid];
    if (!certificate) return { valid: false, reason: "CERTIFICADO_NAO_ENCONTRADO" };

    const pemBody = certificate
      .replace("-----BEGIN CERTIFICATE-----", "")
      .replace("-----END CERTIFICATE-----", "")
      .replace(/\s/g, "");
    const spki = extractSubjectPublicKeyInfo(decodeBase64(pemBody));

    const cryptoKey = await crypto.subtle.importKey(
      "spki",
      spki,
      { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
      false,
      ["verify"]
    );

    const validSignature = await crypto.subtle.verify(
      "RSASSA-PKCS1-v1_5",
      cryptoKey,
      decodeBase64Url(parts[2]),
      new TextEncoder().encode(parts[0] + "." + parts[1])
    );

    return validSignature
      ? { valid: true, uid: payload.sub }
      : { valid: false, reason: "ASSINATURA_INVALIDA" };
  } catch {
    return { valid: false, reason: "FALHA_NA_VALIDACAO" };
  }
}


const CREATURE_RANKS = ["E", "D", "C", "B", "A", "S", "SS", "SSS"];
const CREATURE_RARITIES = ["COMUM", "INCOMUM", "RARO", "ÉPICO", "LENDÁRIO", "MÍTICO", "MUNDO"];
// Materiais acompanham o teto de progressão do rank da criatura.
// E=COMUM, D=INCOMUM, C=RARO, B=ÉPICO, A=LENDÁRIO, S=MÍTICO, SS/SSS=MUNDO.
const MATERIAL_RARITY_MAX_BY_RANK = {
  E: "COMUM", D: "INCOMUM", C: "RARO", B: "ÉPICO",
  A: "LENDÁRIO", S: "MÍTICO", SS: "MUNDO", SSS: "MUNDO"
};
const EQUIPMENT_RARITIES = ["COMMON", "UNCOMMON", "RARE", "EPIC", "LEGENDARY", "MYTHIC"];

const creatureSchema = {
  type: "object",
  additionalProperties: false,
  properties: {
    nome: { type: "string" },
    descricao: { type: "string" },
    rank: { type: "string", enum: CREATURE_RANKS },
    nivel: { type: "integer" },
    vidaMaxima: { type: "integer" },
    ataque: { type: "integer" },
    defesa: { type: "integer" },
    manaMaxima: { type: "integer" },
    agilidade: { type: "integer" },
    poderMagico: { type: "integer" },
    experienciaBase: { type: "integer" },
    perigo: { type: "integer" },
    bioma: { type: "string" },
    habitat: { type: "string" },
    raridade: { type: "string", enum: CREATURE_RARITIES },
    anatomia: {
      type: "object",
      additionalProperties: false,
      properties: {
        partesCorporais: { type: "array", minItems: 2, maxItems: 24, uniqueItems: true, items: { type: "string", enum: ["pele", "escamas", "carapaca", "ossos", "presas", "dentes", "garras", "chifres", "asas", "penas", "plumas", "cauda", "tentaculos", "antenas", "ferrão", "glandulas", "sangue", "nucleo", "olhos", "crista", "barbatanas", "branquias", "tecido_muscular", "cristais", "veneno"] } }
      },
      required: ["partesCorporais"]
    },
    ecologia: {
      type: "object",
      additionalProperties: false,
      properties: {
        papelEcologico: { type: "string", enum: ["herbivoro", "predador", "onivoro", "necrófago", "aquatico", "anfibio", "parasita", "detritivoro"] },
        dieta: { type: "string", enum: ["vegetais", "carne", "onivora", "carcacas", "recursos_aquaticos", "parasitaria", "detritos"] },
        formacaoCombate: {
          type: "object",
          additionalProperties: false,
          properties: {
            tipo: { type: "string", enum: ["dupla", "matilha", "bando", "patrulha", "colonia", "enxame", "cardume", "manada", "tropa", "alcateia"] },
            minimo: { type: "integer" },
            maximo: { type: "integer" }
          },
          required: ["tipo", "minimo", "maximo"]
        },
        populacao: {
          type: "object",
          additionalProperties: false,
          properties: {
            quantidadeInicial: { type: "integer" },
            minima: { type: "integer" },
            maxima: { type: "integer" },
            nascimentosPorDia: { type: "number" },
            mortesPorDia: { type: "number" }
          },
          required: ["quantidadeInicial", "minima", "maxima", "nascimentosPorDia", "mortesPorDia"]
        },
        habitatsAlternativos: { type: "array", items: { type: "string" }, maxItems: 0 },
        habitatsPredacao: { type: "array", items: { type: "string" }, maxItems: 0 },
        especiesPresas: { type: "array", items: { type: "string" }, maxItems: 0 },
        especiesPredadoras: { type: "array", items: { type: "string" }, maxItems: 0 },
        especiesNecrófagas: { type: "array", items: { type: "string" }, maxItems: 0 },
        consumoCarcacaPorIndividuoDia: { type: "number" },
        recursosAmbientais: { type: "array", maxItems: 0, items: { type: "object" } },
        carcaca: { type: "object", additionalProperties: false },
        rotasMigracao: { type: "array", maxItems: 0, items: { type: "object" } },
        territorio: { type: "object", additionalProperties: false }
      },
      required: ["papelEcologico", "dieta", "populacao", "habitatsAlternativos", "habitatsPredacao", "especiesPresas", "especiesPredadoras", "especiesNecrófagas", "consumoCarcacaPorIndividuoDia", "recursosAmbientais", "carcaca", "rotasMigracao", "territorio"]
    },
    habilidades: { type: "array", items: { type: "string" } },
    ataques: {
      type: "array",
      items: {
        type: "object",
        additionalProperties: false,
        properties: {
          id: { type: "string" },
          nome: { type: "string" },
          descricao: { type: "string" },
          tipoDano: { type: "string" },
          elemento: { type: "string" },
          danoBase: { type: "integer" },
          multiplicador: { type: "number" },
          custoMana: { type: "integer" },
          custoManaMinimo: { type: "integer" },
          custoManaMaximo: { type: "integer" },
          efeitos: { type: "array", items: { type: "string" } },
          duracaoTurnos: { type: "integer" },
          chanceAplicacao: { type: "integer" },
          chanceUso: { type: "integer" },
          turnosCarregamento: { type: "integer" },
          turnosRecarga: { type: "integer" },
          podeSerInterrompida: { type: "boolean" }
        },
        required: ["id", "nome", "descricao", "tipoDano", "elemento", "danoBase", "multiplicador", "custoMana", "custoManaMinimo", "custoManaMaximo", "efeitos", "duracaoTurnos", "chanceAplicacao", "chanceUso", "turnosCarregamento", "turnosRecarga", "podeSerInterrompida"]
      }
    },
    drops: {
      type: "array",
      minItems: 3,
      maxItems: 12,
      items: {
        type: "object",
        additionalProperties: false,
        properties: {
          itemId: { type: "string" },
          nome: { type: "string" },
          descricao: { type: "string" },
          tipo: { type: "string", enum: ["MATERIAL", "EQUIPAMENTO"] },
          familiaMaterialId: { type: "string", enum: ["", "couro", "osso", "presa", "garra", "escama", "chifre", "carapaca", "essencia_arcana", "essencia_elemental", "veneno", "tecido", "cristal"] },
          parteCorporal: { type: "string", enum: ["", "pele", "escamas", "carapaca", "ossos", "presas", "dentes", "garras", "chifres", "asas", "penas", "plumas", "cauda", "tentaculos", "antenas", "ferrão", "glandulas", "sangue", "nucleo", "olhos", "crista", "barbatanas", "branquias", "tecido_muscular", "cristais", "veneno"] },
          raridade: { type: "string", enum: CREATURE_RARITIES },
          chancePercentual: { type: "number" },
          garantido: { type: "boolean" },
          quantidadeMinima: { type: "integer" },
          quantidadeMaxima: { type: "integer" },
          tipoEquipamento: { type: "string", enum: ["", "WEAPON", "ARMOR", "HELMET", "BOOTS", "GLOVES", "RING", "NECKLACE", "SHIELD"] },
          raridadeEquipamento: { type: "string", enum: ["", ...EQUIPMENT_RARITIES] },
          rankEquipamento: { type: "string", enum: CREATURE_RANKS },
          nivelRequerido: { type: "integer" },
          atributos: {
            type: "object",
            additionalProperties: false,
            properties: {
              strength: { type: "integer" },
              intelligence: { type: "integer" },
              agility: { type: "integer" },
              vitality: { type: "integer" },
              spirit: { type: "integer" },
              physicalDamage: { type: "integer" },
              magicalDamage: { type: "integer" },
              defense: { type: "integer" }
            },
            required: ["strength", "intelligence", "agility", "vitality", "spirit", "physicalDamage", "magicalDamage", "defense"]
          },
          efeitoEspecial: { type: "string" }
        },
        required: ["itemId", "nome", "descricao", "tipo", "familiaMaterialId", "parteCorporal", "raridade", "chancePercentual", "garantido", "quantidadeMinima", "quantidadeMaxima", "tipoEquipamento", "raridadeEquipamento", "rankEquipamento", "nivelRequerido", "atributos", "efeitoEspecial"]
      }
    }
  },
  required: ["nome", "descricao", "rank", "nivel", "vidaMaxima", "ataque", "defesa", "manaMaxima", "agilidade", "poderMagico", "experienciaBase", "perigo", "bioma", "habitat", "raridade", "anatomia", "ecologia", "habilidades", "ataques", "drops"]
};

export function validGeneratedCreature(creature, requestData) {
  const rankIndex = CREATURE_RANKS.indexOf(creature.rank);
  const requestedRankIndex = CREATURE_RANKS.indexOf(requestData.rank);
  const integerFields = ["nivel", "vidaMaxima", "ataque", "defesa", "manaMaxima", "agilidade", "poderMagico", "experienciaBase", "perigo"];

  if (!creature.nome?.trim() || creature.nome.length > 80 || !creature.descricao?.trim() || creature.descricao.length > 1200) return false;
  if (rankIndex < 0 || rankIndex > requestedRankIndex) return false;
  if (integerFields.some((field) => !Number.isInteger(creature[field]) || creature[field] < 0 || creature[field] > 1000000)) return false;
  if (creature.nivel < 1 || creature.vidaMaxima < 1 || creature.ataque < 1 || creature.experienciaBase < 1) return false;
  if (creature.perigo > 100 || !CREATURE_RARITIES.includes(creature.raridade)) return false;
  if (!creature.bioma?.trim() || creature.bioma.length > 100 || creature.bioma !== requestData.biome || creature.habitat !== requestData.habitat) return false;
  const partesAnatomicas = creature.anatomia?.partesCorporais;
  const partesPermitidas = ["pele", "escamas", "carapaca", "ossos", "presas", "dentes", "garras", "chifres", "asas", "penas", "plumas", "cauda", "tentaculos", "antenas", "ferrão", "glandulas", "sangue", "nucleo", "olhos", "crista", "barbatanas", "branquias", "tecido_muscular", "cristais", "veneno"];
  if (!Array.isArray(partesAnatomicas) || partesAnatomicas.length < 2 || partesAnatomicas.length > 24 ||
      new Set(partesAnatomicas).size !== partesAnatomicas.length ||
      partesAnatomicas.some((parte) => !partesPermitidas.includes(parte))) return false;
  const ecology = creature.ecologia;
  const population = ecology?.populacao;
  const ecologicalRoles = ["herbivoro", "predador", "onivoro", "necrófago", "aquatico", "anfibio", "parasita", "detritivoro"];
  const diets = ["vegetais", "carne", "onivora", "carcacas", "recursos_aquaticos", "parasitaria", "detritos"];
  if (!ecology || typeof ecology !== "object" || !ecologicalRoles.includes(ecology.papelEcologico) ||
      !diets.includes(ecology.dieta) || !population || typeof population !== "object") return false;
  if (!Number.isInteger(population.minima) || !Number.isInteger(population.quantidadeInicial) ||
      !Number.isInteger(population.maxima) || population.minima < 1 ||
      population.quantidadeInicial < 2 || population.quantidadeInicial > 6 || population.quantidadeInicial < population.minima || population.maxima < population.quantidadeInicial ||
      population.maxima > 24 || population.minima > 2) return false;
  if (!Number.isFinite(population.nascimentosPorDia) || !Number.isFinite(population.mortesPorDia) ||
      population.nascimentosPorDia < 0 || population.nascimentosPorDia > 1 ||
      population.mortesPorDia < 0 || population.mortesPorDia > 1) return false;
  const combatFormation = ecology.formacaoCombate;
  const combatFormationTypes = ["dupla", "matilha", "bando", "patrulha", "colonia", "enxame", "cardume", "manada", "tropa", "alcateia"];
  if (combatFormation !== undefined &&
      (!combatFormation || typeof combatFormation !== "object" || Array.isArray(combatFormation) ||
       !combatFormationTypes.includes(combatFormation.tipo) ||
       !Number.isInteger(combatFormation.minimo) || !Number.isInteger(combatFormation.maximo) ||
       combatFormation.minimo < 2 || combatFormation.maximo < combatFormation.minimo || combatFormation.maximo > 10)) return false;
  if (!Array.isArray(ecology.habitatsAlternativos) || ecology.habitatsAlternativos.length !== 0 ||
      !Array.isArray(ecology.habitatsPredacao) || ecology.habitatsPredacao.length !== 0 ||
      !Array.isArray(ecology.especiesPresas) || ecology.especiesPresas.length !== 0 ||
      !Array.isArray(ecology.especiesPredadoras) || ecology.especiesPredadoras.length !== 0 ||
      !Array.isArray(ecology.especiesNecrófagas) || ecology.especiesNecrófagas.length !== 0 ||
      !Array.isArray(ecology.recursosAmbientais) || ecology.recursosAmbientais.length !== 0 ||
      !Array.isArray(ecology.rotasMigracao) || ecology.rotasMigracao.length !== 0 ||
      !ecology.carcaca || typeof ecology.carcaca !== "object" || Object.keys(ecology.carcaca).length !== 0 ||
      !ecology.territorio || typeof ecology.territorio !== "object" || Object.keys(ecology.territorio).length !== 0 ||
      ecology.consumoCarcacaPorIndividuoDia !== 0) return false;
  if ((ecology.papelEcologico === "necrófago") !== (ecology.dieta === "carcacas")) return false;
  const habitatAquatico = ["agua_doce", "rio", "agua_pantanosa", "mar_aberto"].includes(requestData.habitat);
  const slot = String(requestData.variationSlot || "");
  const slotAquatico = /aquatico|pelagico|recifal|abissal/.test(slot);
  const slotAnfibio = slot.includes("anfibio");
  if (habitatAquatico && !slotAquatico && !slotAnfibio) return false;
  if (!habitatAquatico && slotAquatico) return false;
  if (requestData.ecosystemId === "mar_eternal" && (!habitatAquatico || !slotAquatico)) return false;
  if (slot.includes("herbivoro") && ecology.papelEcologico !== "herbivoro") return false;
  if (slot.includes("predador") && ecology.papelEcologico !== "predador") return false;
  if (slot.includes("necro") && ecology.papelEcologico !== "necrófago") return false;
  if (slot.includes("anfibio") && ecology.papelEcologico !== "anfibio") return false;
  if (slot.includes("pelagico") || slot.includes("recifal") || slot.includes("abissal")) {
    if (ecology.papelEcologico !== "aquatico" && ecology.papelEcologico !== "predador") return false;
  }
  if (ecology.papelEcologico === "aquatico" && !["recursos_aquaticos", "carne", "onivora"].includes(ecology.dieta)) return false;
  if (ecology.papelEcologico === "herbivoro" && ecology.dieta !== "vegetais") return false;
  if (ecology.papelEcologico === "predador" && ecology.dieta !== "carne") return false;
  if (ecology.papelEcologico === "parasita" && ecology.dieta !== "parasitaria") return false;
  if (ecology.papelEcologico === "detritivoro" && ecology.dieta !== "detritos") return false;
  if (ecology.papelEcologico === "anfibio" && !["onivora", "carne", "vegetais", "recursos_aquaticos"].includes(ecology.dieta)) return false;
  if (ecology.papelEcologico === "onivoro" && ecology.dieta !== "onivora") return false;
  if (!Array.isArray(creature.habilidades) || creature.habilidades.length < 1 || creature.habilidades.length > 8 ||
      creature.habilidades.some((skill) => typeof skill !== "string" || !skill.trim() || skill.length > 160)) return false;
  if (!Array.isArray(creature.ataques) || creature.ataques.length < 1 || creature.ataques.length > 6) return false;
  if (!Array.isArray(creature.drops) || creature.drops.length < 3 || creature.drops.length > 12) return false;

  for (const attack of creature.ataques) {
    if (!attack.id?.trim() || attack.id.length > 80 || !attack.nome?.trim() || attack.nome.length > 80 ||
        !attack.descricao?.trim() || attack.descricao.length > 500 ||
        !attack.tipoDano?.trim() || attack.tipoDano.length > 40 ||
        !attack.elemento?.trim() || attack.elemento.length > 40) return false;

    const attackIntegers = [
      attack.danoBase, attack.custoMana, attack.custoManaMinimo, attack.custoManaMaximo,
      attack.duracaoTurnos, attack.chanceAplicacao, attack.chanceUso,
      attack.turnosCarregamento, attack.turnosRecarga
    ];
    if (!attackIntegers.every(Number.isInteger)) return false;
    if (!Number.isFinite(attack.multiplicador) || attack.multiplicador < 0 || attack.multiplicador > 20) return false;
    if (attack.danoBase < 0 || attack.danoBase > 100000 || attack.custoMana < 0 ||
        attack.custoManaMinimo < 0 || attack.custoManaMaximo < attack.custoManaMinimo ||
        attack.custoMana > attack.custoManaMaximo || attack.custoManaMaximo > 100000) return false;
    if (attack.duracaoTurnos < 0 || attack.duracaoTurnos > 20 ||
        attack.chanceAplicacao < 0 || attack.chanceAplicacao > 100 ||
        attack.chanceUso < 0 || attack.chanceUso > 100 ||
        attack.turnosCarregamento < 0 || attack.turnosCarregamento > 10 ||
        attack.turnosRecarga < 0 || attack.turnosRecarga > 20) return false;
    if (typeof attack.podeSerInterrompida !== "boolean" ||
        !Array.isArray(attack.efeitos) || attack.efeitos.length > 8 ||
        attack.efeitos.some((effect) => typeof effect !== "string" || !effect.trim() || effect.length > 120)) return false;
  }

  const idsDrops = new Set();
  const familiasDrops = new Set();
  const partesDrops = new Set();
  const partesPorFamilia = { couro: ["pele"], osso: ["ossos"], presa: ["presas", "dentes"], garra: ["garras"], escama: ["escamas"], chifre: ["chifres"], carapaca: ["carapaca"], essencia_arcana: ["nucleo", "olhos", "sangue", "cristais"], essencia_elemental: ["nucleo", "cristais", "sangue"], veneno: ["glandulas", "veneno"], tecido: ["pele", "penas", "plumas", "tecido_muscular"], cristal: ["cristais"] };
  let totalMateriais = 0;
  for (const drop of creature.drops) {
    if (!drop.itemId?.trim() || drop.itemId.length > 100 || !drop.nome?.trim() || drop.nome.length > 80 ||
        !drop.descricao?.trim() || drop.descricao.length > 500 || !CREATURE_RARITIES.includes(drop.raridade)) return false;
    if (idsDrops.has(drop.itemId)) return false;
    idsDrops.add(drop.itemId);
    if (!["MATERIAL", "EQUIPAMENTO"].includes(drop.tipo) || typeof drop.garantido !== "boolean") return false;
    const familiasMateriais = ["couro", "osso", "presa", "garra", "escama", "chifre", "carapaca", "essencia_arcana", "essencia_elemental", "veneno", "tecido", "cristal"];
    if (drop.tipo === "MATERIAL" && !familiasMateriais.includes(drop.familiaMaterialId)) return false;
    const partesCorporais = ["", "pele", "escamas", "carapaca", "ossos", "presas", "dentes", "garras", "chifres", "asas", "penas", "plumas", "cauda", "tentaculos", "antenas", "ferrão", "glandulas", "sangue", "nucleo", "olhos", "crista", "barbatanas", "branquias", "tecido_muscular", "cristais", "veneno"];
    if (!partesCorporais.includes(drop.parteCorporal)) return false;
    if (drop.tipo === "EQUIPAMENTO" && drop.parteCorporal !== "") return false;
    if (drop.tipo === "MATERIAL") {
      if (!partesPorFamilia[drop.familiaMaterialId]?.includes(drop.parteCorporal) || !partesAnatomicas.includes(drop.parteCorporal)) return false;
      totalMateriais += 1;
      familiasDrops.add(drop.familiaMaterialId);
      partesDrops.add(drop.parteCorporal);
    }
    if (drop.tipo === "MATERIAL" &&
        CREATURE_RARITIES.indexOf(drop.raridade) > CREATURE_RARITIES.indexOf(MATERIAL_RARITY_MAX_BY_RANK[creature.rank])) return false;
    if (drop.tipo === "EQUIPAMENTO" && drop.familiaMaterialId !== "") return false;
    if (!Number.isFinite(drop.chancePercentual) || drop.chancePercentual < 0 || drop.chancePercentual > 100) return false;
    if (drop.garantido && drop.chancePercentual !== 100) return false;
    if (!Number.isInteger(drop.quantidadeMinima) || !Number.isInteger(drop.quantidadeMaxima) ||
        drop.quantidadeMinima < 1 || drop.quantidadeMaxima < drop.quantidadeMinima || drop.quantidadeMaxima > 999) return false;
    if (!Number.isInteger(drop.nivelRequerido) || drop.nivelRequerido < 1 || drop.nivelRequerido > 10000) return false;

    const attributeKeys = ["strength", "intelligence", "agility", "vitality", "spirit", "physicalDamage", "magicalDamage", "defense"];
    if (!drop.atributos || attributeKeys.some((key) =>
      !Number.isInteger(drop.atributos[key]) || drop.atributos[key] < 0 || drop.atributos[key] > 100000
    )) return false;

    if (drop.tipo === "EQUIPAMENTO") {
      if (!["WEAPON", "ARMOR", "HELMET", "BOOTS", "GLOVES", "RING", "NECKLACE", "SHIELD"].includes(drop.tipoEquipamento)) return false;
      if (!CREATURE_RANKS.includes(drop.rankEquipamento) || !EQUIPMENT_RARITIES.includes(drop.raridadeEquipamento)) return false;
      if (drop.quantidadeMinima !== 1 || drop.quantidadeMaxima !== 1) return false;
      if (CREATURE_RANKS.indexOf(drop.rankEquipamento) > CREATURE_RANKS.indexOf(creature.rank)) return false;
      if (typeof drop.efeitoEspecial !== "string" || drop.efeitoEspecial.length > 300) return false;
    } else {
      if (drop.tipoEquipamento !== "" || drop.raridadeEquipamento !== "" || drop.rankEquipamento !== "E") return false;
      if (attributeKeys.some((key) => drop.atributos[key] !== 0) || drop.efeitoEspecial !== "") return false;
    }
  }

  // Cada espécie precisa ter uma identidade de coleta: ao menos três materiais distintos,
  // distribuídos por duas famílias anatômicas/químicas, além de possíveis equipamentos.
  if (totalMateriais < 3 || familiasDrops.size < 2 || partesDrops.size < 2) return false;

  if (requestData.isBoss && !creature.drops.some((drop) =>
    drop.tipo === "EQUIPAMENTO" && drop.garantido && drop.chancePercentual === 100 && drop.efeitoEspecial?.trim()
  )) return false;

  return true;
}

export function raridadeParaGodot(valor) {
  const chave = String(valor || "COMUM").trim().toLocaleUpperCase("pt-BR");
  const mapa = {
    "COMUM": "comum",
    "INCOMUM": "incomum",
    "RARO": "raro",
    "ÉPICO": "epico",
    "EPICO": "epico",
    "LENDÁRIO": "lendario",
    "LENDARIO": "lendario",
    "MÍTICO": "mitico",
    "MITICO": "mitico",
    "MUNDO": "divino"
  };
  return mapa[chave] || "comum";
}

// Mantém o contrato original do Worker e acrescenta os nomes esperados
// pelo catálogo Godot. A ecologia não é inventada aqui: sem população e
// território validados, a espécie pode ser usada em encontros, mas não
// recebe um grupo selvagem automático.
export function adaptarCriaturaParaGodot(criatura, requestData) {
  const habilidadesTexto = Array.isArray(criatura.habilidades) ? criatura.habilidades.slice() : [];
  const habilidades = habilidadesTexto
    .map((nome, indice) => {
      const texto = String(nome || "").trim();
      const slug = texto.normalize("NFD").replace(/[\u0300-\u036f]/g, "")
        .toLowerCase().replace(/[^a-z0-9]+/g, "_").replace(/^_+|_+$/g, "")
        .slice(0, 48);
      return { id: "habilidade_" + (indice + 1) + "_" + (slug || "criatura"), nome: texto };
    });
  const tabelaDrops = (Array.isArray(criatura.drops) ? criatura.drops : []).map((drop) => ({
    ...drop,
    itemId: drop.itemId,
    nome: drop.nome,
    categoria: drop.tipo === "EQUIPAMENTO" ? "equipamento" : "material",
    raridade: raridadeParaGodot(drop.raridade),
    chance: Number(drop.chancePercentual) / 100,
    quantidadeMinima: drop.quantidadeMinima,
    quantidadeMaxima: drop.quantidadeMaxima
  }));
  return {
    ...criatura,
    raridade: raridadeParaGodot(criatura.raridade),
    ecossistemaId: requestData.ecosystemId,
    bioma: requestData.biome,
    habitat: requestData.habitat,
    habilidadesTexto,
    habilidades,
    tabelaDrops,
    chefe: Boolean(requestData.isBoss),
    iconePath: "",
    detalhePath: ""
  };
}

async function generateCreature(env, requestData) {
  if (!env.OPENAI_API_KEY) {
    return jsonResponse({ error: "AI_NOT_CONFIGURED", message: "A chave da IA não está configurada." }, 503);
  }

  const bossInstruction = requestData.isBoss
    ? "Crie um CHEFE regional único, imponente e mais perigoso, adequado para uma batalha de chefe. chefe deve ser true."
    : "Crie uma criatura comum de encontro, não um chefe. chefe deve ser false.";

  const prompt = [
    "Crie exatamente uma criatura original para o RPG Ascensão do Soberano.",
    "Responda somente no formato JSON definido pelo schema.",
    "Toda a escrita visível ao jogador deve estar em português do Brasil.",
    "Respeite exatamente o ecossistema, bioma e habitat canônico recebidos; não misture espécies nem materiais de outras regiões.",
    "O campo habitat deve ser exatamente o ID canônico recebido no contexto. Não invente outro nome nem mude o habitat.",
    "O variationSlot é um contrato semântico: fauna_herbivoro exige herbívoro; fauna_predador exige predador carnívoro; fauna_insetoide exige anatomia de artrópode; fauna_arboricola exige locomoção e anatomia adaptadas a árvores; fauna_noturno exige adaptações sensoriais noturnas; fauna_necrofago exige dieta de carcaças; fauna_aquatico exige vida em água doce; fauna_anfibio e fauna_anfibio_aquatico exigem adaptação a água e terra; fauna_venenoso exige mecanismo de toxina; fauna_escavador exige anatomia fossorial; fauna_pelagico exige vida em mar aberto; fauna_recifal exige adaptação a recifes; fauna_abissal exige vida em grandes profundidades; fauna_voador exige voo funcional; fauna_escalador exige escalada; fauna_urbano exige adaptação a estruturas construídas; fauna_subterraneo exige vida subterrânea; fauna_emboscador exige caça por emboscada; fauna_elite exige uma variante excepcional do ecossistema. Não transforme o papel solicitado apenas em adjetivo: ele deve mudar anatomia, comportamento, ataques e materiais obtidos.",
    "A variação solicitada deve preservar identidade própria para o slot informado e não repetir nomes, anatomia ou drops de outras variações do mesmo habitat.",
    "Declare anatomia.partesCorporais com todas as partes realmente presentes na criatura. Cada MATERIAL deve apontar parteCorporal para uma dessas partes e informar a parte anatômica real que origina o material (por exemplo pele, escamas, ossos, presas, glândulas, sangue ou núcleo). Não associe materiais a partes inexistentes na anatomia descrita. Essências e venenos devem apontar para núcleo, glândulas ou outra origem biológica coerente. EQUIPAMENTO não possui parteCorporal.",
    "O rank gerado deve ser igual ou inferior ao rank máximo solicitado.",
    "A anatomia precisa ser específica da espécie: não liste partes genéricas que ela não possui. Cada drop material deve vir de uma parte declarada em anatomia.partesCorporais.",
    "Declare ecologia biologicamente coerente com o papel do slot e o habitat. Informe papelEcologico e dieta compatíveis. Populacao deve ter quantidadeInicial entre 2 e 6, minima entre 1 e 2, maxima entre quantidadeInicial e 24, nascimentosPorDia e mortesPorDia entre 0 e 1. Para espécies raras ou predadoras use populações menores; para presas pequenas e herbívoros pode usar grupos maiores. Declare ecologia.formacaoCombate SOMENTE se a espécie realmente caça, patrulha, protege ninho ou vive e luta socialmente; omita o campo para espécies solitárias ou territoriais. Quando declarar, escolha tipo coerente entre dupla, matilha, bando, patrulha, colonia, enxame, cardume, manada, tropa ou alcateia, com minimo de 2 e maximo entre minimo e 10. Não transforme todo grupo populacional em grupo de combate. Não invente IDs de outras espécies, rotas, recursos ou coordenadas. Deixe habitatsAlternativos, habitatsPredacao, especiesPresas, especiesPredadoras, especiesNecrófagas, recursosAmbientais e rotasMigracao vazios; consumoCarcacaPorIndividuoDia deve ser zero e carcaca/territorio devem ser objetos vazios. O servidor vai vincular relações ecológicas, recursos e território depois de catalogar as espécies e validar o mapa.",
    "Crie atributos coerentes com rank, nível e perigo, sem números absurdos.",
    "Inclua habilidades, ao menos um ataque funcional e uma tabela rica com no mínimo 3 MATERIAIS distintos de pelo menos 2 famílias canônicas diferentes; chefes também precisam desses materiais além do equipamento especial.",
    "Crie entre 4 e 8 drops no total, preferencialmente 4 a 6 materiais distintos e no máximo 2 equipamentos. Nunca repita itemId. Distribua os materiais entre partes anatômicas diferentes (por exemplo couro, osso, presa, garra, escama, chifre, carapaça, tecido, veneno, cristal ou essência quando fizer sentido). Evite que toda criatura solte apenas couro e osso: a combinação deve refletir espécie e ecologia. Cada drop deve indicar tipo MATERIAL ou EQUIPAMENTO, quantidade mínima e máxima; materiais devem combinar com anatomia, espécie, bioma e habitat. A raridade de MATERIAL nunca pode superar o teto do rank da criatura: E=COMUM, D=INCOMUM, C=RARO, B=ÉPICO, A=LENDÁRIO, S=MÍTICO, SS/SSS=MUNDO. Não contorne essa progressão usando materiais de raridade alta em criaturas fracas. Todo MATERIAL deve escolher exatamente uma familiaMaterialId canônica entre couro, osso, presa, garra, escama, chifre, carapaca, essencia_arcana, essencia_elemental, veneno, tecido e cristal; EQUIPAMENTO deve usar familiaMaterialId vazio. Não classifique um material por conveniência: escolha a família que descreve sua substância real.",
    "Equipamentos devem usar os espaços válidos do jogo, raridadeEquipamento exatamente em COMMON, UNCOMMON, RARE, EPIC, LEGENDARY ou MYTHIC, rank, nível requerido, atributos numéricos e efeito especial coerentes com a criatura.",
    "Para CHEFES, inclua obrigatoriamente pelo menos um EQUIPAMENTO garantido com efeitoEspecial não vazio. O equipamento garantido pode ter raridade COMUM; o efeito especial deve refletir a origem do chefe.",
    "Para materiais, tipoEquipamento e raridadeEquipamento devem ser strings vazias, rankEquipamento deve ser E e atributos devem ser zero. Para equipamentos, quantidadeMinima e quantidadeMaxima devem ser 1.",
    "Use raridades exatamente desta lista: COMUM, INCOMUM, RARO, ÉPICO, LENDÁRIO, MÍTICO, MUNDO.",
    "Não gere caminhos de imagem nem URLs; os campos de imagem serão preenchidos pelo jogo depois.",
    bossInstruction,
    "Slot de variação global: " + strOrEmpty(requestData.variationSlot),
    "Os slots fauna_aquatico, fauna_predador_aquatico, fauna_noturno_aquatico, fauna_necrofago_aquatico e fauna_elite_aquatico representam espécies de água doce; fauna_anfibio pode viver em água e terra. fauna_pelagico é de mar aberto, fauna_recifal é de recifes e fauna_abissal é de grandes profundidades. fauna_venenoso_aquatico deve ter mecanismo de toxina próprio de ambiente aquático. Os slots aquáticos exigem anatomia e respiração compatíveis com água, sem patas terrestres genéricas como locomoção principal. Não confunda fauna terrestre com aquática.",
    "Contexto: " + JSON.stringify(requestData)
  ].join("\n");

  let response;
  try {
    response = await fetch("https://api.openai.com/v1/responses", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${env.OPENAI_API_KEY}`,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        model: "gpt-6-luna",
        reasoning: { effort: "none" },
        input: prompt,
        max_output_tokens: 4600,
        text: {
          format: {
            type: "json_schema",
            name: "ascensao_creature",
            strict: true,
            schema: creatureSchema
          }
        }
      }),
      signal: AbortSignal.timeout(45000)
    });
  } catch {
    return jsonResponse({ error: "OPENAI_CONNECTION_FAILED", message: "Não foi possível conectar ao serviço de geração." }, 502);
  }

  if (!response.ok) {
    return jsonResponse({ error: "OPENAI_REQUEST_FAILED", message: "O serviço de geração recusou a solicitação.", upstreamStatus: response.status }, 502);
  }

  let result;
  try {
    result = await response.json();
  } catch {
    return jsonResponse({ error: "OPENAI_INVALID_RESPONSE", message: "A resposta da IA não pôde ser interpretada." }, 502);
  }

  const outputText = (result.output || [])
    .flatMap((item) => item.content || [])
    .find((item) => item.type === "output_text")?.text;

  if (!outputText) {
    return jsonResponse({ error: "OPENAI_EMPTY_OUTPUT", message: "A IA não retornou os dados da criatura." }, 502);
  }

  let generated;
  try {
    generated = JSON.parse(outputText);
  } catch {
    return jsonResponse({ error: "OPENAI_INVALID_JSON", message: "A IA retornou dados em formato inválido." }, 502);
  }

  if (!validGeneratedCreature(generated, requestData)) {
    return jsonResponse({ error: "CREATURE_VALIDATION_FAILED", message: "A criatura gerada não passou pelas validações do jogo." }, 422);
  }

  const criaturaGerada = {
    id: "criatura_" + crypto.randomUUID(),
    ...generated,
    ecosystemId: requestData.ecosystemId,
    bioma: requestData.biome,
    chefe: requestData.isBoss,
    imagemId: "",
    imagemIconeCaminho: "",
    imagemDetalhadaCaminho: "",
    versao: 1
  };
  return jsonResponse(adaptarCriaturaParaGodot(criaturaGerada, requestData), 201);
}


function strOrEmpty(value) {
  return typeof value === "string" ? value : "";
}

const MAX_MONTHLY_AI_REQUESTS = 4000;

// Com GPT-6 Luna, reservamos conservadoramente até US$ 0,0015 por chamada:
// até ~4.000 tokens de entrada + 2.200 tokens de saída. O teto de 4.000
// chamadas fica em US$ 6,00, abaixo de R$ 50 usando R$ 8,00/US$.
export class MonthlyAIBudget {
  constructor(ctx, env) {
    this.ctx = ctx;
    this.ctx.storage.sql.exec(`
      CREATE TABLE IF NOT EXISTS monthly_ai_usage (
        month TEXT PRIMARY KEY,
        reservations INTEGER NOT NULL DEFAULT 0
      )
    `);
  }

  async fetch(request) {
    if (request.method === "GET") {
      const month = new URL(request.url).searchParams.get("month");
      if (typeof month !== "string" || !/^\d{4}-\d{2}$/.test(month)) {
        return new Response("Invalid month", { status: 400 });
      }
      const rows = this.ctx.storage.sql.exec(
        "SELECT reservations FROM monthly_ai_usage WHERE month = ?",
        month
      ).toArray();
      return new Response(
        JSON.stringify({
          used: rows.length ? rows[0].reservations : 0,
          limit: MAX_MONTHLY_AI_REQUESTS
        }),
        { headers: { "Content-Type": "application/json; charset=utf-8" } }
      );
    }

    if (request.method !== "POST") {
      return new Response("Method not allowed", { status: 405 });
    }

    let body;
    try {
      body = await request.json();
    } catch {
      return new Response("Invalid JSON", { status: 400 });
    }

    const month = body?.month;
    if (typeof month !== "string" || !/^\d{4}-\d{2}$/.test(month)) {
      return new Response("Invalid month", { status: 400 });
    }

    // Uma única instrução SQL atômica impede que chamadas simultâneas
    // ultrapassem o limite mensal.
    const rows = this.ctx.storage.sql.exec(
      `INSERT INTO monthly_ai_usage (month, reservations)
       VALUES (?, 1)
       ON CONFLICT(month) DO UPDATE
       SET reservations = reservations + 1
       WHERE reservations < ?
       RETURNING reservations`,
      month,
      MAX_MONTHLY_AI_REQUESTS
    ).toArray();

    if (rows.length === 0) {
      return new Response(
        JSON.stringify({
          allowed: false,
          limit: MAX_MONTHLY_AI_REQUESTS
        }),
        {
          status: 429,
          headers: { "Content-Type": "application/json; charset=utf-8" }
        }
      );
    }

    return new Response(
      JSON.stringify({
        allowed: true,
        used: rows[0].reservations,
        limit: MAX_MONTHLY_AI_REQUESTS
      }),
      {
        status: 200,
        headers: { "Content-Type": "application/json; charset=utf-8" }
      }
    );
  }
}

// Namespace Durable Object antigo mantido deliberadamente ativo durante a transição para D1.
// Não é vinculado ao runtime atual; a classe fica exportada para impedir que Wrangler
// trate o namespace provisionado como órfão e apague seus dados.
export class PersistentWorldState {
  constructor(ctx, env) {
    this.ctx = ctx;
    this.env = env;
  }

  async fetch() {
    return new Response(
      "PersistentWorldState legado preservado; a persistência atual usa D1.",
      { status: 410, headers: { "Content-Type": "text/plain; charset=utf-8" } },
    );
  }
}

const WORLD_DOCUMENT_KEYS = new Set([
  "characters",
  "creatures",
  "wildlife_groups",
  "ecological_resources",
  "mimics",
  "mimic_pity",
  "cooperative_rooms",
  "allies",
  "world_boss",
  "world_clock",
  "world_events"
]);
const MAX_WORLD_DOCUMENT_BYTES = 900000;
const GLOBAL_WORLD_ID = "ascensao_global";

function isAllowedWorldDocumentKey(key) {
  return WORLD_DOCUMENT_KEYS.has(key) ||
    (/^wildlife_groups_[0-9a-f]{2}$/.test(key) && Number.parseInt(key.slice(-2), 16) < 16) ||
    /^character_[0-9a-f]{64}$/.test(key);
}

function secureTokenMatches(provided, expected) {
  if (typeof provided !== "string" || typeof expected !== "string" ||
      provided.length < 32 || provided.length > 512 || expected.length < 32 || expected.length > 512) {
    return false;
  }
  const left = new TextEncoder().encode(provided);
  const right = new TextEncoder().encode(expected);
  if (left.length !== right.length) return false;
  let difference = 0;
  for (let index = 0; index < left.length; index++) difference |= left[index] ^ right[index];
  return difference === 0;
}

async function handleWorldState(request, env, key, method) {
  if (!isAllowedWorldDocumentKey(key)) {
    return jsonResponse({ error: "INVALID_WORLD_DOCUMENT", message: "Documento global não permitido." }, 400);
  }
  if (!env.WORLD_STATE) {
    return jsonResponse({ error: "WORLD_STORAGE_NOT_CONFIGURED", message: "O banco global ainda não foi configurado." }, 503);
  }
  const authorization = request.headers.get("Authorization") || "";
  const match = authorization.match(/^Bearer\s+(.+)$/i);
  if (!env.WORLD_STORAGE_TOKEN || !match || !secureTokenMatches(match[1], env.WORLD_STORAGE_TOKEN)) {
    return jsonResponse({ error: "UNAUTHORIZED_SERVER", message: "Credencial do servidor ausente ou inválida." }, 401);
  }

  try {
    if (method === "GET") {
      const row = await env.WORLD_STATE.prepare(
        "SELECT revision, payload, updated_at FROM world_documents WHERE world_id = ? AND document_key = ?"
      ).bind(GLOBAL_WORLD_ID, key).first();
      if (!row) return jsonResponse({ worldId: GLOBAL_WORLD_ID, key, revision: 0, payload: null });
      let payload;
      try { payload = JSON.parse(row.payload); } catch {
        return jsonResponse({ error: "WORLD_DOCUMENT_CORRUPT", message: "Documento global corrompido; gravação bloqueada." }, 500);
      }
      return jsonResponse({ worldId: GLOBAL_WORLD_ID, key, revision: row.revision, updatedAt: row.updated_at, payload });
    }

    if (method !== "PUT") {
      return jsonResponse({ error: "METHOD_NOT_ALLOWED" }, 405);
    }
    const ownerId = request.headers.get("X-World-Server-ID") || "";
    const leaseToken = request.headers.get("X-World-Lease-Token") || "";
    if (!/^[a-zA-Z0-9_-]{8,80}$/.test(ownerId) || !/^[a-fA-F0-9]{64,128}$/.test(leaseToken)) {
      return jsonResponse({ error: "WORLD_LEASE_REQUIRED", message: "Somente o host que possui a lease global pode gravar o mundo." }, 423);
    }
    const lease = await env.WORLD_STATE.prepare(
      "SELECT owner_id, lease_token, expires_at FROM world_server_lease WHERE world_id = ?"
    ).bind(GLOBAL_WORLD_ID).first();
    if (!lease || lease.expires_at <= Date.now() || lease.owner_id !== ownerId ||
        !secureTokenMatches(leaseToken, lease.lease_token || "")) {
      return jsonResponse({ error: "WORLD_LEASE_INVALID", message: "A lease do servidor expirou ou pertence a outra instância. A gravação foi bloqueada." }, 423);
    }
    const parsed = await readJsonBodyLimited(request, MAX_WORLD_DOCUMENT_BYTES + 4096);
    if (!parsed.ok) {
      return jsonResponse({
        error: parsed.tooLarge ? "WORLD_DOCUMENT_TOO_LARGE" : "INVALID_JSON",
        message: parsed.tooLarge ? "Documento global excede o limite de 900 KB." : "Corpo JSON inválido."
      }, parsed.tooLarge ? 413 : 400);
    }
    const body = parsed.value;
    if (!body || !Number.isSafeInteger(body.expectedRevision) || body.expectedRevision < 0 ||
        body.payload === undefined || body.payload === null || typeof body.payload !== "object") {
      return jsonResponse({ error: "INVALID_WORLD_DOCUMENT", message: "Revisão ou conteúdo do documento inválido." }, 400);
    }
    const serialized = JSON.stringify(body.payload);
    if (new TextEncoder().encode(serialized).byteLength > MAX_WORLD_DOCUMENT_BYTES) {
      return jsonResponse({ error: "WORLD_DOCUMENT_TOO_LARGE", message: "Documento global excede o limite de 900 KB." }, 413);
    }
    const now = Date.now();
    let result;
    if (body.expectedRevision === 0) {
      result = await env.WORLD_STATE.prepare(
        "INSERT INTO world_documents (world_id, document_key, revision, payload, updated_at) SELECT ?, ?, 1, ?, ? WHERE EXISTS (SELECT 1 FROM world_server_lease WHERE world_id = ? AND owner_id = ? AND lease_token = ? AND expires_at > ?) ON CONFLICT(world_id, document_key) DO NOTHING RETURNING revision"
      ).bind(GLOBAL_WORLD_ID, key, serialized, now, GLOBAL_WORLD_ID, ownerId, leaseToken, now).all();
    } else {
      result = await env.WORLD_STATE.prepare(
        "UPDATE world_documents SET revision = revision + 1, payload = ?, updated_at = ? WHERE world_id = ? AND document_key = ? AND revision = ? AND EXISTS (SELECT 1 FROM world_server_lease WHERE world_id = ? AND owner_id = ? AND lease_token = ? AND expires_at > ?) RETURNING revision"
      ).bind(serialized, now, GLOBAL_WORLD_ID, key, body.expectedRevision, GLOBAL_WORLD_ID, ownerId, leaseToken, now).all();
    }
    const row = result.results?.[0];
    if (!row) {
      const current = await env.WORLD_STATE.prepare(
        "SELECT revision FROM world_documents WHERE world_id = ? AND document_key = ?"
      ).bind(GLOBAL_WORLD_ID, key).first();
      return jsonResponse({
        error: "REVISION_CONFLICT",
        message: "O documento foi alterado por outra gravação; recarregue antes de tentar novamente.",
        currentRevision: current?.revision ?? 0
      }, 409);
    }
    return jsonResponse({ worldId: GLOBAL_WORLD_ID, key, revision: row.revision, updatedAt: now }, 200);
  } catch {
    return jsonResponse({ error: "WORLD_STORAGE_FAILURE", message: "Falha ao acessar a persistência global." }, 503);
  }
}


async function handleAtomicWorldCycle(request, env) {
  if (!env.WORLD_STATE) return jsonResponse({ error: "WORLD_STORAGE_NOT_CONFIGURED" }, 503);
  const authorization = request.headers.get("Authorization") || "";
  const match = authorization.match(/^Bearer\s+(.+)$/i);
  if (!env.WORLD_STORAGE_TOKEN || !match || !secureTokenMatches(match[1], env.WORLD_STORAGE_TOKEN)) {
    return jsonResponse({ error: "UNAUTHORIZED_SERVER" }, 401);
  }
  if (request.method !== "POST") return jsonResponse({ error: "METHOD_NOT_ALLOWED" }, 405);

  const ownerId = request.headers.get("X-World-Server-ID") || "";
  const leaseToken = request.headers.get("X-World-Lease-Token") || "";
  if (!/^[a-zA-Z0-9_-]{8,80}$/.test(ownerId) || !/^[a-fA-F0-9]{64,128}$/.test(leaseToken)) {
    return jsonResponse({ error: "WORLD_LEASE_REQUIRED" }, 423);
  }
  const lease = await env.WORLD_STATE.prepare(
    "SELECT owner_id, lease_token, expires_at FROM world_server_lease WHERE world_id = ?"
  ).bind(GLOBAL_WORLD_ID).first();
  if (!lease || lease.expires_at <= Date.now() || lease.owner_id !== ownerId ||
      !secureTokenMatches(leaseToken, lease.lease_token || "")) {
    return jsonResponse({ error: "WORLD_LEASE_INVALID" }, 423);
  }

  const maxBodyBytes = (MAX_WORLD_DOCUMENT_BYTES * 17) + 65536;
  const parsed = await readJsonBodyLimited(request, maxBodyBytes);
  if (!parsed.ok || !parsed.value || typeof parsed.value !== "object" || Array.isArray(parsed.value)) {
    return jsonResponse({ error: parsed.tooLarge ? "WORLD_CYCLE_TOO_LARGE" : "INVALID_JSON" }, parsed.tooLarge ? 413 : 400);
  }
  const { transactionId, documents } = parsed.value;
  const expectedKeys = ["ecological_resources", ...Array.from({ length: 16 }, (_, i) => "wildlife_groups_" + i.toString(16).padStart(2, "0"))];
  if (typeof transactionId !== "string" || !/^[a-f0-9]{32,64}$/.test(transactionId) ||
      !Array.isArray(documents) || documents.length !== expectedKeys.length) {
    return jsonResponse({ error: "INVALID_WORLD_CYCLE" }, 400);
  }
  const byKey = new Map();
  for (const document of documents) {
    if (!document || typeof document !== "object" || Array.isArray(document) ||
        !expectedKeys.includes(document.key) || byKey.has(document.key) ||
        !Number.isSafeInteger(document.expectedRevision) || document.expectedRevision < 0 ||
        !document.payload || typeof document.payload !== "object" || Array.isArray(document.payload)) {
      return jsonResponse({ error: "INVALID_WORLD_CYCLE_DOCUMENT" }, 400);
    }
    const serialized = JSON.stringify(document.payload);
    if (new TextEncoder().encode(serialized).byteLength > MAX_WORLD_DOCUMENT_BYTES) {
      return jsonResponse({ error: "WORLD_DOCUMENT_TOO_LARGE" }, 413);
    }
    byKey.set(document.key, { key: document.key, expectedRevision: document.expectedRevision, payload: document.payload, serialized });
  }
  if (expectedKeys.some((key) => !byKey.has(key))) return jsonResponse({ error: "INCOMPLETE_WORLD_CYCLE" }, 400);
  const ordered = expectedKeys.map((key) => byKey.get(key));
  const fingerprintInput = JSON.stringify(ordered.map((d) => [d.key, d.expectedRevision, d.serialized]));
  const fingerprint = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(fingerprintInput))
    .then((hash) => Array.from(new Uint8Array(hash), (b) => b.toString(16).padStart(2, "0")).join(""));
  const nonce = Array.from(crypto.getRandomValues(new Uint8Array(16)), (b) => b.toString(16).padStart(2, "0")).join("");
  const now = Date.now();

  const revisionGuards = ordered.map(() =>
    "COALESCE((SELECT revision FROM world_documents WHERE world_id = ? AND document_key = ?), 0) = ?"
  );
  const guardBindings = ordered.flatMap((d) => [GLOBAL_WORLD_ID, d.key, d.expectedRevision]);
  const insertTransaction = env.WORLD_STATE.prepare(
    "INSERT INTO world_cycle_transactions (world_id, transaction_id, nonce, fingerprint, created_at) SELECT ?, ?, ?, ?, ? WHERE " +
    revisionGuards.join(" AND ") +
    " AND EXISTS (SELECT 1 FROM world_server_lease WHERE world_id = ? AND owner_id = ? AND lease_token = ? AND expires_at > ?) ON CONFLICT(world_id, transaction_id) DO NOTHING"
  ).bind(GLOBAL_WORLD_ID, transactionId, nonce, fingerprint, now, ...guardBindings,
    GLOBAL_WORLD_ID, ownerId, leaseToken, now);

  const statements = [insertTransaction];
  for (const document of ordered) {
    if (document.expectedRevision === 0) {
      statements.push(env.WORLD_STATE.prepare(
        "INSERT INTO world_documents (world_id, document_key, revision, payload, updated_at) SELECT ?, ?, 1, ?, ? WHERE EXISTS (SELECT 1 FROM world_cycle_transactions WHERE world_id = ? AND transaction_id = ? AND nonce = ?) AND EXISTS (SELECT 1 FROM world_server_lease WHERE world_id = ? AND owner_id = ? AND lease_token = ? AND expires_at > ?) ON CONFLICT(world_id, document_key) DO NOTHING"
      ).bind(GLOBAL_WORLD_ID, document.key, document.serialized, now, GLOBAL_WORLD_ID, transactionId, nonce, GLOBAL_WORLD_ID, ownerId, leaseToken, now));
    } else {
      statements.push(env.WORLD_STATE.prepare(
        "UPDATE world_documents SET revision = revision + 1, payload = ?, updated_at = ? WHERE world_id = ? AND document_key = ? AND revision = ? AND EXISTS (SELECT 1 FROM world_cycle_transactions WHERE world_id = ? AND transaction_id = ? AND nonce = ?) AND EXISTS (SELECT 1 FROM world_server_lease WHERE world_id = ? AND owner_id = ? AND lease_token = ? AND expires_at > ?)"
      ).bind(document.serialized, now, GLOBAL_WORLD_ID, document.key, document.expectedRevision, GLOBAL_WORLD_ID, transactionId, nonce, GLOBAL_WORLD_ID, ownerId, leaseToken, now));
    }
  }

  try {
    await env.WORLD_STATE.batch(statements);
    const committed = await env.WORLD_STATE.prepare(
      "SELECT nonce, fingerprint FROM world_cycle_transactions WHERE world_id = ? AND transaction_id = ?"
    ).bind(GLOBAL_WORLD_ID, transactionId).first();
    if (!committed) {
      return jsonResponse({ error: "WORLD_CYCLE_REVISION_CONFLICT", message: "Um ou mais documentos mudaram; nenhum documento do ciclo foi alterado." }, 409);
    }
    if (committed.fingerprint !== fingerprint) {
      return jsonResponse({ error: "WORLD_CYCLE_IDEMPOTENCY_CONFLICT" }, 409);
    }
    const revisions = {};
    for (const document of ordered) {
      const row = await env.WORLD_STATE.prepare(
        "SELECT revision, payload FROM world_documents WHERE world_id = ? AND document_key = ?"
      ).bind(GLOBAL_WORLD_ID, document.key).first();
      if (!row) return jsonResponse({ error: "WORLD_CYCLE_INCOMPLETE_COMMIT" }, 503);
      if (row.revision !== document.expectedRevision + 1 || row.payload !== document.serialized) {
        return jsonResponse({
          error: "WORLD_CYCLE_REPLAY_SUPERSEDED",
          message: "O ciclo foi confirmado anteriormente, mas os documentos avançaram desde então."
        }, 409);
      }
      revisions[document.key] = row.revision;
    }
    return jsonResponse({ ok: true, replayed: committed.nonce !== nonce, revisions }, 200);
  } catch (error) {
    console.error("WORLD_CYCLE_FAILURE:", error?.message || String(error));
    return jsonResponse({ error: "WORLD_CYCLE_FAILURE", message: "O ciclo global não foi confirmado." }, 503);
  }
}


async function handleAtomicCharacterTrade(request, env) {
  if (!env.WORLD_STATE) return jsonResponse({ error: "WORLD_STORAGE_NOT_CONFIGURED" }, 503);
  const authorization = request.headers.get("Authorization") || "";
  const match = authorization.match(/^Bearer\s+(.+)$/i);
  if (!env.WORLD_STORAGE_TOKEN || !match || !secureTokenMatches(match[1], env.WORLD_STORAGE_TOKEN)) {
    return jsonResponse({ error: "UNAUTHORIZED_SERVER" }, 401);
  }
  if (request.method !== "POST") return jsonResponse({ error: "METHOD_NOT_ALLOWED" }, 405);
  const ownerId = request.headers.get("X-World-Server-ID") || "";
  const leaseToken = request.headers.get("X-World-Lease-Token") || "";
  if (!/^[a-zA-Z0-9_-]{8,80}$/.test(ownerId) || !/^[a-fA-F0-9]{64,128}$/.test(leaseToken)) {
    return jsonResponse({ error: "WORLD_LEASE_REQUIRED" }, 423);
  }
  const lease = await env.WORLD_STATE.prepare(
    "SELECT owner_id, lease_token, expires_at FROM world_server_lease WHERE world_id = ?"
  ).bind(GLOBAL_WORLD_ID).first();
  if (!lease || lease.expires_at <= Date.now() || lease.owner_id !== ownerId ||
      !secureTokenMatches(leaseToken, lease.lease_token || "")) {
    return jsonResponse({ error: "WORLD_LEASE_INVALID" }, 423);
  }
  const parsed = await readJsonBodyLimited(request, (MAX_WORLD_DOCUMENT_BYTES * 2) + 8192);
  if (!parsed.ok || !parsed.value || typeof parsed.value !== "object") return jsonResponse({ error: "INVALID_JSON" }, 400);
  const body = parsed.value;
  const { transactionId, playerA, playerB } = body;
  const validPlayer = (p) => p && typeof p === "object" &&
    /^character_[0-9a-f]{64}$/.test(p.key) &&
    Number.isSafeInteger(p.expectedRevision) && p.expectedRevision >= 1 &&
    p.payload && typeof p.payload === "object" && !Array.isArray(p.payload);
  if (typeof transactionId !== "string" || !/^[a-f0-9]{32,64}$/.test(transactionId) ||
      !validPlayer(playerA) || !validPlayer(playerB) || playerA.key === playerB.key) {
    return jsonResponse({ error: "INVALID_TRADE_TRANSACTION" }, 400);
  }
  const serializedA = JSON.stringify(playerA.payload);
  const serializedB = JSON.stringify(playerB.payload);
  if (new TextEncoder().encode(serializedA).byteLength > MAX_WORLD_DOCUMENT_BYTES ||
      new TextEncoder().encode(serializedB).byteLength > MAX_WORLD_DOCUMENT_BYTES) {
    return jsonResponse({ error: "WORLD_DOCUMENT_TOO_LARGE" }, 413);
  }
  const fingerprint = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(
    JSON.stringify([playerA.key, playerA.expectedRevision, serializedA, playerB.key, playerB.expectedRevision, serializedB])
  )).then((hash) => Array.from(new Uint8Array(hash), (b) => b.toString(16).padStart(2, "0")).join(""));
  const nonce = Array.from(crypto.getRandomValues(new Uint8Array(16)), (b) => b.toString(16).padStart(2, "0")).join("");
  const now = Date.now();
  try {
    const statements = [
      env.WORLD_STATE.prepare(
        "INSERT INTO world_trade_transactions (world_id, transaction_id, nonce, fingerprint, player_a_key, player_b_key, created_at) SELECT ?, ?, ?, ?, ?, ?, ? WHERE (SELECT revision FROM world_documents WHERE world_id = ? AND document_key = ?) = ? AND (SELECT revision FROM world_documents WHERE world_id = ? AND document_key = ?) = ? AND EXISTS (SELECT 1 FROM world_server_lease WHERE world_id = ? AND owner_id = ? AND lease_token = ? AND expires_at > ?) ON CONFLICT(world_id, transaction_id) DO NOTHING"
      ).bind(GLOBAL_WORLD_ID, transactionId, nonce, fingerprint, playerA.key, playerB.key, now,
        GLOBAL_WORLD_ID, playerA.key, playerA.expectedRevision, GLOBAL_WORLD_ID, playerB.key, playerB.expectedRevision,
        GLOBAL_WORLD_ID, ownerId, leaseToken, now),
      env.WORLD_STATE.prepare(
        "UPDATE world_documents SET revision = revision + 1, payload = ?, updated_at = ? WHERE world_id = ? AND document_key = ? AND revision = ? AND EXISTS (SELECT 1 FROM world_trade_transactions WHERE world_id = ? AND transaction_id = ? AND nonce = ?) AND EXISTS (SELECT 1 FROM world_server_lease WHERE world_id = ? AND owner_id = ? AND lease_token = ? AND expires_at > ?)"
      ).bind(serializedA, now, GLOBAL_WORLD_ID, playerA.key, playerA.expectedRevision, GLOBAL_WORLD_ID, transactionId, nonce, GLOBAL_WORLD_ID, ownerId, leaseToken, now),
      env.WORLD_STATE.prepare(
        "UPDATE world_documents SET revision = revision + 1, payload = ?, updated_at = ? WHERE world_id = ? AND document_key = ? AND revision = ? AND EXISTS (SELECT 1 FROM world_trade_transactions WHERE world_id = ? AND transaction_id = ? AND nonce = ?) AND EXISTS (SELECT 1 FROM world_server_lease WHERE world_id = ? AND owner_id = ? AND lease_token = ? AND expires_at > ?)"
      ).bind(serializedB, now, GLOBAL_WORLD_ID, playerB.key, playerB.expectedRevision, GLOBAL_WORLD_ID, transactionId, nonce, GLOBAL_WORLD_ID, ownerId, leaseToken, now)
    ];
    await env.WORLD_STATE.batch(statements);
    const transaction = await env.WORLD_STATE.prepare(
      "SELECT nonce, fingerprint, player_a_key, player_b_key FROM world_trade_transactions WHERE world_id = ? AND transaction_id = ?"
    ).bind(GLOBAL_WORLD_ID, transactionId).first();
    if (!transaction) {
      return jsonResponse({ error: "TRADE_REVISION_CONFLICT", message: "Um dos perfis mudou; a troca inteira foi cancelada." }, 409);
    }
    if (transaction.fingerprint !== fingerprint || transaction.player_a_key !== playerA.key || transaction.player_b_key !== playerB.key) {
      return jsonResponse({ error: "TRADE_IDEMPOTENCY_CONFLICT", message: "Identificador de troca já utilizado com outros dados." }, 409);
    }
    if (transaction.nonce !== nonce) {
      const a = await env.WORLD_STATE.prepare("SELECT revision, payload FROM world_documents WHERE world_id = ? AND document_key = ?").bind(GLOBAL_WORLD_ID, playerA.key).first();
      const b = await env.WORLD_STATE.prepare("SELECT revision, payload FROM world_documents WHERE world_id = ? AND document_key = ?").bind(GLOBAL_WORLD_ID, playerB.key).first();
      if (!a || !b ||
          a.revision !== playerA.expectedRevision + 1 ||
          b.revision !== playerB.expectedRevision + 1 ||
          a.payload !== serializedA || b.payload !== serializedB) {
        return jsonResponse({ error: "TRADE_REPLAY_SUPERSEDED", message: "A troca já foi confirmada, mas os perfis avançaram desde então." }, 409);
      }
      return jsonResponse({ ok: true, replayed: true, revisions: { [playerA.key]: a.revision, [playerB.key]: b.revision } }, 200);
    }
    const a = await env.WORLD_STATE.prepare("SELECT revision FROM world_documents WHERE world_id = ? AND document_key = ?").bind(GLOBAL_WORLD_ID, playerA.key).first();
    const b = await env.WORLD_STATE.prepare("SELECT revision FROM world_documents WHERE world_id = ? AND document_key = ?").bind(GLOBAL_WORLD_ID, playerB.key).first();
    return jsonResponse({ ok: true, replayed: false, revisions: { [playerA.key]: a.revision, [playerB.key]: b.revision } }, 200);
  } catch {
    return jsonResponse({ error: "WORLD_TRADE_FAILURE", message: "A transação bilateral não foi confirmada." }, 503);
  }
}

async function handleWorldLease(request, env) {
  if (!env.WORLD_STATE) {
    return jsonResponse({ error: "WORLD_STORAGE_NOT_CONFIGURED" }, 503);
  }
  const authorization = request.headers.get("Authorization") || "";
  const match = authorization.match(/^Bearer\s+(.+)$/i);
  if (!env.WORLD_STORAGE_TOKEN || !match || !secureTokenMatches(match[1], env.WORLD_STORAGE_TOKEN)) {
    return jsonResponse({ error: "UNAUTHORIZED_SERVER" }, 401);
  }
  if (request.method !== "POST") return jsonResponse({ error: "METHOD_NOT_ALLOWED" }, 405);

  const parsed = await readJsonBodyLimited(request, 4096);
  if (!parsed.ok || !parsed.value || typeof parsed.value !== "object") {
    return jsonResponse({ error: "INVALID_JSON" }, 400);
  }
  const body = parsed.value;
  const action = body.action;
  const ownerId = body.ownerId;
  const leaseToken = body.leaseToken;
  if (typeof ownerId !== "string" || !/^[a-zA-Z0-9_-]{8,80}$/.test(ownerId) ||
      typeof leaseToken !== "string" || !/^[a-fA-F0-9]{64,128}$/.test(leaseToken)) {
    return jsonResponse({ error: "INVALID_LEASE_IDENTITY" }, 400);
  }

  const now = Date.now();
  if (action === "release") {
    const result = await env.WORLD_STATE.prepare(
      "DELETE FROM world_server_lease WHERE world_id = ? AND owner_id = ? AND lease_token = ? RETURNING owner_id"
    ).bind(GLOBAL_WORLD_ID, ownerId, leaseToken).all();
    return jsonResponse({ released: Boolean(result.results?.length) });
  }
  if (action !== "acquire" && action !== "renew") {
    return jsonResponse({ error: "INVALID_LEASE_ACTION" }, 400);
  }
  const ttlSeconds = Number(body.ttlSeconds);
  if (!Number.isInteger(ttlSeconds) || ttlSeconds < 15 || ttlSeconds > 60) {
    return jsonResponse({ error: "INVALID_LEASE_TTL" }, 400);
  }
  const expiresAt = now + ttlSeconds * 1000;
  // Aquisição pode assumir uma lease expirada; renovação só pode estender
  // uma lease ainda vigente pertencente exatamente a esta identidade.
  const result = action === "renew"
    ? await env.WORLD_STATE.prepare(
        "UPDATE world_server_lease SET expires_at = ?, updated_at = ? WHERE world_id = ? AND owner_id = ? AND lease_token = ? AND expires_at > ? RETURNING owner_id, expires_at"
      ).bind(expiresAt, now, GLOBAL_WORLD_ID, ownerId, leaseToken, now).all()
    : await env.WORLD_STATE.prepare(
        "INSERT INTO world_server_lease (world_id, owner_id, lease_token, expires_at, updated_at) VALUES (?, ?, ?, ?, ?) ON CONFLICT(world_id) DO UPDATE SET owner_id = excluded.owner_id, lease_token = excluded.lease_token, expires_at = excluded.expires_at, updated_at = excluded.updated_at WHERE world_server_lease.expires_at <= ? OR (world_server_lease.owner_id = ? AND world_server_lease.lease_token = ?) RETURNING owner_id, expires_at"
      ).bind(GLOBAL_WORLD_ID, ownerId, leaseToken, expiresAt, now, now, ownerId, leaseToken).all();
  const row = result.results?.[0];
  if (!row) {
    const current = await env.WORLD_STATE.prepare(
      "SELECT owner_id, expires_at FROM world_server_lease WHERE world_id = ?"
    ).bind(GLOBAL_WORLD_ID).first();
    return jsonResponse({ error: "WORLD_LEASE_HELD", expiresAt: current?.expires_at ?? null }, 409);
  }
  return jsonResponse({ acquired: true, ownerId: row.owner_id, expiresAt: row.expires_at });
}

export async function autenticarServidorComLease(request, env) {
  if (!env.WORLD_STATE || !env.WORLD_STORAGE_TOKEN) {
    return { valid: false, status: 503, error: "WORLD_STORAGE_NOT_CONFIGURED" };
  }
  const authorization = request.headers.get("Authorization") || "";
  const match = authorization.match(/^Bearer\s+(.+)$/i);
  if (!match || !secureTokenMatches(match[1], env.WORLD_STORAGE_TOKEN)) {
    return { valid: false, status: 401, error: "UNAUTHORIZED_SERVER" };
  }
  const ownerId = request.headers.get("X-World-Server-ID") || "";
  const leaseToken = request.headers.get("X-World-Lease-Token") || "";
  if (!/^server_[a-fA-F0-9]{32}$/.test(ownerId) || !/^[a-fA-F0-9]{64}$/.test(leaseToken)) {
    return { valid: false, status: 401, error: "INVALID_SERVER_LEASE" };
  }
  try {
    const lease = await env.WORLD_STATE.prepare(
      "SELECT owner_id FROM world_server_lease WHERE world_id = ? AND owner_id = ? AND lease_token = ? AND expires_at > ?"
    ).bind(GLOBAL_WORLD_ID, ownerId, leaseToken, Date.now()).first();
    return lease?.owner_id === ownerId
      ? { valid: true }
      : { valid: false, status: 409, error: "WORLD_LEASE_NOT_ACTIVE" };
  } catch {
    return { valid: false, status: 503, error: "WORLD_LEASE_CHECK_FAILED" };
  }
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    const path = url.pathname;
    const method = request.method;

    if (method === "OPTIONS") {
      return new Response(null, { status: 204, headers: corsHeaders });
    }

    if (path === "/api/server/lease") {
      return handleWorldLease(request, env);
    }

    if (path === "/api/server/world-cycle") {
      return handleAtomicWorldCycle(request, env);
    }

    if (path === "/api/server/character-trade") {
      return handleAtomicCharacterTrade(request, env);
    }

    if (path.startsWith("/api/server/world-state/")) {
      const key = decodeURIComponent(path.slice("/api/server/world-state/".length));
      return handleWorldState(request, env, key, method);
    }

    if (path === "/health" && method === "GET") {
      let budgetStatus = {
        available: false,
        used: null,
        limit: MAX_MONTHLY_AI_REQUESTS
      };

      try {
        const budgetId = env.AI_BUDGET.idFromName("ascensao-global-monthly-ai");
        const budgetStub = env.AI_BUDGET.get(budgetId);
        const month = new Date().toISOString().slice(0, 7);
        const budgetResponse = await budgetStub.fetch(
          "https://budget/status?month=" + month
        );
        if (budgetResponse.ok) {
          budgetStatus = {
            available: true,
            ...(await budgetResponse.json())
          };
        }
      } catch {
        // Health remains available, but the budget guard is reported unavailable.
      }

      const worldStorageConfigured = Boolean(env.WORLD_STATE && env.WORLD_STORAGE_TOKEN);
      let worldStorageSchemaReady = false;
      if (worldStorageConfigured) {
        try {
          const requiredTables = [
            "world_documents",
            "world_server_lease",
            "world_trade_transactions",
            "world_cycle_transactions",
            "generated_creature_cache",
          ];
          const schema = await env.WORLD_STATE.prepare(
            "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN (?, ?, ?, ?, ?)"
          ).bind(...requiredTables).all();
          const availableTables = new Set((schema.results || []).map((row) => row.name));
          worldStorageSchemaReady = requiredTables.every((name) => availableTables.has(name));
        } catch {
          // Health remains available; an inaccessible or incomplete schema is not ready.
        }
      }

      return jsonResponse({
        status: "online",
        service: "Ascensão do Soberano API",
        aiConfigured: Boolean(env.OPENAI_API_KEY),
        budgetGuardAvailable: budgetStatus.available,
        monthlyAIRequestsUsed: budgetStatus.used,
        monthlyAIRequestsLimit: budgetStatus.limit,
        imagesConfigured: Boolean(env.IMAGENS_R2),
        worldStorageConfigured,
        worldStorageSchemaReady,
        worldStorageReady: worldStorageConfigured && worldStorageSchemaReady,
        firebaseProjectConfigured: Boolean(FIREBASE_PROJECT_ID),
        adminConfigured: Boolean(env.ADMIN_UID),
      });
    }

    if ((path === "/api/creatures/generate" || path === "/api/server/creatures/generate") && method === "POST") {
      if (path === "/api/server/creatures/generate") {
        const authentication = await autenticarServidorComLease(request, env);
        if (!authentication.valid) {
          return jsonResponse({ error: authentication.error }, authentication.status);
        }
      } else {
        const authentication = await verifyFirebaseToken(request);
        if (!authentication.valid) {
          return jsonResponse({
            error: "UNAUTHORIZED",
            message: "É necessário entrar em uma conta válida para continuar.",
            reason: authentication.reason,
          }, 401);
        }
      }

      const parsedBody = await readJsonBodyLimited(request, 16000);
      if (!parsedBody.ok) {
        return jsonResponse({
          error: parsedBody.tooLarge ? "REQUEST_TOO_LARGE" : "INVALID_JSON",
          message: parsedBody.tooLarge
            ? "A solicitação ultrapassa o limite permitido."
            : "O corpo da solicitação não contém JSON válido.",
        }, parsedBody.tooLarge ? 413 : 400);
      }
      const body = parsedBody.value;

      const { ecosystemId, biome, habitat: habitatInformado, variationSlot: variationSlotInformado = "base", rank, danger, isBoss, bossChance = 0 } = body || {};
      const validRanks = ["E", "D", "C", "B", "A", "S", "SS", "SSS"];

      if (
        typeof ecosystemId !== "string" ||
        ecosystemId.trim().length === 0 ||
        ecosystemId.length > 100 ||
        typeof biome !== "string" ||
        biome.trim().length === 0 ||
        biome.length > 100 ||
        (habitatInformado !== undefined && habitatInformado !== null &&
          (typeof habitatInformado !== "string" || habitatInformado.length > 80)) ||
        typeof variationSlotInformado !== "string" ||
        !/^[a-zA-Z0-9_-]{1,64}$/.test(variationSlotInformado) ||
        !validRanks.includes(rank) ||
        !Number.isInteger(danger) ||
        danger < 1 ||
        danger > 100 ||
        typeof isBoss !== "boolean" ||
        !Number.isFinite(bossChance) ||
        bossChance < 0 ||
        bossChance > danger ||
        Math.abs(bossChance * 100 - Math.round(bossChance * 100)) > 1e-7
      ) {
        return jsonResponse({
          error: "INVALID_CREATURE_REQUEST",
          message: "Os dados da região, dificuldade ou tipo de encontro são inválidos.",
        }, 400);
      }

      const habitat = resolverHabitatGeracao(ecosystemId, biome, habitatInformado);
      if (!habitat) {
        return jsonResponse({
          error: "INVALID_CREATURE_HABITAT",
          message: "O habitat informado não corresponde ao bioma e ao ecossistema solicitados."
        }, 400);
      }

      // A geração só pode acontecer se existir cache global persistente.
      // Sem D1, não gerar: isso poderia cobrar novamente em toda repetição.
      if (!env.WORLD_STATE) {
        return jsonResponse({
          error: "WORLD_STORAGE_NOT_CONFIGURED",
          message: "O cache global de espécies não está configurado. Nenhuma geração foi iniciada."
        }, 503);
      }
      const parametrosGeracao = {
        ecosystemId: ecosystemId.trim(),
        biome: biome.trim(),
        habitat,
        variationSlot: variationSlotInformado,
        rank,
        danger,
        isBoss,
        bossChance
      };
      let cacheKey;
      try {
        cacheKey = await calcularChaveCacheCriatura(parametrosGeracao);
      } catch {
        return jsonResponse({ error: "CREATURE_CACHE_KEY_FAILED", message: "Não foi possível identificar a espécie solicitada." }, 400);
      }

      let cache;
      try {
        cache = await consultarCacheCriatura(env.WORLD_STATE, cacheKey, Date.now(), parametrosGeracao);
      } catch {
        return jsonResponse({ error: "CREATURE_CACHE_UNAVAILABLE", message: "Não foi possível consultar o cache global. Nenhuma geração foi iniciada." }, 503);
      }
      if (cache.state === "ready") {
        return jsonResponse({ ...cache.payload, cacheStatus: "hit" }, 200);
      }
      if (cache.state === "corrupt" || cache.state === "unavailable" || cache.state === "invalid") {
        return jsonResponse({ error: "CREATURE_CACHE_INVALID", message: "O cache global da espécie está indisponível ou corrompido. Geração bloqueada." }, 503);
      }
      if (cache.state === "generating") {
        return jsonResponse({
          error: "CREATURE_GENERATION_IN_PROGRESS",
          message: "Esta espécie já está sendo gerada por outra solicitação.",
          retryAfterSeconds: cache.retryAfterSeconds
        }, 202);
      }
      // Reutilização de espécie pronta não exige chave de IA nem consome orçamento.
      if (!env.OPENAI_API_KEY) {
        return jsonResponse({
          error: "AI_NOT_CONFIGURED",
          message: "A espécie não está no cache e a chave da IA não está configurada. Nenhuma geração foi iniciada."
        }, 503);
      }

      const lockToken = crypto.randomUUID().replaceAll("-", "");
      const reservaCache = await reservarCacheCriatura(env.WORLD_STATE, parametrosGeracao, cacheKey, lockToken);
      if (!reservaCache) {
        const cacheAtualizado = await consultarCacheCriatura(env.WORLD_STATE, cacheKey, Date.now(), parametrosGeracao);
        if (cacheAtualizado.state === "ready") {
          return jsonResponse({ ...cacheAtualizado.payload, cacheStatus: "hit" }, 200);
        }
        if (cacheAtualizado.state === "generating") {
          return jsonResponse({
            error: "CREATURE_GENERATION_IN_PROGRESS",
            message: "Esta espécie já está sendo gerada por outra solicitação.",
            retryAfterSeconds: cacheAtualizado.retryAfterSeconds
          }, 202);
        }
        return jsonResponse({ error: "CREATURE_CACHE_RESERVATION_FAILED", message: "Não foi possível reservar uma geração exclusiva. Nenhuma chamada à IA foi feita." }, 503);
      }

      const liberarReserva = async () => {
        await liberarCacheCriatura(env.WORLD_STATE, cacheKey, lockToken);
      };

      // A proteção é obrigatória: se o contador estiver indisponível,
      // a API não chama a OpenAI e libera a reserva para uma tentativa futura.
      let budgetResponse;
      try {
        const budgetId = env.AI_BUDGET.idFromName("ascensao-global-monthly-ai");
        const budgetStub = env.AI_BUDGET.get(budgetId);
        budgetResponse = await budgetStub.fetch("https://budget/reserve", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({
            month: new Date().toISOString().slice(0, 7)
          })
        });
      } catch {
        await liberarReserva();
        return jsonResponse({
          error: "BUDGET_GUARD_UNAVAILABLE",
          message: "A proteção de orçamento está indisponível. Nenhuma geração foi iniciada."
        }, 503);
      }

      if (budgetResponse.status === 429) {
        await liberarReserva();
        return jsonResponse({
          error: "MONTHLY_AI_BUDGET_REACHED",
          message: "O limite mensal de geração de criaturas foi atingido."
        }, 429);
      }

      if (!budgetResponse.ok) {
        await liberarReserva();
        return jsonResponse({
          error: "BUDGET_GUARD_FAILED",
          message: "Não foi possível confirmar o limite mensal. Nenhuma geração foi iniciada."
        }, 503);
      }

      const geracao = await generateCreature(env, parametrosGeracao);
      if (!geracao.ok) {
        // A chamada ao provedor já começou. A resposta pode ter se perdido após
        // processamento; mantenha a trava até o TTL expirar para evitar cobrança
        // duplicada por uma repetição imediata da mesma solicitação.
        return jsonResponse({
          error: "CREATURE_GENERATION_FAILED",
          message: "A geração não foi confirmada. A reserva ficará protegida até expirar para evitar uma nova cobrança imediata.",
          retryAfterSeconds: 90
        }, 502);
      }
      let criaturaGerada;
      try {
        criaturaGerada = await geracao.json();
      } catch {
        // Também preserva a trava quando o provedor respondeu, mas o corpo não
        // pôde ser interpretado ou persistido com segurança.
        return jsonResponse({
          error: "CREATURE_CACHE_WRITE_FAILED",
          message: "A resposta gerada não pôde ser confirmada. A reserva ficará protegida até expirar.",
          retryAfterSeconds: 90
        }, 503);
      }
      if (!await concluirCacheCriatura(env.WORLD_STATE, cacheKey, lockToken, criaturaGerada)) {
        return jsonResponse({
          error: "CREATURE_CACHE_WRITE_FAILED",
          message: "A criatura foi gerada, mas não foi possível confirmar o cache global. A resposta não será liberada para evitar uma geração duplicada."
        }, 503);
      }
      return jsonResponse({ ...criaturaGerada, cacheStatus: "created" }, 201);
    }

    if (path === "/api/images/upload" && method === "POST") {
      const authentication = await verifyFirebaseToken(request);
      if (!authentication.valid) {
        return jsonResponse({
          error: "UNAUTHORIZED",
          message: "É necessário entrar em uma conta válida.",
          reason: authentication.reason,
        }, 401);
      }

      if (!env.ADMIN_UID || authentication.uid !== env.ADMIN_UID) {
        return jsonResponse({
          error: "FORBIDDEN",
          message: "Somente a conta administradora pode enviar imagens oficiais.",
        }, 403);
      }

      if (!env.IMAGENS_R2) {
        return jsonResponse({
          error: "R2_NOT_CONFIGURED",
          message: "O armazenamento de imagens não está configurado.",
        }, 503);
      }

      const parsedBody = await readJsonBodyLimited(request, 7000000);
      if (!parsedBody.ok) {
        return jsonResponse({
          error: parsedBody.tooLarge ? "REQUEST_TOO_LARGE" : "INVALID_JSON",
          message: parsedBody.tooLarge
            ? "A imagem ultrapassa o limite de envio."
            : "O corpo da solicitação não contém JSON válido.",
        }, parsedBody.tooLarge ? 413 : 400);
      }
      const body = parsedBody.value;

      const { imageId, contentType, imageBase64 } = body || {};
      const extensions = {
        "image/png": "png",
        "image/jpeg": "jpg",
        "image/webp": "webp",
      };

      if (
        typeof imageId !== "string" ||
        !/^[A-Za-z0-9_-]{1,100}$/.test(imageId) ||
        !extensions[contentType] ||
        typeof imageBase64 !== "string"
      ) {
        return jsonResponse({
          error: "INVALID_IMAGE",
          message: "Os dados da imagem são inválidos.",
        }, 400);
      }

      let imageBytes;
      try {
        imageBytes = decodeBase64(imageBase64);
      } catch {
        return jsonResponse({
          error: "INVALID_IMAGE_DATA",
          message: "Não foi possível interpretar os dados da imagem.",
        }, 400);
      }

      if (imageBytes.byteLength === 0 || imageBytes.byteLength > 5000000) {
        return jsonResponse({
          error: "IMAGE_SIZE_INVALID",
          message: "A imagem deve ter até 5 MB.",
        }, 413);
      }

      if (!matchesImageSignature(imageBytes, contentType)) {
        return jsonResponse({
          error: "IMAGE_CONTENT_MISMATCH",
          message: "O conteúdo do arquivo não corresponde ao formato de imagem informado.",
        }, 415);
      }

      const objectKey = `criaturas/${imageId}.${extensions[contentType]}`;
      await env.IMAGENS_R2.put(objectKey, imageBytes, {
        httpMetadata: { contentType },
        customMetadata: {
          imageId,
          origem: "Ascensão do Soberano",
        },
      });

      return jsonResponse({
        status: "stored",
        imageId,
        objectKey,
        sizeBytes: imageBytes.byteLength,
      }, 201);
    }

    return jsonResponse({
      error: "NOT_FOUND",
      message: "Rota não encontrada.",
    }, 404);
  },
};

// Deploy automático via GitHub Actions: validação de integração Cloudflare.

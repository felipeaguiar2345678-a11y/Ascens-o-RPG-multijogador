const HABITATS_POR_REGIAO = Object.freeze({
  montanhas_gelidas: Object.freeze({ cordilheira: ["altitude"] }),
  floresta_arcana: Object.freeze({ bosque: ["floresta"] }),
  imperio: Object.freeze({ aurelia: ["urbano"] }),
  central: Object.freeze({
    planicie: ["planicie"],
    lago_agua_doce: ["agua_doce"],
    rio: ["rio"],
  }),
  sombras: Object.freeze({ pantano: ["lama", "agua_pantanosa"] }),
  deserto_ancestral: Object.freeze({ dunas: ["areia"] }),
  mar_eternal: Object.freeze({ oceano: ["mar_aberto"] }),
});

/**
 * Resolve um habitat canônico e compatível com o terreno do mapa.
 * Clientes antigos podem omitir habitat: o Worker deriva o padrão do bioma.
 * Quando informado, o habitat é validado e nunca é substituído silenciosamente.
 */
export function resolverHabitatGeracao(ecossistemaId, bioma, habitatInformado = "") {
  if (typeof ecossistemaId !== "string" || typeof bioma !== "string") return null;
  const ecossistema = ecossistemaId.trim();
  const biomaNormalizado = bioma.trim();
  if (!ecossistema || !biomaNormalizado) return null;

  const habitatsRegiao = HABITATS_POR_REGIAO[ecossistema];
  if (!habitatsRegiao) return null;
  const habitatsBioma = habitatsRegiao[biomaNormalizado];
  if (!habitatsBioma) return null;

  if (habitatInformado === undefined || habitatInformado === null || habitatInformado === "") {
    // Pântano tem trechos de lama e água: o servidor deve informar o sub-habitat
    // quando o jogador estiver numa lagoa; em chamadas antigas usamos lama.
    return ecossistema === "sombras" ? "lama" : habitatsBioma[0];
  }
  if (typeof habitatInformado !== "string") return null;
  const habitat = habitatInformado.trim();
  return habitatsBioma.includes(habitat) ? habitat : null;
}

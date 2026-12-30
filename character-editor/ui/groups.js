// Puts the catalog in order for display: merges the colors of a model and splits a category into groups.
// Group and color dots of each item are already in story.js. Pure data functions without interface, so they can be tested alone.
(() => {
  "use strict";
  const REST = "Others", BRANDS = "Brands & Prints", FEW = 3;        // smaller groups are not worth a button of their own, unless they have many colors

  // Same name in the same category = one model in several colors.
  function models(items) {
    const byName = new Map();
    for (const i of items) {
      const key = [i.cat, i.name, i.show || ""].join("|");
      if (!byName.has(key)) byName.set(key, { key, cat: i.cat, name: i.show || i.name, colors: [], group: i.group });
      byName.get(key).colors.push({ id: i.id, label: i.color === "no name in the game" ? "" : i.color, tint: i.tint, dots: i.dots });
    }
    const list = [...byName.values()];
    for (const m of list) {
      m.colors.forEach((c, n) => { c.plain = !c.label; c.label = c.plain ? `Color ${n + 1}` : c.tint || c.label; });
      m.text = (m.name + " " + m.colors.map((c) => c.label).join(" ")).toLowerCase();
    }
    return list;
  }
  // Groups of a list in fixed order; groups that are too small join the rest. Empty if splitting is not worth it.
  function groupsFor(cat, list) {
    const all = ((window.CE_STORY || {}).groups || {})[cat] || [], isRest = (g) => g === REST || g === BRANDS;
    const order = all.filter((g) => !isRest(g)), rest = all.find(isRest) || REST;
    if (!order.length || list.length < 12) return [];
    const count = new Map(), pieces = new Map();
    for (const m of list) {
      pieces.set(m.group, (pieces.get(m.group) || 0) + m.colors.length);
      count.set(m.group, (count.get(m.group) || 0) + 1);
    }
    for (const m of list) if (m.group !== rest && count.get(m.group) < FEW && pieces.get(m.group) < 8) m.group = rest;
    const out = order.filter((g) => list.some((m) => m.group === g));
    if (list.some((m) => m.group === rest)) out.push(rest);
    return out.length > 1 ? out : [];
  }
  const api = { models, groupsFor, REST };
  if (typeof window !== "undefined") window.CE_GROUPS = api;
  if (typeof module !== "undefined") module.exports = api;
})();

(() => {
  "use strict";
  const $ = (s) => document.querySelector(s);
  const $$ = (s) => [...document.querySelectorAll(s)];
  // ---- Language ---------------------------------------------------------------------------------
  // The English text is the key and stays it in all comparisons; it is only translated when shown.
  // el() and button() translate by themselves, everything else goes through T("%s colors", 3). A missing text stays English.
  let lang = "en", texts = {}, partNames = null;
  function T(text, ...values) {
    const out = Object.hasOwn(texts, text) ? texts[text] : String(text);
    return values.length ? out.replace(/%s/g, () => values.shift()) : out;
  }
  const el = (tag, cls, text) => {
    const n = document.createElement(tag);
    if (cls) n.className = cls;
    if (text !== undefined) n.textContent = T(text);
    return n;
  };
  const button = (cls, text, fn, key) => {
    const b = el("button", cls, text);
    b.onclick = fn;
    if (key) b.dataset.key = key;
    return b;
  };
  const ICON = {
    face: '<circle cx="12" cy="12" r="8.5"/><path d="M9 10h.01M15 10h.01M9 15c1.5 1.3 4.5 1.3 6 0"/>', skin: '<path d="M12 3.5c3.5 4 5.5 6.8 5.5 9.8a5.5 5.5 0 0 1-11 0c0-3 2-5.800 5.500-9.800Z"/>',
    hair: '<path d="M5 13c0-6 3-9 7-9s7 3 7 9M5 13v5M19 13v5M8 11c3 0 5-1 6-3 .5 2 1.500 3 2.500 3"/>', haircolor: '<path d="m14 5 5 5-9 9H5v-5ZM12 7l5 5"/>', beard: '<path d="M5 8v4a7 7 0 0 0 14 0V8M9 13c1-1 5-1 6 0M11 16h2"/>', makeup: '<path d="M9 11h6v9H9ZM10 11V6l4-2v7"/>',
    outfit: '<path d="M12 7a2 2 0 1 1 2-2c0 1.500-2 1.500-2 4L4 16h16l-8-7"/>', tops: '<path d="M8 4 4 7l2 4 2-1v10h8V10l2 1 2-4-4-3a4 4 0 0 1-8 0Z"/>', outer: '<path d="M9 4 5 6 4 19h4V9M15 4l4 2 1 13h-4V9M9 4l3 4 3-4M8 20h8M12 8v12"/>',
    lower: '<path d="M7 4h10l1 16h-4l-2-10-2 10H6Z"/>', dress: '<path d="M9 3v4l-1 4-3 9h14l-3-9-1-4V3M9 7c2 1.500 4 1.500 6 0M8 11h8"/>', swim: '<path d="M5 5c1 5 5 6 7 3 2 3 6 2 7-3M6 15h12c-2 1-4.500 3-6 5-1.500-2-4-4-6-5Z"/>', shoes: '<path d="M4 8v9h16v-2c0-2-3-2.500-5-3.500L11 8c-1 1.500-4 2-7 0ZM4 14h16"/>',
    hats: '<path d="M4 15a8 8 0 0 1 16 0M2 15h17c2 0 3 1 3 2-6-1-14-1-20 0Z"/>', eyes: '<circle cx="7" cy="13" r="3.500"/><circle cx="17" cy="13" r="3.500"/><path d="M10.500 12.500c1-.700 2-.700 3 0M3.500 12 5 7M20.500 12 19 7"/>', jewels: '<circle cx="12" cy="14" r="6"/><path d="m9 5 1.500-2h3L15 5l-3 3Z"/>',
    tattoos: '<path d="m14 4 6 6-8 8-6-6ZM9 15l-5 5M11 9l4 4"/>', nails: '<path d="M8 20v-9a4 4 0 0 1 8 0v9M10 12a2 2 0 0 1 4 0v2h-4Z"/>', more: '<path d="M6 12h.01M12 12h.01M18 12h.01"/>',
    m: '<circle cx="10" cy="14" r="6"/><path d="M14.500 9.500 20 4M15 4h5v5"/>', f: '<circle cx="12" cy="9" r="6"/><path d="M12 15v7M9 19h6"/>', model: '<circle cx="12" cy="8" r="4"/><path d="M4.500 20c.500-4.500 3.500-7 7.500-7s7 2.500 7.500 7"/>', body: '<circle cx="12" cy="4.500" r="2.200"/><path d="M12 7v7M5 10l7-2 7 2M12 14l-3.500 7M12 14l3.500 7"/>', go: '<path d="m9 5 7 7-7 7"/>', x: '<path d="M6 6l12 12M18 6 6 18"/>', again: '<path d="M20 11a8 8 0 1 0-2 6M20 5v6h-6"/>',
  };
  const icon = (name, cls) => { const t = document.createElement("template"); t.innerHTML = `<svg viewBox="0 0 24 24" aria-hidden="true"${cls ? ` class="${cls}"` : ""}>${ICON[name] || ICON.more}</svg>`; return t.content.firstChild; };

  const TABS = [["model", "Character", "full"], ["face", "Head", "face"], ["clothes", "Clothing", "full"], ["extras", "Extras", "upper"], ["body", "Body", "full"]];
  const tabView = () => (TABS.find((t) => t[0] === state.tab) || TABS[0])[2];

  const MODELS = window.CE_MODELS || [];
  const GROUPS = { Women: "Women", Men: "Men", Workers: "Jobs", Police: "Police", Gangs: "Gangs", Protagonists: "Main characters" };
  const NAMES = {
    "378ad10c": "Head", ea24b45e: "Eyes", "96edae5c": "Teeth", "864b03ae": "Hair", "44d2709f": "Beard", de72533b: "Eyelashes", "38b84c7d": "Hair strands", "2b7f9bc8": "Face tone",
    shirts: "Shirts", tshirts: "T-shirts", tanktops: "Tank tops", sweatshirts: "Sweatshirts", hoodies: "Hoodies", jackets: "Jackets",
    coats: "Coats", vests: "Vests", gilets: "Padded vests", dress: "Dresses", pants: "Pants", shorts: "Shorts", skirts: "Skirts",
    shoes: "Shoes", boots: "Boots", socks: "Socks", gloves: "Gloves", armortorso: "Body armor", armorarm: "Arm guards",
    armorleg: "Leg guards", hats: "Hats", helmets: "Helmets", masks: "Masks", shades: "Glasses", goggles: "Goggles",
    headphones: "Headphones", haircaps: "Hair caps", hairaccessories: "Hair accessories", bandanas: "Bandanas", neckwear: "Scarves and ties",
    necklaces: "Necklaces", rings: "Rings", watches: "Watches", piercings: "Piercings", bracelets: "Bracelets", badges: "Badges",
    pins: "Pins", patches: "Patches", beltbuckles: "Belt buckles", suspenders: "Suspenders", aprons: "Aprons",
    holsters: "Holster", shoulderholsters: "Shoulder holster", legholsters: "Leg holster", backpacks: "Backpacks", handbags: "Handbags",
    dufflebags: "Duffle bags", slings: "Shoulder bags", undies: "Underwear", bra: "Bras", costume: "Costumes", cycling: "Cycling wear",
  };

  let state = null, shapeRows = [], shapeMost = 1.5, builds = [], lights = [], group = "Women", all = false, search = "", limit = 120, closing = 0, light = 0, applySoon = false;
  // Clothing catalog of story mode, see story.js: id, category, sex (0 both, 1 man, 2 woman), group, colors, name
  const STORY = window.CE_STORY || { cats: [], items: "" };
  const STORY_OFF = [5, 6, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 29, 32, 37, 38, 39, 40, 41];      // may also be left out
  let storyItems = null, storySearch = "", storyLimit = 150;
  const storyMissing = { 1: new Set(), 2: new Set() };
  function storyList(sex) {
    storyItems = storyItems || STORY.items.split("\n").map((l, n) => {
      const [, id, cat, s, group, dots, full] = l.match(/^(\w{8}) (\d+) (\d) (\d+) (\S+) (.*)$/), m = full.match(/^(.*?) \(([^()]*(?:\([^()]*\))?[^()]*)\)$/);
      const at = partNames && partNames.index[n].split(",");
      return { id, cat: +cat, sex: +s, name: m ? m[1] : full, color: m && (!at || at[1]) ? m[2] : "", group: STORY.groups[cat][group], dots: dots === "-" ? [] : dots.match(/../g).map((d) => STORY.palette[parseInt(d, 36)]), show: at && partNames.names[at[0]], tint: at && at[1] ? partNames.colors[at[1]] : "" };
    });
    return storyItems.filter((i) => (!i.sex || i.sex === sex) && !storyMissing[sex].has(i.id));
  }
  let sub = {};                                     // the open area per tab; empty = the first
  const cam = { angle: 0, zoom: 1, view: "full" };
  const applying = () => state.busy === "Applying character";

  // Outside the game (browser preview) nobody is listening; a click then has no effect.
  async function send(name, data = {}) {
    try {
      const r = await fetch("/do", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ name, data }) });
      if (!r.ok) throw new Error(r.status);
    } catch (e) { toast("error", "The game is not responding"); }
  }

  // ---- Messages ---------------------------------------------------------------------------------
  const COLORS = { success: "var(--ce-success)", warning: "var(--ce-warning)", error: "var(--ce-error)", info: "var(--ce-cyan)" };
  const KIND = { success: "Success", warning: "Warning", error: "Error", info: "Information" };
  function toast(kind, text) {
    const box = $("#toasts"), stay = kind === "error";
    if ([...box.children].some((t) => t.dataset.text === text && !t.classList.contains("out"))) return;
    while (box.children.length >= 4) box.firstChild.remove();
    const t = el("div", "toast glass" + (stay ? " sticky" : "")), words = el("div");
    t.dataset.text = text;
    t.style.setProperty("--c", COLORS[kind] || COLORS.info);
    const away = () => { t.classList.add("out"); setTimeout(() => t.remove(), 260); };
    const x = button("icon", undefined, away);
    x.append(icon("x"));
    x.setAttribute("aria-label", T("Close message"));
    words.append(el("b", "", KIND[kind] || KIND.info), el("span", "", text));
    t.append(words, x);
    // Errors stay until they are closed; otherwise the timeline runs out (the mouse on it pauses it)
    if (!stay) t.addEventListener("animationend", (e) => { if (e.animationName === "time") away(); });
    box.append(t);
  }

  // ---- Question ---------------------------------------------------------------------------------
  let askDone = null, askBack = null;
  function ask(title, text, yes, fn) {
    askBack = document.activeElement;
    askDone = fn;
    $("#ask-title").textContent = T(title);
    $("#ask-text").textContent = T(text);
    $("#ask-yes").textContent = T(yes);
    $("#veil").hidden = false;
    $("#ask-no").focus();
  }
  function endAsk(ok) {
    const fn = askDone;
    $("#veil").hidden = true;
    askDone = null;
    if (askBack && askBack.isConnected) askBack.focus();
    if (ok && fn) fn();
  }
  $("#ask-no").onclick = () => endAsk(false);
  $("#ask-yes").onclick = () => endAsk(true);

  // ---- Names of the characters ------------------------------------------------------------------
  function pretty(id) {
    let p = id.split("_");
    if (/^[a-z]{1,2}$/.test(p[0]) && /^[mfx]$/.test(p[1]) && p.length > 4) p = p.slice(4);
    const nr = /^\d+$/.test(p[p.length - 1]) ? p.pop() : "";
    const words = p.filter((w) => w !== "mixed").join(" ") || id;
    return words[0].toUpperCase() + words.slice(1) + (nr && nr !== "00" ? " " + (Number(nr) + 1) : "");
  }
  const HEROES = { player_story000_00: "Lucia", player_story000_01: "Jason" };
  const LABEL = new Map(MODELS.map((m) => [m[2], HEROES[m[1]] || pretty(m[1])]));

  // Brightness of a color like "adc0ff"; -1 without a value
  const bright = (c) => /^[0-9a-f]{6}$/.test(c || "") ? [0, 2, 4].reduce((s, i, k) => s + parseInt(c.slice(i, i + 2), 16) * [0.3, 0.59, 0.11][k], 0) : -1;
  const pressed = (b, on) => { b.setAttribute("aria-pressed", String(on)); return b; };
  function searchField(hint, value, fn) {
    const input = el("input", "search");
    Object.assign(input, { type: "text", value, placeholder: T(hint), spellcheck: false, autocomplete: "off" });
    input.setAttribute("aria-label", T("Search"));
    input.dataset.key = "search";
    input.oninput = () => fn(input.value.trim());
    return input;
  }
  // ---- Navigation: the five main sections on the left, the tiles of the open section in the window ----
  const SHORT = { outfit: "Outfit", skin: "Skin", outer: "Jackets", dress: "Dresses", swim: "Swim", shoes: "Shoes", hats: "Hats", eyes: "Glasses", jewels: "Jewelry", outfits: "Outfit" };
  const heroSex = () => (state.hero === "f" ? 2 : 1);
  const listTab = (tab) => tab === "face" || tab === "clothes" || tab === "extras";
  const areasNow = (tab) => (!listTab(tab) ? [] : state.hero ? areasFor(tab, heroSex()) : ownParts(tab));
  const openSub = (tab) => { const list = areasNow(tab); return list.find((a) => a.id === sub[tab]) || list[0]; };
  const areaView = (tab, area) => (state.hero && area ? (area.id === "dress" && !chosenKind(area) ? "full" : viewOf((chosenKind(area) || area.kinds[0]).id)) : TABS.find((t) => t[0] === tab)[2]);
  // Play a CSS animation from the start and clean up afterwards
  const plays = new Map();
  function replay(node, name) {
    clearTimeout(plays.get(node));
    node.classList.remove(name);
    void node.offsetWidth;
    node.classList.add(name);
    plays.set(node, setTimeout(() => node.classList.remove(name), 1000));
  }
  // Glow behind the open area; it glides to the next one instead of jumping
  function glide() {
    for (const [box, on] of [[$("#nav"), "[aria-current]"], [$("#areas"), "[aria-pressed=true]"]]) {
      const b = box.querySelector(on);
      let g = box.querySelector(".glider");
      if (!b) { if (g) g.remove(); continue; }
      if (!g) { g = el("span", "glider"); box.append(g); }
      g.style.cssText = `width:${b.offsetWidth}px;height:${b.offsetHeight}px;transform:translate(${b.offsetLeft}px,${b.offsetTop}px)`;
    }
  }
  function drawNav() {
    const tab = state.tab, open = openSub(tab), rail = $("#nav"), tiles = $("#areas"), areas = areasNow(tab);
    if (!rail.firstChild) for (const [id, name] of TABS) {
      const b = button("dot-row", undefined, () => goTab(id), "tab" + id);
      b.append(icon(id === "clothes" ? "tops" : id === "extras" ? "eyes" : id), el("span", "", name));
      rail.append(b);
    }
    $$("#nav .dot-row").forEach((b, i) => { if (TABS[i][0] === tab) b.setAttribute("aria-current", "page"); else b.removeAttribute("aria-current"); });
    const sig = [tab, state.hero, ...areas.map((a) => a.id)].join();
    if (tiles.dataset.sig !== sig) {
      tiles.dataset.sig = sig;
      tiles.textContent = "";
      tiles.style.setProperty("--columns", areas.length > 7 ? 5 : areas.length);
      for (const a of areas) {
        const b = button("area", undefined, () => openArea(tab, a), "appear" + a.id);
        if (ICON[a.id]) b.append(icon(a.id));
        b.append(el("span", "", SHORT[a.id] || a.name));
        b.title = a.name;
        b.dataset.id = a.id;
        tiles.append(b);
      }
    }
    for (const b of $$("#areas .area")) pressed(b, !!open && b.dataset.id === open.id);
    glide();
  }
  function goTab(id) {
    if (!state || applying() || state.tab === id) return;
    send("tab", { name: id });
    cam.zoom = 1;
    setView(areaView(id, openSub(id)));
  }
  function dot(colors) {
    const i = el("i", "dot");
    i.style.background = colors.length > 1 ? `linear-gradient(135deg,${colors[0]} 50%,${colors[1]} 50%)` : colors[0];
    return i;
  }

  // ---- Character --------------------------------------------------------------------------------
  const baseOf = (id) => (state.bases || {})[id];
  function modelTab(fresh) {
    const box = $("#content");
    if (fresh) {
      const two = el("div", "figures");
      for (const [id, name] of [["m", "Man"], ["f", "Woman"]]) {
        const b = button("card", undefined, () => send("model", { model: baseOf(id) }), "sex" + id);
        b.dataset.sex = id;
        b.append(icon(id), T(name));
        two.append(b);
      }
      const more = button("secondary", all ? "Hide other characters" : "Other characters", () => { all = !all; drawn = ""; draw(); }, "all");
      $("#fixed").append(two, more);
      if (all) {
        $("#fixed").append(searchField("Search, e.g. tourist, police", search, (v) => { search = v; limit = 120; pressGroups(); drawModels(); box.scrollTop = 0; }));
        for (const [id, name] of Object.entries(GROUPS)) {
          const b = button("chip", name, () => { group = id; search = $(".search").value = ""; limit = 120; pressGroups(); drawModels(); box.scrollTop = 0; });
          b.dataset.group = id;
          $("#chips").append(b);
        }
        pressGroups();
        drawModels();
      }
    }
    for (const b of $$("[data-sex]")) { pressed(b, baseOf(b.dataset.sex) === state.model); b.disabled = !baseOf(b.dataset.sex); }
    for (const b of $$("[data-model]")) pressed(b, b.dataset.model === state.model);
  }
  const pressGroups = () => $$("[data-group]").forEach((b) => pressed(b, !search && b.dataset.group === group));
  function drawModels() {
    const words = search.toLowerCase().split(/\s+/).filter(Boolean), box = $("#content");
    const hits = MODELS.filter((m) => (words.length || m[0] === group) && words.every((w) => m[1].toLowerCase().includes(w)));
    box.textContent = "";
    const grid = el("div", "grid");
    box.append(grid);
    for (const m of hits.slice(0, limit)) {
      const b = pressed(button("card", undefined, () => send("model", { model: m[2] }), "m" + m[2]), state.model === m[2]);
      b.dataset.model = m[2];
      b.append(el("b", "", LABEL.get(m[2])));
      grid.append(b);
    }
    if (!hits.length) box.append(el("p", "blank", "Nothing found."));
    if (hits.length > limit) box.append(button("secondary", "Show more", () => { limit += 120; const y = box.scrollTop; drawModels(); box.scrollTop = y; }));
  }

  // ---- Other characters: only what their own variants offer -------------------------------------
  function ownParts(tab) {
    const rows = (Array.isArray(state.rows) ? state.rows : []).filter((r) => NAMES[r.id] && (tab === "extras" ? r.optional : !r.optional && r.clothes === (tab === "clothes")));
    const list = rows.map((r) => ({ id: r.id, name: T(NAMES[r.id]), row: r, data: r }));
    if (tab === "face") list.unshift({ id: "faces", name: T("Face"), bundle: true, data: state.faces });
    if (tab === "clothes") list.unshift({ id: "outfits", name: T("Complete outfit"), bundle: true, data: state.outfits });
    return list;
  }
  function otherTab(tab) {
    const cur = openSub(tab), box = $("#content"), y = box.scrollTop;
    box.textContent = $("#palette").textContent = "";
    box.append(el("p", "blank", "This character only has its own items. The full selection is available for Man and Woman."));
    if (!cur) return;
    const grid = el("div", "number-grid");
    if (cur.row && cur.row.removable) grid.append(pressed(button("card word", "None", () => send("part", { id: cur.id, to: 0 }), "t0"), !cur.row.worn));
    for (let n = 1; n <= cur.data.count; n++) grid.append(pressed(button("card", String(n), () => (cur.bundle ? send("bundle", { kind: cur.id, to: n }) : send("part", { id: cur.id, to: n })), "t" + n), cur.data.index === n));
    box.append(grid);
    if (cur.row && cur.row.worn && cur.row.states > 1) $("#palette").append(numbers(cur.row));
    box.scrollTop = y;
  }
  // Versions of an item: one row, many get narrower instead of wrapping
  function numbers(row, text) {
    const line = el("div", "numbers");
    line.append(el("span", "dim", "Version"));
    if (!row) line.append(el("span", "dim", text));
    else for (let n = 1; n <= row.states; n++) line.append(pressed(button("", String(n), () => send("color", { id: row.id, to: n }), "color" + n), n === row.state));
    return line;
  }

  // ---- Man and woman: selection -----------------------------------------------------------------
  const SORT = window.CE_GROUPS;
  // Number = category of the story catalog, text = selection from the street people (see client.luau, crowd)
  // Areas per tab: id, name, kinds; with { m, f } different per sex.
  const AREAS = {
    face: [["face", "Face", ["face"]], ["skin", "Skin color", ["skin"]], ["hair", "Hairstyle", [32]], ["haircolor", "Hair color", [33]],
      ["beard", "Beard", { m: ["beard", 35], f: [] }], ["makeup", "Makeup", [37]]],
    clothes: [["outfit", "Complete outfit", ["outfit"]], ["tops", "Tops", { m: [1, 2, 3, 4, 7], f: [1, 2, 3, 4] }], ["outer", "Jackets & Vests", [5, 6]],
      ["lower", "Pants", { m: [11, 12, 15, 14, 10], f: [11, 12, 15] }], ["dress", "Skirts & Dresses", { m: [], f: [13, 9, 10] }],
      ["swim", "Swimwear & Underwear", { m: [], f: [7, 14, 8] }], ["shoes", "Shoes & Socks", [16, 17]]],
    extras: [["hats", "Hats & Helmets", [18, 19]], ["eyes", "Glasses & Masks", [21, 20]], ["jewels", "Jewelry & Watches", [23, 24, 25, 26, 40, 41]],
      ["tattoos", "Tattoos", [39]], ["nails", "Nails", [38]], ["more", "More", [22, 27, 29]]],
  };
  const KIND_NAME = { 11: "Long pants", 35: "Beard color" };       // Eyebrows (36) are missing on purpose: they have no effect in the game
  // Place on the body as in client.luau (STORY_PLACE): items on the same place replace each other
  const PLACE = { 1: "top", 2: "top", 3: "top", 4: "top", 7: "top", 5: "outer", 6: "outer", 8: "full", 9: "full", 10: "full", 11: "lower", 12: "lower", 13: "lower", 14: "lower", 15: "lower", 18: "hat", 19: "hat", 32: "hair" };
  const replaces = (a, b) => a === b || (a === "full" && (b === "top" || b === "lower")) || (b === "full" && (a === "top" || a === "lower"));
  const PEOPLE = {
    face: { tab: "Face", one: "Face", of: "%s's face", view: "face", help: "A new face comes with its own skin and hair. Change hairstyle, hair color and beard afterwards." },
    skin: { tab: "Skin color", one: "Skin tone", of: "%s's skin tone", view: "upper", help: "Only tones that match your head are listed here. For a very different skin color, pick another face." },
    hair: { tab: "Hairstyle", one: "Hairstyle", of: "%s's hairstyle", view: "face", none: "No hair" },
    beard: { tab: "Beard", one: "Beard", of: "%s's beard", view: "face", none: "No beard" },
    outfit: { tab: "Complete outfits", one: "Outfit", view: "full" },
  };
  const AREA_VIEW = { 11: "legs", 12: "legs", 13: "legs", 14: "legs", 15: "legs", 16: "feet", 17: "feet", 18: "face", 19: "face", 20: "face", 21: "face", 22: "face", 40: "face", 41: "face", 32: "face", 33: "face", 35: "face", 36: "face", 37: "face", 5: "upper", 4: "upper", 3: "upper", 2: "upper", 1: "upper", 6: "upper", 7: "upper", 39: "full" };
  const HALVES = [["outfit", "Everything"], ["top", "Top"], ["lower", "Bottoms"], ["shoes", "Shoes"]];
  const OCCASIONS = [["Elegant", "Business,Elegant,Country club"], ["Everyday", "Everyday,Shopping,Leisure,Hipster"], ["Street", "Streetwear,Hypebeast,Hip-hop,Skater"], ["Party", "Nightlife,Rave"], ["Sport", "Sport,Basketball,Golf"], ["Beach & Vacation", "Beach,Swim,Yacht,Tourist"], ["Outdoors", "Biker,Outdoor,Hunting,Trailer park"]];
  const STREET = "From passersby", TATTOOS = 39, ALL = "";
  const crowd = { m: [], f: [] };
  let half = "outfit", kindOf = {}, groupOf = {}, scrolls = {}, focus = {}, wish = null, shown = null;

  // People in the order they were added: it never changes, so the numbers stay valid
  function peopleFor(what) {
    const own = state.hero === "f" ? "Lucia" : "Jason", counts = {};
    const list = (crowd[state.hero] || []).map((p, i) => ({ ...p, n: i + 1 })).filter((p) => p["has_" + what]);
    list.forEach((p, i) => {
      const base = what === "outfit" ? (p.name ? T(p.name) : T("From %s", own)) : "", light = bright(p.body);
      counts[base] = (counts[base] || 0) + 1;
      p.short = p.name ? String(i + 1) : own;
      p.title = what === "outfit" ? base + (counts[base] > 1 ? " " + counts[base] : "") : p.name ? `${T(PEOPLE[what].one)} ${i + 1}` : T(PEOPLE[what].of, own);
      if (what === "face") p.group = light < 0 ? SORT.REST : light >= 143 ? "Light skin" : light >= 100 ? "Medium skin" : "Dark skin";
      if (what === "outfit") p.group = (OCCASIONS.find((o) => o[1].split(",").includes(p.name)) || [p.name ? SORT.REST : "Own"])[0];
    });
    if (what === "skin") list.sort((a, b) => bright(b.body) - bright(a.body) || a.n - b.n);
    return list;
  }
  const PEOPLE_GROUPS = { face: ["Light skin", "Medium skin", "Dark skin", SORT.REST], outfit: ["Own", ...OCCASIONS.map((o) => o[0]), SORT.REST] };

  // Photo of the tile (photos.js): part of a photo sheet. null without a picture, then the name is shown.
  const photoAt = {};
  for (const [set, s] of Object.entries(window.CE_PHOTOS || {})) photoAt[set] = new Map(s.keys.split(" ").map((k, i) => [k, { set, x: (i % s.cols) / (s.cols - 1), y: Math.floor(i / s.cols) / Math.max(1, s.rows - 1), cols: s.cols, rows: s.rows }]));
  const photoOf = (kind, key) => { const set = photoAt[`${kind}_${state.hero}`]; return (set && set.get(key)) || null; };
  function photoNode(p) {
    const n = el("i", "photo");
    if (p) Object.assign(n.style, { backgroundImage: `url(photos_${p.set}.webp)`, backgroundSize: `${p.cols * 100}% ${p.rows * 100}%`, backgroundPosition: `${p.x * 100}% ${p.y * 100}%` });
    return n;
  }

  // Cards: { key, name, note, group, dots or skin, variants, on(), pick(n) }
  const wornSet = () => new Set(state.worn || []);
  function peopleCard(what, p) {
    return {
      key: what + p.n, place: what, name: p.title, note: what === "hair" || what === "beard" ? T(p.name || "") : "", group: what === "hair" ? STREET : p.group, skin: what === "face" || what === "skin" ? p : null, variants: [], photo: what === "face" ? photoOf("face", p.photo) : null,
      on: () => (state.who || {})[what] === p.n,
      pick: () => send("person", { what: what === "outfit" ? half : what, n: p.n }),
    };
  }
  function modelCard(m, words, catName) {
    const fits = words.length ? m.colors.filter((c) => { const t = `${catName} ${m.name} ${c.label}`.toLowerCase(); return words.every((w) => t.includes(w)); }) : [];
    const first = m.colors.indexOf(fits[0] || m.colors[0]), many = m.colors.length;
    const card = {
      key: m.key, place: PLACE[m.cat] || m.cat, name: m.name, group: m.group, cat: m.cat, variants: m.colors, first, photo: m.cat === 32 ? photoOf("hair", m.colors[first].id) : null,
      note: many > 1 ? (words.length && fits.length === 1 ? fits[0].label : T(m.cat === TATTOOS ? "%s versions" : "%s colors", many)) : m.colors[0].plain ? "" : m.colors[0].label,
      now: () => { const w = wornSet(); return m.colors.findIndex((c) => w.has(c.id)); },
      on: () => card.now() >= 0,
      pick: (n) => {
        const to = m.colors[n === undefined ? first : n], old = card.now();
        send("story", old >= 0 && m.cat === TATTOOS && to.id !== m.colors[old].id ? { piece: to.id, swap: m.colors[old].id } : { piece: to.id });
      },
    };
    return card;
  }

  const modelCache = {};
  function modelsOf(sex) {
    const key = sex + ":" + storyMissing[sex].size;
    if (!modelCache[key]) {
      const byCat = new Map();
      for (const m of SORT.models(storyList(sex))) byCat.set(m.cat, [...(byCat.get(m.cat) || []), m]);
      // Sorted by the name shown, by the rules of the language
      const by = new Intl.Collator(lang, { numeric: true });
      for (const list of byCat.values()) list.sort((a, b) => by.compare(a.name, b.name));
      for (const list of byCat.values()) for (const m of list) m.colors.forEach((c, n) => { if (c.plain) c.label = T("Color %s", n + 1); });
      modelCache[key] = new Map([...byCat].map(([cat, list]) => [cat, { list, groups: SORT.groupsFor(cat, list) }]));
    }
    return modelCache[key];
  }

  function areasFor(id, sex) {
    const names = new Map(STORY.cats.map((c) => [c[0], c[sex + 1]])), models = modelsOf(sex), mine = (x) => (x && x.m !== undefined ? x[state.hero] : x);
    return AREAS[id].map(([area, name, kinds]) => ({
      id: area, name: T(mine(name)),
      kinds: mine(kinds).filter((k) => (PEOPLE[k] ? k !== "beard" || peopleFor(k).length : models.has(k))).map((k) => ({ id: k, name: T(KIND_NAME[k] || (PEOPLE[k] ? PEOPLE[k].tab : names.get(k))) })),
    })).filter((a) => a.kinds.length);
  }

  // Cards of a kind with their groups, already in group order
  function kindCards(kind, sex) {
    let cards, groups;
    if (PEOPLE[kind]) {
      cards = peopleFor(kind).map((p) => peopleCard(kind, p));
      groups = (PEOPLE_GROUPS[kind] || []).filter((g) => cards.some((c) => c.group === g));
    } else {
      const own = modelsOf(sex).get(kind);
      cards = own.list.map((m) => modelCard(m, [], ""));
      groups = [...own.groups];
      if (kind === 32) {
        const street = peopleFor("hair").map((p) => peopleCard("hair", p));
        if (street.length) { cards = [...cards, ...street]; groups.push(STREET); }
      }
    }
    if (groups.length < 2) return { cards, groups: [] };
    return { cards: groups.flatMap((g) => cards.filter((c) => c.group === g)), groups };
  }

  // Everything that belongs in the middle: chosen kind and group, plus sections with cards
  function contents(cur, areas, sex) {
    const words = storySearch.toLowerCase().split(/\s+/).filter(Boolean), models = modelsOf(sex);
    if (words.length) {
      const kinds = areas.flatMap((a) => a.kinds.map((k) => ({ ...k, all: `${a.name} ${k.name}` }))).filter((k) => models.has(k.id));
      const parts = kinds.map((k) => ({
        title: k.name, cards: models.get(k.id).list.filter((m) => m.colors.some((c) => { const t = `${k.all} ${m.name} ${c.label}`.toLowerCase(); return words.every((w) => t.includes(w)); })).map((m) => modelCard(m, words, k.all)),
      })).filter((p) => p.cards.length);
      return { groups: [], parts };
    }
    if (cur.id === "skin") {
      // Only what matches the head: otherwise there is a color edge at the neck
      const good = new Set((state.who || {}).fits || []), cards = peopleFor("skin").filter((p) => good.has(p.n)).map((p) => peopleCard("skin", p));
      return { groups: [], empty: state.gather ? "" : "Only this face's own skin color matches. For another one, choose a different face under “Face”.", parts: cards.length ? [{ title: "Matches your face", cards }] : [] };
    }
    const kind = chosenKind(cur);
    if (!kind) return { groups: [], parts: cur.kinds.map((k) => ({ title: k.name, cards: kindCards(k.id, sex).cards })) };
    const { cards, groups } = kindCards(kind.id, sex);
    if (!groups.length) return { kind, groups, parts: cards.length ? [{ title: "", cards }] : [] };
    const group = groups.includes(groupOf[kind.id]) ? groupOf[kind.id] : ALL;
    return { kind, groups, group, parts: (group ? [group] : groups).map((g) => ({ title: g, cards: cards.filter((c) => c.group === g) })) };
  }
  const chosenKind = (area) => (area.kinds.length === 1 ? area.kinds[0] : area.kinds.find((k) => k.id === kindOf[area.id]));

  // "None" is the first row wherever something may be left out
  const NONE = { outer: "No jacket", 17: "No socks", hat: "No hat", 20: "No mask", 21: "No glasses", 22: "No headphones", 23: "No necklace", 24: "No watch", 25: "No bracelet", 26: "No rings", 27: "No gloves", 29: "No vest", 40: "No piercings", 41: "No grillz", 37: "No makeup", 38: "Natural nails", 39: "No tattoos", hair: "No hair", beard: "No beard" };
  // Game categories per place: also recognizes items that are not in the catalog (e.g. from an outfit)
  const GAME = { top: "shirts,tshirts,tanktops,sweatshirts,hoodies,bra", outer: "jackets,coats,vests,gilets", full: "dress,costume", lower: "pants,shorts,skirts", 16: "shoes,boots", 17: "socks", hat: "hats,helmets", 20: "masks,bandanas", 21: "shades,goggles", 22: "headphones", 23: "necklaces", 24: "watches", 25: "bracelets", 26: "rings", 27: "gloves", 29: "armortorso", 40: "piercings", hair: "864b03ae", beard: "44d2709f" };
  const placeOf = (kind) => PLACE[kind] || kind;
  const gameWears = (place) => (state.rows || []).some((r) => r.worn && (GAME[place] || "").split(",").includes(r.id));
  function wornModels(kinds) {
    const models = modelsOf(state.hero === "f" ? 2 : 1), worn = wornSet(), out = [];
    for (const k of kinds) if (models.has(k)) for (const m of models.get(k).list) { const c = m.colors.find((x) => worn.has(x.id)); if (c) out.push({ name: m.name, dots: c.dots }); }
    return out;
  }
  function noneCard(kind) {
    const place = placeOf(kind), name = NONE[place];
    if (!name) return null;
    const same = [...modelsOf(state.hero === "f" ? 2 : 1).keys()].filter((k) => placeOf(k) === place);
    return {
      key: "none" + place, place, name: T(name), note: "", variants: [], skin: null,
      on: () => !wornModels(same).length && !gameWears(place) && !(state.who || {})[place],
      pick: () => (place === "hair" || place === "beard" ? send("person", { what: place, remove: true }) : send("story", { cat: kind, remove: true })),
    };
  }
  // What is worn in an area right now, for the overview
  function wearing(area) {
    const who = state.who || {}, kinds = area.kinds.map((k) => k.id), first = kinds[0];
    const title = (what) => (peopleFor(what).find((p) => p.n === who[what]) || {}).title;
    if (first === "face") return [title("face") || T("Own mix")];
    if (first === "skin") { const p = (crowd[state.hero] || [])[who.skin - 1]; return [title("skin") || T("Matches the face"), p && bright(p.body) >= 0 ? ["#" + p.body] : null]; }
    if (first === "outfit") return [title("outfit") || T("Put together yourself")];
    const list = wornModels(kinds);
    if (area.id === "tattoos" && list.length > 1) return [T("%s tattoos", list.length)];
    if (list.length) return [list.map((m) => m.name).join(", "), list[0].dots];
    if (who.hair && first === 32) return [title("hair") || T("From the face")];
    if (first === "beard") return [title("beard") || T(gameWears("beard") ? "From the face" : "No beard")];
    if (area.id === "hair" || area.id === "haircolor") return [T("From the face")];
    return [T(kinds.some((k) => gameWears(placeOf(k))) ? "From the outfit" : "None")];
  }

  function heroTab(tab, fresh) {
    const sex = heroSex(), areas = areasFor(tab, sex), cur = openSub(tab), box = $("#content");
    if (fresh) {
      $("#fixed").append(searchField({ face: "Search, e.g. bun or blonde", clothes: "Search clothing, e.g. black hoodie", extras: "Search extras, e.g. red cap" }[tab], storySearch, (v) => { storySearch = v; storyLimit = 150; heroTab(tab); drawHead(); }));
      if (cur.id === "outfit") {
        const seg = el("div", "segment"), mark = () => [...seg.children].forEach((b, i) => pressed(b, HALVES[i][0] === half));
        for (const [k, name] of HALVES) seg.append(button("", name, () => { half = k; mark(); }));
        mark();
        $("#fixed").append(seg);
      }
    }
    const kind = cur && !storySearch ? chosenKind(cur) : null;
    const place = [state.hero, tab, cur ? cur.id : "", storySearch, kind ? kind.id : "", kind ? groupOf[kind.id] || ALL : ""].join("|");
    const sig = [place, storyLimit, storyMissing[sex].size, (crowd[state.hero] || []).length, cur && cur.id === "skin" ? ((state.who || {}).fits || []).join() + !!state.gather : ""].join("|");
    if (!shown || shown.sig !== sig) {
      const y = shown && shown.place === place ? box.scrollTop : scrolls[place] || 0;
      build(tab, cur, storySearch ? areas : [cur], sex);
      Object.assign(shown, { sig, place });
      box.dataset.sig = sig;
      box.scrollTop = y;
    }
    paint();
  }
  function openArea(tab, area) {
    sub[tab] = area.id;
    cam.zoom = 1;
    setView(areaView(tab, area));
    draw();
  }

  // ---- List -------------------------------------------------------------------------------------
  // Rule: a choice never rebuilds or reorders the list, it only moves the mark (paint).
  function cardNode(card, pictures) {
    if (pictures && !card.key.startsWith("none")) {
      const face = !!card.skin, b = button("tile" + (face ? " face" : ""), undefined, () => choose(card), "k" + card.key), pic = photoNode(card.photo);
      if (!card.photo) { pic.classList.add("without"); if (!face) pic.append(icon("hair")); if (face && bright(card.skin.face) >= 0) pic.style.background = "#" + card.skin.face; }
      b.append(pic, el("b", "", face ? card.skin.short : card.name));
      b.title = card.name;
      return b;
    }
    if (card.skin) {
      const b = button("tone", card.skin.short, () => choose(card), "k" + card.key), p = card.skin;
      b.style.background = bright(p.body) >= 0 && bright(p.face) >= 0 ? `linear-gradient(#${p.face} 55%,#${p.body} 55%)` : "rgba(255,255,255,.12)";
      b.title = card.name;
      return b;
    }
    const nothing = card.key.startsWith("none"), b = button("card" + (nothing ? " nothing" : ""), undefined, () => choose(card), "k" + card.key), many = card.variants.length;
    b.append(el("b", "", card.name));
    if (!nothing) {
      const foot = el("span", "foot");
      foot.append(el("em", "", many > 1 ? T("%s colors", many) : card.note || ""));
      b.append(foot);
    }
    b.title = card.name + (card.note ? ` (${card.note})` : "");
    return b;
  }

  // Mark the clicked one at once; the character follows. wish goes away as soon as it wears it.
  function hope(key, variant) {
    const mine = (wish = { key, variant, since: Date.now() });
    setTimeout(() => { if (wish === mine && state && !state.busy) { wish = null; if (shown) paint(); } }, 1600);
  }
  function choose(card, variant) {
    if (applying()) return;
    const tattoo = card.cat === TATTOOS, off = tattoo && card.on() && variant === undefined;
    focus[shown.area] = card.key;
    if (off) { wish = null; card.pick(card.now()); }                       // a second click takes a tattoo off again
    // with wish: back to the old one before the new one is there
    else if ((wish && !tattoo) || (variant !== undefined ? card.now() !== variant : !card.on() || card.key.startsWith("outfit"))) { hope(card.key, variant === undefined ? card.first : variant); card.pick(variant); }
    paint();
  }
  // Arrow keys: try one after the other
  function stepBy(d) {
    if (!shown || !shown.cards.length) return;
    const at = shown.cards.indexOf(current()), n = shown.cards.length, next = shown.cards[at < 0 ? (d > 0 ? 0 : n - 1) : (at + d + n) % n];
    if (next.cat === TATTOOS && next.on()) { focus[shown.area] = next.key; wish = null; paint(); } else choose(next);
    shown.nodes.get(next.key).scrollIntoView({ block: "nearest" });
  }
  // Whose colors are shown below: the one clicked last, otherwise the one worn
  function current() {
    if (wish) { const w = shown.cards.find((c) => c.key === wish.key); if (w) return w; }
    const last = shown.cards.find((c) => c.key === focus[shown.area]);
    return last && last.on() ? last : shown.cards.find((c) => c.on());
  }

  const viewOf = (kind) => (PEOPLE[kind] ? PEOPLE[kind].view : AREA_VIEW[kind] || tabView());
  // Only one row at a time: first the kinds (long pants, shorts), after choosing one its groups (jeans, cargo)
  function drawChips(cur, data) {
    const row = $("#chips"), again = () => heroTab(state.tab);
    row.textContent = "";
    if (!cur || storySearch) return;
    const chip = (name, on, fn, key, cls) => row.append(pressed(button("chip" + (cls || ""), name, () => { fn(); again(); }, "chip" + key), on));
    const several = cur.kinds.length > 1, look = (k) => { kindOf[cur.id] = k; if (k) { cam.zoom = 1; setView(viewOf(k)); } };
    if (several && !(data.kind && data.groups.length)) {
      chip("All", !data.kind, () => look(ALL), "all");
      for (const k of cur.kinds) chip(k.name, !!data.kind && data.kind.id === k.id, () => look(k.id), k.id);
    } else if (data.groups.length) {
      if (several) chip("‹ " + data.kind.name, false, () => look(ALL), "back", " back");
      chip("All", !data.group, () => { groupOf[data.kind.id] = ALL; }, "gall");
      for (const g of data.groups) chip(g, data.group === g, () => { groupOf[data.kind.id] = g; }, "g" + g);
    }
  }
  function build(tab, cur, areas, sex) {
    const box = $("#content"), data = contents(cur || {}, areas, sex), kinds = areas.flatMap((a) => a.kinds.map((k) => k.id));
    shown = { area: storySearch ? "?" + tab : cur.id, cards: [], nodes: new Map(), kinds };
    box.textContent = "";
    drawChips(cur, data);
    // "None": once at the top if everything here replaces each other, otherwise per section
    let parts = data.parts;
    if (!storySearch && cur) {
      if (data.kind || new Set(kinds.map(placeOf)).size === 1) { const n = noneCard(data.kind ? data.kind.id : kinds[0]); if (n) parts = [{ title: "", cards: [n] }, ...parts]; }
      else parts = cur.kinds.map((k, i) => { const n = noneCard(k.id); return n && parts[i] ? { ...parts[i], cards: [n, ...parts[i].cards] } : parts[i]; });
    }
    let left = storyLimit, total = 0;
    for (const part of parts) {
      if (!part) continue;
      total += part.cards.length;
      const cards = storySearch ? part.cards.slice(0, left) : part.cards;
      left -= cards.length;
      if (!cards.length) continue;
      if (part.title && parts.length > 1) box.append(el("div", "section", part.title));
      const pictures = cards.some((c) => c.photo), into = el("div", pictures ? "tiles" : cards[0].skin ? "tones" : "grid");
      for (const c of cards) { const n = cardNode(c, pictures); if (!c.key.startsWith("none")) tipFor(n, c); shown.cards.push(c); shown.nodes.set(c.key, n); into.append(n); }
      box.append(into);
    }
    if (!data.parts.some((p) => p.cards.length)) box.append(el("p", "blank", storySearch ? "Nothing found." : data.empty || "The selection is loading. This only happens once."));
    if (total > shown.cards.length) box.append(button("secondary", "Show more", () => { storyLimit += 150; heroTab(tab); }, "more"));
  }

  // Only marks and the colors below; no row is moved
  function paint() {
    if (wish) {
      const c = shown.cards.find((x) => x.key === wish.key);
      if (!c || (c.on() && (!c.now || c.now() === wish.variant)) || (Date.now() - wish.since > 1500 && !state.busy)) wish = null;
    }
    const hoped = wish && shown.cards.find((x) => x.key === wish.key);
    for (const c of shown.cards) {
      const n = shown.nodes.get(c.key), waits = hoped === c;
      const on = waits || (c.on() && (!hoped || c.cat === TATTOOS || !replaces(c.place, hoped.place)));       // A necklace stays marked when you pick a watch
      if (n.getAttribute("aria-pressed") !== String(on)) pressed(n, on);
      n.classList.toggle("waiting", waits);
    }
    colorBar();
  }

  const DRAWN = [32, 33, 35, 36, 37, 38, 39];           // there are never several versions of these
  function colorBar() {
    const box = $("#palette"), high = stripHeight(), lines = shown.kinds.some((k) => !PEOPLE[k] && !DRAWN.includes(k)), card = current();
    if (!high && !lines) { box.textContent = ""; box.dataset.sig = ""; return; }
    const now = card && card.now ? (wish && wish.key === card.key ? wish.variant : card.now()) : -1;
    const row = now >= 0 ? (state.rows || []).find((r) => r.piece === card.variants[now].id && r.states > 1) : null;
    const sig = [shown.sig, card && card.key, now, row && row.id + row.state + "/" + row.states, high].join("|");
    if (box.dataset.sig === sig && box.firstChild) return;
    box.dataset.sig = sig;
    box.textContent = "";
    const head = el("div", "palette-head"), strip = el("div", "colors");
    head.append(el("b", "", "Color"), el("span", "", now >= 0 ? card.variants[now].label : "Choose something first"));
    if (now >= 0) swatches(strip, card, now);
    strip.style.height = high + "px";
    box.append(head, strip);
    if (lines) box.append(numbers(row, now >= 0 ? "only one" : "–"));
  }
  function swatches(strip, card, now) {
    card.variants.forEach((v, n) => {
      const b = pressed(button(v.dots.length ? "color" : "color word", undefined, () => choose(card, n), "f" + v.id), n === now);
      if (v.dots.length) b.append(dot(v.dots)); else b.textContent = v.label;
      b.title = v.label;
      b.setAttribute("aria-label", v.label);
      strip.append(b);
    });
  }
  // Height for the item with the most colors in the whole area: all fits without scrolling and stays the same while choosing
  function stripHeight() {
    const width = $("#panel").clientWidth + window.innerHeight / 1e5;
    if (shown.strip !== undefined && shown.width === width) return shown.strip;
    const every = modelsOf(state.hero === "f" ? 2 : 1), pool = shown.kinds.filter((k) => every.has(k)).flatMap((k) => every.get(k).list).filter((m) => m.colors.length > 1).map((m) => ({ variants: m.colors }));
    const need = (c) => c.variants.reduce((s, v) => s + (v.dots.length ? 35 : Math.min(187, 27 + v.label.length * 7)), 0);
    const probe = el("div", "colors");
    probe.style.cssText = `position:absolute;visibility:hidden;left:20px;width:${$("#panel").clientWidth - 50}px`;
    $("#panel").append(probe);
    let high = 0;
    for (const c of pool.sort((a, b) => need(b) - need(a)).slice(0, 4)) { probe.textContent = ""; swatches(probe, c, -1); high = Math.max(high, probe.offsetHeight); }
    probe.remove();
    shown.width = width;
    return (shown.strip = high);
  }

  // ---- Own mouse pointer (see style.css) --------------------------------------------------------
  const pointer = $("#cursor");
  const movePointer = (e) => {
    if ($("#stage").hidden || $("#stage").classList.contains("out")) return;
    pointer.style.display = "block";
    pointer.style.transform = `translate(${e.clientX}px,${e.clientY}px)`;
  };
  for (const type of ["pointermove", "pointerdown", "pointerup", "wheel"]) window.addEventListener(type, movePointer, { capture: true, passive: true });
  window.addEventListener("pointerdown", () => pointer.classList.add("press"), true);
  for (const type of ["pointerup", "pointercancel"]) window.addEventListener(type, () => pointer.classList.remove("press"), true);
  document.documentElement.addEventListener("pointerleave", () => { pointer.style.display = "none"; });

  // ---- Info points on the character -------------------------------------------------------------
  const INFO = {
    model: "The basis. You adjust everything else afterwards.", body: "Choose a build first, then fine-tune.",
    face: "Comes with skin and hair. Change the rest afterwards.", skin: "Only tones that match your head are shown.",
    hair: "From short to bun. Hair color is chosen separately.", haircolor: "Colors your current hairstyle.", beard: "Shape and color are chosen separately.", makeup: "Applied directly to the face.",
    outfit: "A finished look, all of it or just a part.", tops: "T-shirts, shirts and hoodies. A jacket goes on top.", outer: "Worn over the top.",
    lower: "From jeans to shorts. Each has its own colors.", dress: "A dress replaces top and pants.", swim: "For beach and pool.", shoes: "Shoes and socks can be mixed freely.",
    hats: "Some hats cover the hairstyle.", eyes: "Glasses and mask work together too.", jewels: "Wear necklace, watch and rings together.", tattoos: "Several possible. Click again to remove one.", nails: "Color and shape for your nails.", more: "Headphones, gloves and vests.",
  };
  // Tab, area, side, near = only in close views. Where the point sits on the body is in ANCHOR.
  const POINTS = [
    ["face", "hair", "l"], ["face", "face", "l"], ["clothes", "tops", "l"], ["clothes", "shoes", "l"],
    ["extras", "hats", "r"], ["extras", "jewels", "r"], ["clothes", "outer", "r"], ["clothes", "lower", "r"],
    ["extras", "eyes", "r", true], ["face", "beard", "r", true], ["face", "makeup", "r", true], ["extras", "tattoos", "l", true],
  ];
  const BODY_POINTS = [["Upper body", "l"], ["Belly and hips", "l"], ["Arms", "r"], ["Legs", "r"]];
  const BODY_INFO = { "Upper body": "Chest, back and neck.", "Belly and hips": "Belly, waist, hips and buttocks.", Arms: "Shoulders, upper arms and forearms.", Legs: "Thighs and calves." };
  const OTHER = { hair: "", face: "faces", tops: "top", outer: "outer", lower: "lower", shoes: "16", hats: "hat", jewels: "23", eyes: "21" };
  let camera = { side: -0.08, views: { full: [0.95, 3.1] } }, points = [], pointsOn = true, moving = 0;

  // What is on the character right now: id, name, value, text, click
  function pointList() {
    if (state.tab === "body") return BODY_POINTS.filter(([name]) => shapeRows.some((r) => r[2] === name)).map(([name, side]) => ({
      id: "b" + name, tab: T("Body"), name: T(name), side, value: T("Adjust shape"), info: T(BODY_INFO[name]),
      go: () => { for (const d of $$("#content details")) { d.open = d.dataset.part === name; if (d.open) d.scrollIntoView({ block: "nearest" }); } },
    }));
    const out = [];
    for (const [tab, id, side, near] of POINTS) {
      if (near && cam.view === "full") continue;
      const tabName = T(TABS.find((t) => t[0] === tab)[1]);
      if (state.hero) {
        const area = areasFor(tab, heroSex()).find((a) => a.id === id);
        if (!area) continue;
        const [value, dots] = wearing(area), all = modelsOf(heroSex()), lists = area.kinds.map((k) => all.get(k.id)).filter(Boolean).flatMap((k) => k.list), colors = lists.reduce((s, m) => s + m.colors.length, 0);
        out.push({ id, tab: tabName, name: area.name, side, value, dots, info: T(INFO[id]), count: lists.length ? T("%s models", lists.length) + (colors > lists.length ? ", " + T("%s colors", colors) : "") : T("%s to choose from", peopleFor(id).length), go: () => jump(tab, area) });
      } else {
        const area = ownParts(tab).find((a) => a.id === OTHER[id] || (GAME[OTHER[id]] || "").split(",").includes(a.id));
        if (area) out.push({ id, tab: tabName, name: area.name, side, value: area.row && !area.row.worn ? T("None") : T("Variant %s", area.data.index || 1), info: T("This character only has its own variants."), count: T("%s variants", area.data.count || 1), go: () => jump(tab, area) });
      }
    }
    return out;
  }
  function jump(tab, area) {
    if (applying()) return;
    if (state.tab === tab) return openArea(tab, area);
    sub[tab] = area.id;
    cam.zoom = 1;
    setView(areaView(tab, area));
    send("tab", { name: tab });
  }
  function drawPoints() {
    const box = $("#points"), list = pointsOn ? pointList() : [], open = openSub(state.tab);
    $("#infos").setAttribute("aria-pressed", String(pointsOn));
    const sig = list.map((p) => p.id).join() + state.hero + state.model;
    const who = state.hero + state.model, other = box.dataset.who !== who, changed = [];
    box.dataset.who = who;
    if (box.dataset.sig !== sig) {
      box.dataset.sig = sig;
      box.replaceChildren(document.createElementNS("http://www.w3.org/2000/svg", "svg"));
      points = list.map((p, i) => {
        const pin = button("pin", undefined, () => p.now.go()), card = button("tag " + p.side, undefined, () => p.now.go()), line = document.createElementNS("http://www.w3.org/2000/svg", "path");
        const head = el("span", "tag-head"), words = el("span"), more = el("span", "tag-more"), inner = el("span");
        p.nodes = { pin, card, line, name: el("b"), value: el("i"), dot: el("span"), tab: el("span", "eyebrow", p.tab), info: el("span", "tag-text"), count: el("span", "tag-count") };
        words.append(p.nodes.name, p.nodes.value);
        head.append(words, p.nodes.dot);
        inner.append(p.nodes.info, p.nodes.count, el("span", "tag-go", "Click to change"));
        more.append(inner);
        card.append(head, more);
        card.style.setProperty("--n", i);
        card.dataset.point = pin.dataset.point = p.id;
        pin.tabIndex = -1;
        pin.setAttribute("aria-label", p.name);
        const hot = (on) => { for (const n of [pin, card, line]) n.classList.toggle("open", on); };
        for (const n of [pin, card]) { n.onpointerenter = () => hot(true); n.onpointerleave = () => hot(false); }
        line.setAttribute("pathLength", 1);
        line.style.setProperty("--n", i);
        pin.append(el("span", "pulse"));
        pin.style.setProperty("--n", i);
        box.firstChild.append(line);
        box.append(pin, card);
        return p;
      });
    }
    points.forEach((p, i) => {
      const now = (p.now = list[i]), n = p.nodes, old = n.value.textContent;
      n.name.textContent = now.name;
      n.value.textContent = now.value;
      n.info.textContent = now.info || "";
      n.count.textContent = now.count || "";
      n.dot.replaceChildren(...(now.dots && now.dots.length ? [dot(now.dots)] : []));
      for (const x of [n.pin, n.card, n.line]) x.classList.toggle("active", !!open && open.id === now.id && state.tab !== "body");
      if (old && old !== now.value) { changed.push(p); replay(n.card, "new"); replay(n.pin, "new"); }
    });
    placePoints();
    if (pointsOn && other) scan();
    else if (changed.length) scan(changed);
  }
  // ---- Where the body parts are on the screen ---------------------------------------------------
  // The client keeps sending the real camera and the bones of the character (client.luau, pose.tick). Everything in meters,
  // relative to the spot and the ground. Without the camera it is calculated; without the bones AVERAGE is used.
  // AVERAGE is good enough for the height of the tags, but not for dots and lines: the character sways and leans.
  const BONES = ["head", "neck", "chest", "pelvis", "handL", "handR", "footL", "footR", "armL", "armR"];
  const AVERAGE = { head: [0, 0, 1.6], neck: [0, 0, 1.49], chest: [0, 0, 1.36], pelvis: [0, 0, 0.95], handL: [-0.24, 0, 0.88], handR: [0.24, 0, 0.88], footL: [-0.1, 0, 0.08], footR: [0.1, 0, 0.08], armL: [-0.21, 0, 1.13], armR: [0.21, 0, 1.13] };
  let pose = { cam: null, bones: null, heading: 0 };
  const known = () => !!(pose.bones && pose.bones.chest);      // the real pose, not only the height
  const rad = (d) => (d * Math.PI) / 180, mix = (a, b, f) => a.map((n, i) => n + (b[i] - n) * f);
  function takePose(data) {
    pose.cam = data.cam;
    pose.heading = data.heading || 0;
    if (data.bones === false) pose.bones = null;
    else if (data.bones) {
      const out = {};
      BONES.forEach((name, i) => { const at = data.bones.slice(i * 3, i * 3 + 3); if (at[0] || at[1] || at[2]) out[name] = at; });
      pose.bones = out;
    }
    if (state) wake();
  }
  // Calculated camera, same formula as aim_camera in client.luau
  function ownCamera() {
    const view = camera.views[cam.view], far = view[1] * cam.zoom, a = rad(pose.heading - cam.angle), dx = -Math.sin(a), dy = Math.cos(a), side = far * camera.side;
    return [dy * side + dx * far, -dx * side + dy * far, view[0] + far * 0.04, (pose.heading - cam.angle + 180) % 360, (-Math.atan(0.04) * 180) / Math.PI, 45];
  }
  function lens(box) {
    const Z = parseFloat(getComputedStyle(box).zoom) || 1, W = innerWidth / Z, H = innerHeight / Z, [cx, cy, cz, heading, pitch, fov] = pose.cam || ownCamera();
    const h = rad(heading), p = rad(pitch), half = Math.tan(rad(fov) / 2), right = [Math.cos(h), Math.sin(h), 0], ahead = [-Math.sin(h), Math.cos(h), 0];
    const on = ([x, y, z]) => {
      const dx = x - cx, dy = y - cy, dz = z - cz, flat = dx * ahead[0] + dy * ahead[1], deep = Math.max(0.05, flat * Math.cos(p) + dz * Math.sin(p));
      return [W / 2 + ((dx * right[0] + dy * right[1]) / deep / half) * (H / 2), H / 2 - ((dz * Math.cos(p) - flat * Math.sin(p)) / deep / half) * (H / 2), deep];
    };
    // Body: bones, plus the directions "forward" and "to the right in the picture"
    const size = (pose.bones && pose.bones.head ? pose.bones.head[2] : 1.6 * (state.hero === "f" ? 0.96 : 1)) / 1.6, f = rad(pose.heading), front = [-Math.sin(f), Math.cos(f), 0];
    const body = {};
    for (const n of BONES) {
      const [x, , z] = AVERAGE[n];
      body[n] = (pose.bones && pose.bones[n]) || [Math.cos(f) * x * size, Math.sin(f) * x * size, z * size];
    }
    // From a bone: meters to the right in the picture, forward, up. Seen from the side the body is narrower.
    const slim = 0.3 + 0.7 * Math.abs(front[0] * ahead[0] + front[1] * ahead[1]);
    const from = (at, side, fwd, up) => at.map((n, i) => n + (right[i] * side * slim + front[i] * fwd) * size + (i === 2 ? up * size : 0));
    // Of two equal limbs the one that is left (-1) or right (1) in the picture
    const pick = (a, b, way) => ((on(body[a])[0] - on(body[b])[0]) * way > 0 ? [a, b] : [b, a])[0].slice(-1);
    return { Z, W, H, half, on, from, pick, body, size, right, ahead, heading, meter: H / 2 / half / on(body.pelvis)[2] };
  }
  // Only write what changed: otherwise the browser repaints everything with every breath
  const put = (n, key, value) => { const old = n.put || (n.put = {}); if (old[key] === value) return; old[key] = value; if (key === "d") n.setAttribute("d", value); else if (key[0] === "-") n.style.setProperty(key, value); else n.style[key] = value; };
  const ANCHOR = {
    hair: ({ from, body }) => from(body.head, 0, 0.03, 0.15), hats: ({ from, body }) => from(body.head, 0.04, 0, 0.18),
    face: ({ from, body }) => from(body.head, -0.03, 0.09, 0.04), eyes: ({ from, body }) => from(body.head, 0.035, 0.09, 0.075),
    makeup: ({ from, body }) => from(body.head, 0.045, 0.08, 0.02), beard: ({ from, body }) => from(body.head, 0.015, 0.09, -0.02),
    jewels: ({ from, body }) => from(body.neck, 0, 0.06, 0), outer: ({ from, body }) => from(body.chest, 0.14, 0.02, 0),
    tops: ({ from, body }) => from(mix(body.chest, body.pelvis, 0.4), -0.06, 0.1, 0),
    lower: ({ from, body, pick }) => from(mix(body.pelvis, body["foot" + pick("footL", "footR", 1)], 0.38), 0.045, 0.03, 0),
    shoes: ({ from, body, pick }) => from(body["foot" + pick("footL", "footR", -1)], 0, 0.06, -0.02),
    tattoos: ({ body, pick }) => { const s = pick("armL", "armR", -1); return mix(body["arm" + s], body["hand" + s], 0.4); },
    "bUpper body": ({ from, body }) => from(body.chest, -0.05, 0.1, 0), "bBelly and hips": ({ from, body }) => from(mix(body.chest, body.pelvis, 0.8), -0.06, 0.1, 0),
    bArms: ({ body, pick }) => body["arm" + pick("armL", "armR", 1)], bLegs: ({ from, body, pick }) => from(mix(body.pelvis, body["foot" + pick("footL", "footR", 1)], 0.38), 0.045, 0.03, 0),
  };
  // Turntable on the ground: lies under the feet in perspective and turns with the character
  function placeRing({ on, body, right, ahead, heading, size }) {
    const mid = mix(body.footL, body.footR, 0.5);
    const at = (deg, r) => { const s = Math.sin(rad(deg)) * r * size, c = Math.cos(rad(deg)) * r * size; return on([mid[0] + right[0] * s - ahead[0] * c, mid[1] + right[1] * s - ahead[1] * c, 0]).slice(0, 2).map((n) => n.toFixed(1)).join(" "); };
    const arc = (a, to, r) => { let d = ""; for (; a <= to; a += 6) d += (d ? "L" : "M") + at(a, r); return d; };
    let marks = "";
    for (let i = 0; i < 24; i++) {
      const a = i * 15 + pose.heading + 180 - heading;
      if (Math.cos(rad(a)) > -0.1) marks += `M${at(a, 0.39)}L${at(a, i % 6 ? 0.42 : 0.46)}`;
    }
    const [back, front, ticks] = $("#ring").children;
    put(back, "d", arc(96, 264, 0.36));
    put(front, "d", arc(-96, 96, 0.36));
    put(ticks, "d", marks);
  }
  // Strip of light that sweeps over the whole character or the changed body parts
  const calm = matchMedia("(prefers-reduced-motion:reduce)");
  function scan(parts) {
    const box = $("#points");
    if (calm.matches || $("#stage").hidden) return;
    const eye = lens(box), { H, on, from, body, meter } = eye, wide = 1.15 * meter, spots = (parts || []).map((p) => on(ANCHOR[p.id](eye))[1]);
    const top = parts ? Math.min(...spots) - 0.3 * meter : on(from(body.head, 0, 0, 0.25))[1], low = parts ? Math.max(...spots) + 0.35 * meter : on([body.pelvis[0], body.pelvis[1], 0])[1];
    $$(".scan").forEach((n) => n.remove());
    const n = el("span", "scan"), start = Math.max(0, top) - 90, end = Math.min(H, low) - 90;
    n.style.width = wide + "px";
    n.style.left = on(body.pelvis)[0] - wide / 2 + "px";
    box.append(n);
    n.animate([{ transform: `translateY(${start}px)`, opacity: 0 }, { opacity: 1, offset: 0.2 }, { opacity: 1, offset: 0.75 }, { transform: `translateY(${end}px)`, opacity: 0 }], { duration: 520 + Math.min(500, Math.max(0, end - start) * 0.7), easing: "cubic-bezier(.4,0,.3,1)" }).onfinish = () => n.remove();
  }
  // Points and lines sit exactly on the body in every frame. The tags glide after them and stay calm while breathing.
  let frame = 0, framed = 0;
  function wake() { if (!frame) frame = requestAnimationFrame((t) => { frame = 0; const gap = t - framed; framed = t; if (state && placePoints(gap > 100 ? 16 : gap)) wake(); }); }
  function placePoints(ms) {
    const box = $("#points");
    if (!camera.views[cam.view] || $("#stage").hidden) return false;
    const eye = lens(box), { Z, H, on, body, meter } = eye;
    const L = $("#nav").getBoundingClientRect().right / Z + 16, R = $("#panel").getBoundingClientRect().left / Z - 16, mid = on(body.pelvis)[0];
    placeRing(eye);
    if (!points.length) return false;
    const wide = Math.min(200, Math.min(mid - L, R - mid) - 70), small = wide < 140, w = small ? 180 : wide, gap = 0.34 * eye.size * meter + 36, soft = ms ? 1 - Math.pow(0.0001, ms / 400) : 1;
    let busy = false;
    const loose = !known();
    box.classList.toggle("narrow", small);
    box.classList.toggle("loose", loose);
    for (const side of ["l", "r"]) {
      const row = points.filter((p) => p.side === side).map((p) => { const at = ANCHOR[p.id](eye); return { p, at: on(loose ? [0, 0, at[2]] : at) }; }).sort((a, b) => a.at[1] - b.at[1]);
      const seen = row.filter((r) => r.at[1] > 16 && r.at[1] < H - 90 && r.at[0] > L && r.at[0] < R);
      for (const r of row) {
        if (!seen.includes(r)) r.p.now_at = null;
        for (const n of [r.p.nodes.pin, r.p.nodes.card, r.p.nodes.line]) n.classList.toggle("away", !seen.includes(r));
      }
      const x = side === "l" ? Math.max(L, mid - gap - w) : Math.min(R - w, mid + gap), step = 60;
      seen.forEach((r, i) => { r.y = Math.max(r.at[1] - 26, i ? seen[i - 1].y + step : 16); });
      for (let i = seen.length - 1; i >= 0; i--) seen[i].y = Math.min(seen[i].y, i === seen.length - 1 ? H - 144 : seen[i + 1].y - step);
      for (const { p, at, y } of seen) {
        const s = p.now_at || (p.now_at = { x, y, w, go: false }), off = Math.max(Math.abs(x - s.x), Math.abs(y - s.y), Math.abs(w - s.w));
        if (off > 6 || !ms) s.go = true;
        if (s.go) {
          for (const [k, want] of [["x", x], ["y", y], ["w", w]]) s[k] = off < 0.5 ? want : s[k] + (want - s[k]) * soft;
          if (off < 0.5 || !ms) s.go = false; else busy = true;
        }
        const n = p.nodes, edge = side === "l" ? s.x + s.w : s.x, bend = edge + (side === "l" ? 18 : -18), up = y > H * 0.6;
        put(n.pin, "transform", `translate(${(at[0] - 14).toFixed(1)}px,${(at[1] - 14).toFixed(1)}px)`);
        put(n.card, "width", s.w + "px");
        put(n.card, "left", s.x + "px");
        n.card.classList.toggle("up", up);
        put(n.card, "top", up ? "auto" : s.y + "px");
        put(n.card, "bottom", up ? H - s.y - 52 + "px" : "auto");
        if (loose) put(n.card, "--reach", Math.max(0, Math.abs(mid - edge) - 0.2 * eye.size * meter).toFixed(0) + "px");
        put(n.line, "d", `M${edge} ${s.y + 26}H${bend}L${at[0].toFixed(1)} ${at[1].toFixed(1)}`);
      }
    }
    return busy;
  }
  // With the real camera the points simply move along. Without it they stay hidden during the move (350 ms).
  function movePoints() {
    if (pose.cam) return drawPoints();
    $("#points").classList.add("moving"); $("#ring").classList.add("moving");
    clearTimeout(moving);
    moving = setTimeout(() => { if (state) drawPoints(); $("#points").classList.remove("moving"); $("#ring").classList.remove("moving"); }, 380);
  }

  // ---- Detail card next to the window: all colors and what the item replaces --------------------
  let tipTimer = 0;
  function hideTip() { clearTimeout(tipTimer); $("#detail").hidden = true; }
  function showTip(node, card) {
    const box = $("#detail"), colors = card.variants, sex = heroSex();
    if (!node.isConnected || !state || !state.hero) return;
    const kind = typeof card.cat === "number" ? card.group || "Single item" : (PEOPLE[card.place] || {}).one || "Selection";
    box.replaceChildren(...(card.photo ? [photoNode(card.photo)] : []), el("p", "eyebrow", kind), el("h3", "", card.name));
    if (colors.length) {
      const list = el("ul");
      for (const c of colors.slice(0, 8)) { const li = el("li"); if (c.dots.length) li.append(dot(c.dots)); li.append(el("span", "", c.label)); list.append(li); }
      box.append(list);
      if (colors.length > 8) box.append(el("p", "dim", T("and %s more colors", colors.length - 8)));
    } else if (card.place === "face" && card.skin) box.append(el("p", "dim", INFO.face));
    else if (card.note) box.append(el("p", "dim", card.note));
    const off = card.cat === undefined || card.cat === TATTOOS ? [] : wornModels([...modelsOf(sex).keys()].filter((k) => replaces(card.place, placeOf(k)))).filter((m) => m.name !== card.name);
    box.append(el("p", "replaces", card.on() ? "You're wearing this" : off.length ? T("Replaces: %s", off.map((m) => m.name).join(", ")) : "Click to try on"));
    box.hidden = false;
    const Z = parseFloat(getComputedStyle(box).zoom) || 1, at = node.getBoundingClientRect(), H = innerHeight / Z;
    box.style.right = (innerWidth - $("#panel").getBoundingClientRect().left) / Z + 12 + "px";
    box.style.top = Math.max(12, Math.min(at.top / Z, H - box.offsetHeight - 12)) + "px";
  }
  function tipFor(node, card) {
    node.addEventListener("pointerenter", () => { clearTimeout(tipTimer); tipTimer = setTimeout(() => showTip(node, card), $("#detail").hidden ? 280 : 60); });
    node.addEventListener("pointerleave", () => { clearTimeout(tipTimer); tipTimer = setTimeout(hideTip, 80); });
    node.addEventListener("click", hideTip);
  }

  // ---- Body -------------------------------------------------------------------------------------
  const fill = (i) => i.style.setProperty("--p", ((i.value - i.min) / (i.max - i.min)) * 100 + "%");
  function slider(name, label) {
    const size = name === "size", row = el("label", "slider"), v = el("span"), i = el("input");
    Object.assign(i, { type: "range", min: size ? 0.942 : -shapeMost, max: size ? 1.15 : shapeMost, step: size ? 0.002 : 0.02 });
    i.dataset.shape = name;
    i.paint = () => {
      v.textContent = size ? Math.round(i.value * 100) + " %" : (i.value > 0 ? "+" : "") + Math.round((i.value / shapeMost) * 100);
      fill(i);
    };
    let timer = 0;
    i.oninput = () => { i.paint(); clearTimeout(timer); timer = setTimeout(() => send("shape", { name, value: Number(i.value) }), 60); };
    row.append(el("span", "", label), i, v);
    return row;
  }
  function bodyTab(fresh) {
    const box = $("#content");
    if (fresh) {
      const bad = el("p", "warning", "Body shape is not supported by this game version.");
      bad.id = "shape-bad";
      const other = el("p", "warning", "This is still your previous character. Apply the new one first to see its body.");
      other.id = "shape-other";
      const quick = el("div", "row");
      builds.forEach((name, i) => {
        const b = button("chip", name, () => { b.blur(); send("build", { index: i + 1 }); });
        b.dataset.build = i;
        quick.append(b);
      });
      box.append(bad, other, el("div", "group", "Build"), quick, slider("size", "Height"), el("div", "group", "Fine-tune"));
      box.lastChild.style.marginTop = "18px";
      const areas = new Map();
      for (const [name, label, part] of shapeRows) {
        if (!areas.has(part)) { const d = el("details"), s = el("summary", "", part); d.dataset.part = part; s.append(icon("go")); d.append(s); areas.set(part, d); box.append(d); }
        areas.get(part).append(slider(name, label));
      }
      const reset = button("secondary", "Reset body shape", () => { reset.blur(); send("shape_reset"); });
      reset.id = "shape-reset";
      box.append(reset);
    }
    $("#shape-bad").hidden = !!state.shape.ok;
    $("#shape-other").hidden = !state.other_body;
    $$("[data-build], #shape-reset").forEach((b) => { b.disabled = !state.shape.ok; });
    for (const i of $$("[data-shape]")) {
      i.disabled = !state.shape.ok;
      if (document.activeElement !== i) i.value = state.shape.values[i.dataset.shape] ?? (i.dataset.shape === "size" ? 1 : 0);
      i.paint();
    }
  }

  // ---- Language: automatic or the player's own choice -------------------------------------------
  const LANGUAGES = [["en", "English"], ["de", "Deutsch"], ["fr", "Français"], ["it", "Italiano"], ["es", "Español"], ["es-MX", "Español (México)"], ["pt-BR", "Português (Brasil)"], ["pl", "Polski"], ["ru", "Русский"], ["ko", "한국어"], ["ja", "日本語"], ["zh-CN", "简体中文"], ["zh-TW", "繁體中文"]];
  let langAuto = "en", langChoice = "";
  function pickLanguage(code) {
    if (code === langChoice) return;
    langChoice = code;
    send("language", { code: code || "auto" });
    receive({ action: "lang", lang: code || langAuto });
  }

  // ---- Bar at the bottom: random, light, looks --------------------------------------------------
  let pop = "";
  const popKey = (name) => `[data-pop=${name}]`;
  function openPop(name) { pop = pop === name ? "" : name; drawPop(true); }
  $$("[data-pop]").forEach((b) => { b.onclick = () => openPop(b.dataset.pop); });
  function drawPop(first) {
    const box = $("#pop");
    $$("[data-pop]").forEach((b) => b.setAttribute("aria-expanded", String(b.dataset.pop === pop)));
    box.hidden = !pop;
    if (!pop) { box.dataset.sig = ""; return; }
    const sig = pop === "looks" ? JSON.stringify([state.slots, !!state.busy, state.ready, state.tab === "body", state.can_store]) : pop + light + (state.tab === "body") + lang + langChoice;
    if (!first && box.dataset.sig === sig) return;
    box.dataset.sig = sig;
    box.textContent = "";
    const grid = el("div", "options"), head = (word) => box.append(el("p", "eyebrow", "Tool"), el("h2", "title", word));
    if (pop === "random") {
      for (const [area, name] of [["face", "Face"], ["outfit", "Outfit"]]) { const b = button("secondary", name, () => send("random", { area }), "random" + area); b.disabled = state.tab === "body"; grid.append(b); }
      head("Random"); box.append(grid);
    } else if (pop === "light") {
      lights.forEach((name, i) => grid.append(pressed(button("secondary", name, () => { light = i; send("light", { index: i + 1 }); drawPop(); }, "light" + i), i === light)));
      head("Light"); box.append(grid);
    } else if (pop === "language") {
      for (const [code, name] of [["", "Automatic"], ...LANGUAGES]) grid.append(pressed(button("secondary", name, () => pickLanguage(code), "lang" + code), code === langChoice));
      head("Language"); box.append(grid);
    } else lookList(box);
  }
  function lookList(box) {
    box.append(el("p", "eyebrow", "Saved"), el("h2", "title", "Your looks"));
    if (!state.can_store) return box.append(el("p", "dim", "Saving is not available on this server."));
    state.slots.forEach((s, n) => {
      const slot = n + 1, row = el("div", "look"), title = s ? s.name || LABEL.get(s.model) || "Look " + slot : "Empty";
      const store = () => send("slot_save", { slot, name: LABEL.get(state.model) || "Look " + slot });
      row.append(el("b", s ? "" : "empty", title));
      if (s) {
        const load = button("secondary", "Wear", () => send("slot_load", { slot }), "load" + slot);
        const save = button("icon", undefined, () => ask("Overwrite look?", "The look saved in this slot will be lost.", "Overwrite", store), "save" + slot);
        const del = button("icon", undefined, () => ask("Delete look?", "This cannot be undone.", "Delete", () => send("slot_delete", { slot })), "del" + slot);
        save.append(icon("again")); save.title = T("Overwrite with current look"); save.setAttribute("aria-label", save.title);
        del.append(icon("x")); del.title = T("Delete"); del.setAttribute("aria-label", T("Delete look"));
        load.disabled = !!state.busy || state.tab === "body"; save.disabled = !state.ready || !!state.busy;
        row.append(load, save, del);
      } else { const save = button("secondary", "Save", store, "save" + slot); save.disabled = !state.ready || !!state.busy; row.append(save); }
      box.append(row);
    });
    box.append(button("secondary", "Original character", () => ask("Original character?", "Your saved character on this server will be removed. Your looks stay.", "Restore", () => send("original")), "original"));
  }

  // ---- State ------------------------------------------------------------------------------------
  let drawn = "", bareSent = false;
  function drawHead() {
    const tab = state.tab, open = openSub(tab), name = T(TABS.find((t) => t[0] === tab)[1]), mark = open && state.hero && !storySearch ? open.id : tab === "clothes" ? "tops" : tab === "extras" ? "eyes" : tab;
    const was = $("#title").textContent;
    $("#context").textContent = open ? name : T("Character");
    $("#info").textContent = storySearch ? T("Searches everything under %s.", name) : T(INFO[open ? open.id : tab] || (open ? "This character only has its own variants." : ""));
    $("#title").textContent = open ? (storySearch ? T("Search") : open.name) : T({ model: "Choose character", body: "Body shape" }[tab] || name);
    if ($("#symbol").dataset.icon !== mark) { $("#symbol").dataset.icon = mark; $("#symbol").replaceChildren(icon(mark)); }
    if (was !== $("#title").textContent) replay($("#heading"), "switch");
  }
  function draw() {
    const tab = state.tab, lists = listTab(tab), hero = lists && !!state.hero, open = openSub(tab);
    const area = open ? open.id : "", bare = hero && area === "tattoos";
    if (bare !== bareSent) { bareSent = bare; send("bare", { on: bare }); }        // Tattoos only show on bare skin
    const kind = [tab, lists ? state.hero || state.model : "", area].join("|"), fresh = drawn !== kind;
    const key = document.activeElement && document.activeElement.dataset.key;
    if (fresh) {
      replay($("#content"), "fresh");
      for (const id of ["#fixed", "#chips", "#content", "#palette"]) { $(id).textContent = ""; $(id).dataset.sig = ""; }
      storySearch = ""; storyLimit = 150; shown = null; wish = null;
      $("#content").scrollTop = 0;
    }
    drawn = kind;
    drawNav();
    drawHead();
    hideTip();
    if (tab === "model") modelTab(fresh);
    else if (tab === "body") bodyTab(fresh);
    else if (hero) heroTab(tab, fresh);
    else if (lists) otherTab(tab);
    if (key && !document.activeElement.dataset.key) {
      const b = $$("[data-key]").find((n) => n.dataset.key === key);
      if (b) b.focus({ preventScroll: true });
    }

    const locked = applying() || tab === "body";
    $("#undo").disabled = locked || !state.undo;
    $("#redo").disabled = locked || !state.redo;
    $("#loading").classList.toggle("on", !!state.busy || !!state.gather);
    $("#hint").textContent = state.gather ? T("Loading the selection once (%s of %s)", state.gather.have, state.gather.all) : T("Drag to rotate  ·  Mouse wheel to zoom") + (area && hero ? "  ·  " + T("↑ ↓ to try one by one") : "");
    if (applySoon && !state.busy && state.ready) { applySoon = false; send("apply"); }
    $("#done").textContent = T(applying() || applySoon ? "Applying …" : "Done");
    $("#done").disabled = applying();
    if (!$("#points").classList.contains("moving")) drawPoints();
    drawPop();
    if (window.CE_PAD) window.CE_PAD.drawn(fresh);
  }
  function show(data) {
    clearTimeout(closing);
    pointer.style.display = "none";
    langAuto = data.lang_auto || data.lang || "en"; langChoice = data.lang_choice || "";
    shapeRows = Array.isArray(data.shape_rows) ? data.shape_rows : [];
    shapeMost = data.shape_most || 1.5;
    builds = Array.isArray(data.builds) ? data.builds : [];
    lights = Array.isArray(data.lights) ? data.lights : [];
    $(popKey("light")).hidden = !lights.length;
    Object.assign(cam, { angle: 0, zoom: 1, view: "full" });
    if (data.camera && data.camera.views) camera = data.camera;
    pose = { cam: null, bones: null, heading: 0 };
    sub = {}; half = "outfit"; kindOf = {}; groupOf = {}; scrolls = {}; focus = {}; drawn = ""; bareSent = false; all = false; search = ""; limit = 120; light = (data.light || 1) - 1; applySoon = false;
    pop = ""; $("#pop").hidden = true; $("#points").dataset.sig = ""; $("#points").dataset.who = "";
    $("#stage").classList.remove("out");
    $("#stage").hidden = false;
  }
  function hide() {
    if (askDone) endAsk(false);
    $("#stage").classList.add("out");
    pointer.style.display = "none";
    closing = setTimeout(() => { $("#stage").hidden = true; }, 220);
  }
  const requestClose = () => {
    if (state && state.undo) ask("Close without saving?", "Your changes will be lost.", "Close", () => send("close"));
    else send("close");
  };
  $("#close").onclick = requestClose;
  $("#infos").onclick = () => { pointsOn = !pointsOn; drawPoints(); };
  $("#nav").addEventListener("animationend", (e) => { if (e.target.id === "nav" && state) placePoints(); });
  $("#done").onclick = () => { if (!state || applying()) return; applySoon = true; draw(); };
  $("#undo").onclick = () => send("undo");
  $("#redo").onclick = () => send("redo");
  $("#content").addEventListener("scroll", () => { hideTip(); if (shown) scrolls[shown.place] = $("#content").scrollTop; }, { passive: true });
  window.addEventListener("resize", () => { if (state) { placePoints(); glide(); } if (shown && !$("#stage").hidden) colorBar(); });

  // ---- Light on the glass -----------------------------------------------------------------------
  // The modules get brighter where the pointer is; cards tilt slightly towards it
  let lit = 0, spotAt = null, tilted = null;
  const flat = () => { if (tilted) { tilted.classList.remove("tilts"); tilted = null; } };
  function shine() {
    lit = 0;
    if ($("#stage").hidden) return;
    const [x, y, over] = spotAt;
    for (const n of $$(".glass")) {
      const r = n.getBoundingClientRect();
      if (!r.width) continue;
      const z = r.width / n.offsetWidth || 1;
      n.style.setProperty("--mx", (x - r.left) / z + "px");
      n.style.setProperty("--my", (y - r.top) / z + "px");
    }
    const card = over && over.closest && over.closest(".card,.tone,.tile");
    if (card !== tilted) flat();
    if (!card || calm.matches) return;
    const r = card.getBoundingClientRect(), px = (x - r.left) / r.width, py = (y - r.top) / r.height, k = r.width > 260 ? 2 : 7;
    tilted = card;
    card.classList.add("tilts");
    card.style.setProperty("--rx", ((0.5 - py) * k).toFixed(2) + "deg");
    card.style.setProperty("--ry", ((px - 0.5) * k).toFixed(2) + "deg");
    card.style.setProperty("--cx", (px * 100).toFixed(1) + "%");
    card.style.setProperty("--cy", (py * 100).toFixed(1) + "%");
  }
  $("#stage").addEventListener("pointermove", (e) => { spotAt = [e.clientX, e.clientY, e.target]; if (!lit) lit = requestAnimationFrame(shine); }, { passive: true });
  // Ripple when clicking
  $("#stage").addEventListener("pointerdown", (e) => {
    const b = e.target.closest("button:not(:disabled)");
    if (!b || calm.matches || b.matches(".pin,.color,.tag")) return;
    const r = b.getBoundingClientRect(), z = r.width / b.offsetWidth || 1, clip = el("span", "ripple"), dot = el("i");
    dot.style.left = (e.clientX - r.left) / z + "px";
    dot.style.top = (e.clientY - r.top) / z + "px";
    clip.append(dot);
    b.append(clip);
    setTimeout(() => clip.remove(), 600);
  });
  $("#chips").addEventListener("click", (e) => { if (e.target.closest(".chip")) replay($("#content"), "fresh"); });

  // ---- Camera -----------------------------------------------------------------------------------
  let camTimer = 0;
  const sendCam = () => { if (!camTimer) camTimer = setTimeout(() => { camTimer = 0; send("camera", cam); }, 60); };
  function setView(view) { const same = cam.view === view; cam.view = view; sendCam(); if (same) placePoints(); else movePoints(); }
  const drag = $("#drag");
  let last = null;
  drag.onpointerdown = (e) => { last = e.clientX; drag.setPointerCapture(e.pointerId); if (pop) { pop = ""; drawPop(); } };
  drag.onpointermove = (e) => { if (last === null) return; cam.angle = (((cam.angle + (e.clientX - last) * 0.35) % 360) + 360) % 360; last = e.clientX; sendCam(); placePoints(); };
  drag.onpointerup = drag.onpointercancel = () => { last = null; };
  drag.ondblclick = () => { cam.angle = 0; cam.zoom = 1; sendCam(); placePoints(); };
  drag.onwheel = (e) => { cam.zoom = Math.min(1.8, Math.max(0.6, cam.zoom * (e.deltaY > 0 ? 1.08 : 0.92))); sendCam(); placePoints(); };

  // ---- Input ------------------------------------------------------------------------------------
  // Esc and back: first the small window, then the search, then the editor
  function stepOut() {
    if (!$("#veil").hidden) return endAsk(false);
    if (pop) { pop = ""; return drawPop(); }
    if (state && storySearch) { const i = $(".search"); i.value = ""; i.oninput(); return i.blur(); }
    requestClose();
  }
  document.addEventListener("keydown", (e) => {
    if ($("#stage").hidden) return;
    const asking = !$("#veil").hidden, typing = document.activeElement.type === "text", sliding = document.activeElement.type === "range";
    if (e.key === "Escape") { e.preventDefault(); stepOut(); }
    if (e.key === "Tab" && asking) {
      e.preventDefault();
      (document.activeElement === $("#ask-no") ? $("#ask-yes") : $("#ask-no")).focus();
    }
    if (asking) return;
    if ((e.key === "ArrowDown" || e.key === "ArrowUp") && shown && !sliding) { e.preventDefault(); stepBy(e.key === "ArrowDown" ? 1 : -1); }
    if (e.ctrlKey && e.key.toLowerCase() === "z" && !typing) {
      e.preventDefault();
      (e.shiftKey ? $("#redo") : $("#undo")).click();
    }
  });

  // ---- Changing the language --------------------------------------------------------------------
  // Remember the fixed texts of the page once in English: [node, attribute or null, text]
  const fixed = [];
  for (const walk = document.createTreeWalker($("#stage"), NodeFilter.SHOW_TEXT); walk.nextNode();) if (walk.currentNode.data.trim()) fixed.push([walk.currentNode, null, walk.currentNode.data.trim()]);
  for (const name of ["title", "aria-label"]) for (const n of $$(`#stage [${name}]`)) fixed.push([n, name, n.getAttribute(name)]);
  const script = (src) => new Promise((done) => { const s = document.createElement("script"); s.src = src; s.onload = s.onerror = done; document.head.append(s); });
  async function speak(want) {
    const packs = () => window.CE_LANGS || {}, need = [];
    if (want !== "en" && !packs()[want]) need.push(script(`lang_${want}.js`));
    if (want !== "en" && want !== "de" && !window.CE_LANG_INDEX) need.push(script("lang_index.js"));
    await Promise.race([Promise.all(need), new Promise((r) => setTimeout(r, 5000))]);
    const pack = packs()[want];
    lang = pack ? want : "en";
    texts = pack ? pack.ui : {};
    const list = (s) => s.split("\n"), index = ((pack && pack.index) || window.CE_LANG_INDEX || "").split(" ");
    partNames = pack && index.length === STORY.items.split("\n").length ? { index, names: list(pack.names), colors: list(pack.colors) } : null;
    document.documentElement.lang = lang;
    for (const [n, name, text] of fixed) if (name) n.setAttribute(name, T(text)); else n.data = T(text);
    storyItems = null;
    for (const key of Object.keys(modelCache)) delete modelCache[key];
    $("#nav").textContent = "";
    for (const id of ["#areas", "#palette", "#pop", "#points"]) $(id).dataset.sig = "";
    drawn = "";
  }
  // While a language is loading, all messages wait in their order
  let waiting = null;
  async function receive(data) {
    if (waiting) return waiting.push(data);
    if ((data.action === "open" || data.action === "lang") && (data.lang || "en") !== lang) {
      waiting = [data];
      try { await speak(data.lang || "en"); } catch (e) { console.error(e); }
      const all = waiting;
      waiting = null;
      return all.forEach((d) => handle(d));
    }
    handle(data);
  }
  window.addEventListener("message", ({ data }) => { if (data) receive(data); });
  // For the controller (pad.js)
  let spinLeft = 0, spinning = 0;
  window.CE_APP = {
    cam, state: () => state, T, stepOut,
    zoomBy: (f) => { cam.zoom = Math.min(1.8, Math.max(0.6, cam.zoom * f)); sendCam(); placePoints(); },
    zoom: (d) => window.CE_APP.zoomBy(d > 0 ? 1.08 : 0.92),
    // Turn a bit; further presses extend the same movement
    spin: (d) => {
      spinLeft += d * 20;
      if (!spinning) spinning = requestAnimationFrame(function go() {
        const part = Math.abs(spinLeft) < 0.3 ? spinLeft : spinLeft * 0.2;
        spinLeft -= part; window.CE_APP.turn(cam.angle + part);
        spinning = spinLeft ? requestAnimationFrame(go) : 0;
      });
    },
    // To the next area, across the main sections
    area: (d) => {
      if (!state || applying()) return;
      const all = TABS.flatMap(([tab]) => { const list = areasNow(tab); return list.length ? list.map((a) => [tab, a]) : [[tab]]; }), open = openSub(state.tab);
      const [tab, a] = all[(all.findIndex(([t, b]) => t === state.tab && (!b || b.id === open.id)) + d + all.length) % all.length];
      if (tab !== state.tab) { if (a) sub[tab] = a.id; goTab(tab); } else openArea(tab, a);
    },
    turn: (angle) => { cam.angle = ((angle % 360) + 360) % 360; sendCam(); placePoints(); },
  };
  // Lua knows only one empty table, so every empty list arrives as {}. As [] both work: looping and reading fields.
  function listed(v) {
    if (!v || typeof v !== "object") return v;
    const keys = Object.keys(v);
    if (!keys.length) return [];
    for (const k of keys) v[k] = listed(v[k]);
    return v;
  }
  function handle(data) {
    data = listed(data);
    if (data.action === "open") show(data);
    else if (data.action === "lang") { if (state) draw(); }
    else if (data.action === "pose") takePose(data);
    else if (data.action === "close") hide();
    else if (data.action === "toast") toast(data.kind, data.text);
    else if (data.action === "story") {
      storyMissing[data.sex] = new Set(String(data.missing || "").split(" "));
      if (state) draw();
    } else if (data.action === "people") {
      crowd[data.sex] = Array.isArray(data.list) ? data.list : [];
      if (state) draw();
    } else if (data.action === "state") {
      // While the character is being read again, the state briefly comes without items. Then the marks stay as they were.
      if (state && !data.ready && data.hero && data.hero === state.hero) Object.assign(data, { worn: state.worn, who: state.who, rows: state.rows });
      state = data; draw();
    }
  }
})();

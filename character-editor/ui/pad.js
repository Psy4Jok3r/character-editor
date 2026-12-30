// Controller. FasterMP sends the page {type:"sixm-controller", action}: up/down/left/right, accept (A), back (B),
// secondary (X), tertiary (Y), page_up (LB), page_down (RB). That is enough to use everything. The right stick (pointer)
// and LT/RT (turn the character) only come through the browser's gamepad interface; where there is none, everything works
// with the marker, and "Rotate" in the bar turns the character.
(() => {
  "use strict";
  const $ = (s) => document.querySelector(s), $$ = (s) => [...document.querySelectorAll(s)];
  const PREVIEW = /^(localhost|127\.0\.0\.1)$/.test(location.hostname);      // without the game the buttons come from there too
  const COLUMN = ["#heading", "#areas", "#fixed", "#chips", "#content", "#palette", "footer"], ZONES = ["#veil", "#nav", "#pop", "#toolbar", ...COLUMN];
  const LINEAR = ["#chips", "#palette", "#areas", "#toolbar", "#veil"];       // here left and right go one by one, also across rows
  const STEP = { up: [0, -1], down: [0, 1], left: [-1, 0], right: [1, 0] };
  const app = () => window.CE_APP;
  let on = false, at = null, home = null, asked = null, turning = false, stick = false, cursor = false, sony = false, bound = false, seen = "";

  const usable = (n) => !!n && n.isConnected && !n.disabled && n.getClientRects().length > 0 && (!n.checkVisibility || n.checkVisibility());
  const zoneOf = (n) => (n && ZONES.find((z) => n.closest(z))) || "";
  const items = (zone) => $$(["button", "input", "summary"].map((t) => `${zone} ${t}`).join()).filter(usable);
  const chosen = (list) => list.find((n) => n.getAttribute("aria-current") || n.getAttribute("aria-pressed") === "true");
  const inView = (n) => { const r = n.getBoundingClientRect(), b = $("#content").getBoundingClientRect(); return r.bottom > b.top + 8 && r.top < b.bottom - 8; };

  function put(n) {
    if (!n) return;
    for (const old of $$(".pad-here")) if (old !== n) old.classList.remove("pad-here");
    n.classList.add("pad-here");                    // own marker: :focus only counts while the page has the focus
    if (n.closest("#veil") && at && !at.closest("#veil")) asked = at;               // where to return after the question
    at = n;
    if (n.closest("#fixed,#chips,#content")) home = n;
    n.focus({ preventScroll: true });
    if (n.closest("#content")) n.scrollIntoView({ block: "nearest" });
    hints();
  }
  // Where to start in a zone: the chosen one, otherwise the first
  function start() {
    const list = items("#content"), fest = items("#fixed");
    put(chosen(list) || (list.length ? list.find((n) => n.matches(".card,.tile,.tone,.chip")) || list[0] : chosen(fest) || fest[0] || items("#areas")[0] || $("#done")));
    if (at && at.closest("#content")) at.scrollIntoView({ block: "center" });
  }
  const back2list = () => (usable(home) ? put(home) : start());

  // ---- Moving -----------------------------------------------------------------------------------
  function near(list, from, dir) {
    const a = from.getBoundingClientRect(), [dx, dy] = STEP[dir];
    let best = null, score = Infinity;
    for (const n of list) {
      if (n === from) continue;
      const b = n.getBoundingClientRect(), wide = dy && (a.width > b.width * 1.5 || b.width > a.width * 1.5);
      const ax = wide ? a.left : (a.left + a.right) / 2, bx = wide ? b.left : (b.left + b.right) / 2;       // wide row: continue on the left
      let s;
      if (dy) {
        const gap = dy > 0 ? b.top - a.bottom : a.top - b.bottom;
        if (gap < -6) continue;
        s = Math.round(gap / 14) * 10000 + Math.abs(bx - ax);               // first the next row, then the column
      } else {
        if (Math.min(a.bottom, b.bottom) - Math.max(a.top, b.top) < Math.min(a.height, b.height) * 0.3) continue;
        s = (bx - ax) * dx;
        if (s <= 2) continue;
      }
      if (s < score) { score = s; best = n; }
    }
    return best;
  }
  function enter(zone, dir) {
    let list = items(zone);
    if (!list.length) return false;
    const pick = chosen(list);
    if (zone === "#content") {
      const seenNow = list.filter(inView);
      if (seenNow.length) list = seenNow;
      if (pick && list.includes(pick)) return put(pick), true;
    } else if (pick) return put(pick), true;
    const a = at.getBoundingClientRect(), ax = (a.left + a.right) / 2, rect = (n) => n.getBoundingClientRect();
    const edge = dir === "up" ? Math.max(...list.map((n) => rect(n).bottom)) : Math.min(...list.map((n) => rect(n).top));
    const row = list.filter((n) => Math.abs((dir === "up" ? rect(n).bottom : rect(n).top) - edge) < 14);
    row.sort((m, n) => Math.abs((rect(m).left + rect(m).right) / 2 - ax) - Math.abs((rect(n).left + rect(n).right) / 2 - ax));
    put(row[0]);
    return true;
  }
  function move(dir) {
    if (turning) return app()[dir === "left" || dir === "right" ? "spin" : "zoom"](dir === "right" || dir === "down" ? 1 : -1);
    if (!usable(at)) return start();
    const zone = zoneOf(at), list = items(zone), side = dir === "left" || dir === "right";
    if (side && at.type === "range") {
      const d = (at.max - at.min) / 30 * STEP[dir][0];
      at.value = Number(at.value) + d;
      return at.dispatchEvent(new Event("input", { bubbles: true }));
    }
    const next = side && LINEAR.includes(zone) ? list[list.indexOf(at) + STEP[dir][0]] : near(list, at, dir);
    if (next) return put(next);
    if (zone === "#veil") return;
    if (zone === "#pop") return void (dir === "down" && enter("#toolbar", dir));
    if (zone === "#nav") return void (dir === "right" ? back2list() : dir === "down" && enter("#toolbar", dir));
    if (zone === "#toolbar") return void (dir === "right" ? put($("#done")) : dir === "left" ? enter("#nav", dir) : dir === "up" && ($("#pop").hidden || !enter("#pop", dir)) && back2list());
    if (dir === "left") return void enter(zone === "footer" ? "#toolbar" : "#nav", dir);
    if (side) return;
    for (let i = COLUMN.indexOf(zone) + STEP[dir][1]; COLUMN[i]; i += STEP[dir][1]) if (enter(COLUMN[i], dir)) return;
  }

  // ---- Pointer on the right stick ---------------------------------------------------------------
  const spot = { x: innerWidth / 2, y: innerHeight / 2 };
  const under = () => { const n = document.elementFromPoint(spot.x, spot.y), b = n && n.closest("button,input,summary"); return b && usable(b) ? b : null; };
  function pointing(want) {
    if (cursor === want) return;
    cursor = want;
    document.body.classList.toggle("pad-cursor", want);
    if (want && usable(at)) { const r = at.getBoundingClientRect(); spot.x = r.left + r.width / 2; spot.y = Math.min(innerHeight - 20, Math.max(20, r.top + r.height / 2)); }
  }
  function point(x, y, dt) {
    if (turning) spinMode(false);
    if (!on) { on = true; document.body.classList.add("has-pad"); hints(); }
    pointing(true);
    const speed = innerHeight * (under() ? 0.75 : 1.25) * dt, list = $("#content"), b = list.getBoundingClientRect(), len = Math.hypot(x, y);      // slower over buttons
    let dy = y * len * speed;
    // At the edge the list scrolls until its end; only then the pointer moves on
    if (spot.x > b.left && spot.x < b.right && spot.y > b.top && spot.y < b.bottom && (y > 0 ? spot.y > b.bottom - 50 : spot.y < b.top + 50)) {
      const was = list.scrollTop;
      list.scrollTop += dy;
      if (list.scrollTop !== was) dy = 0;
    }
    spot.x = Math.min(innerWidth - 4, Math.max(2, spot.x + x * len * speed));
    spot.y = Math.min(innerHeight - 4, Math.max(2, spot.y + dy));
    (document.elementFromPoint(spot.x, spot.y) || document.body).dispatchEvent(new PointerEvent("pointermove", { bubbles: true, clientX: spot.x, clientY: spot.y }));
  }
  function tap() {
    const n = under();
    if (!n) return;
    at = n;
    if (n.closest("#fixed,#chips,#content")) home = n;
    if (n.type === "range") {
      const r = n.getBoundingClientRect();
      n.value = Number(n.min) + (n.max - n.min) * Math.min(1, Math.max(0, (spot.x - r.left) / r.width));
      n.dispatchEvent(new Event("input", { bubbles: true }));
    } else if (n.type === "text") { if (window.SixMPad) window.SixMPad.openKeyboard(n); else n.focus(); } else n.click();
  }

  // ---- Buttons ----------------------------------------------------------------------------------
  function accept() {
    if (!usable(at)) return start();
    if (at.type === "text") return window.SixMPad ? window.SixMPad.openKeyboard(at) : at.focus();
    if (at.type === "range") return;
    const node = at, pop = node.matches("[data-pop]");
    node.click();
    if (node.id === "spin") return;
    if (pop && !$("#pop").hidden) return void enter("#pop", "down");
    setTimeout(keep, 0);
  }
  function back() {
    if (turning) return spinMode(false);
    const stuck = $("#toasts .sticky:not(.out) .icon");
    if (stuck) return stuck.click();                 // Error messages stay until they are closed
    const zone = zoneOf(at), pop = !$("#pop").hidden, name = pop && $("[data-pop][aria-expanded=true]");
    if (zone !== "#veil" && !pop && ["#nav", "#toolbar", "#palette", "footer", "#heading"].includes(zone)) return back2list();
    app().stepOut();
    if (name && zone !== "#veil") put(name); else setTimeout(keep, 0);
  }
  function spinMode(want) { if (want && !$("#pop").hidden) app().stepOut(); turning = want; $("#spin").setAttribute("aria-pressed", String(want)); hints(); }
  const act = {
    accept, back,
    secondary() { if (zoneOf(at) === "#palette") back2list(); else enter("#palette", "down"); },
    tertiary() { if (["#toolbar", "#pop"].includes(zoneOf(at))) { if (!$("#pop").hidden) app().stepOut(); back2list(); } else put(usable($("[data-pop=random]")) ? $("[data-pop=random]") : items("#toolbar")[0]); },
    page_up() { at = home = null; app().area(-1); }, page_down() { at = home = null; app().area(1); },
  };
  function press(action) {
    if (!app() || !app().state() || $("#stage").hidden || $("#stage").classList.contains("out")) return;
    const veil = !$("#veil").hidden;
    if (!on) {                                       // the first press only shows where you are
      on = true;
      document.body.classList.add("has-pad");
      if (!usable(at) || veil) { if (veil) put($("#ask-no")); else start(); if (STEP[action] || action === "accept") return; } else put(at);
    }
    if (cursor) {
      if (action === "accept") return tap();
      if (action === "back") return $("#toasts .sticky:not(.out) .icon") ? $("#toasts .sticky:not(.out) .icon").click() : app().stepOut();
      const n = under();                             // any other button: continue with the marker where the pointer was
      pointing(false);
      if (n) at = n;
      if (STEP[action] && !veil) return usable(at) ? put(at) : start();
    }
    if (veil && zoneOf(at) !== "#veil") put($("#ask-no"));
    if (STEP[action]) return move(action);
    if (veil && action !== "accept" && action !== "back") return;
    if (turning && action !== "back") { spinMode(false); if (action === "accept") return; }
    if (act[action]) act[action]();
  }
  function off() {
    if (!on) return;
    pointing(false);
    on = turning = false;
    document.body.classList.remove("has-pad");
    $("#spin").setAttribute("aria-pressed", "false");
  }
  $("#spin").onclick = () => spinMode(!turning);

  // ---- After every drawing: keep the place ------------------------------------------------------
  function keep(fresh) {
    if (!bound && window.SixMPad) { bound = true; window.SixMPad.bind($("#stage"), { handle: (action) => { press(action); return true; } }); }
    if (!frame) { held = null; frame = requestAnimationFrame(poll); }
    if (!on) { if (fresh === true) at = home = null; return; }
    if (cursor) return hints();
    if (!$("#veil").hidden) { if (zoneOf(at) !== "#veil") put($("#ask-no")); return; }
    if (fresh === true) { home = null; return start(); }
    if (!usable(at)) {
      const key = at && at.dataset.key, same = key && items("#stage").find((n) => n.dataset.key === key);
      if (same) put(same); else if (usable(asked)) put(asked); else back2list();
      asked = null;
    } else if (document.activeElement !== at || !at.classList.contains("pad-here")) put(at);
    hints();
  }

  // ---- Button hints at the top ------------------------------------------------------------------
  function hints() {
    const X = sony ? { a: "✕", b: "○", x: "□", y: "△", l: "L1", r: "R1" } : { a: "A", b: "B", x: "X", y: "Y", l: "LB", r: "RB" };
    const rows = turning ? [["◄ ►", "Rotate"], ["▲ ▼", "Zoom"], [X.b, "Done", "b"]]
      : [[X.a, "Select", "a"], [X.b, "Back", "b"], ...(items("#palette").length ? [[X.x, "Colors", "x"]] : []), [X.y, "Tools", "y"], [X.l, ""], [X.r, "Switch section"], ...(stick ? [["R", "Pointer"], [sony ? "L2" : "LT", ""], [sony ? "R2" : "RT", "Rotate"]] : [])];
    const sig = JSON.stringify([rows, app().T("Select")]);
    if (sig === seen) return;
    seen = sig;
    $("#keys").replaceChildren(...rows.map(([sign, text, cls]) => {
      const row = document.createElement("span"), key = document.createElement("kbd");
      key.textContent = sign; key.className = (cls || "") + (sony ? " sony" : "");
      row.append(key, text && app().T(text));
      if (!text) row.className = "paired";
      return row;
    }));
  }

  // ---- Where the input comes from ---------------------------------------------------------------
  window.addEventListener("message", ({ data }) => { if (data && data.type === "sixm-controller" && !bound) press(data.action); });
  let far = 0;
  window.addEventListener("pointermove", (e) => { if (!on || !e.isTrusted) return; far += Math.abs(e.movementX) + Math.abs(e.movementY); if (far > 12) { far = 0; off(); } }, true);
  for (const type of ["pointerdown", "keydown", "wheel"]) window.addEventListener(type, (e) => { if (e.isTrusted) off(); }, { capture: true, passive: true });

  const BUTTONS = { 0: "accept", 1: "back", 2: "secondary", 3: "tertiary", 4: "page_up", 5: "page_down", 12: "up", 13: "down", 14: "left", 15: "right" };
  let frame = 0, before = 0, held = null, again = {};
  function poll(now) {
    frame = 0;
    if ($("#stage").hidden) return;
    frame = requestAnimationFrame(poll);
    let pad = null;
    try { pad = [...navigator.getGamepads()].find((p) => p && p.connected && p.mapping === "standard"); } catch (e) { return; }
    const dt = Math.min(50, now - before) / 1000;
    before = now;
    if (!pad) return;
    const [lx, ly, rx, ry] = pad.axes, dead = (v) => (Math.abs(v) < 0.2 ? 0 : (v - Math.sign(v) * 0.2) / 0.8);
    sony = /054c|dualse|dualshock|playstation/i.test(pad.id);
    const x = dead(rx), y = dead(ry);
    const pull = (i) => { const v = pad.buttons[i] ? pad.buttons[i].value : 0; return v > 0.08 ? v : 0; }, spin = pull(7) - pull(6);
    if ((x || y || spin) && !$("#stage").classList.contains("out")) {
      if (!stick) { stick = true; if (on) hints(); }
      if (x || y) point(x, y, dt);
      if (spin && $("#veil").hidden) app().turn(app().cam.angle + spin * 180 * dt);
    }
    if (!PREVIEW) return;
    const down = {};
    for (const [i, name] of Object.entries(BUTTONS)) if (pad.buttons[i] && pad.buttons[i].pressed) down[name] = true;
    if (Math.hypot(lx, ly) > 0.6) down[Math.abs(lx) > Math.abs(ly) ? (lx > 0 ? "right" : "left") : ly > 0 ? "down" : "up"] = true;
    if (held) for (const name of Object.keys(down)) {
      if (!held[name]) { again[name] = now + 380; press(name); }
      else if (STEP[name] && now > again[name]) { again[name] = now + 110; press(name); }
    }
    held = down;
  }
  window.CE_PAD = { drawn: keep, press, put, at: () => at };
})();

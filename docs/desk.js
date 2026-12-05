/* Cursor Blip — desktop mock controller. Deterministic: all motion comes from tick(dt). */
(function () {
  var NS = "http://www.w3.org/2000/svg";
  var WINS = [
    { id: "safari", name: "Safari", x: 40, y: 78, w: 440, h: 270, kind: "web", caret: [166, 51], click: [260, 200] },
    { id: "slack", name: "Slack", x: 530, y: 62, w: 430, h: 262, kind: "chat", caret: [124, 226], click: [740, 150] },
    { id: "term", name: "Terminal", x: 66, y: 374, w: 390, h: 250, kind: "term", caret: [92, 142], click: [250, 520] },
    { id: "mail", name: "Mail", x: 520, y: 356, w: 430, h: 270, kind: "mail", caret: [34, 222], click: [740, 470] },
    { id: "notes", name: "Notes", x: 300, y: 168, w: 410, h: 320, kind: "notes", caret: null, click: [500, 400] }
  ];
  function bars(list) {
    return list.map(function (b) {
      return '<i class="bar ' + (b[4] || "") + '" style="left:' + b[0] + "px;top:" + b[1] + "px;width:" + b[2] + "px;height:" + (b[3] || 8) + 'px"></i>';
    }).join("");
  }
  function body(w) {
    var tb = '<div class="tb"><i></i><i></i><i></i><em>' + w.name + "</em></div>";
    if (w.kind === "web")
      return tb + '<div class="pill" style="left:70px;top:40px;width:310px">isovision.ai/</div><div class="dhero"></div>' +
        bars([[16, 176, 300], [16, 194, 360], [16, 212, 250], [16, 230, 330]]);
    if (w.kind === "chat")
      return tb + bars([[14, 50, 60, 8, "d"], [14, 72, 70], [14, 90, 54], [14, 108, 66], [14, 126, 48]]) +
        '<div class="bub" style="left:104px;top:46px;width:230px"></div><div class="bub me" style="left:170px;top:92px;width:240px"></div>' +
        '<div class="bub" style="left:104px;top:138px;width:190px"></div>' +
        '<div class="comp" style="left:104px;top:196px;width:312px;height:46px"></div>' + bars([[124, 215, 70, 8, "g"]]);
    if (w.kind === "term")
      return '<div class="tb"><i></i><i></i><i></i><em>zsh — 80×24</em></div>' +
        '<div class="ln dim" style="top:46px">~/code/app  main</div><div class="ln" style="top:66px">$ npm run build</div>' +
        '<div class="ln dim" style="top:86px">compiled 214 modules in 3.2s</div><div class="ln dim" style="top:106px">✓ no type errors</div>' +
        '<div class="ln" style="top:134px">$ </div>';
    if (w.kind === "mail")
      return tb + bars([[18, 50, 90, 8, "d"], [18, 68, 300], [18, 94, 100, 8, "d"], [18, 112, 340], [18, 138, 80, 8, "d"], [18, 156, 280]]) +
        '<div class="comp" style="left:18px;top:188px;width:394px;height:62px"></div>' + bars([[34, 214, 120, 8, "b"]]);
    return tb + '<div class="notes-body"><span class="h">Pilot kickoff</span><span class="typed"></span><span class="mk"></span></div>';
  }
  function svg(tag, attrs) {
    var e = document.createElementNS(NS, tag);
    for (var k in attrs) e.setAttribute(k, attrs[k]);
    return e;
  }
  function mount(frame, opts) {
    opts = opts || {};
    var desk = document.createElement("div");
    desk.className = "desk" + (opts.live ? " live" : "");
    var mb = '<div class="menubar"><b id="appname">Notes</b><span>File</span><span>Edit</span><span>View</span><span>Window</span><i class="mdot"></i></div>';
    desk.innerHTML = mb;
    var wins = WINS.map(function (w, i) {
      var el = document.createElement("div");
      el.className = "win " + (w.kind === "term" ? "term" : "");
      el.style.cssText = "left:" + w.x + "px;top:" + w.y + "px;width:" + w.w + "px;height:" + w.h + "px;z-index:" + (10 + i);
      el.innerHTML = body(w);
      el.dataset.i = i;
      desk.appendChild(el);
      return el;
    });
    var ol = svg("svg", { class: "ol", viewBox: "0 0 1000 680" });
    ol.innerHTML = '<defs><filter id="glw" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="5"/></filter></defs>';
    var glow = svg("rect", { rx: 20, fill: "none", stroke: "#22d98a", "stroke-width": 8, opacity: 0.55, filter: "url(#glw)" });
    var base = svg("rect", { rx: 18, fill: "none", stroke: "#22d98a", "stroke-width": 3 });
    var tail = svg("rect", { rx: 18, fill: "none", stroke: "#22d98a", "stroke-width": 5, pathLength: 100, "stroke-dasharray": "34 66", "stroke-linecap": "round", opacity: 0.55 });
    var head = svg("rect", { rx: 18, fill: "none", stroke: "#ffffff", "stroke-width": 5, pathLength: 100, "stroke-dasharray": "9 91", "stroke-linecap": "round" });
    [glow, base, tail, head].forEach(function (r) { ol.appendChild(r); });
    desk.appendChild(ol);
    var tag = document.createElement("div");
    tag.className = "tag";
    tag.innerHTML = '<i class="dot"></i>Typing <span>→</span> <b id="tagapp">Notes</b>';
    desk.appendChild(tag);
    var caretEl = document.createElement("div");
    caretEl.className = "caret";
    desk.appendChild(caretEl);
    var ptr = document.createElement("div");
    ptr.className = "ptr";
    ptr.innerHTML = '<div class="halo"></div><div class="ring"></div>' +
      '<div class="mic"><svg viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="1.8" stroke-linecap="round"><rect x="9" y="3" width="6" height="11" rx="3" fill="#fff"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21M8.5 21h7"/></svg></div>' +
      '<svg class="arrow" viewBox="0 0 22 30"><path d="M2 2v22l5.6-5.2 3.7 8.2 3.6-1.6-3.7-8.1H19z" fill="#111" stroke="#fff" stroke-width="2" stroke-linejoin="round"/></svg>';
    desk.appendChild(ptr);
    frame.appendChild(desk);
    var halo = ptr.querySelector(".halo"), ring = ptr.querySelector(".ring"), mic = ptr.querySelector(".mic"), arrow = ptr.querySelector(".arrow");
    var typedEl = desk.querySelector(".typed"), mk = desk.querySelector(".mk");
    var mdot = desk.querySelector(".mdot");

    var S = {
      active: 4, rect: { x: 300, y: 168, w: 410, h: 320 }, p: { x: 640, y: 560 }, tp: { x: 640, y: 560 },
      dict: false, micAmt: 0, show: 1, boost: 0, time: 0, scale: 1
    };
    function setScale() {
      var s = frame.clientWidth / 1000;
      S.scale = s;
      desk.style.transform = "scale(" + s + ")";
    }
    setScale();
    if (window.ResizeObserver) new ResizeObserver(setScale).observe(frame);

    function target() { var w = WINS[S.active]; return { x: w.x - 10, y: w.y - 10, w: w.w + 20, h: w.h + 20 }; }
    function ease(cur, tgt, dt, rate) { return cur + (tgt - cur) * (1 - Math.exp(-dt * rate)); }
    function caretPos() {
      var w = WINS[S.active];
      if (w.kind === "notes") {
        var f = desk.getBoundingClientRect(), m = mk.getBoundingClientRect();
        return { x: (m.left - f.left) / S.scale, y: (m.top - f.top) / S.scale + 11 };
      }
      return { x: w.x + w.caret[0], y: w.y + w.caret[1] };
    }
    var api = {
      state: S, desk: desk, wins: WINS,
      activate: function (i) {
        S.active = i;
        wins.forEach(function (el, k) { el.style.zIndex = k === i ? 50 : 10 + k; });
        desk.querySelector("#appname").textContent = WINS[i].name;
        desk.querySelector("#tagapp").textContent = WINS[i].name;
      },
      pointTo: function (x, y) { S.tp.x = x; S.tp.y = y; },
      snapPointer: function (x, y) { S.tp.x = S.p.x = x; S.tp.y = S.p.y = y; },
      click: function () { S.boost = 1; },
      dictating: function (b) { S.dict = !!b; },
      show: function (v) { S.show = v; },
      typed: function (s) { typedEl.textContent = s; },
      toLocal: function (clientX, clientY) {
        var r = desk.getBoundingClientRect();
        return { x: (clientX - r.left) / S.scale, y: (clientY - r.top) / S.scale };
      },
      winAt: function (x, y) {
        for (var z = 50; z >= 10; z--) {
          for (var k = 0; k < WINS.length; k++) {
            if (+wins[k].style.zIndex !== z) continue;
            var w = WINS[k];
            if (x >= w.x && x <= w.x + w.w && y >= w.y && y <= w.y + w.h) return k;
          }
        }
        return -1;
      },
      tick: function (dt) {
        S.time += dt;
        var t = target();
        var rate = 9;
        S.rect.x = ease(S.rect.x, t.x, dt, rate); S.rect.y = ease(S.rect.y, t.y, dt, rate);
        S.rect.w = ease(S.rect.w, t.w, dt, rate); S.rect.h = ease(S.rect.h, t.h, dt, rate);
        S.p.x = ease(S.p.x, S.tp.x, dt, 7); S.p.y = ease(S.p.y, S.tp.y, dt, 7);
        S.micAmt = ease(S.micAmt, S.dict ? 1 : 0, dt, 10);
        S.boost = Math.max(0, S.boost - dt / 0.4);
        var r = S.rect;
        [glow, base, tail, head].forEach(function (e) {
          e.setAttribute("x", r.x); e.setAttribute("y", r.y); e.setAttribute("width", r.w); e.setAttribute("height", r.h);
          e.style.opacity = "";
        });
        var off = -((S.time * 14) % 100);
        tail.setAttribute("stroke-dashoffset", off + 6); head.setAttribute("stroke-dashoffset", off);
        ol.style.opacity = S.show; tag.style.opacity = S.show; caretEl.style.opacity = S.show;
        tag.style.left = (r.x + 6) + "px"; tag.style.top = Math.max(34, r.y - 34) + "px";
        tag.classList.toggle("rec", S.dict);
        mdot.classList.toggle("on", S.dict);
        var c = caretPos();
        caretEl.style.left = c.x + "px"; caretEl.style.top = c.y + "px";
        ptr.style.transform = "translate(" + S.p.x + "px," + S.p.y + "px)";
        halo.style.opacity = S.show;
        ring.style.opacity = S.show;
        ring.style.borderWidth = (2.2 + 3.4 * S.boost) + "px";
        var m = S.micAmt;
        mic.style.opacity = m;
        mic.style.transform = "translate(" + (34 + 6) + "px," + (-36) + "px) scale(" + (0.7 + 0.3 * m) + ")";
        arrow.style.opacity = 1;
      }
    };
    api.activate(4);
    return api;
  }
  window.Desk = { mount: mount, WINS: WINS };
})();

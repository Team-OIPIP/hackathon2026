// 地図UI（等時線オーバーレイ＋カテゴリ別軽量マーカー＋暮らしやすさスコア）
// Rails API（GET /api/regions / GET /api/reach）から取得した
// 到達可能な停留所・施設を Leaflet + 地理院タイル上に描画する。

const HOURS = [7, 9, 12, 15, 18, 19, 20, 21, 22];
const PRESETS = {
  "松江駅": [35.4641, 133.0636],
  "県民会館前": [35.4725, 133.0508],
  "松江しんじ湖温泉駅": [35.4636, 133.0409],
  "ＪＲ出雲市駅": [35.3608, 132.7565],
};
const CATEGORIES = {
  medical: "医療", supermarket: "スーパー", commercial: "商業施設",
  convenience: "コンビニ", tourism: "観光・公園", entertainment: "娯楽", food: "飲食・カフェ",
};
const CATEGORY_COLORS = {
  medical: "#dc2626", supermarket: "#16a34a", commercial: "#9333ea",
  convenience: "#2563eb", tourism: "#d97706", entertainment: "#db2777", food: "#ea580c",
};

// 到達時間のカラーバンド（外側＝時間がかかる → 内側＝すぐ着く）
const ISOCHRONE_BANDS = [
  { maxRatio: 1.00, color: "#a7f3d0", stroke: "#10b981" },
  { maxRatio: 0.83, color: "#6ee7b7", stroke: "#059669" },
  { maxRatio: 0.67, color: "#34d399", stroke: "#047857" },
  { maxRatio: 0.50, color: "#38bdf8", stroke: "#0284c7" },
  { maxRatio: 0.33, color: "#0284c7", stroke: "#0369a1" },
  { maxRatio: 0.17, color: "#1d4ed8", stroke: "#1e3a8a" },
];

const WALK_SPEED_M_PER_MIN = 80.0;
const DETOUR_FACTOR = 1.3;
const EFFECTIVE_WALK_M_PER_MIN = WALK_SPEED_M_PER_MIN / DETOUR_FACTOR;

const state = {
  hub: "松江駅", mode: "transit", hour: 12, categories: new Set(),
  region: "matsue", travel: 30, stay: 60, lat: null, lng: null,
  weights: { medical: 3, supermarket: 3, commercial: 2, convenience: 1, tourism: 1, entertainment: 1, food: 1 },
};
let map = null, isoOverlay = null, stopLayer = null, pinLayer = null, originMarker = null, legendControl = null, lastResult = null;

// 重なりムラのない等時線（到達時間バンド）Canvas オーバーレイ
const IsochroneLayer = L.Layer.extend({
  initialize() {
    this._data = null;
  },
  onAdd(m) {
    this._map = m;
    this._canvas = L.DomUtil.create("canvas", "leaflet-layer");
    this._canvas.style.pointerEvents = "none";
    this._canvas.style.opacity = "0.48";
    m.getPanes().overlayPane.appendChild(this._canvas);
    m.on("moveend zoomend resize", this._redraw, this);
    this._redraw();
  },
  onRemove(m) {
    m.off("moveend zoomend resize", this._redraw, this);
    L.DomUtil.remove(this._canvas);
    this._canvas = null;
  },
  setData(data) {
    this._data = data;
    this._redraw();
  },
  _redraw() {
    if (!this._map || !this._canvas) return;
    const size = this._map.getSize();
    const topLeft = this._map.containerPointToLayerPoint([0, 0]);
    L.DomUtil.setPosition(this._canvas, topLeft);
    this._canvas.width = size.x;
    this._canvas.height = size.y;

    const ctx = this._canvas.getContext("2d");
    ctx.clearRect(0, 0, size.x, size.y);
    if (!this._data) return;

    const { origin, stops, travelMin, mode } = this._data;
    const latRad = (origin.lat * Math.PI) / 180;
    const metersPerPixel = (40075016.686 * Math.cos(latRad)) / Math.pow(2, this._map.getZoom() + 8);

    // 外側の時間帯から内側の時間帯へ不透明で上書きすることで重なりムラをゼロにする
    ISOCHRONE_BANDS.forEach((band) => {
      const limitMin = travelMin * band.maxRatio;
      ctx.fillStyle = band.color;

      // 起点からの直接徒歩圏
      const originRadiusPx = (limitMin * EFFECTIVE_WALK_M_PER_MIN) / metersPerPixel;
      if (originRadiusPx > 1) {
        const pt = this._map.latLngToContainerPoint([origin.lat, origin.lng]);
        ctx.beginPath();
        ctx.arc(pt.x, pt.y, originRadiusPx, 0, Math.PI * 2);
        ctx.fill();
      }

      // 公共交通モード時は各到達停留所からの残り徒歩圏を重ねる
      if (mode === "transit") {
        stops.forEach((stop) => {
          const remainingMin = limitMin - stop.outbound_minutes;
          if (remainingMin <= 0) return;
          const cappedMin = Math.min(remainingMin, 10);
          const radiusM = Math.min(stop.walk_radius_m || 400, cappedMin * EFFECTIVE_WALK_M_PER_MIN);
          const radiusPx = radiusM / metersPerPixel;
          if (radiusPx <= 1) return;

          const pt = this._map.latLngToContainerPoint([stop.lat, stop.lng]);
          ctx.beginPath();
          ctx.arc(pt.x, pt.y, radiusPx, 0, Math.PI * 2);
          ctx.fill();
        });
      }
    });
  },
});

function readQuery() {
  const q = new URLSearchParams(location.search);
  if (q.get("hub") && PRESETS[q.get("hub")]) state.hub = q.get("hub");
  if (["walk", "transit"].includes(q.get("mode"))) state.mode = q.get("mode");
  if (HOURS.includes(Number(q.get("hour")))) state.hour = Number(q.get("hour"));
  (q.get("cat") || "").split(",").filter((c) => CATEGORIES[c]).forEach((c) => state.categories.add(c));
  if (q.get("region")) state.region = q.get("region");
  if (q.get("travel")) state.travel = Number(q.get("travel"));
  if (q.get("stay")) state.stay = Number(q.get("stay"));
  if (q.get("lat") && q.get("lng")) { state.lat = Number(q.get("lat")); state.lng = Number(q.get("lng")); }
}

function writeQuery() {
  const q = new URLSearchParams({
    hub: state.hub, mode: state.mode, hour: state.hour,
    region: state.region, travel: state.travel, stay: state.stay,
  });
  if (state.categories.size) q.set("cat", [...state.categories].join(","));
  if (state.lat !== null) { q.set("lat", state.lat); q.set("lng", state.lng); }
  history.replaceState(null, "", `${location.pathname}?${q}`);
}

function originLatLng() {
  if (state.lat !== null) return [state.lat, state.lng];
  return PRESETS[state.hub];
}

function syncButtonStates() {
  document.querySelectorAll("[data-map-hub]").forEach((b) =>
    b.classList.toggle("active", state.lat === null && b.dataset.mapHub === state.hub));
  document.querySelectorAll("[data-map-mode]").forEach((b) =>
    b.classList.toggle("active", b.dataset.mapMode === state.mode));
  document.querySelectorAll("[data-map-cat]").forEach((b) =>
    b.classList.toggle("active", state.categories.has(b.dataset.mapCat)));
}

function updateLegend() {
  const el = document.querySelector("[data-map-legend]");
  if (!el) return;
  const rows = [...ISOCHRONE_BANDS].reverse().map((band, idx, arr) => {
    const prev = idx === 0 ? 0 : Math.round(state.travel * arr[idx - 1].maxRatio);
    const curr = Math.round(state.travel * band.maxRatio);
    return `<div class="map-legend-row"><span class="map-legend-swatch" style="background:${band.color}"></span><span>${prev}〜${curr}分</span></div>`;
  }).join("");
  el.innerHTML = `<strong>往復可能エリア（片道）</strong>${rows}`;
}

async function loadRegions() {
  const sel = document.querySelector("[data-map-region]");
  if (!sel) return;
  try {
    const res = await fetch("/api/regions");
    const json = await res.json();
    sel.innerHTML = json.regions.map((r) => `<option value="${r.code}">${r.name}</option>`).join("");
    sel.value = state.region;
  } catch { /* 取得失敗時は初期表示のまま */ }
}

async function render() {
  writeQuery();
  syncButtonStates();
  updateLegend();
  const [lat, lng] = originLatLng();
  map.closePopup();
  if (originMarker) originMarker.remove();
  originMarker = L.circleMarker([lat, lng], {
    radius: 8, color: "#b91c1c", weight: 3, fillColor: "#f97316", fillOpacity: 0.9,
  }).bindTooltip(state.lat !== null ? "指定地点" : state.hub, { permanent: false }).addTo(map);
  document.querySelector("[data-map-hour-wrap]").style.display = state.mode === "transit" ? "" : "none";

  const q = new URLSearchParams({
    region: state.region, lat, lng,
    departure_time: `${state.hour}:00`,
    max_travel_minutes: state.travel, stay_minutes: state.stay, mode: state.mode,
  });
  const countsEl = document.querySelector("[data-map-counts]");
  countsEl.innerHTML = "<p>検索中...</p>";
  try {
    const res = await fetch(`/api/reach?${q}`);
    if (!res.ok) throw new Error(`API error: ${res.status}`);
    lastResult = await res.json();
  } catch (e) {
    countsEl.innerHTML = `<p style="color:red">検索APIの取得に失敗しました（${e.message}）</p>`;
    return;
  }
  drawResult();
}

function drawResult() {
  const json = lastResult;
  if (!json) return;
  stopLayer.clearLayers();
  pinLayer.clearLayers();

  // 等時線（到達時間バンド）オーバーレイを描画
  isoOverlay.setData({
    origin: json.origin,
    stops: json.reachable_stops || [],
    travelMin: state.travel,
    mode: state.mode,
  });

  // 到達可能な停留所は地図を邪魔しない小さなドットで表示（クリックで詳細）
  if (state.mode === "transit") {
    (json.reachable_stops || []).forEach((stop) => {
      L.circleMarker([stop.lat, stop.lng], {
        radius: 3, color: "#0f172a", weight: 1, fillColor: "#ffffff", fillOpacity: 0.9,
      })
        .bindPopup(`<strong>${stop.name}</strong><br>片道 約${stop.outbound_minutes}分 / 最終帰り便: ${stop.latest_return_time === "walk" ? "徒歩帰宅可" : stop.latest_return_time}`)
        .addTo(stopLayer);
    });
  }

  // 施設マーカーはカテゴリが選択されたときだけ軽量ドットで表示（初期表示のピン過密を防止）
  const filteredPois = state.categories.size
    ? (json.pois || []).filter((poi) => state.categories.has(poi.category))
    : [];
  filteredPois.forEach((poi) => {
    const color = CATEGORY_COLORS[poi.category] || "#334155";
    L.circleMarker([poi.lat, poi.lng], {
      radius: 6, color: "#ffffff", weight: 1.5, fillColor: color, fillOpacity: 0.92,
    })
      .bindPopup(`<strong>${poi.name}</strong><br>${CATEGORIES[poi.category] || poi.category}${poi.nearest_stop_name ? `（最寄り: ${poi.nearest_stop_name}）` : ""}`)
      .addTo(pinLayer);
  });

  // カテゴリ別件数サマリー＆暮らしやすさスコア
  const summary = json.poi_summary || {};
  const total = Object.values(summary).reduce((a, b) => a + b, 0);
  const countsEl = document.querySelector("[data-map-counts]");
  const score = Object.entries(summary).reduce((a, [k, v]) => a + v * (state.weights[k] ?? 1), 0);
  countsEl.innerHTML = total === 0
    ? "<p>到達可能な施設がありません（データ取り込み後に表示されます）</p>"
    : `<p style="margin:8px 0 4px;"><strong>合計 ${total}件</strong>（往復＋${state.stay}分滞在可 / 停留所 ${(json.reachable_stops || []).length}か所）</p>` +
      `<p style="margin:0 0 6px;"><strong>暮らしやすさスコア: ${score}</strong></p><ul style="margin:0; padding-left:18px; font-size:0.86rem;">` +
      Object.entries(summary).map(([k, v]) => `<li>${CATEGORIES[k] || k}: ${v}件</li>`).join("") + "</ul>";

  // 施設一覧（カテゴリ選択時のみ表示・最大50件）
  const listEl = document.querySelector("[data-map-list]");
  if (listEl) {
    if (!state.categories.size) {
      listEl.innerHTML = `<p class="map-hint">上の施設カテゴリを選ぶと、該当施設が地図と一覧に表示されます。</p>`;
    } else {
      listEl.innerHTML = `<h3>選択カテゴリの施設（${filteredPois.length}件中 上位50件）</h3><ul style="margin:0; padding-left:18px; font-size:0.84rem;">` +
        filteredPois.slice(0, 50).map((poi) => `<li>${poi.name}（${CATEGORIES[poi.category] || poi.category}）</li>`).join("") + "</ul>";
    }
  }
}

function bindForm() {
  document.querySelectorAll("[data-map-hub]").forEach((b) =>
    b.addEventListener("click", () => {
      state.hub = b.dataset.mapHub;
      state.lat = null; state.lng = null;
      map.setView(PRESETS[state.hub], 13);
      render();
    }));
  document.querySelectorAll("[data-map-mode]").forEach((b) =>
    b.addEventListener("click", () => { state.mode = b.dataset.mapMode; render(); }));
  const slider = document.querySelector("[data-map-hour]");
  slider.value = HOURS.indexOf(state.hour);
  document.querySelector("[data-map-hour-label]").textContent = `${state.hour}時出発`;
  slider.addEventListener("input", () => {
    state.hour = HOURS[Number(slider.value)];
    document.querySelector("[data-map-hour-label]").textContent = `${state.hour}時出発`;
    render();
  });
  const regionSel = document.querySelector("[data-map-region]");
  regionSel.addEventListener("change", () => { state.region = regionSel.value; render(); });
  const travelInput = document.querySelector("[data-map-travel]");
  travelInput.value = state.travel;
  travelInput.addEventListener("change", () => { state.travel = Number(travelInput.value); render(); });
  const stayInput = document.querySelector("[data-map-stay]");
  stayInput.value = state.stay;
  stayInput.addEventListener("change", () => { state.stay = Number(stayInput.value); render(); });
  document.querySelectorAll("[data-map-cat]").forEach((b) =>
    b.addEventListener("click", () => {
      const c = b.dataset.mapCat;
      state.categories.has(c) ? state.categories.delete(c) : state.categories.add(c);
      syncButtonStates();
      writeQuery();
      drawResult();
    }));

  // カテゴリ重み付け（Issue #9）
  document.querySelectorAll("[data-map-weight]").forEach((input) => {
    const cat = input.dataset.mapWeight;
    input.value = state.weights[cat] ?? 1;
    input.addEventListener("input", () => { state.weights[cat] = Number(input.value); drawResult(); });
  });
  const PRESET_WEIGHTS = {
    shopping: { medical: 2, supermarket: 3, commercial: 3, convenience: 3, tourism: 0, entertainment: 1, food: 2 },
    tourism: { medical: 1, supermarket: 1, commercial: 2, convenience: 2, tourism: 3, entertainment: 2, food: 3 },
    school: { medical: 2, supermarket: 2, commercial: 1, convenience: 3, tourism: 1, entertainment: 2, food: 1 },
  };
  document.querySelectorAll("[data-map-preset]").forEach((b) =>
    b.addEventListener("click", () => {
      Object.assign(state.weights, PRESET_WEIGHTS[b.dataset.mapPreset]);
      document.querySelectorAll("[data-map-weight]").forEach((input) => { input.value = state.weights[input.dataset.mapWeight] ?? 1; });
      drawResult();
    }));
}

async function init() {
  readQuery();
  const [lat, lng] = originLatLng();
  map = L.map("map").setView([lat, lng], 13);
  L.tileLayer("https://cyberjapandata.gsi.go.jp/xyz/pale/{z}/{x}/{y}.png", {
    attribution: "背景地図: 地理院タイル（国土地理院） / 施設データ: © OpenStreetMap contributors (ODbL) / 時刻表: 松江市交通局・一畑バス GTFS-JP",
    maxZoom: 18,
  }).addTo(map);
  isoOverlay = new IsochroneLayer().addTo(map);
  stopLayer = L.layerGroup().addTo(map);
  pinLayer = L.layerGroup().addTo(map);

  legendControl = L.control({ position: "bottomleft" });
  legendControl.onAdd = () => {
    const div = L.DomUtil.create("div", "map-legend");
    div.setAttribute("data-map-legend", "");
    return div;
  };
  legendControl.addTo(map);

  bindForm();
  map.on("click", (e) => {
    state.lat = e.latlng.lat.toFixed(6);
    state.lng = e.latlng.lng.toFixed(6);
    render();
  });
  await loadRegions();
  render();
}

if (document.readyState === "loading") {
  document.addEventListener("DOMContentLoaded", init);
} else {
  init();
}
document.addEventListener("turbo:load", () => { if (!map) init(); });

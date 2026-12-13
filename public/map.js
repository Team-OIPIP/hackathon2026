// 地図UI（Issue #8 / #9 重み付けカスタマイズ）
// Rails API（GET /api/regions / GET /api/reach）から取得した
// 到達可能な停留所・施設を Leaflet + 地理院タイル上に描画する。
// 検索条件は URL クエリと同期し、共有リンクとして使える。

const HOURS = [7, 9, 12, 15, 18, 19, 20, 21, 22];
// 起点プリセット（駅・主要バス停の座標）
const PRESETS = {
  "松江駅": [35.4641, 133.0636],
  "県民会館前": [35.4725, 133.0508],
  "松江しんじ湖温泉駅": [35.4636, 133.0409],
  "ＪＲ出雲市駅": [35.3608, 132.7565],
};
const CATEGORIES = {
  hospital: "医療", supermarket: "スーパー", convenience: "コンビニ",
  cafe: "カフェ", restaurant: "飲食", tourism: "観光", park: "公園", public: "公共施設",
};

const state = {
  hub: "松江駅", mode: "transit", hour: 12, categories: new Set(),
  region: "matsue", travel: 30, stay: 60, lat: null, lng: null,
  weights: { hospital: 3, supermarket: 3, convenience: 1, cafe: 1, restaurant: 1, tourism: 1, park: 1, public: 1 },
};
let map = null, stopLayer = null, pinLayer = null, originMarker = null, lastResult = null;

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

// 地域一覧を API から取得してセレクトボックスに反映する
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

// 到達範囲を API から取得して描画する
async function render() {
  writeQuery();
  const [lat, lng] = originLatLng();
  map.closePopup();
  if (originMarker) originMarker.remove();
  originMarker = L.circleMarker([lat, lng], { radius: 10, color: "#e65100", weight: 3, fillOpacity: 0.2 })
    .bindTooltip(state.lat !== null ? "指定地点" : state.hub).addTo(map);
  document.querySelector("[data-map-hour-wrap]").style.display = state.mode === "transit" ? "" : "none";

  const q = new URLSearchParams({
    region: state.region, lat, lng,
    departure_time: `${state.hour}:00`,
    max_travel_minutes: state.travel, stay_minutes: state.stay, mode: state.mode,
  });
  const countsEl = document.querySelector("[data-map-counts]");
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

// API レスポンス（reachable_stops / poi_summary / pois）を描画する
function drawResult() {
  const json = lastResult;
  if (!json) return;
  stopLayer.clearLayers();
  pinLayer.clearLayers();

  // 到達可能な停留所を徒歩圏の円で表示
  json.reachable_stops.forEach((stop) => {
    L.circle([stop.lat, stop.lng], { radius: stop.walk_radius_m || 400, color: "#0e7c86", weight: 1, fillOpacity: 0.25 })
      .bindPopup(`${stop.name}（${stop.outbound_minutes}分 / 最終 ${stop.latest_return_time || "-"}）`)
      .addTo(stopLayer);
  });

  // 施設マーカー（カテゴリ絞り込み適用）
  const pois = json.pois.filter((poi) => !state.categories.size || state.categories.has(poi.category));
  pois.forEach((poi) => {
    L.marker([poi.lat, poi.lng])
      .bindPopup(`${poi.name}（${CATEGORIES[poi.category] || poi.category}）`)
      .addTo(pinLayer);
  });

  // カテゴリ別件数サマリー
  const summary = json.poi_summary || {};
  const total = Object.values(summary).reduce((a, b) => a + b, 0);
  const countsEl = document.querySelector("[data-map-counts]");
  const score = Object.entries(summary).reduce((a, [k, v]) => a + v * (state.weights[k] ?? 1), 0);
  countsEl.innerHTML = total === 0
    ? "<p>到達可能な施設がありません（データ取り込み後に表示されます）</p>"
    : `<p><strong>合計 ${total}件</strong>（往復＋${state.stay}分滞在できる施設数）</p><p><strong>暮らしやすさスコア: ${score}</strong>（カテゴリ重み付け）</p><ul>` +
      Object.entries(summary).map(([k, v]) => `<li>${CATEGORIES[k] || k}: ${v}件</li>`).join("") + "</ul>";

  // 施設一覧（最大50件）
  const listEl = document.querySelector("[data-map-list]");
  if (listEl) {
    listEl.innerHTML = "<h3>施設一覧</h3><ul>" +
      pois.slice(0, 50).map((poi) => `<li>${poi.name}（${CATEGORIES[poi.category] || poi.category}）</li>`).join("") + "</ul>";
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
  stayInput.addEventListener("change", () => { state.stay = Number(travelInput.value); render(); });
  document.querySelectorAll("[data-map-cat]").forEach((b) =>
    b.addEventListener("click", () => {
      const c = b.dataset.mapCat;
      state.categories.has(c) ? state.categories.delete(c) : state.categories.add(c);
      b.classList.toggle("active", state.categories.has(c));
      writeQuery();
      drawResult();
    }));
  // カテゴリ重み付け（Issue #9）: スライダー変更でスコアを再計算
  document.querySelectorAll("[data-map-weight]").forEach((input) => {
    const cat = input.dataset.mapWeight;
    input.value = state.weights[cat] ?? 1;
    input.addEventListener("input", () => { state.weights[cat] = Number(input.value); drawResult(); });
  });
  // 重みプリセット（買い物重視 / 観光重視 / 通学重視）
  const PRESET_WEIGHTS = {
    shopping: { hospital: 2, supermarket: 3, convenience: 3, cafe: 1, restaurant: 2, tourism: 0, park: 1, public: 1 },
    tourism: { hospital: 1, supermarket: 1, convenience: 2, cafe: 3, restaurant: 3, tourism: 3, park: 2, public: 1 },
    school: { hospital: 2, supermarket: 2, convenience: 3, cafe: 2, restaurant: 1, tourism: 0, park: 1, public: 3 },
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
    attribution: "地理院タイル（国土地理院） / 施設データ © OpenStreetMap contributors",
    maxZoom: 18,
  }).addTo(map);
  stopLayer = L.layerGroup().addTo(map);
  pinLayer = L.layerGroup().addTo(map);
  bindForm();
  // 地図クリックで起点を指定する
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

// === Inline Crisp Icons ===
const ICONS = {
  plus: `<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"><path d="M12 5v14M5 12h14"/></svg>`,
  back: `<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m15 18-6-6 6-6"/></svg>`,
  arrowRight: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12h14M13 5l7 7-7 7"/></svg>`,
  pin: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 10c0 6-8 12-8 12s-8-6-8-12a8 8 0 0 1 16 0Z"/><circle cx="12" cy="10" r="3"/></svg>`,
  calendar: `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="3"/><path d="M16 2v4M8 2v4M3 10h18"/></svg>`,
  users: `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75"/></svg>`,
  sparkle: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3l1.9 5.8L20 11l-6.1 2.2L12 19l-1.9-5.8L4 11l6.1-2.2L12 3z"/></svg>`,
  note: `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><path d="M14 2v6h6M8 13h8M8 17h5"/></svg>`,
  clock: `<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/></svg>`,
  wallet: `<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 7H4a2 2 0 0 0-2 2v9a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V9a2 2 0 0 0-2-2Z"/><path d="M16 14h.01M6 7V5a2 2 0 0 1 2-2h9"/></svg>`,
  sliders: `<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round"><path d="M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M2 14h4M10 8h4M18 16h4"/></svg>`,
  share: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M4 12v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8"/><path d="m16 6-4-4-4 4M12 2v13"/></svg>`,
  refresh: `<svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 0 0-9-9 9.75 9.75 0 0 0-6.74 2.74L3 8"/><path d="M3 3v5h5"/><path d="M3 12a9 9 0 0 0 9 9 9.75 9.75 0 0 0 6.74-2.74L21 16"/><path d="M16 16h5v5"/></svg>`,
  trash: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M3 6h18M8 6V4h8v2M19 6l-1 14H6L5 6"/></svg>`,
  plane: `<svg width="42" height="42" viewBox="0 0 120 120" fill="none" stroke="#FFFFFF" stroke-width="4.4" stroke-linecap="round" stroke-linejoin="round"><path d="M 70 39 C 74 31, 84 30, 90 37 C 92 38.5, 94 39.5, 96 40 C 92 41, 88.5 43, 86.5 47 C 81.5 61, 72 74, 54 81 C 42 85, 32 85, 23 83"/><path d="M 26 21 C 36 31, 52 35, 64 41 C 74 47, 74 60, 64 64 C 48 67, 31 51, 26 21 Z"/><path d="M 62 50 C 57 61, 52 73, 46.5 82 C 43 88, 39 92, 35 95"/></svg>`,
  birdSm: `<svg width="17" height="17" viewBox="0 0 120 120" fill="none" stroke="currentColor" stroke-width="6.8" stroke-linecap="round" stroke-linejoin="round"><path d="M 70 39 C 74 31, 84 30, 90 37 C 92 38.5, 94 39.5, 96 40 C 92 41, 88.5 43, 86.5 47 C 81.5 61, 72 74, 54 81 C 42 85, 32 85, 23 83"/><path d="M 26 21 C 36 31, 52 35, 64 41 C 74 47, 74 60, 64 64 C 48 67, 31 51, 26 21 Z"/><path d="M 62 50 C 57 61, 52 73, 46.5 82 C 43 88, 39 92, 35 95"/></svg>`,
  check: `<svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M20 6 9 17l-5-5"/></svg>`,
  close: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><path d="M18 6 6 18M6 6l12 12"/></svg>`,
  walk: `<svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="13" cy="4" r="2"/><path d="m7 21 3-6 2 2v4M10 15l2-5 4 2 2 4"/></svg>`,
  up: `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m18 15-6-6-6 6"/></svg>`,
  down: `<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m6 9 6 6 6-6"/></svg>`,
  mic: `<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="2" width="6" height="12" rx="3"/><path d="M5 10a7 7 0 0 0 14 0M12 19v3"/></svg>`,
  micLg: `<svg width="30" height="30" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="2" width="6" height="12" rx="3"/><path d="M5 10a7 7 0 0 0 14 0M12 19v3"/></svg>`,
  keyboard: `<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="2" y="5" width="20" height="14" rx="3"/><path d="M6 9h.01M10 9h.01M14 9h.01M18 9h.01M8 15h8"/></svg>`,
  send: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m22 2-7 20-4-9-9-4Z"/><path d="M22 2 11 13"/></svg>`,
  map: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="3 6 9 3 15 6 21 3 21 18 15 21 9 18 3 21"/><line x1="9" y1="3" x2="9" y2="18"/><line x1="15" y1="6" x2="15" y2="21"/></svg>`,
  download: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>`,
  wechat: `<svg width="24" height="24" viewBox="0 0 24 24" fill="currentColor"><path d="M9.5 4C5.36 4 2 6.84 2 10.35c0 2.02 1.11 3.82 2.84 4.98l-.72 2.15 2.48-1.24c.91.29 1.88.46 2.9.46.32 0 .64-.02.95-.05a5.5 5.5 0 0 1-.25-1.65c0-3.22 3.04-5.83 6.8-5.83.27 0 .54.01.8.04C17.07 6.17 13.64 4 9.5 4zm-2.55 4.9a1.05 1.05 0 1 1 0-2.1 1.05 1.05 0 0 1 0 2.1zm5.1 0a1.05 1.05 0 1 1 0-2.1 1.05 1.05 0 0 1 0 2.1z"/><path d="M22 15c0-2.82-2.78-5.1-6.2-5.1S9.6 12.18 9.6 15s2.78 5.1 6.2 5.1c.8 0 1.56-.13 2.26-.36l1.97.99-.56-1.72C21.03 18.08 22 16.64 22 15zm-8.2-.75a.88.88 0 1 1 0-1.76.88.88 0 0 1 0 1.76zm4 0a.88.88 0 1 1 0-1.76.88.88 0 0 1 0 1.76z"/></svg>`,
  moments: `<svg width="23" height="23" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9.5"/><path d="M12 2.5 14.8 9.2M20.2 7.2 14.5 11.4M20.2 16.8 13.2 14.4M12 21.5 9.2 14.8M3.8 16.8 9.5 12.6M3.8 7.2 10.8 9.6"/></svg>`,
  xiaohongshu: `<svg width="24" height="24" viewBox="0 0 24 24" fill="none"><rect x="2.5" y="4" width="19" height="16" rx="5" fill="currentColor"/><text x="12" y="15.2" text-anchor="middle" font-size="9.2" font-weight="800" fill="#FFFFFF" font-family="-apple-system, PingFang SC, sans-serif">小红书</text></svg>`,
  poster: `<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="4"/><circle cx="8.5" cy="8.5" r="1.5"/><path d="m21 15-4.5-4.5a1.5 1.5 0 0 0-2.1 0L6 19"/></svg>`,
  compass: `<svg width="21" height="21" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9.5"/><polygon points="15.8 8.2 13.7 13.7 8.2 15.8 10.3 10.3 15.8 8.2"/></svg>`,
  user: `<svg width="21" height="21" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="8" r="4"/><path d="M5 20a7 7 0 0 1 14 0"/></svg>`,
  bookmark: `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m19 21-7-4-7 4V5a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2z"/></svg>`,
  chevronRight: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="m9 18 6-6-6-6"/></svg>`,
  apple: `<svg width="20" height="20" viewBox="0 0 24 24" fill="currentColor"><path d="M16.37 12.48c-.02-2.06 1.68-3.05 1.76-3.1-.96-1.4-2.45-1.59-2.98-1.61-1.27-.13-2.48.75-3.12.75-.65 0-1.64-.73-2.7-.71-1.39.02-2.67.81-3.39 2.06-1.45 2.51-.37 6.22 1.04 8.26.69 1 1.51 2.12 2.59 2.08 1.04-.04 1.43-.67 2.69-.67 1.25 0 1.61.67 2.71.65 1.12-.02 1.83-1.02 2.51-2.02.79-1.16 1.12-2.29 1.14-2.35-.03-.01-2.23-.86-2.25-3.34zM14.3 6.38c.57-.7.96-1.66.85-2.63-.82.03-1.82.55-2.41 1.24-.53.61-.99 1.6-.87 2.54.92.07 1.86-.46 2.43-1.15z"/></svg>`,
  shield: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"/></svg>`,
  edit: `<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20h9"/><path d="M16.5 3.5a2.12 2.12 0 1 1 3 3L7 19l-4 1 1-4Z"/></svg>`,
  logout: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/></svg>`,
  play: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="6 3 20 12 6 21 6 3"/></svg>`,
  info: `<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg>`
};

const CAT_LABELS = {
  sight: { label: '景点', cls: 'cat-sight', color: '#38A3F1' },
  food: { label: '美食', cls: 'cat-food', color: '#F4A950' },
  transit: { label: '交通', cls: 'cat-transit', color: '#46C2A8' },
  stay: { label: '住宿', cls: 'cat-stay', color: '#9489F0' }
};

const QUICK_DESTINATIONS = ['日本 · 冲绳', '日本 · 京都', '云南 · 大理', '新疆 · 阿勒泰', '福建 · 泉州'];
const COMPANIONS = ['独自出发', '情侣双人', '好友结伴', '家庭亲子'];
const RHYTHMS = ['松弛慢游', '张弛有度', '高效打卡'];
const STYLE_TAGS = ['地道美食', '自然风光', '人文历史', '咖啡逛店', '小众秘境', '摄影出片', '温泉疗愈'];

// === App State ===
const STORAGE_KEY = 'qingtu_ai_travel_v2';

function loadTrips() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) {
      const parsed = JSON.parse(raw);
      if (Array.isArray(parsed) && parsed.length > 0) return parsed;
    }
  } catch (e) {}
  return JSON.parse(JSON.stringify(INITIAL_TRIPS));
}

function saveTrips() {
  try {
    localStorage.setItem(STORAGE_KEY, JSON.stringify(state.trips));
  } catch (e) {}
}

const state = {
  mode: 'showcase', // showcase (default 11-screen gallery) | prototype | spec
  screen: 'welcome', // splash | login | welcome | home | chat | voice | confirm | generating | detail | overview | profile
  lastTab: 'home', // remembers 'home' or 'profile' for clean back navigation
  trips: loadTrips(),
  activeTripId: null,
  activeDayIndex: 0,
  selectedPinIndex: 0,
  auth: {
    loggedIn: true,
    phone: '138****6620',
    nickname: '晴途旅行家',
    avatarPreset: 'bird'
  },
  loginForm: {
    phone: '13800136620',
    code: '',
    agreed: true,
    countdown: 0,
    fromProfile: false,
    error: ''
  },
  loginTimer: null,
  splashTimer: null,
  profilePrefs: {
    rhythm: '松弛慢游',
    habits: ['不早起（10点后出发）', '顺路少折返', '避开网红排队'],
    homeCity: '上海',
    budgetTier: '舒适品质'
  },
  favorites: [
    {
      id: 'fav-okinawa',
      destination: '日本 · 冲绳',
      daysCount: 4,
      budget: 8000,
      companions: '情侣双人',
      rhythm: '松弛慢游',
      artKey: 'custom',
      tagline: '果冻海边发呆、落日咖啡与阿古猪料理',
      styles: ['自然风光', '咖啡逛店', '地道美食']
    },
    {
      id: 'fav-dali',
      destination: '云南 · 大理',
      daysCount: 3,
      budget: 3800,
      companions: '好友结伴',
      rhythm: '松弛慢游',
      artKey: 'dali',
      tagline: '洱海骑行吹风、喜洲稻田咖啡与苍山脚下慢游',
      styles: ['自然风光', '摄影出片', '咖啡逛店']
    }
  ],
  chatMessages: JSON.parse(JSON.stringify(INITIAL_CHAT_MESSAGES)),
  voice: {
    listening: true,
    transcript: VOICE_PRESETS[0].text
  },
  builder: {
    destination: '日本 · 冲绳',
    startDate: '2026-05-16',
    daysCount: 4,
    companions: '情侣双人',
    budget: 8000,
    rhythm: '松弛慢游',
    styles: ['自然风光', '地道美食', '咖啡逛店'],
    customNote: VOICE_PRESETS[0].text,
    inputSource: 'voice'
  },
  genStep: 2,
  genTimer: null
};

state.activeTripId = state.trips[0]?.id || null;

// === Helpers ===
function escapeHtml(str) {
  return String(str ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

function formatDateRange(startStr, days) {
  if (!startStr) return `${days} 天行程`;
  const start = new Date(startStr + 'T00:00:00');
  if (isNaN(start.getTime())) return `${days} 天行程`;
  const end = new Date(start);
  end.setDate(end.getDate() + Math.max(0, days - 1));
  const fmt = d => `${d.getMonth() + 1}月${d.getDate()}日`;
  return `${fmt(start)} - ${fmt(end)}`;
}

function getBudgetTier(val) {
  if (val <= 3500) return '轻巧经济';
  if (val <= 8500) return '舒适品质';
  if (val <= 14000) return '精致轻奢';
  return '奢享定制';
}

function getActiveTrip() {
  return state.trips.find(t => t.id === state.activeTripId) || state.trips[0] || null;
}

function computeBudgetBreakdown(trip) {
  const sums = { sight: 0, food: 0, transit: 0, stay: 0 };
  trip.days.forEach(d => {
    d.nodes.forEach(n => {
      const key = sums[n.category] !== undefined ? n.category : 'sight';
      sums[key] += Number(n.cost) || 0;
    });
  });
  const total = sums.sight + sums.food + sums.transit + sums.stay;
  return { sums, total };
}

let toastTimer = null;
function showToast(msg) {
  const el = document.getElementById('appToast');
  if (!el) return;
  el.textContent = msg;
  el.classList.add('show');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => el.classList.remove('show'), 2200);
}

// =========================================================
// 11 SCREEN MARKUP BUILDERS
// =========================================================

// 00 · 首次进入 App 品牌开屏动效（晴羽启航）
function buildSplashMarkup() {
  return `
    <div class="splash-screen">
      <div class="splash-cloud" style="width:180px;height:66px;top:16%;left:-34px;"></div>
      <div class="splash-cloud" style="width:150px;height:56px;top:28%;right:-26px;"></div>
      <div class="splash-top-bar">
        <button class="splash-skip-btn" data-action="splash-skip">跳过</button>
      </div>
      <div class="splash-center">
        <div class="splash-orb-stage">
          <div class="splash-halo"></div>
          <div class="splash-ring"></div>
          <div class="splash-bird-badge">
            <svg class="splash-bird-svg" width="58" height="58" viewBox="0 0 120 120" fill="none" stroke="#FFFFFF" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M 70 39 C 74 31, 84 30, 90 37 C 92 38.5, 94 39.5, 96 40 C 92 41, 88.5 43, 86.5 47 C 81.5 61, 72 74, 54 81 C 42 85, 32 85, 23 83"/>
              <path d="M 26 21 C 36 31, 52 35, 64 41 C 74 47, 74 60, 64 64 C 48 67, 31 51, 26 21 Z"/>
              <path d="M 62 50 C 57 61, 52 73, 46.5 82 C 43 88, 39 92, 35 95"/>
            </svg>
          </div>
        </div>
        <h1 class="splash-brand-name">晴途 QingTu</h1>
        <p class="splash-brand-sub">说一句话，自由出发</p>
      </div>
      <div class="splash-footer">
        <button class="nav-text-btn" style="font-size:11.5px;padding:5px 12px;" data-action="replay-splash">
          ${ICONS.play} 重播开屏动效
        </button>
      </div>
    </div>
  `;
}

// 01 · 账号登录 / 注册页
function buildLoginMarkup() {
  const f = state.loginForm;
  return `
    <div class="login-screen">
      <div>
        <div class="login-top-bar">
          ${f.fromProfile
            ? `<button class="nav-icon-btn" data-action="go-profile" aria-label="返回">${ICONS.back}</button>`
            : `<span style="width:36px;"></span>`}
          ${f.fromProfile
            ? `<span></span>`
            : `<button class="nav-text-btn" data-action="guest-login">先逛逛</button>`}
        </div>

        <div class="login-brand-head">
          <div class="login-bird-icon">${ICONS.plane}</div>
          <h1 class="login-title">${f.fromProfile ? '登录同步你的行程' : '欢迎来到晴途'}</h1>
          <p class="login-subtitle">${f.fromProfile
            ? `绑定后将自动合并当前设备的 ${state.trips.length} 份行程与偏好设置`
            : '登录后云端保存分天行程与出行偏好，换机不丢失'}</p>
        </div>

        <div class="login-card">
          <div class="login-field">
            <span class="login-prefix">+86</span>
            <input class="login-input" id="loginPhoneInput" type="tel" maxlength="11" placeholder="请输入 11 位手机号" value="${escapeHtml(f.phone)}" />
          </div>
          <div class="login-field">
            <input class="login-input" id="loginCodeInput" type="text" maxlength="6" placeholder="请输入 6 位验证码（演示任意6位）" value="${escapeHtml(f.code)}" />
            <button class="login-code-btn" data-action="send-sms-code" ${f.countdown > 0 ? 'disabled' : ''}>
              ${f.countdown > 0 ? `${f.countdown}s 后重发` : '获取验证码'}
            </button>
          </div>
          ${f.error ? `<div style="font-size:12px;color:#D94848;margin:-2px 0 10px 4px;">${escapeHtml(f.error)}</div>` : ''}
          <button class="primary-cta" style="width:100%;height:48px;font-size:14.5px;margin-top:4px;" data-action="submit-phone-login">
            登录 / 注册
          </button>
        </div>

        <div class="login-divider">其他方式快捷登录</div>
        <div class="login-oauth-row">
          <button class="login-oauth-btn" data-action="oauth-wechat">
            <span class="login-oauth-circle wechat">${ICONS.wechat}</span>
            <span>微信一键登录</span>
          </button>
          <button class="login-oauth-btn" data-action="oauth-apple">
            <span class="login-oauth-circle apple">${ICONS.apple}</span>
            <span>Apple 登录</span>
          </button>
        </div>
      </div>

      <div class="login-agree-row">
        <button class="login-checkbox ${f.agreed ? 'checked' : ''}" data-action="toggle-login-agree" aria-label="同意用户协议与隐私政策">
          ${f.agreed ? ICONS.check : ''}
        </button>
        <span>我已阅读并同意 <button class="login-link" data-action="open-legal-terms">《用户协议》</button> 与 <button class="login-link" data-action="open-legal-privacy">《隐私政策》</button>，未注册手机号验证后将自动创建晴途账号</span>
      </div>
    </div>
  `;
}

// 02 · 欢迎与 AI 轻启页
function buildWelcomeMarkup() {
  return `
    <div class="welcome-screen">
      <div>
        <div class="welcome-top">
          <div class="brand-pill">
            <span class="brand-pill-icon">${ICONS.birdSm}</span>
            <span>晴途 · 自由飞翔</span>
          </div>
          <button class="nav-text-btn" data-action="go-home">我的行程 (${state.trips.length})</button>
        </div>

        <div class="welcome-art-box">
          ${SCENIC_ART.welcome}
          <div class="welcome-float-chip" style="top:14px;left:14px;">
            <span style="color:var(--blue-500);display:grid;">${ICONS.mic}</span>
            <span>“去冲绳看海 4 天，说走就走”</span>
          </div>
          <div class="welcome-float-chip" style="bottom:14px;right:14px;">
            <span style="color:var(--blue-500);display:grid;">${ICONS.birdSm}</span>
            <span>晴羽 AI 已备好自由路线</span>
          </div>
        </div>
      </div>

      <div>
        <div class="welcome-copy">
          <h1>说一句话，<span>AI</span> 为你<br/>定制专属旅行计划</h1>
          <p>支持语音直说或文字对话，自动梳理每日景点、餐饮与交通衔接，告别繁琐做攻略。</p>
        </div>

        <div class="welcome-prompts">
          <button class="welcome-prompt-btn" data-quick-start="下个月想和对象去冲绳玩 4 天，预算 8000，不想早起想看海喝咖啡">
            <span>“下个月去冲绳 4 天，预算 8000，不想早起”</span>
            <span style="color:var(--blue-500);">${ICONS.arrowRight}</span>
          </button>
          <button class="welcome-prompt-btn" data-quick-start="想和朋友去阿勒泰玩 5 天，预算 9000，想看禾木晨雾和喀纳斯蓝水">
            <span>“和朋友去阿勒泰 5 天，看禾木晨雾和雪山”</span>
            <span style="color:var(--blue-500);">${ICONS.arrowRight}</span>
          </button>
        </div>

        <div class="welcome-dual-cta">
          <button class="primary-cta" data-action="go-voice" style="height:48px;font-size:14px;">
            ${ICONS.mic} 语音定制
          </button>
          <button class="secondary-cta" data-action="go-chat" style="height:48px;font-size:14px;">
            ${ICONS.keyboard} 文字对话
          </button>
        </div>
      </div>
    </div>
  `;
}

// Shared Lightweight 3-Tab Bottom Navigation Bar (行程 / AI 定制悬浮球 / 我的)
function buildBottomTabBar(activeTab) {
  return `
    <nav class="bottom-tabbar" aria-label="底部主导航">
      <button class="tab-item ${activeTab === 'home' ? 'active' : ''}" data-action="go-home">
        ${ICONS.compass}
        <span>行程</span>
      </button>

      <div class="tab-center-wrap">
        <button class="tab-ai-orb" data-action="open-ai-launcher" aria-label="AI 定制行程" title="语音或文字 AI 定制行程">
          ${ICONS.sparkle}
        </button>
        <span class="tab-center-label">AI 定制</span>
      </div>

      <button class="tab-item ${activeTab === 'profile' ? 'active' : ''}" data-action="go-profile">
        ${ICONS.user}
        <span>我的</span>
      </button>
    </nav>
  `;
}

// 02 · 首页 · 我的旅行计划
function buildHomeMarkup() {
  const trips = state.trips;
  const hero = trips[0];
  const others = trips.slice(1);

  return `
    <div class="home-header">
      <div>
        <div class="home-eyebrow"><span style="color:var(--blue-500);display:grid;">${ICONS.birdSm}</span>晴途 · 说走就走</div>
        <h1 class="home-title">我的行程</h1>
      </div>
      <span class="plan-count-badge">${trips.length} 份计划</span>
    </div>

    <div class="screen-scroll" style="padding-bottom:104px;">
      ${hero ? `
        <div class="section-header">
          <span class="section-label">最近定制</span>
          <button class="nav-text-btn" style="padding:3px 9px;font-size:11px;" data-action="go-welcome">灵感首屏</button>
        </div>

        <article class="hero-trip-card" data-open-trip="${hero.id}">
          <div class="hero-artwork">
            ${SCENIC_ART[hero.artKey] || SCENIC_ART.custom}
            <div class="hero-badge-row">
              <span class="glass-pill">${ICONS.calendar} ${formatDateRange(hero.startDate, hero.daysCount)}</span>
              <span class="glass-pill">${hero.inputSource === 'voice' ? '语音定制' : '文字定制'} · ${hero.daysCount}天</span>
            </div>
          </div>
          <div class="hero-body">
            <div class="hero-title-row">
              <h2 class="hero-destination">${escapeHtml(hero.destination)}</h2>
              <span class="hero-arrow">${ICONS.arrowRight}</span>
            </div>
            <p class="hero-tagline">${escapeHtml(hero.tagline)}</p>
            <div class="meta-pill-row">
              <span class="meta-pill accent">${ICONS.users} ${escapeHtml(hero.companions)}</span>
              <span class="meta-pill">预算 ¥${Number(hero.budget).toLocaleString()}</span>
              <span class="meta-pill">${escapeHtml(hero.rhythm)}</span>
            </div>
          </div>
        </article>
      ` : ''}

      ${others.length ? `
        <div class="section-header">
          <span class="section-label">已保存计划</span>
        </div>
        <div class="trip-list">
          ${others.map(t => `
            <article class="trip-card" data-open-trip="${t.id}">
              <div class="trip-thumb">${SCENIC_ART[t.artKey] || SCENIC_ART.custom}</div>
              <div class="trip-card-info">
                <div class="trip-card-top">
                  <span class="trip-card-name">${escapeHtml(t.destination)}</span>
                  <span class="trip-card-days">${t.daysCount}天</span>
                </div>
                <div class="trip-card-sub">${escapeHtml(t.tagline)}</div>
                <div class="trip-card-footer">
                  <span>${formatDateRange(t.startDate, t.daysCount)}</span>
                  <span>·</span>
                  <span>¥${Number(t.budget).toLocaleString()}</span>
                </div>
              </div>
              <button class="trip-delete-btn" data-delete-trip="${t.id}" title="删除此行程">${ICONS.trash}</button>
            </article>
          `).join('')}
        </div>
      ` : ''}
    </div>

    ${buildBottomTabBar('home')}
  `;
}

// 03 · AI 文字对话定制页
function buildChatMarkup() {
  return `
    <div class="app-nav">
      <button class="nav-icon-btn" data-action="go-back-tab" aria-label="返回">${ICONS.back}</button>
      <span class="nav-title">AI 文字定制</span>
      <button class="nav-text-btn" data-action="go-voice">切到语音</button>
    </div>

    <div class="chat-scroll" id="chatScrollArea">
      ${state.chatMessages.map(msg => `
        <div class="chat-msg ${msg.role}">
          ${msg.role === 'ai' ? `<span class="chat-sender"><span class="ai-bird-avatar">${ICONS.birdSm}</span> 晴羽 AI</span>` : ''}
          <div class="chat-bubble">${escapeHtml(msg.text)}</div>
          ${msg.parsed ? `
            <div class="parsed-intent-card">
              <div class="parsed-header">
                <span class="parsed-title">${ICONS.sparkle} AI 已识别需求</span>
                <span class="form-hint">可继续补充或确认</span>
              </div>
              <div class="parsed-grid">
                <div class="parsed-cell"><div class="parsed-cell-k">目的地</div><div class="parsed-cell-v">${escapeHtml(msg.parsed.destination)}</div></div>
                <div class="parsed-cell"><div class="parsed-cell-k">行程天数</div><div class="parsed-cell-v">${msg.parsed.daysCount} 天 · ${escapeHtml(msg.parsed.rhythm)}</div></div>
                <div class="parsed-cell"><div class="parsed-cell-k">同行人</div><div class="parsed-cell-v">${escapeHtml(msg.parsed.companions)}</div></div>
                <div class="parsed-cell"><div class="parsed-cell-k">参考预算</div><div class="parsed-cell-v">约 ¥${Number(msg.parsed.budget).toLocaleString()}</div></div>
              </div>
              <button class="primary-cta" style="height:40px;font-size:13px;" data-action="go-confirm">
                核对偏好并生成行程 →
              </button>
            </div>
          ` : ''}
        </div>
      `).join('')}
    </div>

    <div class="chat-composer-dock">
      <div class="chat-quick-row">
        <button class="chat-quick-pill" data-chat-preset="帮我把预算调整到 6000，节奏更轻松一点">预算改到 ¥6,000</button>
        <button class="chat-quick-pill" data-chat-preset="我想去大理玩 3 天，和好友结伴，预算 4000，喜欢拍照和咖啡">大理 3 天松弛游</button>
        <button class="chat-quick-pill" data-chat-preset="周末独自去泉州玩 3 天，预算 3000，想吃古早味逛古寺">泉州 3 天美食</button>
      </div>
      <div class="composer-box">
        <input type="text" id="chatTextInput" placeholder="例如：去京都 4 天，预算 8000，不想早起…" />
        <button class="composer-icon-btn" data-action="go-voice" title="切换语音输入">${ICONS.mic}</button>
        <button class="composer-send-btn" data-action="send-chat" title="发送">${ICONS.send}</button>
      </div>
    </div>
  `;
}

// 04 · AI 语音倾听定制页
function buildVoiceMarkup() {
  const parsed = parseNaturalLanguagePrompt(state.voice.transcript);
  return `
    <div class="app-nav">
      <button class="nav-icon-btn" data-action="go-back-tab" aria-label="返回">${ICONS.back}</button>
      <span class="nav-title">AI 语音定制</span>
      <button class="nav-text-btn" data-action="go-chat">切到文字</button>
    </div>

    <div class="voice-screen">
      <div style="display:flex;flex-direction:column;gap:14px;">
        <div class="voice-status-pill">
          <span class="voice-live-dot"></span>
          <span style="color:var(--blue-500);display:grid;">${ICONS.birdSm}</span>
          <span>${state.voice.listening ? '晴羽正在聆听，说走就走…' : '语音识别已完成 · 可继续补充'}</span>
        </div>

        <div class="voice-transcript-card">
          <div class="voice-transcript-label">
            <span>实时语音转写</span>
            <span>普通话 · 自动断句</span>
          </div>
          <p class="voice-transcript-text">
            “${escapeHtml(state.voice.transcript)}”${state.voice.listening ? '<span class="voice-cursor"></span>' : ''}
          </p>
          <div class="voice-extracted-tags">
            <span class="voice-tag">✓ ${escapeHtml(parsed.destination)}</span>
            <span class="voice-tag">✓ ${parsed.daysCount} 天</span>
            <span class="voice-tag">✓ ${escapeHtml(parsed.companions)}</span>
            <span class="voice-tag">✓ ¥${parsed.budget.toLocaleString()}</span>
            <span class="voice-tag">✓ ${escapeHtml(parsed.rhythm)}</span>
          </div>
        </div>
      </div>

      <div class="voice-orb-area">
        <div class="voice-bars" aria-hidden="true">
          ${Array.from({ length: 13 }).map(() => `<span class="voice-bar"></span>`).join('')}
        </div>

        <div class="voice-samples">
          ${VOICE_PRESETS.map((p, idx) => `
            <button class="voice-sample-chip" data-voice-sample="${idx}">试说：${p.label}</button>
          `).join('')}
        </div>

        <div class="voice-controls" style="width:100%;">
          <button class="voice-side-btn" data-action="go-chat" title="切回文字">${ICONS.keyboard}</button>
          <button class="voice-main-orb" data-action="finish-voice" title="完成语音并解析">
            ${ICONS.micLg}
          </button>
          <button class="voice-side-btn" data-action="finish-voice" style="background:var(--blue-50);color:var(--blue-600);border-color:var(--blue-200);" title="确认解析">
            ${ICONS.check}
          </button>
        </div>
        <span style="font-size:11.5px;color:var(--ink-secondary);">点击中间麦克风完成说话，进入 AI 需求确认</span>
      </div>
    </div>
  `;
}

// 05 · AI 需求解析与确认页
function buildConfirmMarkup() {
  const b = state.builder;
  return `
    <div class="app-nav">
      <button class="nav-icon-btn" data-action="${b.inputSource === 'voice' ? 'go-voice' : 'go-chat'}" aria-label="返回">${ICONS.back}</button>
      <span class="nav-title">AI 需求解析确认</span>
      <button class="nav-text-btn" data-action="go-voice">重说</button>
    </div>

    <div class="screen-scroll" style="padding-bottom:112px;">
      <div class="source-quote-banner">
        <div class="source-quote-icon">${b.inputSource === 'voice' ? ICONS.mic : ICONS.keyboard}</div>
        <div>
          <div class="source-quote-title">来自你的${b.inputSource === 'voice' ? '语音输入' : '文字对话'} · AI 已自动填好以下参数</div>
          <div class="source-quote-text">“${escapeHtml((b.customNote || '帮我定制一份轻松顺路的旅行计划').slice(0, 62))}”</div>
        </div>
      </div>

      <div class="form-stack">
        <div class="form-card">
          <div class="form-card-header">
            <span class="form-label"><span class="form-label-icon">${ICONS.pin}</span>目的地</span>
            <span class="form-hint">可手动修改</span>
          </div>
          <div class="input-box">
            <span style="color:var(--blue-500);display:grid;">${ICONS.pin}</span>
            <input type="text" id="destInput" value="${escapeHtml(b.destination)}" placeholder="输入城市或地区" />
          </div>
          <div class="quick-chips">
            ${QUICK_DESTINATIONS.map(city => `
              <button class="chip ${b.destination === city ? 'selected' : ''}" data-pick-dest="${escapeHtml(city)}">${escapeHtml(city.split('·').pop().trim())}</button>
            `).join('')}
          </div>
        </div>

        <div class="form-card">
          <div class="form-card-header">
            <span class="form-label"><span class="form-label-icon">${ICONS.calendar}</span>出发日期与天数</span>
            <span class="form-hint">${formatDateRange(b.startDate, b.daysCount)}</span>
          </div>
          <div class="date-days-grid">
            <label class="date-input-wrap">
              <span class="mini-field-label">出发日期</span>
              <input type="date" id="startDateInput" value="${escapeHtml(b.startDate)}" />
            </label>
            <div class="stepper-box">
              <span class="mini-field-label">天数</span>
              <div class="stepper-controls">
                <button class="stepper-btn" data-days-delta="-1">−</button>
                <span class="stepper-val">${b.daysCount} 天</span>
                <button class="stepper-btn" data-days-delta="1">+</button>
              </div>
            </div>
          </div>
        </div>

        <div class="form-card">
          <div class="form-card-header">
            <span class="form-label"><span class="form-label-icon">${ICONS.users}</span>同行人与预算</span>
          </div>
          <div class="quick-chips" style="margin-top:0;">
            ${COMPANIONS.map(c => `<button class="chip ${b.companions === c ? 'selected' : ''}" data-pick-companion="${c}">${c}</button>`).join('')}
          </div>
          <div class="budget-header">
            <span class="mini-field-label" style="font-size:11.5px;color:var(--ink-secondary);">人均预算</span>
            <div style="display:flex;align-items:center;gap:7px;">
              <span class="budget-tier">${getBudgetTier(b.budget)}</span>
              <span class="budget-value" id="budgetValLabel">¥${Number(b.budget).toLocaleString()}</span>
            </div>
          </div>
          <input class="range-slider" type="range" id="budgetSlider" min="1500" max="20000" step="500" value="${b.budget}" />
        </div>

        <div class="form-card">
          <div class="form-card-header">
            <span class="form-label"><span class="form-label-icon">${ICONS.sparkle}</span>节奏与兴趣标签</span>
          </div>
          <div class="rhythm-bar">
            ${RHYTHMS.map(r => `<button class="rhythm-btn ${b.rhythm === r ? 'selected' : ''}" data-pick-rhythm="${r}">${r}</button>`).join('')}
          </div>
          <div class="quick-chips" style="margin-top:0;">
            ${STYLE_TAGS.map(tag => `<button class="chip ${b.styles.includes(tag) ? 'selected' : ''}" data-toggle-style="${tag}">${tag}</button>`).join('')}
          </div>
        </div>
      </div>
    </div>

    <div class="bottom-dock">
      <div class="dock-summary" id="builderSummary">
        ${escapeHtml(b.destination)} · ${b.daysCount}天 · ${b.companions} · ¥${Number(b.budget).toLocaleString()}
      </div>
      <button class="primary-cta" data-action="generate-plan">
        ${ICONS.sparkle} 确认并由 AI 生成行程
      </button>
    </div>
  `;
}

// 06 · AI 智能规划生成中
function buildGeneratingMarkup(stepIndex) {
  const b = state.builder;
  const cityShort = (b.destination || '冲绳').split('·').pop().trim();
  const steps = [
    `理解你的${b.inputSource === 'voice' ? '语音' : '文字'}隐含偏好（不早起 · 顺路）`,
    `筛选「${cityShort}」低拥挤度景点与本地口碑餐馆`,
    `计算 ${b.daysCount} 日最优地理动线与交通衔接`,
    `平衡 ¥${Number(b.budget).toLocaleString()} 预算并预置备选点位`
  ];

  return `
    <div class="gen-container">
      <div class="gen-orbit">
        <div class="gen-ring"></div>
        <div class="gen-ring r2"></div>
        <div class="gen-core">${ICONS.plane}</div>
      </div>
      <h2 class="gen-title">AI 正在规划你的${escapeHtml(cityShort)}之行</h2>
      <p class="gen-subtitle">结合季节、动线与节奏偏好，打造松弛行程…</p>

      <div class="gen-tags">
        <span class="gen-tag">${b.daysCount} 天行程</span>
        <span class="gen-tag">${escapeHtml(b.companions)}</span>
        <span class="gen-tag">${escapeHtml(b.rhythm)}</span>
        <span class="gen-tag">¥${Number(b.budget).toLocaleString()}</span>
      </div>

      <div class="gen-steps">
        ${steps.map((text, idx) => {
          const isDone = idx < stepIndex;
          const isActive = idx === stepIndex;
          return `
            <div class="gen-step ${isDone ? 'done' : isActive ? 'active' : ''}">
              <span class="gen-step-dot">${isDone ? ICONS.check : ''}</span>
              <span>${escapeHtml(text)}</span>
            </div>
          `;
        }).join('')}
      </div>

      <div class="gen-preview-strip">
        <div class="gen-mini-day"><div class="gen-mini-day-k">DAY 1 已编排</div><div class="gen-mini-day-v">轻盈抵达与海岸日落</div></div>
        <div class="gen-mini-day"><div class="gen-mini-day-k">DAY 2 优化中</div><div class="gen-mini-day-v">核心蓝海与临窗咖啡</div></div>
      </div>
    </div>
  `;
}

// 07 · 分天行程详情与 AI 追问微调
function buildDetailMarkup() {
  const trip = getActiveTrip();
  if (!trip) return buildHomeMarkup();
  const safeDayIdx = Math.min(state.activeDayIndex, Math.max(0, trip.days.length - 1));
  const currentDay = trip.days[safeDayIdx];
  const { total } = computeBudgetBreakdown(trip);

  return `
    <div class="app-nav">
      <button class="nav-icon-btn" data-action="go-home" aria-label="返回列表">${ICONS.back}</button>
      <span class="nav-title">专属行程详情</span>
      <div class="nav-right-group">
        <button class="nav-icon-btn" data-action="go-overview" title="路线与预算总览">${ICONS.map}</button>
        <button class="nav-icon-btn" data-action="open-share" title="导出行程">${ICONS.share}</button>
      </div>
    </div>

    <div class="screen-scroll" style="padding-bottom:104px;">
      <div class="detail-header-card">
        <div class="detail-top-row">
          <h2 class="detail-city">${escapeHtml(trip.destination)}</h2>
          <span class="detail-date-pill">${formatDateRange(trip.startDate, trip.daysCount)}</span>
        </div>
        <p class="detail-subtitle">${escapeHtml(trip.tagline)}</p>
        <div class="meta-pill-row">
          <span class="meta-pill accent">${trip.daysCount} 天 · ${escapeHtml(trip.rhythm)}</span>
          <span class="meta-pill">${escapeHtml(trip.companions)}</span>
          <span class="meta-pill">已估 ¥${total.toLocaleString()}</span>
        </div>
        <button class="detail-overview-link" data-action="go-overview">
          <span style="display:inline-flex;align-items:center;gap:6px;">${ICONS.map} 查看路线示意图与预算占比</span>
          <span>${ICONS.arrowRight}</span>
        </button>
      </div>

      <div class="day-tabs-wrap">
        ${trip.days.map((d, i) => `
          <button class="day-tab ${i === safeDayIdx ? 'active' : ''}" data-select-day="${i}">
            <span class="day-tab-num">DAY ${d.dayNum}</span>
            <span class="day-tab-title">${escapeHtml(d.title.slice(0, 7))}</span>
          </button>
        `).join('')}
      </div>

      <div class="day-summary-row">
        <span>${escapeHtml(currentDay.paceNote)}</span>
        <button class="day-refresh-btn" data-action="shuffle-day">${ICONS.refresh} 换灵感</button>
      </div>

      <div class="timeline">
        ${currentDay.nodes.map((node, idx) => {
          const cat = CAT_LABELS[node.category] || CAT_LABELS.sight;
          const isLast = idx === currentDay.nodes.length - 1;
          return `
            <div class="timeline-item">
              <div class="timeline-axis">
                <span class="timeline-time">${escapeHtml(node.time)}</span>
                <span class="timeline-dot"></span>
                <span class="timeline-line"></span>
              </div>
              <div>
                <div class="node-card">
                  <div class="node-card-top">
                    <span class="cat-badge ${cat.cls}">${cat.label}</span>
                    <button class="node-edit-trigger" data-edit-node="${idx}">${ICONS.sliders} 微调</button>
                  </div>
                  <h3 class="node-title">${escapeHtml(node.title)}</h3>
                  <p class="node-desc">${escapeHtml(node.desc)}</p>
                  <div class="node-meta-row">
                    <span class="node-meta-item">${ICONS.clock} ${escapeHtml(node.duration)}</span>
                    <span class="node-meta-item">${ICONS.wallet} ${node.cost > 0 ? `约 ¥${node.cost}` : '免费'}</span>
                  </div>
                  ${node.note ? `<div class="node-user-note">${ICONS.note} ${escapeHtml(node.note)}</div>` : ''}
                </div>
                ${!isLast && node.transitToNext ? `<div class="transit-connector">${ICONS.walk} ${escapeHtml(node.transitToNext)}</div>` : ''}
              </div>
            </div>
          `;
        }).join('')}
      </div>

      <button class="add-node-btn" data-action="open-add-node">${ICONS.plus} 添加自定义节点</button>
    </div>

    <!-- Bottom AI Follow-up Tweak Bar -->
    <div class="bottom-dock" style="padding-top:8px;">
      <div class="composer-box">
        <input type="text" id="aiTweakInput" placeholder="告诉 AI 怎么微调今天（如：加一家咖啡馆）…" />
        <button class="composer-icon-btn" data-action="voice-tweak" title="语音微调">${ICONS.mic}</button>
        <button class="composer-send-btn" data-action="apply-ai-tweak" title="执行 AI 微调">${ICONS.sparkle}</button>
      </div>
    </div>
  `;
}

// 08 · 行程路线与预算总览页
function buildOverviewMarkup() {
  const trip = getActiveTrip();
  if (!trip) return buildHomeMarkup();
  const safeDayIdx = Math.min(state.activeDayIndex, Math.max(0, trip.days.length - 1));
  const currentDay = trip.days[safeDayIdx];
  const nodes = currentDay.nodes;
  const activePin = Math.min(state.selectedPinIndex, Math.max(0, nodes.length - 1));
  const focusedNode = nodes[activePin] || nodes[0];

  // Minimalist glacier-blue route map coordinates
  const coords = [
    { x: 64, y: 152 },
    { x: 150, y: 92 },
    { x: 244, y: 126 },
    { x: 312, y: 66 },
    { x: 204, y: 54 }
  ];
  const pts = nodes.map((_, i) => coords[i % coords.length]);
  const pathD = pts.length > 1
    ? pts.map((p, i) => (i === 0 ? `M ${p.x} ${p.y}` : `Q ${(pts[i - 1].x + p.x) / 2} ${Math.min(pts[i - 1].y, p.y) - 22} ${p.x} ${p.y}`)).join(' ')
    : '';

  const { sums, total } = computeBudgetBreakdown(trip);
  const remain = Math.max(0, Number(trip.budget) - total);
  const r = 34;
  const circ = 2 * Math.PI * r;
  const segs = ['stay', 'food', 'sight', 'transit'];
  let offset = 0;
  const donutCircles = segs.map(k => {
    const frac = total > 0 ? sums[k] / total : 0.25;
    const len = frac * circ;
    const svg = `<circle cx="44" cy="44" r="${r}" fill="none" stroke="${CAT_LABELS[k].color}" stroke-width="10" stroke-dasharray="${len.toFixed(1)} ${circ.toFixed(1)}" stroke-dashoffset="${(-offset).toFixed(1)}" stroke-linecap="round"/>`;
    offset += len;
    return svg;
  }).join('');

  return `
    <div class="app-nav">
      <button class="nav-icon-btn" data-action="go-detail" aria-label="返回详情">${ICONS.back}</button>
      <span class="nav-title">路线与预算总览</span>
      <button class="nav-icon-btn" data-action="open-share" title="导出">${ICONS.share}</button>
    </div>

    <div class="screen-scroll" style="padding-bottom:96px;">
      <!-- Day Route Map Card -->
      <div class="route-map-card">
        <div class="route-map-canvas">
          <svg viewBox="0 0 360 214" xmlns="http://www.w3.org/2000/svg">
            <defs>
              <linearGradient id="mapWater" x1="0" y1="0" x2="360" y2="214" gradientUnits="userSpaceOnUse">
                <stop offset="0%" stop-color="#D7EFFD"/>
                <stop offset="100%" stop-color="#F2F9FF"/>
              </linearGradient>
            </defs>
            <rect width="360" height="214" fill="url(#mapWater)"/>
            <!-- Soft abstract map contours & river -->
            <path d="M-20 48 Q95 26 190 74 T380 44" stroke="#FFFFFF" stroke-width="14" fill="none" opacity="0.58"/>
            <path d="M-20 170 Q110 132 230 164 T380 140" stroke="#BFE3FD" stroke-width="16" fill="none" opacity="0.45"/>
            <path d="M40 0 V214 M130 0 V214 M220 0 V214 M310 0 V214 M0 60 H360 M0 130 H360" stroke="#FFFFFF" stroke-width="1" opacity="0.45"/>
            <!-- Route dashed arc -->
            ${pathD ? `<path d="${pathD}" fill="none" stroke="#38A3F1" stroke-width="2.6" stroke-dasharray="6 5" stroke-linecap="round"/>` : ''}
            <!-- Interactive Numbered Pins -->
            ${pts.map((p, idx) => {
              const isSel = idx === activePin;
              return `
                <g data-select-pin="${idx}" style="cursor:pointer;">
                  ${isSel ? `<circle cx="${p.x}" cy="${p.y}" r="18" fill="#38A3F1" opacity="0.20"/>` : ''}
                  <circle cx="${p.x}" cy="${p.y}" r="${isSel ? 12 : 10}" fill="${isSel ? '#38A3F1' : '#FFFFFF'}" stroke="#38A3F1" stroke-width="2.5"/>
                  <text x="${p.x}" y="${p.y + 4}" text-anchor="middle" font-size="11" font-weight="700" fill="${isSel ? '#FFFFFF' : '#1F87D8'}">${idx + 1}</text>
                </g>
              `;
            }).join('')}
          </svg>
          <div class="hero-badge-row" style="top:10px;">
            <span class="glass-pill">DAY ${currentDay.dayNum} 动线图</span>
            <span class="glass-pill">${escapeHtml(currentDay.distanceNote || '顺路不折返')}</span>
          </div>
        </div>
        ${focusedNode ? `
          <div class="route-map-footer">
            <div>
              <div class="route-pin-focus-title">第 ${activePin + 1} 站 · ${escapeHtml(focusedNode.title)}</div>
              <div class="route-pin-focus-sub">${escapeHtml(focusedNode.time)} · ${escapeHtml(focusedNode.duration)} · ${focusedNode.cost > 0 ? `约 ¥${focusedNode.cost}` : '免费'}</div>
            </div>
            <span class="cat-badge ${(CAT_LABELS[focusedNode.category] || CAT_LABELS.sight).cls}">${(CAT_LABELS[focusedNode.category] || CAT_LABELS.sight).label}</span>
          </div>
        ` : ''}
      </div>

      <!-- Budget Breakdown Card -->
      <div class="budget-overview-card">
        <div class="form-card-header" style="margin-bottom:4px;">
          <span class="form-label"><span class="form-label-icon">${ICONS.wallet}</span>AI 预算拆解</span>
          <span class="form-hint">目标 ¥${Number(trip.budget).toLocaleString()}</span>
        </div>

        <div class="budget-donut-row">
          <svg width="88" height="88" viewBox="0 0 88 88" style="transform:rotate(-90deg);flex-shrink:0;">
            <circle cx="44" cy="44" r="${r}" fill="none" stroke="#EAF4FD" stroke-width="10"/>
            ${donutCircles}
          </svg>
          <div class="budget-legend">
            ${segs.map(k => `
              <div class="legend-item">
                <span class="legend-left"><span class="legend-dot" style="background:${CAT_LABELS[k].color}"></span>${CAT_LABELS[k].label}</span>
                <span class="legend-val">¥${sums[k].toLocaleString()}</span>
              </div>
            `).join('')}
          </div>
        </div>

        <div class="ai-tip-box">
          <span style="flex-shrink:0;margin-top:2px;">${ICONS.sparkle}</span>
          <span>当前已排行程预计花费 <strong>¥${total.toLocaleString()}</strong>，距离你的目标预算还结余 <strong>¥${remain.toLocaleString()}</strong>，适合预留伴手礼或弹性体验。</span>
        </div>
      </div>

      <!-- Full Trip Days Quick Jump -->
      <div class="section-header">
        <span class="section-label">全日程速览（点击切换地图与详情）</span>
      </div>
      <div class="day-mini-summary-list">
        ${trip.days.map((d, i) => `
          <div class="day-mini-row" data-overview-day="${i}">
            <div style="display:flex;align-items:center;gap:10px;min-width:0;">
              <span class="day-mini-badge">D${d.dayNum}</span>
              <span style="font-size:13px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;">${escapeHtml(d.title)}</span>
            </div>
            <span style="font-size:11.5px;color:var(--ink-tertiary);flex-shrink:0;">${d.nodes.length} 站</span>
          </div>
        `).join('')}
      </div>
    </div>

    <div class="bottom-dock">
      <div class="overview-dock-actions">
        <button class="primary-cta overview-export-btn" data-action="open-share">
          ${ICONS.download} 导出完整行程
        </button>
        <button class="secondary-cta overview-share-btn" data-action="open-social-share">
          ${ICONS.share} 分享
        </button>
      </div>
    </div>
  `;
}

// 10 · 我的（个人中心：双态账号卡、偏好持久化、收藏管理、AI额度与隐私注销闭环）
function buildProfileMarkup() {
  const totalDays = state.trips.reduce((sum, t) => sum + (Number(t.daysCount) || 0), 0);
  const allHabits = ['不早起（10点后出发）', '顺路少折返', '避开网红排队', '多留咖啡发呆时间'];
  const loggedIn = state.auth.loggedIn;

  return `
    <div class="home-header">
      <div>
        <div class="home-eyebrow"><span style="color:var(--blue-500);display:grid;">${ICONS.birdSm}</span>晴途 · 个人空间</div>
        <h1 class="home-title">我的</h1>
      </div>
      <button class="profile-status-pill ${loggedIn ? 'synced' : 'guest'}" data-action="${loggedIn ? 'open-edit-profile' : 'go-login-from-profile'}">
        ${loggedIn ? '<span class="profile-status-dot"></span>云端已同步' : '游客模式 · 去登录'}
      </button>
    </div>

    <div class="screen-scroll" style="padding-bottom:104px;">
      <!-- 1. Dual-State Traveler Hero Card -->
      <div class="profile-hero-card">
        <div class="profile-user-row">
          <div class="profile-avatar">${ICONS.plane}</div>
          <div style="flex:1;min-width:0;">
            <h2 class="profile-name">${loggedIn ? escapeHtml(state.auth.nickname) : '晴途游客'}</h2>
            <p class="profile-bio">${loggedIn
              ? `${escapeHtml(state.auth.phone)} · 偏爱「${escapeHtml(state.profilePrefs.rhythm)}」`
              : '登录即可多端云端同步行程与出行偏好'}</p>
          </div>
          ${loggedIn
            ? `<button class="profile-edit-btn" data-action="open-edit-profile" title="编辑资料">${ICONS.edit}</button>`
            : `<button class="profile-login-cta" data-action="go-login-from-profile">去登录 →</button>`}
        </div>
        <div class="profile-stats-grid">
          <button class="profile-stat-box" data-action="go-home">
            <div class="profile-stat-num">${state.trips.length}</div>
            <div class="profile-stat-label">已定制行程</div>
          </button>
          <div class="profile-stat-box">
            <div class="profile-stat-num">${state.favorites.length}</div>
            <div class="profile-stat-label">收藏灵感</div>
          </div>
          <div class="profile-stat-box">
            <div class="profile-stat-num">${totalDays}天</div>
            <div class="profile-stat-label">累计规划</div>
          </div>
        </div>
      </div>

      <!-- 2. Persistent Default Preferences -->
      <div class="form-card" style="margin-bottom:12px;">
        <div class="form-card-header">
          <span class="form-label"><span class="form-label-icon">${ICONS.sliders}</span>我的常驻出行偏好</span>
          <span class="form-hint">新建行程自动带入</span>
        </div>
        <div class="rhythm-bar">
          ${RHYTHMS.map(r => `
            <button class="rhythm-btn ${state.profilePrefs.rhythm === r ? 'selected' : ''}" data-pref-rhythm="${r}">${r}</button>
          `).join('')}
        </div>
        <div class="quick-chips" style="margin-top:0;">
          ${allHabits.map(h => `
            <button class="chip ${state.profilePrefs.habits.includes(h) ? 'selected' : ''}" data-toggle-habit="${escapeHtml(h)}">${escapeHtml(h)}</button>
          `).join('')}
        </div>
        <div class="profile-inline-meta">
          <button class="profile-meta-pill" data-action="cycle-home-city">
            <span>常驻出发</span><strong>${escapeHtml(state.profilePrefs.homeCity)}</strong>
          </button>
          <button class="profile-meta-pill" data-action="cycle-budget-tier">
            <span>常用预算</span><strong>${escapeHtml(state.profilePrefs.budgetTier)}</strong>
          </button>
        </div>
      </div>

      <!-- 3. Saved Inspirations with Remove & Empty State -->
      <div class="section-header">
        <span class="section-label">收藏的灵感路线</span>
        <button class="nav-text-btn" style="padding:3px 9px;font-size:11px;" data-action="go-welcome">探索更多</button>
      </div>
      ${state.favorites.length > 0 ? `
        <div class="trip-list" style="margin-bottom:14px;">
          ${state.favorites.map(fav => `
            <article class="trip-card" data-open-fav="${fav.id}">
              <div class="trip-thumb">${SCENIC_ART[fav.artKey] || SCENIC_ART.custom}</div>
              <div class="trip-card-info">
                <div class="trip-card-top">
                  <span class="trip-card-name">${escapeHtml(fav.destination)}</span>
                  <div style="display:flex;align-items:center;gap:4px;">
                    <span class="trip-card-days">${fav.daysCount}天</span>
                    <button class="fav-remove-btn" data-remove-fav="${fav.id}" title="移除收藏">${ICONS.close}</button>
                  </div>
                </div>
                <div class="trip-card-sub">${escapeHtml(fav.tagline)}</div>
                <div class="trip-card-footer">
                  <span>${escapeHtml(fav.rhythm)}</span>
                  <span>·</span>
                  <span>约 ¥${fav.budget.toLocaleString()}</span>
                  <span>·</span>
                  <span style="color:var(--blue-600);font-weight:600;">一键套用 →</span>
                </div>
              </div>
            </article>
          `).join('')}
        </div>
      ` : `
        <div class="form-card" style="text-align:center;padding:18px;margin-bottom:14px;">
          <div style="font-size:13px;font-weight:600;color:var(--ink-primary);margin-bottom:4px;">还没有收藏灵感路线</div>
          <div style="font-size:12px;color:var(--ink-tertiary);margin-bottom:10px;">去欢迎页或行程详情发现喜欢的路线</div>
          <button class="nav-text-btn" data-action="restore-favorites">恢复默认灵感</button>
        </div>
      `}

      <!-- 4. AI Services & Tools Group -->
      <div class="profile-menu-card">
        <button class="profile-menu-item" data-action="open-quota-info">
          <span class="profile-menu-left">
            <span class="profile-menu-icon">${ICONS.sparkle}</span>
            <span>
              <div class="profile-menu-title">每日 AI 免费额度</div>
              <div class="profile-menu-sub">行程生成 5/5 · 追问微调 28/30</div>
            </span>
          </span>
          <span class="profile-menu-right"><span style="color:var(--blue-600);font-weight:600;">剩余充足</span>${ICONS.chevronRight}</span>
        </button>
        <button class="profile-menu-item" data-action="open-share">
          <span class="profile-menu-left">
            <span class="profile-menu-icon">${ICONS.download}</span>
            <span>
              <div class="profile-menu-title">导出最新行程文本</div>
              <div class="profile-menu-sub">一键复制或保存离线清单</div>
            </span>
          </span>
          <span class="profile-menu-right">${ICONS.chevronRight}</span>
        </button>
        <button class="profile-menu-item" data-action="go-splash-replay">
          <span class="profile-menu-left">
            <span class="profile-menu-icon">${ICONS.play}</span>
            <span>
              <div class="profile-menu-title">重温「晴羽启航」开屏动效</div>
              <div class="profile-menu-sub">重新体验首次进入品牌动画</div>
            </span>
          </span>
          <span class="profile-menu-right">${ICONS.chevronRight}</span>
        </button>
      </div>

      <!-- 5. Settings, Privacy & Account Lifecycle Group -->
      <div class="profile-menu-card">
        <button class="profile-menu-item" data-action="open-mic-privacy">
          <span class="profile-menu-left">
            <span class="profile-menu-icon">${ICONS.mic}</span>
            <span>
              <div class="profile-menu-title">语音与麦克风权限</div>
              <div class="profile-menu-sub">仅内存实时流式转写，绝不落盘</div>
            </span>
          </span>
          <span class="profile-menu-right"><span>已开启</span>${ICONS.chevronRight}</span>
        </button>
        <button class="profile-menu-item" data-action="open-legal-privacy">
          <span class="profile-menu-left">
            <span class="profile-menu-icon">${ICONS.shield}</span>
            <span>
              <div class="profile-menu-title">用户协议与隐私政策</div>
              <div class="profile-menu-sub">数据最小化与个人信息保护说明</div>
            </span>
          </span>
          <span class="profile-menu-right">${ICONS.chevronRight}</span>
        </button>
        <button class="profile-menu-item" data-action="open-about">
          <span class="profile-menu-left">
            <span class="profile-menu-icon">${ICONS.info}</span>
            <span>
              <div class="profile-menu-title">关于晴途 QingTu</div>
              <div class="profile-menu-sub">说一句话，AI 为你定制专属旅程</div>
            </span>
          </span>
          <span class="profile-menu-right"><span>v0.1.0</span>${ICONS.chevronRight}</span>
        </button>
        ${loggedIn ? `
          <button class="profile-menu-item" data-action="logout-account">
            <span class="profile-menu-left">
              <span class="profile-menu-icon">${ICONS.logout}</span>
              <span>
                <div class="profile-menu-title">退出当前登录</div>
                <div class="profile-menu-sub">退出后可切换手机号或游客体验</div>
              </span>
            </span>
            <span class="profile-menu-right">${ICONS.chevronRight}</span>
          </button>
        ` : ''}
        <button class="profile-menu-item profile-danger-row" data-action="open-delete-account">
          <span class="profile-menu-left">
            <span class="profile-menu-icon">${ICONS.trash}</span>
            <span>
              <div class="profile-menu-title">注销账号并清除数据</div>
              <div class="profile-menu-sub">永久清除云端行程与个人偏好</div>
            </span>
          </span>
          <span class="profile-menu-right">${ICONS.chevronRight}</span>
        </button>
      </div>
    </div>

    ${buildBottomTabBar('profile')}
  `;
}

// =========================================================
// RENDERING: LIVE PROTOTYPE + 11-SCREEN UI SHOWCASE WALL
// =========================================================
const ALL_SCREENS = ['splash', 'login', 'welcome', 'home', 'chat', 'voice', 'confirm', 'generating', 'detail', 'overview', 'profile'];

function renderLiveScreens() {
  const splashEl = document.getElementById('screen-splash');
  if (splashEl) splashEl.innerHTML = buildSplashMarkup();
  const loginEl = document.getElementById('screen-login');
  if (loginEl) loginEl.innerHTML = buildLoginMarkup();
  document.getElementById('screen-welcome').innerHTML = buildWelcomeMarkup();
  document.getElementById('screen-home').innerHTML = buildHomeMarkup();
  document.getElementById('screen-chat').innerHTML = buildChatMarkup();
  document.getElementById('screen-voice').innerHTML = buildVoiceMarkup();
  document.getElementById('screen-confirm').innerHTML = buildConfirmMarkup();
  document.getElementById('screen-generating').innerHTML = buildGeneratingMarkup(state.genStep);
  document.getElementById('screen-detail').innerHTML = buildDetailMarkup();
  document.getElementById('screen-overview').innerHTML = buildOverviewMarkup();
  const profileEl = document.getElementById('screen-profile');
  if (profileEl) profileEl.innerHTML = buildProfileMarkup();

  ALL_SCREENS.forEach(name => {
    const el = document.getElementById(`screen-${name}`);
    if (el) el.classList.toggle('active', state.screen === name);
  });

  document.querySelectorAll('.jump-btn').forEach(btn => {
    btn.classList.toggle('active', btn.dataset.screen === state.screen);
  });

  bindConfirmInputs();
  bindLoginInputs();
}

function makeMiniFrameCard(item) {
  return `
    <div class="board-column">
      <div class="board-meta">
        <div class="board-caption">
          <span class="board-step-num">${item.num}</span>
          <span>${item.title}</span>
        </div>
      </div>
      <div class="board-sub">${item.sub}</div>
      <div class="mini-frame-wrap" data-jump-from-board="${item.key}" title="点击进入「${item.title}」单机交互">
        <div class="mini-frame-scaler">
          <div class="phone-screen" style="width:393px;height:824px;">
            <div class="ios-status-bar">
              <span class="ios-time">9:41</span>
              <div class="ios-island"></div>
              <div class="ios-icons">
                <svg width="15" height="11" viewBox="0 0 18 12" fill="currentColor"><rect x="0" y="7" width="3" height="5" rx="1"/><rect x="5" y="5" width="3" height="7" rx="1"/><rect x="10" y="2.5" width="3" height="9.5" rx="1"/><rect x="15" y="0" width="3" height="12" rx="1"/></svg>
                <svg width="21" height="11" viewBox="0 0 25 12" fill="none"><rect x="0.8" y="1" width="20.4" height="10" rx="3" stroke="currentColor" stroke-width="1.3"/><rect x="2.8" y="3" width="15" height="6" rx="1.5" fill="currentColor"/></svg>
              </div>
            </div>
            <div class="app-viewport">
              <div class="screen active">${item.html}</div>
            </div>
            <div class="ios-home-indicator"></div>
          </div>
        </div>
      </div>
    </div>
  `;
}

function renderShowcaseWall() {
  const phase1 = [
    { num: '00', key: 'splash', title: '首次进入 · 晴羽开屏动效', sub: '单线条飞鸟描边振翅 + 冰川呼吸光环 + 跳过', html: buildSplashMarkup() },
    { num: '01', key: 'login', title: '账号登录与注册', sub: '手机号验证码 + 微信/Apple 快捷登录 + 游客先逛逛', html: buildLoginMarkup() },
    { num: '02', key: 'welcome', title: '欢迎与 AI 轻启页', sub: '浅蓝品牌首屏 · 语音/文字快捷入口与示例词', html: buildWelcomeMarkup() },
    { num: '03', key: 'home', title: '首页 · 我的旅行计划', sub: '已定制计划卡片 + 3 Tab 极简底部导航与 AI 悬浮球', html: buildHomeMarkup() }
  ];

  const phase2 = [
    { num: '04', key: 'chat', title: 'AI 文字对话定制', sub: '自然语言对话 + 实时提取结构化意图卡片', html: buildChatMarkup() },
    { num: '05', key: 'voice', title: 'AI 语音倾听定制', sub: '浅蓝声波律动 + 实时语音转写与标签点亮', html: buildVoiceMarkup() },
    { num: '06', key: 'confirm', title: 'AI 需求解析确认', sub: '引用原话 + 可微调目的地/天数/预算/风格', html: buildConfirmMarkup() },
    { num: '07', key: 'generating', title: 'AI 智能规划生成中', sub: '呼吸感浅蓝动效 + 分步推理进度与日程预览', html: buildGeneratingMarkup(2) }
  ];

  const phase3 = [
    { num: '08', key: 'detail', title: '分天时间轴行程详情', sub: '时间轴卡片 + 单节点微调 + 底部 AI 追问改行程', html: buildDetailMarkup() },
    { num: '09', key: 'overview', title: '路线与预算总览', sub: '极简浅蓝路线示意图 + 预算环图 + 导出与微信/小红书分享', html: buildOverviewMarkup() },
    { num: '10', key: 'profile', title: '我的 · 个人中心', sub: '双态账号卡 + 偏好持久化 + AI额度进度 + 隐私注销闭环', html: buildProfileMarkup() }
  ];

  document.getElementById('showcaseGridPhase1').innerHTML = phase1.map(makeMiniFrameCard).join('');
  document.getElementById('showcaseGridPhase2').innerHTML = phase2.map(makeMiniFrameCard).join('');
  const p3 = document.getElementById('showcaseGridPhase3');
  if (p3) p3.innerHTML = phase3.map(makeMiniFrameCard).join('');
}

function setMode(mode) {
  state.mode = mode;
  document.querySelectorAll('.segmented-btn').forEach(btn => {
    btn.classList.toggle('active', btn.dataset.mode === mode);
  });
  document.getElementById('showcaseView').classList.toggle('active', mode === 'showcase');
  document.getElementById('prototypeView').style.display = mode === 'prototype' ? 'flex' : 'none';
  document.getElementById('screenJumper').style.display = mode === 'prototype' ? 'inline-flex' : 'none';
  document.getElementById('specView').classList.toggle('active', mode === 'spec');

  if (mode === 'showcase') {
    renderShowcaseWall();
  } else if (mode === 'prototype') {
    renderLiveScreens();
  }
}

function goToScreen(screenName) {
  closeSheet();
  clearInterval(state.genTimer);
  if (screenName === 'home' || screenName === 'profile') {
    state.lastTab = screenName;
  }
  state.screen = screenName;
  if (screenName === 'generating') state.genStep = 2;
  renderLiveScreens();
}

function runGenerationFlow() {
  if (!state.builder.destination.trim()) {
    showToast('请先输入目的地');
    return;
  }
  closeSheet();
  clearInterval(state.genTimer);
  state.screen = 'generating';
  state.genStep = 0;
  renderLiveScreens();

  state.genTimer = setInterval(() => {
    state.genStep += 1;
    if (state.genStep <= 3) {
      document.getElementById('screen-generating').innerHTML = buildGeneratingMarkup(state.genStep);
    } else {
      clearInterval(state.genTimer);
      const newTrip = generateCustomTrip(state.builder);
      state.trips.unshift(newTrip);
      state.activeTripId = newTrip.id;
      state.activeDayIndex = 0;
      state.selectedPinIndex = 0;
      saveTrips();
      state.screen = 'detail';
      renderLiveScreens();
      showToast(`AI 已定制「${newTrip.destination}」${newTrip.daysCount}日行程`);
    }
  }, 600);
}

// === Chat & Voice Actions ===
function handleSendChat(customText) {
  const input = document.getElementById('chatTextInput');
  const text = (customText ?? input?.value ?? '').trim();
  if (!text) return;

  const parsed = parseNaturalLanguagePrompt(text);
  state.builder = {
    ...state.builder,
    ...parsed,
    inputSource: 'text'
  };

  state.chatMessages.push({ role: 'user', text });
  state.chatMessages.push({
    role: 'ai',
    text: `明白！已从你的描述里解析出「${parsed.destination} · ${parsed.daysCount}天 · ${parsed.rhythm}」，确认无误即可一键生成完整行程：`,
    parsed
  });

  renderLiveScreens();
  const scroll = document.getElementById('chatScrollArea');
  if (scroll) scroll.scrollTop = scroll.scrollHeight;
}

function applyVoiceToBuilder() {
  const parsed = parseNaturalLanguagePrompt(state.voice.transcript);
  state.builder = {
    ...state.builder,
    ...parsed,
    inputSource: 'voice'
  };
  goToScreen('confirm');
  showToast('已解析语音内容，可核对微调');
}

function applyAiQuickTweak(customText) {
  const input = document.getElementById('aiTweakInput');
  const text = (customText ?? input?.value ?? '').trim();
  if (!text) {
    showToast('请输入微调指令，如“下午加一家海景咖啡馆”');
    return;
  }
  const trip = getActiveTrip();
  const day = trip?.days[state.activeDayIndex];
  if (!day) return;

  const isFood = /咖啡|吃|餐厅|美食|甜点|下午茶|火锅/.test(text);
  day.nodes.push({
    id: `ai-add-${Date.now()}`,
    time: '16:30',
    category: isFood ? 'food' : 'sight',
    title: text.length > 14 ? `AI 精选：${text.slice(0, 12)}…` : `AI 精选：${text}`,
    desc: `根据你的即时指令「${text}」顺路加入，已自动平衡当日步行节奏。`,
    duration: '约 1.5 小时',
    cost: isFood ? 95 : 40,
    transitToNext: '',
    note: 'AI 追问微调新增',
    alternatives: []
  });
  saveTrips();
  renderLiveScreens();
  showToast('AI 已为你把新安排加入当日行程');
}

// === Bottom Sheets ===
function openSheet(html) {
  document.getElementById('sheetPanel').innerHTML = `<div class="sheet-handle"></div>${html}`;
  document.getElementById('sheetBackdrop').classList.add('open');
}

function closeSheet() {
  document.getElementById('sheetBackdrop').classList.remove('open');
}

function openNodeEditSheet(nodeIdx) {
  const trip = getActiveTrip();
  const day = trip.days[state.activeDayIndex];
  const node = day.nodes[nodeIdx];
  if (!node) return;
  const alts = node.alternatives || [];

  openSheet(`
    <div class="sheet-header">
      <h3 class="sheet-title">微调行程节点</h3>
      <button class="sheet-close" data-close-sheet>${ICONS.close}</button>
    </div>

    <div class="sheet-action-row">
      <button class="outline-btn" data-move-node="${nodeIdx}" data-dir="-1" ${nodeIdx === 0 ? 'disabled' : ''}>${ICONS.up} 提前顺序</button>
      <button class="outline-btn" data-move-node="${nodeIdx}" data-dir="1" ${nodeIdx === day.nodes.length - 1 ? 'disabled' : ''}>${ICONS.down} 延后顺序</button>
    </div>

    ${alts.length ? `
      <div class="sheet-section-title">AI 推荐同顺路备选</div>
      <div class="alt-list">
        ${alts.map((alt, aIdx) => `
          <button class="alt-item" data-swap-node="${nodeIdx}" data-alt-idx="${aIdx}">
            <div>
              <div class="alt-name">${escapeHtml(alt.title)}</div>
              <div class="alt-desc">${escapeHtml(alt.desc)}</div>
            </div>
            <span class="alt-swap-tag">替换</span>
          </button>
        `).join('')}
      </div>
    ` : ''}

    <div class="sheet-section-title">编辑时间、花费与备注</div>
    <div class="sheet-form-grid">
      <input class="sheet-input" id="editTimeInput" type="text" value="${escapeHtml(node.time)}" placeholder="时间" />
      <input class="sheet-input" id="editCostInput" type="number" min="0" value="${Number(node.cost) || 0}" placeholder="花费 ¥" />
    </div>
    <input class="sheet-input" id="editNoteInput" type="text" value="${escapeHtml(node.note || '')}" placeholder="个人备注（如：提前订窗边位）" style="margin-bottom:12px;" />
    <button class="primary-cta" style="height:44px;font-size:14px;" data-save-node="${nodeIdx}">保存修改</button>
    <button class="danger-btn" data-delete-node="${nodeIdx}">移除该节点</button>
  `);
}

function openAddNodeSheet() {
  openSheet(`
    <div class="sheet-header">
      <h3 class="sheet-title">添加自定义节点</h3>
      <button class="sheet-close" data-close-sheet>${ICONS.close}</button>
    </div>
    <div class="quick-chips" style="margin-top:0;margin-bottom:12px;">
      <button class="chip selected" data-new-cat="sight">景点</button>
      <button class="chip" data-new-cat="food">美食</button>
      <button class="chip" data-new-cat="transit">交通</button>
      <button class="chip" data-new-cat="stay">住宿</button>
    </div>
    <div class="sheet-form-grid">
      <input class="sheet-input" id="newNodeTime" type="text" value="16:00" placeholder="时间" />
      <input class="sheet-input" id="newNodeCost" type="number" min="0" value="80" placeholder="花费 ¥" />
    </div>
    <input class="sheet-input" id="newNodeTitle" type="text" placeholder="地点名称（如：临海独立书店）" style="margin-bottom:8px;" />
    <input class="sheet-input" id="newNodeDesc" type="text" placeholder="简短亮点或理由（选填）" style="margin-bottom:14px;" />
    <button class="primary-cta" style="height:44px;font-size:14px;" data-confirm-add-node>添加到当日时间轴</button>
  `);
}

function openShareSheet() {
  const trip = getActiveTrip();
  if (!trip) return;
  const plainText = [
    `【晴途 AI 定制行程】${trip.destination}（${trip.daysCount}天 · ${trip.rhythm}）`,
    `日期：${formatDateRange(trip.startDate, trip.daysCount)} | 参考预算：¥${trip.budget}`,
    '',
    ...trip.days.map(d => [
      `Day ${d.dayNum} · ${d.title}`,
      ...d.nodes.map(n => `  ${n.time}  ${n.title}（${n.duration}${n.cost ? ` · 约¥${n.cost}` : ''}）`)
    ].join('\n'))
  ].join('\n');

  openSheet(`
    <div class="sheet-header">
      <h3 class="sheet-title">导出行程文本</h3>
      <button class="sheet-close" data-close-sheet>${ICONS.close}</button>
    </div>
    <textarea class="note-textarea" id="shareTextPreview" style="min-height:190px;font-size:12px;margin-bottom:14px;" readonly>${escapeHtml(plainText)}</textarea>
    <button class="primary-cta" style="height:44px;font-size:14px;" data-copy-share>一键复制完整行程</button>
  `);
}

function openAiLauncherSheet() {
  openSheet(`
    <div class="sheet-header">
      <h3 class="sheet-title">晴羽 AI · 开始新行程</h3>
      <button class="sheet-close" data-close-sheet>${ICONS.close}</button>
    </div>

    <div class="launcher-grid">
      <button class="launcher-card voice" data-action="go-voice">
        <span class="launcher-icon">${ICONS.mic}</span>
        <div>
          <div class="launcher-title">语音直说</div>
          <div class="launcher-sub">开口说想法，实时转写并识别偏好</div>
        </div>
      </button>
      <button class="launcher-card chat" data-action="go-chat">
        <span class="launcher-icon">${ICONS.keyboard}</span>
        <div>
          <div class="launcher-title">文字对话</div>
          <div class="launcher-sub">多轮聊目的地、天数与预算细节</div>
        </div>
      </button>
    </div>

    <div class="sheet-section-title" style="margin-top:0;">快捷灵感一句话</div>
    <div class="welcome-prompts" style="margin-bottom:12px;">
      <button class="welcome-prompt-row" data-welcome-prompt="下个月想和对象去冲绳玩 4 天，预算 8000，不想早起想看海喝咖啡">
        <span>“下个月去冲绳 4 天，预算 8000，不想早起”</span>
        ${ICONS.arrowRight}
      </button>
      <button class="welcome-prompt-row" data-welcome-prompt="想和朋友去阿勒泰玩 5 天，预算 9000，想看禾木晨雾和喀纳斯蓝水">
        <span>“和朋友去阿勒泰 5 天，看禾木晨雾和雪山”</span>
        ${ICONS.arrowRight}
      </button>
    </div>

    <button class="secondary-cta" style="height:42px;font-size:13px;" data-action="go-welcome">
      ${ICONS.birdSm} 前往欢迎灵感首屏
    </button>
  `);
}

function openSocialShareSheet() {
  const trip = getActiveTrip();
  if (!trip) return;
  const { total } = computeBudgetBreakdown(trip);
  const stopCount = trip.days.reduce((sum, d) => sum + d.nodes.length, 0);

  openSheet(`
    <div class="sheet-header">
      <h3 class="sheet-title">分享专属行程</h3>
      <button class="sheet-close" data-close-sheet>${ICONS.close}</button>
    </div>

    <div class="social-poster-card">
      <div class="social-poster-top">
        <span class="social-poster-brand">${ICONS.birdSm} 晴途 AI 定制攻略</span>
        <span class="social-poster-badge">${formatDateRange(trip.startDate, trip.daysCount)}</span>
      </div>
      <h4 class="social-poster-title">${escapeHtml(trip.destination)} · ${trip.daysCount}日${escapeHtml(trip.rhythm)}</h4>
      <p class="social-poster-sub">${escapeHtml(trip.tagline)}</p>
      <div class="social-poster-pills">
        <span class="meta-pill accent">${trip.daysCount} 天 ${stopCount} 站</span>
        <span class="meta-pill">${escapeHtml(trip.companions)}</span>
        <span class="meta-pill">预估 ¥${total.toLocaleString()}</span>
      </div>
    </div>

    <div class="sheet-section-title" style="margin-top:0;">选择分享平台</div>
    <div class="share-channels-grid">
      <button class="share-channel-btn" data-share-channel="wechat">
        <span class="share-channel-icon ch-wechat">${ICONS.wechat}</span>
        <span class="share-channel-name">微信好友</span>
        <span class="share-channel-tag">行程卡片</span>
      </button>
      <button class="share-channel-btn" data-share-channel="moments">
        <span class="share-channel-icon ch-moments">${ICONS.moments}</span>
        <span class="share-channel-name">朋友圈</span>
        <span class="share-channel-tag">精美海报</span>
      </button>
      <button class="share-channel-btn" data-share-channel="xiaohongshu">
        <span class="share-channel-icon ch-xhs">${ICONS.xiaohongshu}</span>
        <span class="share-channel-name">小红书</span>
        <span class="share-channel-tag">攻略笔记</span>
      </button>
      <button class="share-channel-btn" data-share-channel="poster">
        <span class="share-channel-icon ch-poster">${ICONS.poster}</span>
        <span class="share-channel-name">保存长图</span>
        <span class="share-channel-tag">高清原图</span>
      </button>
    </div>

    <div class="share-xhs-tip">
      <span style="flex-shrink:0;margin-top:1px;">${ICONS.sparkle}</span>
      <span>分享到小红书时，将自动生成带时间轴与预算拆解的种草笔记文案及话题标签，一键发布更省心。</span>
    </div>
  `);
}

function bindConfirmInputs() {
  const destInput = document.getElementById('destInput');
  if (destInput) {
    destInput.addEventListener('input', e => {
      state.builder.destination = e.target.value;
      const sum = document.getElementById('builderSummary');
      if (sum) sum.textContent = `${state.builder.destination || '未填写'} · ${state.builder.daysCount}天 · ${state.builder.companions} · ¥${state.builder.budget.toLocaleString()}`;
    });
  }
  const dateInput = document.getElementById('startDateInput');
  if (dateInput) {
    dateInput.addEventListener('change', e => {
      state.builder.startDate = e.target.value;
      renderLiveScreens();
    });
  }
  const slider = document.getElementById('budgetSlider');
  if (slider) {
    slider.addEventListener('input', e => {
      state.builder.budget = Number(e.target.value);
      const valEl = document.getElementById('budgetValLabel');
      if (valEl) valEl.textContent = `¥${state.builder.budget.toLocaleString()}`;
      const tierEl = slider.previousElementSibling?.querySelector('.budget-tier');
      if (tierEl) tierEl.textContent = getBudgetTier(state.builder.budget);
    });
  }
  const chatInput = document.getElementById('chatTextInput');
  if (chatInput) {
    chatInput.addEventListener('keydown', e => {
      if (e.key === 'Enter') handleSendChat();
    });
  }
  const tweakInput = document.getElementById('aiTweakInput');
  if (tweakInput) {
    tweakInput.addEventListener('keydown', e => {
      if (e.key === 'Enter') applyAiQuickTweak();
    });
  }
}

// === Global Event Delegation ===
document.addEventListener('click', e => {
  const target = e.target;

  // Showcase hero buttons
  if (target.closest('#heroStartPrototype')) {
    setMode('prototype');
    goToScreen('welcome');
    return;
  }
  if (target.closest('#heroTryVoice')) {
    setMode('prototype');
    goToScreen('voice');
    return;
  }

  // Studio mode switcher
  const modeBtn = target.closest('.segmented-btn');
  if (modeBtn) {
    setMode(modeBtn.dataset.mode);
    return;
  }

  // Screen jumper
  const jumpBtn = target.closest('.jump-btn');
  if (jumpBtn) {
    setMode('prototype');
    goToScreen(jumpBtn.dataset.screen);
    return;
  }

  // Click any card on 8-screen Showcase Wall -> enter interactive mode on that screen
  const boardCard = target.closest('[data-jump-from-board]');
  if (boardCard) {
    setMode('prototype');
    goToScreen(boardCard.dataset.jumpFromBoard);
    return;
  }

  // Close sheet
  if (target.id === 'sheetBackdrop' || target.closest('[data-close-sheet]')) {
    closeSheet();
    return;
  }

  // Welcome quick start prompt
  const quickStart = target.closest('[data-quick-start]');
  if (quickStart) {
    const txt = quickStart.dataset.quickStart;
    state.chatMessages = [INITIAL_CHAT_MESSAGES[0]];
    goToScreen('chat');
    handleSendChat(txt);
    return;
  }

  // Chat quick preset
  const chatPreset = target.closest('[data-chat-preset]');
  if (chatPreset) {
    handleSendChat(chatPreset.dataset.chatPreset);
    return;
  }

  // Voice sample preset
  const voiceSample = target.closest('[data-voice-sample]');
  if (voiceSample) {
    const preset = VOICE_PRESETS[Number(voiceSample.dataset.voiceSample)];
    if (preset) {
      state.voice.transcript = preset.text;
      state.voice.listening = true;
      renderLiveScreens();
      showToast(`已模拟语音：「${preset.label}」`);
    }
    return;
  }

  // Delete trip
  const delTrip = target.closest('[data-delete-trip]');
  if (delTrip) {
    e.stopPropagation();
    const id = delTrip.dataset.deleteTrip;
    state.trips = state.trips.filter(t => t.id !== id);
    if (state.activeTripId === id) state.activeTripId = state.trips[0]?.id || null;
    saveTrips();
    renderLiveScreens();
    showToast('已删除该行程');
    return;
  }

  // Open trip detail
  const openTrip = target.closest('[data-open-trip]');
  if (openTrip) {
    state.activeTripId = openTrip.dataset.openTrip;
    state.activeDayIndex = 0;
    state.selectedPinIndex = 0;
    goToScreen('detail');
    return;
  }

  // Route map pin click
  const pinEl = target.closest('[data-select-pin]');
  if (pinEl) {
    state.selectedPinIndex = Number(pinEl.dataset.selectPin);
    renderLiveScreens();
    return;
  }

  // Overview day switch
  const ovDay = target.closest('[data-overview-day]');
  if (ovDay) {
    state.activeDayIndex = Number(ovDay.dataset.overviewDay);
    state.selectedPinIndex = 0;
    renderLiveScreens();
    return;
  }

  // Primary Actions
  const actionEl = target.closest('[data-action]');
  if (actionEl) {
    const act = actionEl.dataset.action;
    if (act === 'go-welcome') goToScreen('welcome');
    if (act === 'go-home') goToScreen('home');
    if (act === 'go-profile') goToScreen('profile');
    if (act === 'go-login-from-profile') {
      state.loginForm.fromProfile = true;
      state.loginForm.error = '';
      goToScreen('login');
    }
    if (act === 'go-splash-replay' || act === 'replay-splash') {
      goToScreen('splash');
      showToast('正在重播「晴羽启航」首次开屏动效');
    }
    if (act === 'splash-skip') {
      state.loginForm.fromProfile = false;
      goToScreen(state.auth.loggedIn ? 'welcome' : 'login');
    }
    if (act === 'guest-login') {
      state.auth.loggedIn = false;
      state.loginForm.fromProfile = false;
      goToScreen('welcome');
      showToast('已进入游客体验模式，可随时在「我的」登录同步');
    }
    if (act === 'toggle-login-agree') {
      state.loginForm.agreed = !state.loginForm.agreed;
      state.loginForm.error = '';
      renderLiveScreens();
    }
    if (act === 'send-sms-code') {
      const phone = (document.getElementById('loginPhoneInput')?.value || state.loginForm.phone).trim();
      state.loginForm.phone = phone;
      if (!/^1\d{10}$/.test(phone)) {
        state.loginForm.error = '请输入正确的 11 位中国大陆手机号';
        renderLiveScreens();
        return;
      }
      state.loginForm.error = '';
      state.loginForm.countdown = 60;
      clearInterval(state.loginTimer);
      renderLiveScreens();
      showToast('验证码已发送（演示环境输入任意 6 位数字即可）');
      state.loginTimer = setInterval(() => {
        state.loginForm.countdown -= 1;
        if (state.loginForm.countdown <= 0) {
          clearInterval(state.loginTimer);
          state.loginForm.countdown = 0;
        }
        if (state.screen === 'login') renderLiveScreens();
      }, 1000);
    }
    if (act === 'oauth-wechat' || act === 'oauth-apple') {
      showToast('暂未开放，请先使用手机号登录');
      return;
    }
    if (act === 'submit-phone-login') {
      if (!state.loginForm.agreed) {
        openConsentInterceptSheet(act);
        return;
      }
      completePrototypeLogin(act);
    }
    if (act === 'open-legal-terms') openLegalSheet('terms');
    if (act === 'open-legal-privacy') openLegalSheet('privacy');
    if (act === 'open-quota-info') openQuotaSheet();
    if (act === 'open-edit-profile') openEditProfileSheet();
    if (act === 'open-mic-privacy') showToast('麦克风权限已开启 · 语音仅内存流式转写，绝不落盘');
    if (act === 'open-about') showToast('晴途 QingTu v0.1.0 · 轻盈自由的 AI 旅行计划助手');
    if (act === 'logout-account') {
      state.auth.loggedIn = false;
      state.loginForm.fromProfile = false;
      goToScreen('login');
      showToast('已退出登录');
    }
    if (act === 'open-delete-account') openDeleteAccountSheet();
    if (act === 'cycle-home-city') {
      const cities = ['上海', '北京', '杭州', '深圳', '成都'];
      const next = cities[(cities.indexOf(state.profilePrefs.homeCity) + 1) % cities.length];
      state.profilePrefs.homeCity = next;
      renderLiveScreens();
      showToast(`常驻出发城市已设为「${next}」`);
    }
    if (act === 'cycle-budget-tier') {
      const tiers = ['轻巧经济', '舒适品质', '精致轻奢', '奢享定制'];
      const next = tiers[(tiers.indexOf(state.profilePrefs.budgetTier) + 1) % tiers.length];
      state.profilePrefs.budgetTier = next;
      renderLiveScreens();
      showToast(`常用预算档位已设为「${next}」`);
    }
    if (act === 'restore-favorites') {
      state.favorites = [
        { id: 'fav-okinawa', destination: '日本 · 冲绳', daysCount: 4, budget: 8000, companions: '情侣双人', rhythm: '松弛慢游', artKey: 'custom', tagline: '果冻海边发呆、落日咖啡与阿古猪料理', styles: ['自然风光', '咖啡逛店', '地道美食'] },
        { id: 'fav-dali', destination: '云南 · 大理', daysCount: 3, budget: 3800, companions: '好友结伴', rhythm: '松弛慢游', artKey: 'dali', tagline: '洱海骑行吹风、喜洲稻田咖啡与苍山脚下慢游', styles: ['自然风光', '摄影出片', '咖啡逛店'] }
      ];
      renderLiveScreens();
      showToast('已恢复默认收藏灵感');
    }
    if (act === 'go-back-tab') goToScreen(state.lastTab || 'home');
    if (act === 'go-chat') goToScreen('chat');
    if (act === 'go-voice') goToScreen('voice');
    if (act === 'go-confirm') goToScreen('confirm');
    if (act === 'go-detail') goToScreen('detail');
    if (act === 'go-overview') goToScreen('overview');
    if (act === 'open-ai-launcher') openAiLauncherSheet();
    if (act === 'send-chat') handleSendChat();
    if (act === 'finish-voice') applyVoiceToBuilder();
    if (act === 'generate-plan') runGenerationFlow();
    if (act === 'open-add-node') openAddNodeSheet();
    if (act === 'open-share') openShareSheet();
    if (act === 'open-social-share') openSocialShareSheet();
    if (act === 'apply-ai-tweak') applyAiQuickTweak();
    if (act === 'voice-tweak') applyAiQuickTweak('下午顺路增加一家临海独立咖啡馆');
    if (act === 'shuffle-day') {
      const trip = getActiveTrip();
      const day = trip?.days[state.activeDayIndex];
      if (day) {
        let swapped = 0;
        day.nodes.forEach(n => {
          if (n.alternatives && n.alternatives.length > 0) {
            const alt = n.alternatives.shift();
            n.alternatives.push({ title: n.title, desc: n.desc, cost: n.cost, duration: n.duration });
            n.title = alt.title; n.desc = alt.desc; n.cost = alt.cost; n.duration = alt.duration;
            swapped++;
          }
        });
        saveTrips();
        renderLiveScreens();
        showToast(swapped > 0 ? '已切换当日备选方案' : '当前已是精选方案，可点击单节点微调');
      }
    }
    return;
  }

  // Confirm screen picks
  const pickDest = target.closest('[data-pick-dest]');
  if (pickDest) { state.builder.destination = pickDest.dataset.pickDest; renderLiveScreens(); return; }

  const daysBtn = target.closest('[data-days-delta]');
  if (daysBtn) { state.builder.daysCount = Math.max(1, Math.min(10, state.builder.daysCount + Number(daysBtn.dataset.daysDelta))); renderLiveScreens(); return; }

  const pickComp = target.closest('[data-pick-companion]');
  if (pickComp) { state.builder.companions = pickComp.dataset.pickCompanion; renderLiveScreens(); return; }

  const pickRhythm = target.closest('[data-pick-rhythm]');
  if (pickRhythm) { state.builder.rhythm = pickRhythm.dataset.pickRhythm; renderLiveScreens(); return; }

  const toggleStyle = target.closest('[data-toggle-style]');
  if (toggleStyle) {
    const tag = toggleStyle.dataset.toggleStyle;
    const idx = state.builder.styles.indexOf(tag);
    if (idx >= 0) state.builder.styles.splice(idx, 1);
    else state.builder.styles.push(tag);
    renderLiveScreens();
    return;
  }

  // Detail day tabs
  const dayTab = target.closest('[data-select-day]');
  if (dayTab) { state.activeDayIndex = Number(dayTab.dataset.selectDay); state.selectedPinIndex = 0; renderLiveScreens(); return; }

  // Node edit sheet triggers
  const editNodeBtn = target.closest('[data-edit-node]');
  if (editNodeBtn) { openNodeEditSheet(Number(editNodeBtn.dataset.editNode)); return; }

  const moveBtn = target.closest('[data-move-node]');
  if (moveBtn) {
    const idx = Number(moveBtn.dataset.moveNode);
    const dir = Number(moveBtn.dataset.dir);
    const nodes = getActiveTrip().days[state.activeDayIndex].nodes;
    const nextIdx = idx + dir;
    if (nextIdx >= 0 && nextIdx < nodes.length) {
      const tA = nodes[idx].time; const tB = nodes[nextIdx].time;
      [nodes[idx], nodes[nextIdx]] = [nodes[nextIdx], nodes[idx]];
      nodes[idx].time = tA; nodes[nextIdx].time = tB;
      saveTrips(); renderLiveScreens(); openNodeEditSheet(nextIdx);
      showToast('已调整顺序');
    }
    return;
  }

  const swapBtn = target.closest('[data-swap-node]');
  if (swapBtn) {
    const nIdx = Number(swapBtn.dataset.swapNode);
    const aIdx = Number(swapBtn.dataset.altIdx);
    const node = getActiveTrip().days[state.activeDayIndex].nodes[nIdx];
    const alt = node.alternatives[aIdx];
    if (alt) {
      const prev = { title: node.title, desc: node.desc, cost: node.cost, duration: node.duration };
      node.title = alt.title; node.desc = alt.desc; node.cost = alt.cost; node.duration = alt.duration;
      node.alternatives[aIdx] = prev;
      saveTrips(); renderLiveScreens(); closeSheet();
      showToast(`已替换为「${node.title}」`);
    }
    return;
  }

  const saveNode = target.closest('[data-save-node]');
  if (saveNode) {
    const node = getActiveTrip().days[state.activeDayIndex].nodes[Number(saveNode.dataset.saveNode)];
    if (node) {
      node.time = document.getElementById('editTimeInput').value.trim() || node.time;
      node.cost = Math.max(0, Number(document.getElementById('editCostInput').value) || 0);
      node.note = document.getElementById('editNoteInput').value.trim();
      saveTrips(); renderLiveScreens(); closeSheet();
      showToast('已保存节点修改');
    }
    return;
  }

  const delNode = target.closest('[data-delete-node]');
  if (delNode) {
    const day = getActiveTrip().days[state.activeDayIndex];
    if (day.nodes.length <= 1) { showToast('每天至少保留 1 个行程点'); return; }
    day.nodes.splice(Number(delNode.dataset.deleteNode), 1);
    saveTrips(); renderLiveScreens(); closeSheet();
    showToast('已移除节点');
    return;
  }

  const newCat = target.closest('[data-new-cat]');
  if (newCat) {
    document.querySelectorAll('[data-new-cat]').forEach(b => b.classList.remove('selected'));
    newCat.classList.add('selected');
    return;
  }

  if (target.closest('[data-confirm-add-node]')) {
    const title = document.getElementById('newNodeTitle').value.trim();
    if (!title) { showToast('请输入地点名称'); return; }
    const cat = document.querySelector('[data-new-cat].selected')?.dataset.newCat || 'sight';
    const time = document.getElementById('newNodeTime').value.trim() || '16:00';
    const cost = Math.max(0, Number(document.getElementById('newNodeCost').value) || 0);
    const desc = document.getElementById('newNodeDesc').value.trim() || '个人自定义添加的精选点位。';
    getActiveTrip().days[state.activeDayIndex].nodes.push({
      id: `custom-${Date.now()}`, time, category: cat, title, desc, duration: '约 1.5 小时', cost, transitToNext: '', note: '自定义添加', alternatives: []
    });
    saveTrips(); renderLiveScreens(); closeSheet();
    showToast(`已添加「${title}」`);
    return;
  }

  if (target.closest('[data-copy-share]')) {
    const ta = document.getElementById('shareTextPreview');
    if (ta) {
      navigator.clipboard?.writeText(ta.value).catch(() => { ta.select(); document.execCommand('copy'); });
      closeSheet();
      showToast('行程文本已复制到剪贴板');
    }
    return;
  }

  const shareChannel = target.closest('[data-share-channel]');
  if (shareChannel) {
    const ch = shareChannel.dataset.shareChannel;
    const trip = getActiveTrip();
    if (ch === 'wechat') {
      closeSheet();
      showToast(`已生成「${trip?.destination || '专属行程'}」微信卡片，可发给同行好友`);
    } else if (ch === 'moments') {
      closeSheet();
      showToast('已生成朋友圈精简海报，前往微信一键发布');
    } else if (ch === 'xiaohongshu') {
      const noteText = `✨ ${trip?.destination || ''} ${trip?.daysCount || 3}天${trip?.rhythm || '慢游'}攻略（人均¥${trip?.budget || 5000}）\n${trip?.tagline || ''}\n#晴途AI旅行 #旅行攻略 #说走就走`;
      navigator.clipboard?.writeText(noteText).catch(() => {});
      closeSheet();
      showToast('已生成小红书攻略图文并复制笔记文案');
    } else if (ch === 'poster') {
      closeSheet();
      showToast('高清行程长图已保存至相册');
    }
    return;
  }

  // Profile screen interactions (Screen 09)
  const prefRhythm = target.closest('[data-pref-rhythm]');
  if (prefRhythm) {
    state.profilePrefs.rhythm = prefRhythm.dataset.prefRhythm;
    state.builder.rhythm = prefRhythm.dataset.prefRhythm;
    renderLiveScreens();
    showToast(`默认行程节奏已设为「${state.profilePrefs.rhythm}」`);
    return;
  }

  const toggleHabit = target.closest('[data-toggle-habit]');
  if (toggleHabit) {
    const h = toggleHabit.dataset.toggleHabit;
    const idx = state.profilePrefs.habits.indexOf(h);
    if (idx >= 0) state.profilePrefs.habits.splice(idx, 1);
    else state.profilePrefs.habits.push(h);
    renderLiveScreens();
    return;
  }

  const removeFav = target.closest('[data-remove-fav]');
  if (removeFav) {
    const id = removeFav.dataset.removeFav;
    state.favorites = state.favorites.filter(f => f.id !== id);
    renderLiveScreens();
    showToast('已移除该收藏灵感');
    return;
  }

  const openFav = target.closest('[data-open-fav]');
  if (openFav) {
    const fav = state.favorites.find(f => f.id === openFav.dataset.openFav);
    if (fav) {
      state.builder = {
        ...state.builder,
        destination: fav.destination,
        daysCount: fav.daysCount,
        budget: fav.budget,
        companions: fav.companions,
        rhythm: fav.rhythm,
        styles: [...fav.styles],
        customNote: fav.tagline,
        inputSource: 'text'
      };
      goToScreen('confirm');
      showToast(`已套用收藏灵感「${fav.destination}」，可直接微调生成`);
    }
  }

  if (target.closest('[data-confirm-edit-profile]')) {
    const nick = document.getElementById('editProfileName')?.value.trim();
    if (nick) state.auth.nickname = nick;
    closeSheet();
    renderLiveScreens();
    showToast('个人资料已更新');
    return;
  }

  if (target.closest('[data-confirm-delete-account]')) {
    state.auth.loggedIn = false;
    state.auth.phone = '';
    state.trips = [];
    closeSheet();
    goToScreen('login');
    showToast('账号及云端数据已永久清除');
    return;
  }

  const agreeContinue = target.closest('[data-agree-and-login]');
  if (agreeContinue) {
    state.loginForm.agreed = true;
    closeSheet();
    completePrototypeLogin(agreeContinue.dataset.agreeAndLogin);
    return;
  }
});

function bindLoginInputs() {
  const phoneInput = document.getElementById('loginPhoneInput');
  if (phoneInput) {
    phoneInput.oninput = e => {
      state.loginForm.phone = e.target.value.replace(/\D/g, '').slice(0, 11);
      state.loginForm.error = '';
    };
  }
  const codeInput = document.getElementById('loginCodeInput');
  if (codeInput) {
    codeInput.oninput = e => {
      state.loginForm.code = e.target.value.replace(/\D/g, '').slice(0, 6);
      state.loginForm.error = '';
    };
  }
}

function completePrototypeLogin(act) {
  if (act === 'submit-phone-login') {
    const phone = (document.getElementById('loginPhoneInput')?.value || state.loginForm.phone).trim();
    const code = (document.getElementById('loginCodeInput')?.value || state.loginForm.code).trim();
    if (!/^1\d{10}$/.test(phone)) {
      state.loginForm.error = '请输入正确的 11 位手机号';
      renderLiveScreens();
      return;
    }
    if (code.length !== 6) {
      state.loginForm.error = '请输入 6 位数字验证码';
      renderLiveScreens();
      return;
    }
    state.auth.phone = `${phone.slice(0, 3)}****${phone.slice(7)}`;
  } else if (act === 'oauth-wechat') {
    state.auth.phone = '微信已绑定';
  } else if (act === 'oauth-apple') {
    state.auth.phone = 'Apple ID 已绑定';
  }
  state.auth.loggedIn = true;
  state.loginForm.error = '';
  const target = state.loginForm.fromProfile ? 'profile' : 'welcome';
  state.loginForm.fromProfile = false;
  goToScreen(target);
  showToast('登录成功，行程与出行偏好已同步至云端');
}

function openConsentInterceptSheet(pendingAct) {
  openSheet('同意协议并继续登录', `
    <p style="font-size:13px;line-height:1.6;color:var(--ink-secondary);margin:0 0 14px;">
      为了保障你的账号与行程数据安全，请先阅读并同意晴途的《用户协议》与《隐私政策》。语音输入仅在内存流式转写，绝不落盘存储。
    </p>
    <div style="display:flex;gap:10px;">
      <button class="secondary-cta" style="flex:1;height:44px;font-size:13.5px;" data-close-sheet>暂不同意</button>
      <button class="primary-cta" style="flex:1.4;height:44px;font-size:13.5px;" data-agree-and-login="${pendingAct}">同意并继续</button>
    </div>
  `);
}

function openLegalSheet(kind) {
  const title = kind === 'terms' ? '晴途用户协议' : '晴途隐私政策';
  const body = kind === 'terms'
    ? '晴途 QingTu 专注于 AI 旅行行程定制服务。AI 生成的景点营业时间、票价与交通耗时均为参考值，出行前请以官方实时信息为准。我们提供每日免费调用额度，请勿进行自动化刷量。'
    : '我们遵循数据最小化原则：1）语音识别音频仅在内存实时流式转发，绝不保存录音文件；2）行程与偏好仅用于为你提供个性化规划与跨设备同步；3）你可随时在「我的 → 注销账号并清除数据」中一键永久删除全部个人数据。';
  openSheet(title, `
    <p style="font-size:13px;line-height:1.7;color:var(--ink-secondary);margin:0 0 14px;">${body}</p>
    <button class="primary-cta" style="width:100%;height:44px;font-size:13.5px;" data-close-sheet>我知道了</button>
  `);
}

function openQuotaSheet() {
  openSheet('每日 AI 免费额度', `
    <div style="display:flex;flex-direction:column;gap:12px;margin-bottom:14px;">
      <div>
        <div style="display:flex;justify-content:space-between;font-size:13px;"><strong>行程生成</strong><span style="color:var(--blue-600);font-weight:700;">剩余 5 / 5 次</span></div>
        <div class="quota-bar-track"><div class="quota-bar-fill" style="width:100%;"></div></div>
      </div>
      <div>
        <div style="display:flex;justify-content:space-between;font-size:13px;"><strong>AI 追问微调</strong><span style="color:var(--blue-600);font-weight:700;">剩余 28 / 30 次</span></div>
        <div class="quota-bar-track"><div class="quota-bar-fill" style="width:93%;"></div></div>
      </div>
      <div>
        <div style="display:flex;justify-content:space-between;font-size:13px;"><strong>实时语音识别</strong><span style="color:var(--blue-600);font-weight:700;">剩余 30 / 30 次（≤60秒/次）</span></div>
        <div class="quota-bar-track"><div class="quota-bar-fill" style="width:100%;"></div></div>
      </div>
    </div>
    <p style="font-size:11.5px;color:var(--ink-tertiary);margin:0 0 12px;">所有额度将于每日 00:00 自动重置。</p>
    <button class="primary-cta" style="width:100%;height:42px;font-size:13px;" data-close-sheet>知道了</button>
  `);
}

function openEditProfileSheet() {
  openSheet('编辑个人资料', `
    <div style="margin-bottom:12px;">
      <div style="font-size:12px;color:var(--ink-secondary);margin-bottom:6px;">旅行昵称</div>
      <div class="login-field" style="margin-bottom:0;">
        <input class="login-input" id="editProfileName" maxlength="16" value="${escapeHtml(state.auth.nickname)}" placeholder="输入你的昵称" />
      </div>
    </div>
    <button class="primary-cta" style="width:100%;height:44px;font-size:13.5px;" data-confirm-edit-profile>保存资料</button>
  `);
}

function openDeleteAccountSheet() {
  openSheet('注销账号并清除数据', `
    <p style="font-size:13px;line-height:1.6;color:var(--ink-secondary);margin:0 0 14px;">
      注销后将立即调用后端 <code style="font-size:12px;color:#D94848;">DELETE /v1/me</code>，永久清除你的账号、所有已保存行程及出行偏好，操作不可撤销。
    </p>
    <div style="display:flex;gap:10px;">
      <button class="secondary-cta" style="flex:1;height:44px;font-size:13.5px;" data-close-sheet>取消</button>
      <button class="primary-cta" style="flex:1.2;height:44px;font-size:13.5px;background:#D94848;box-shadow:none;" data-confirm-delete-account>确认注销</button>
    </div>
  `);
}

// Initial render: Default directly to the 11-Screen UI Showcase Wall
renderLiveScreens();
renderShowcaseWall();

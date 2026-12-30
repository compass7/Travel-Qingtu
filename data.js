// === Minimalist Glacier-Blue Scenic SVG Artworks ===
const SCENIC_ART = {
  welcome: `
    <svg viewBox="0 0 360 220" fill="none" xmlns="http://www.w3.org/2000/svg" preserveAspectRatio="xMidYMid slice">
      <defs>
        <linearGradient id="welSky" x1="0" y1="0" x2="360" y2="220" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#BDE6FE"/>
          <stop offset="50%" stop-color="#E2F4FF"/>
          <stop offset="100%" stop-color="#F6FBFF"/>
        </linearGradient>
        <linearGradient id="welWave1" x1="180" y1="115" x2="180" y2="220" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#74C4FA" stop-opacity="0.46"/>
          <stop offset="100%" stop-color="#C8EAFF" stop-opacity="0.18"/>
        </linearGradient>
        <linearGradient id="welWave2" x1="180" y1="148" x2="180" y2="220" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#38A3F1" stop-opacity="0.32"/>
          <stop offset="100%" stop-color="#87CCFA" stop-opacity="0.14"/>
        </linearGradient>
        <filter id="birdShadow" x="-20%" y="-20%" width="140%" height="140%">
          <feDropShadow dx="0" dy="8" stdDeviation="7" flood-color="#1F87D8" flood-opacity="0.22"/>
        </filter>
      </defs>
      <rect width="360" height="220" fill="url(#welSky)"/>
      <circle cx="292" cy="48" r="34" fill="#FFFFFF" fill-opacity="0.72"/>
      <ellipse cx="76" cy="54" rx="34" ry="11" fill="#FFFFFF" fill-opacity="0.78"/>
      <ellipse cx="268" cy="108" rx="28" ry="9" fill="#FFFFFF" fill-opacity="0.62"/>
      <path d="M-10 178 Q82 110 176 146 T370 128 L370 230 L-10 230 Z" fill="url(#welWave1)"/>
      <path d="M-10 200 Q112 146 224 174 T370 158 L370 230 L-10 230 Z" fill="url(#welWave2)"/>

      <!-- Airy flight curve trail behind mascot -->
      <path d="M36 164 C96 148, 134 128, 174 102" stroke="#FFFFFF" stroke-width="2.4" stroke-dasharray="5 6" stroke-linecap="round" opacity="0.88"/>
      <path d="M56 176 C108 162, 144 142, 180 116" stroke="#38A3F1" stroke-width="1.6" stroke-dasharray="3 6" stroke-linecap="round" opacity="0.42"/>
      <circle cx="36" cy="164" r="4" fill="#FFFFFF" stroke="#38A3F1" stroke-width="2"/>

      <!-- Soaring White Bird Mascot (Centerpiece - Minimalist Monoline Bird) -->
      <g transform="translate(132, 24) scale(1.16)" filter="url(#birdShadow)">
        <g class="mascot-glide" stroke="#FFFFFF" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round" fill="none">
          <path d="M 70 39 C 74 31, 84 30, 90 37 C 92 38.5, 94 39.5, 96 40 C 92 41, 88.5 43, 86.5 47 C 81.5 61, 72 74, 54 81 C 42 85, 32 85, 23 83"/>
          <path d="M 26 21 C 36 31, 52 35, 64 41 C 74 47, 74 60, 64 64 C 48 67, 31 51, 26 21 Z"/>
          <path d="M 62 50 C 57 61, 52 73, 46.5 82 C 43 88, 39 92, 35 95"/>
        </g>
      </g>
    </svg>
  `,
  kyoto: `
    <svg viewBox="0 0 360 150" fill="none" xmlns="http://www.w3.org/2000/svg" preserveAspectRatio="xMidYMid slice">
      <defs>
        <linearGradient id="kyotoSky" x1="0" y1="0" x2="360" y2="150" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#D7EFFE"/>
          <stop offset="55%" stop-color="#EAF6FF"/>
          <stop offset="100%" stop-color="#F6FBFF"/>
        </linearGradient>
        <linearGradient id="kyotoMt1" x1="180" y1="68" x2="180" y2="150" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#87CCFA" stop-opacity="0.55"/>
          <stop offset="100%" stop-color="#C5E6FD" stop-opacity="0.35"/>
        </linearGradient>
        <linearGradient id="kyotoMt2" x1="180" y1="90" x2="180" y2="150" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#55B4F6" stop-opacity="0.48"/>
          <stop offset="100%" stop-color="#9BD4FB" stop-opacity="0.25"/>
        </linearGradient>
      </defs>
      <rect width="360" height="150" fill="url(#kyotoSky)"/>
      <circle cx="288" cy="46" r="24" fill="#FFFFFF" fill-opacity="0.72"/>
      <path d="M-10 128 Q68 62 154 96 T370 84 L370 160 L-10 160 Z" fill="url(#kyotoMt1)"/>
      <path d="M-10 142 Q96 86 206 114 T370 106 L370 160 L-10 160 Z" fill="url(#kyotoMt2)"/>
      <path d="M236 92 H276 M242 100 H270 M247 92 V124 M265 92 V124" stroke="#2D8EDB" stroke-width="2.6" stroke-linecap="round" opacity="0.65"/>
      <path d="M232 90 Q256 84 280 90" stroke="#2D8EDB" stroke-width="3" stroke-linecap="round" opacity="0.7"/>
    </svg>
  `,
  dali: `
    <svg viewBox="0 0 360 150" fill="none" xmlns="http://www.w3.org/2000/svg" preserveAspectRatio="xMidYMid slice">
      <defs>
        <linearGradient id="daliSky" x1="0" y1="0" x2="0" y2="150" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#CFEBFD"/>
          <stop offset="60%" stop-color="#EBF7FF"/>
          <stop offset="100%" stop-color="#D7EFFD"/>
        </linearGradient>
      </defs>
      <rect width="360" height="150" fill="url(#daliSky)"/>
      <ellipse cx="96" cy="44" rx="34" ry="11" fill="#FFFFFF" fill-opacity="0.75"/>
      <ellipse cx="268" cy="36" rx="28" ry="9" fill="#FFFFFF" fill-opacity="0.6"/>
      <path d="M-10 106 L64 62 L138 92 L222 54 L310 88 L370 72 L370 112 L-10 112 Z" fill="#7CC5F8" fill-opacity="0.42"/>
      <rect y="106" width="360" height="44" fill="#55B4F6" fill-opacity="0.22"/>
      <path d="M40 122 H128 M174 130 H278 M92 138 H162" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" opacity="0.75"/>
    </svg>
  `,
  iceland: `
    <svg viewBox="0 0 360 150" fill="none" xmlns="http://www.w3.org/2000/svg" preserveAspectRatio="xMidYMid slice">
      <defs>
        <linearGradient id="iceSky" x1="0" y1="0" x2="360" y2="150" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#C8E8FC"/>
          <stop offset="50%" stop-color="#DFF2FE"/>
          <stop offset="100%" stop-color="#EFF9FF"/>
        </linearGradient>
        <linearGradient id="aurora" x1="40" y1="10" x2="320" y2="90" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#38A3F1" stop-opacity="0.35"/>
          <stop offset="50%" stop-color="#56D4BE" stop-opacity="0.32"/>
          <stop offset="100%" stop-color="#7AC4FA" stop-opacity="0.1"/>
        </linearGradient>
      </defs>
      <rect width="360" height="150" fill="url(#iceSky)"/>
      <path d="M24 58 Q120 12 204 48 T348 24 L348 64 Q244 82 180 62 T24 84 Z" fill="url(#aurora)"/>
      <path d="M-10 140 L76 74 L144 126 L236 60 L330 132 L370 108 L370 156 L-10 156 Z" fill="#5DB6F5" fill-opacity="0.42"/>
      <path d="M76 74 L94 94 L76 90 L60 95 Z M236 60 L256 84 L236 78 L218 86 Z" fill="#FFFFFF" fill-opacity="0.82"/>
    </svg>
  `,
  custom: `
    <svg viewBox="0 0 360 150" fill="none" xmlns="http://www.w3.org/2000/svg" preserveAspectRatio="xMidYMid slice">
      <defs>
        <linearGradient id="custSky" x1="0" y1="0" x2="360" y2="150" gradientUnits="userSpaceOnUse">
          <stop offset="0%" stop-color="#D4EEFE"/>
          <stop offset="100%" stop-color="#F1F9FF"/>
        </linearGradient>
      </defs>
      <rect width="360" height="150" fill="url(#custSky)"/>
      <circle cx="294" cy="42" r="22" fill="#FFFFFF" fill-opacity="0.78"/>
      <path d="M-10 132 Q88 74 184 102 T370 92 L370 160 L-10 160 Z" fill="#7AC5F9" fill-opacity="0.38"/>
      <path d="M-10 145 Q116 102 222 120 T370 112 L370 160 L-10 160 Z" fill="#38A3F1" fill-opacity="0.24"/>
      <path d="M64 56 Q138 30 226 52" stroke="#38A3F1" stroke-width="1.6" stroke-dasharray="4 5" opacity="0.55"/>
    </svg>
  `
};

// === Voice Input Demo Presets ===
const VOICE_PRESETS = [
  {
    label: '冲绳 4天海岛慢游',
    text: '下个月想和对象去冲绳玩 4 天，预算 8000 左右，不想早起，想看果冻海、喝海边咖啡，吃地道阿古猪。'
  },
  {
    label: '阿勒泰 5天看雪山',
    text: '想和朋友去阿勒泰玩 5 天，预算 9000，节奏张弛有度，想看禾木晨雾和喀纳斯蓝水，顺便拍好看的照片。'
  },
  {
    label: '泉州 3天古早味',
    text: '周末一个人去泉州慢游 3 天，预算 3000，喜欢人文历史和地道美食，避开排长队的网红店。'
  }
];

// === Natural Language Parser for Chinese Text / Voice ===
function parseNaturalLanguagePrompt(rawText) {
  const text = (rawText || '').trim();
  const knownCities = [
    ['京都', '日本 · 京都'],
    ['冲绳', '日本 · 冲绳'],
    ['东京', '日本 · 东京'],
    ['大理', '云南 · 大理'],
    ['丽江', '云南 · 丽江'],
    ['阿勒泰', '新疆 · 阿勒泰'],
    ['泉州', '福建 · 泉州'],
    ['冰岛', '冰岛 · 南岸'],
    ['瑞士', '瑞士 · 琉森'],
    ['成都', '四川 · 成都'],
    ['厦门', '福建 · 厦门'],
    ['青岛', '山东 · 青岛']
  ];

  let destination = '日本 · 冲绳';
  for (const [k, full] of knownCities) {
    if (text.includes(k)) {
      destination = full;
      break;
    }
  }

  // Extract days
  let daysCount = 4;
  const cnMap = { '一': 1, '二': 2, '两': 2, '三': 3, '四': 4, '五': 5, '六': 6, '七': 7, '八': 8, '九': 9, '十': 10 };
  const numDayMatch = text.match(/(\d+)\s*[天日]/);
  const cnDayMatch = text.match(/([一二两三四五六七八九十])\s*[天日]/);
  if (numDayMatch) daysCount = Math.max(1, Math.min(10, Number(numDayMatch[1])));
  else if (cnDayMatch) daysCount = cnMap[cnDayMatch[1]] || 4;

  // Extract budget
  let budget = 7500;
  const budgetMatch = text.match(/(?:预算|大概|大约|左右)?\s*(\d{3,5})\s*(?:元|块|左右)?/);
  if (budgetMatch && Number(budgetMatch[1]) >= 1000) {
    budget = Math.min(20000, Math.max(1500, Math.round(Number(budgetMatch[1]) / 500) * 500));
  } else if (text.includes('一万五') || text.includes('1.5万')) budget = 15000;
  else if (text.includes('一万') || text.includes('1万')) budget = 10000;
  else if (text.includes('八千')) budget = 8000;
  else if (text.includes('五千')) budget = 5000;
  else if (text.includes('三千')) budget = 3000;

  // Companions
  let companions = '情侣双人';
  if (/独自|一个人|独行/.test(text)) companions = '独自出发';
  else if (/朋友|闺蜜|哥们|好友|结伴/.test(text)) companions = '好友结伴';
  else if (/父母|爸妈|亲子|娃|家庭|一家/.test(text)) companions = '家庭亲子';
  else if (/对象|情侣|老婆|老公|男友|女友/.test(text)) companions = '情侣双人';

  // Rhythm
  let rhythm = '松弛慢游';
  if (/特种兵|打卡|紧凑|高效/.test(text)) rhythm = '高效打卡';
  else if (/张弛|适中|均衡/.test(text)) rhythm = '张弛有度';

  // Styles
  const styles = [];
  if (/吃|美食|小吃|料理|火锅|阿古猪|古早味/.test(text)) styles.push('地道美食');
  if (/海|山|自然|雪山|风景|晨雾|湖|蓝水/.test(text)) styles.push('自然风光');
  if (/古|人文|历史|寺|博物馆|建筑/.test(text)) styles.push('人文历史');
  if (/咖啡|逛店|发呆|书店/.test(text)) styles.push('咖啡逛店');
  if (/小众|避开|人少|秘境/.test(text)) styles.push('小众秘境');
  if (/拍照|出片|摄影/.test(text)) styles.push('摄影出片');
  if (/温泉|泡汤|疗愈/.test(text)) styles.push('温泉疗愈');
  if (styles.length === 0) styles.push('自然风光', '地道美食');

  return {
    destination,
    daysCount,
    budget,
    companions,
    rhythm,
    styles,
    customNote: text
  };
}

// === Initial Chat Messages for Screen 03 ===
const INITIAL_CHAT_MESSAGES = [
  {
    role: 'ai',
    text: '你好，我是晴途 AI。直接打字或点击麦克风告诉我你想去哪、玩几天、喜欢什么感觉，我来为你整理专属行程。'
  },
  {
    role: 'user',
    text: '下个月想和对象去冲绳玩 4 天，预算 8000 左右，不想早起，想看果冻海、喝海边咖啡，吃地道阿古猪。'
  },
  {
    role: 'ai',
    text: '收到！已经为你提取好核心偏好，避开早起奔波，重点安排古宇利果冻海、海景咖啡与那霸美食：',
    parsed: {
      destination: '日本 · 冲绳',
      daysCount: 4,
      companions: '情侣双人',
      budget: 8000,
      rhythm: '松弛慢游',
      styles: ['自然风光', '地道美食', '咖啡逛店']
    }
  }
];

// === Sample Pre-Populated Trips ===
const INITIAL_TRIPS = [
  {
    id: 'trip-kyoto',
    destination: '日本 · 京都',
    shortName: '京都',
    tagline: '避开拥挤人潮的古都慢旅，茶室、鸭川与岚山晨雾',
    startDate: '2026-04-12',
    daysCount: 4,
    companions: '情侣双人',
    rhythm: '松弛慢游',
    budget: 8500,
    styles: ['地道美食', '人文历史', '咖啡逛店'],
    customNote: '不想太早起，每天留出喝咖啡和在河边散步的空档',
    inputSource: 'voice',
    artKey: 'kyoto',
    days: [
      {
        dayNum: 1,
        title: '抵达与鸭川日落',
        paceNote: '舒缓 · 3 个点位 · 预计步行 5,200 步',
        distanceNote: '全程 3.2 km · 步行衔接极顺路',
        nodes: [
          {
            id: 'k1-1',
            time: '14:30',
            category: 'stay',
            title: '入住四条河原町设计民宿',
            desc: '放下行李稍作休整，步行可达鸭川与先斗町，出行极为省心。',
            duration: '约 1 小时',
            cost: 1200,
            transitToNext: '步行 9 分钟',
            note: '可提前发邮件确认寄存行李',
            alternatives: [
              { title: '三井花园酒店京都新町别邸', desc: '自带大浴场，日式庭院氛围浓厚', cost: 1350, duration: '约 1 小时' },
              { title: 'Ace Hotel Kyoto（新风馆）', desc: '隈研吾设计，楼下即是精品买手店与咖啡馆', cost: 1680, duration: '约 1 小时' }
            ]
          },
          {
            id: 'k1-2',
            time: '16:15',
            category: 'sight',
            title: '鸭川跳乌龟石 & 岸边散步',
            desc: '挑一杯外带手冲咖啡，看夕阳洒在河面，感受京都最松弛的日常节奏。',
            duration: '约 1.5 小时',
            cost: 45,
            transitToNext: '步行 11 分钟',
            note: '',
            alternatives: [
              { title: '高濑川沿线漫步', desc: '小桥流水与木屋町老建筑，安静出片', cost: 0, duration: '约 1 小时' },
              { title: '新风馆庭院发呆', desc: '绿植中庭搭配复古红砖，适合初到缓冲', cost: 50, duration: '约 1 小时' }
            ]
          },
          {
            id: 'k1-3',
            time: '18:30',
            category: 'food',
            title: '先斗町炭火京料理居酒屋',
            desc: '点一份季节京野菜天妇罗与炭烤鳗鱼，避开主街排队网红店。',
            duration: '约 1.5 小时',
            cost: 360,
            transitToNext: '',
            note: '建议选二楼临河小桌',
            alternatives: [
              { title: '祇园柚子元（柚子火锅）', desc: '清香暖胃的京都特色柚子汤底，人气温和', cost: 320, duration: '约 1.5 小时' },
              { title: '木屋町老字号寿喜烧', desc: '关西风味先煎后焖，和牛品质稳定', cost: 480, duration: '约 1.5 小时' }
            ]
          }
        ]
      },
      {
        dayNum: 2,
        title: '哲学之道与古寺茶韵',
        paceNote: '适中 · 4 个点位 · 预计步行 7,800 步',
        distanceNote: '全程 5.6 km · 东山北段单向不走回头路',
        nodes: [
          {
            id: 'k2-1',
            time: '09:45',
            category: 'sight',
            title: '南禅寺水路阁 & 天授庵',
            desc: '红砖拱桥与青苔枯山水交织，上午十点前光线清透柔和。',
            duration: '约 2 小时',
            cost: 60,
            transitToNext: '步行 14 分钟',
            note: '',
            alternatives: [
              { title: '永观堂禅林寺', desc: '回廊高低错落，庭院池泉幽静清凉', cost: 50, duration: '约 1.5 小时' },
              { title: '银阁寺枯山水', desc: '侘寂美学代表，顺路衔接哲学之道起点', cost: 40, duration: '约 1.5 小时' }
            ]
          },
          {
            id: 'k2-2',
            time: '12:15',
            category: 'food',
            title: '南禅寺顺正 · 汤豆腐定食',
            desc: '在明治风格庭院里吃一顿清淡精致的京都汤豆腐午餐。',
            duration: '约 1.2 小时',
            cost: 240,
            transitToNext: '步行 8 分钟',
            note: '',
            alternatives: [
              { title: '山元面藏（预约制乌冬）', desc: '京都第一梯队手工乌冬，口感弹韧', cost: 110, duration: '约 1 小时' }
            ]
          },
          {
            id: 'k2-3',
            time: '14:30',
            category: 'sight',
            title: '哲学之道慢行 & 独立咖啡馆',
            desc: '沿小溪树荫散步，中途在老宅改装的咖啡馆歇脚看书。',
            duration: '约 2 小时',
            cost: 65,
            transitToNext: '巴士 18 分钟 · ¥12',
            note: '推荐尝季节限定抹茶巴斯克',
            alternatives: [
              { title: '京都市京瓷美术馆', desc: '极简玻璃建筑与水景，适合午后看展', cost: 90, duration: '约 2 小时' }
            ]
          },
          {
            id: 'k2-4',
            time: '18:00',
            category: 'food',
            title: '二条城附近小众割烹料理',
            desc: '吧台看主厨现做当季前菜与炊饭，氛围安静温柔。',
            duration: '约 1.5 小时',
            cost: 420,
            transitToNext: '',
            note: '',
            alternatives: []
          }
        ]
      },
      {
        dayNum: 3,
        title: '岚山竹影与桂川茶歇',
        paceNote: '舒缓 · 3 个点位 · 预计步行 6,400 步',
        distanceNote: '全程 11.4 km · 岚电直达悠闲观景',
        nodes: [
          {
            id: 'k3-1',
            time: '09:30',
            category: 'transit',
            title: '岚电复古有轨电车前往岚山',
            desc: '从四条大宫出发，沿途穿过民居街巷，车程本身就是风景。',
            duration: '约 35 分钟',
            cost: 15,
            transitToNext: '步行 10 分钟',
            note: '',
            alternatives: []
          },
          {
            id: 'k3-2',
            time: '10:30',
            category: 'sight',
            title: '大河内山庄 & 祗王寺苔庭',
            desc: '避开渡月桥主路拥挤，深入岚山腹地看满目青苔与山谷全景。',
            duration: '约 2.5 小时',
            cost: 75,
            transitToNext: '步行 15 分钟',
            note: '门票含山庄抹茶和果子一份',
            alternatives: [
              { title: '天龙寺曹源池庭院', desc: '借景岚山群峰，经典大气', cost: 40, duration: '约 1.5 小时' }
            ]
          },
          {
            id: 'k3-3',
            time: '14:00',
            category: 'food',
            title: '桂川河畔临窗咖啡与甜点',
            desc: '坐在二楼落地窗前看绿水轻舟，度过整个慵懒午后。',
            duration: '约 2 小时',
            cost: 110,
            transitToNext: '',
            note: '',
            alternatives: []
          }
        ]
      },
      {
        dayNum: 4,
        title: '器物杂货与悠闲返程',
        paceNote: '轻松 · 2 个点位 · 预留充裕机场交通',
        distanceNote: '市区轻松采买 + 特快直达机场',
        nodes: [
          {
            id: 'k4-1',
            time: '10:30',
            category: 'sight',
            title: '寺町通古书店与器物小店',
            desc: '挑几件手作陶瓷杯或线香作为旅行纪念，慢悠悠收尾。',
            duration: '约 2 小时',
            cost: 280,
            transitToNext: '步行 6 分钟',
            note: '',
            alternatives: []
          },
          {
            id: 'k4-2',
            time: '13:30',
            category: 'transit',
            title: 'Haruka 特快直达关西机场',
            desc: '从京都站舒适直达航站楼，不折腾换乘，从容登机。',
            duration: '约 1.3 小时',
            cost: 120,
            transitToNext: '',
            note: '建议提前 15 分钟买份便当车上吃',
            alternatives: []
          }
        ]
      }
    ]
  },
  {
    id: 'trip-dali',
    destination: '云南 · 大理',
    shortName: '大理',
    tagline: '环洱海吹风、喜洲稻田咖啡与苍山脚下的慢时光',
    startDate: '2026-05-01',
    daysCount: 3,
    companions: '好友结伴',
    rhythm: '松弛慢游',
    budget: 3800,
    styles: ['自然风光', '咖啡逛店', '摄影出片'],
    customNote: '想在洱海西岸骑行一段，留足拍照发呆时间',
    inputSource: 'text',
    artKey: 'dali',
    days: [
      {
        dayNum: 1,
        title: '洱海生态廊道骑行',
        paceNote: '舒缓 · 3 个点位 · 海风轻拂',
        distanceNote: '海西廊道 8.5 km · 平坦好骑',
        nodes: [
          { id: 'd1-1', time: '10:30', category: 'stay', title: '入住才村临水白色小院', desc: '推窗即见清澈水面与苍山云影，远离古城喧嚣。', duration: '约 1 小时', cost: 680, transitToNext: '骑行 15 分钟', note: '', alternatives: [] },
          { id: 'd1-2', time: '14:30', category: 'sight', title: '龙龛码头 → 磻溪 S 弯慢骑', desc: '沿生态廊道一路迎风骑行，随时停在无人的水杉栈道拍照。', duration: '约 2.5 小时', cost: 40, transitToNext: '打车 12 分钟 · ¥25', note: '做好防晒带薄防风衣', alternatives: [] },
          { id: 'd1-3', time: '18:30', category: 'food', title: '白族院落野生菌酸辣鱼', desc: '地道大理酸木瓜煮洱海鱼，搭配烤乳扇与玫瑰酿。', duration: '约 1.5 小时', cost: 190, transitToNext: '', note: '', alternatives: [] }
        ]
      },
      {
        dayNum: 2,
        title: '喜洲稻田与苍山松林',
        paceNote: '适中 · 3 个点位 · 风景开阔',
        distanceNote: '包车顺游 28 km',
        nodes: [
          { id: 'd2-1', time: '10:00', category: 'sight', title: '喜洲古镇 & 稻田咖啡馆', desc: '看麦浪与白族民居角楼，在田边喝一杯云南手冲。', duration: '约 2.5 小时', cost: 70, transitToNext: '包车 25 分钟', note: '', alternatives: [] },
          { id: 'd2-2', time: '13:00', category: 'food', title: '喜洲现烤破酥粑粑 & 凉鸡米线', desc: '甜咸双拼热乎酥脆，简单却极具地方幸福感。', duration: '约 1 小时', cost: 65, transitToNext: '车程 30 分钟', note: '', alternatives: [] },
          { id: 'd2-3', time: '15:30', category: 'sight', title: '寂照庵松林吸氧与多肉庭院', desc: '隐匿苍山松林间的清新庵堂，绿植满院，安静疗愈。', duration: '约 2 小时', cost: 0, transitToNext: '', note: '', alternatives: [] }
        ]
      },
      {
        dayNum: 3,
        title: '双廊海景午茶与返程',
        paceNote: '轻松 · 2 个点位',
        distanceNote: '海东观景后直奔车站',
        nodes: [
          { id: 'd3-1', time: '10:30', category: 'sight', title: '双廊临海露台咖啡发呆', desc: '面向苍山十九峰的蔚蓝水色，慢悠悠整理旅途照片。', duration: '约 2 小时', cost: 88, transitToNext: '打车 45 分钟 · ¥110', note: '', alternatives: [] },
          { id: 'd3-2', time: '14:30', category: 'transit', title: '前往大理站 / 机场返程', desc: '预留充裕时间，结束清爽松弛的三日海风之旅。', duration: '约 1 小时', cost: 110, transitToNext: '', note: '', alternatives: [] }
        ]
      }
    ]
  },
  {
    id: 'trip-iceland',
    destination: '冰岛 · 南岸',
    shortName: '冰岛',
    tagline: '冰川蓝洞、黑沙滩与静谧温泉的纯净蓝白环线',
    startDate: '2026-11-18',
    daysCount: 5,
    companions: '独自出发',
    rhythm: '张弛有度',
    budget: 14500,
    styles: ['自然风光', '小众秘境', '温泉疗愈'],
    customNote: '优先安排蓝冰洞和安静的天然温泉，自驾每天不超过 3 小时',
    inputSource: 'voice',
    artKey: 'iceland',
    days: [
      {
        dayNum: 1,
        title: '雷克雅未克与天空温泉',
        paceNote: '舒缓 · 2 个点位 · 调整时差',
        distanceNote: '市区轻自驾 22 km',
        nodes: [
          { id: 'i1-1', time: '11:00', category: 'sight', title: 'Sky Lagoon 海景无边温泉', desc: '直面北大西洋的温热泉池与七步冰火体验，彻底消解长途飞行疲惫。', duration: '约 2.5 小时', cost: 680, transitToNext: '自驾 15 分钟', note: '提前官网锁定正午时段', alternatives: [] },
          { id: 'i1-2', time: '16:30', category: 'food', title: '老港区奶油龙虾汤 & 酸种面包', desc: '热腾腾的冰岛海鲜汤配刚出炉黄油面包，温暖收尾第一天。', duration: '约 1.2 小时', cost: 290, transitToNext: '', note: '', alternatives: [] }
        ]
      },
      {
        dayNum: 2,
        title: '黄金圈与瀑布公路',
        paceNote: '适中 · 2 个点位 · 车程约 2.5 小时',
        distanceNote: '南岸一号公路 180 km',
        nodes: [
          { id: 'i2-1', time: '09:30', category: 'sight', title: '塞里雅兰瀑布 & 斯科加瀑布', desc: '水雾与冬日低角度蓝调日光交融，记得穿防水冲锋衣。', duration: '约 3 小时', cost: 60, transitToNext: '自驾 35 分钟', note: '', alternatives: [] },
          { id: 'i2-2', time: '14:30', category: 'sight', title: '维克黑沙滩玄武岩海岸', desc: '深邃火山黑沙与白色浪花形成极简高反差画面。', duration: '约 1.5 小时', cost: 0, transitToNext: '', note: '远离海浪线注意安全', alternatives: [] }
        ]
      }
    ]
  }
];

// === Dynamic Smart Plan Generator ===
const CITY_LIBRARY = {
  '阿勒泰': {
    tagline: '雪山牧场、禾木晨雾与喀纳斯蓝水的纯净北疆慢旅',
    artKey: 'iceland',
    dayThemes: ['初遇北疆与布尔津日落', '喀纳斯三湾蓝水漫步', '禾木村木屋晨雾与白桦林', '牧场草原放空与返程'],
    spots: [
      { category: 'sight', title: '喀纳斯湖神仙湾 & 月亮湾', desc: '顺着木栈道轻徒步，看冰川融水呈现温柔的奶蓝色。', duration: '约 2.5 小时', cost: 160 },
      { category: 'food', title: '禾木土火锅与手抓羊肉', desc: '炭火铜锅热气腾腾，配一杯咸香热奶茶驱散山间凉意。', duration: '约 1.5 小时', cost: 180 },
      { category: 'sight', title: '哈登观景台晨雾 & 白桦林', desc: '清晨薄雾缭绕尖顶木屋，宛如静谧童话画卷。', duration: '约 2 小时', cost: 0 },
      { category: 'sight', title: '白哈巴边陲小村散步', desc: '游人更少，雪山、草甸与木篱笆构成的治愈画面。', duration: '约 2 小时', cost: 80 }
    ]
  },
  '冲绳': {
    tagline: '果冻海岛风、离岛浮潜与慢节奏海边咖啡时光',
    artKey: 'dali',
    dayThemes: ['那霸初见与海边日落', '美丽海水族馆与古宇利蓝桥', '离岛果冻海发呆', '国际通采买与返程'],
    spots: [
      { category: 'sight', title: '古宇利跨海大桥 & 澄澈浅滩', desc: '穿过一整片浅蓝色海面，海风通透温柔。', duration: '约 2 小时', cost: 0 },
      { category: 'sight', title: '冲绳美丽海水族馆', desc: '站在黑潮之海巨型亚克力屏前，看鲸鲨与蝠鲼缓缓游过。', duration: '约 2.5 小时', cost: 110 },
      { category: 'food', title: '海景悬崖咖啡厅轻食午餐', desc: '木质露台俯瞰珊瑚礁海岸，点一份冲绳苦瓜定食与冰拿铁。', duration: '约 1.5 小时', cost: 140 },
      { category: 'sight', title: '濑长岛白色露台看飞机起落', desc: '蓝白建筑依海而建，傍晚伴着海浪声看落日余晖。', duration: '约 2 小时', cost: 60 },
      { category: 'food', title: '那霸阿古猪涮涮锅', desc: '鲜甜清淡的冲绳地道风味，肉质柔嫩不腻。', duration: '约 1.5 小时', cost: 280 }
    ]
  },
  '泉州': {
    tagline: '半城烟火半城仙，红砖古厝、簪花与古早味慢逛',
    artKey: 'kyoto',
    dayThemes: ['西街古厝与开元寺双塔', '浔埔渔村与海岸日落', '五店市茶座与古早味收尾'],
    spots: [
      { category: 'sight', title: '开元寺东西塔 & 紫云大殿', desc: '清晨阳光洒在桑莲古刹红墙上，历史与宁静交织。', duration: '约 1.5 小时', cost: 0 },
      { category: 'food', title: '西街老字号面线糊配油条', desc: '一碗热乎鲜甜的闽南古早味，开启惬意一天。', duration: '约 1 小时', cost: 35 },
      { category: 'sight', title: '清净寺与涂门街慢行', desc: '在多元文化交汇的老街里感受海上丝绸之路余韵。', duration: '约 1.5 小时', cost: 15 },
      { category: 'food', title: '古厝天台功夫茶与姜母鸭', desc: '登高远眺双塔剪影，慢品铁观音与地道姜母鸭。', duration: '约 1.5 小时', cost: 110 }
    ]
  }
};

function generateCustomTrip(params) {
  const dest = (params.destination || '日本 · 冲绳').trim();
  const daysCount = Math.max(1, Math.min(10, Number(params.daysCount) || 4));
  const libraryKey = Object.keys(CITY_LIBRARY).find(k => dest.includes(k));
  const preset = libraryKey ? CITY_LIBRARY[libraryKey] : null;

  const styleText = params.styles.length ? params.styles.slice(0, 3).join(' · ') : '轻松自在';
  const baseTagline = preset
    ? preset.tagline
    : `AI 围绕「${styleText}」定制的 ${dest} ${daysCount} 日专属慢游动线`;

  const fallbackSpots = [
    { category: 'sight', title: `${dest}核心人文地标漫步`, desc: `避开高峰时段，沿着本地人偏爱的街巷慢走，感受 ${dest} 的城市肌理。`, duration: '约 2 小时', cost: 60 },
    { category: 'food', title: `${dest}地道风味口碑小馆`, desc: `精选口碑稳定、氛围清爽的本地料理，不踩雷也无需久候。`, duration: '约 1.5 小时', cost: Math.round(params.budget / daysCount * 0.22) },
    { category: 'sight', title: `${dest}自然水岸 / 城市绿洲`, desc: `午后放慢脚步，在视野开阔的自然风景里留出呼吸与拍照时间。`, duration: '约 2 小时', cost: 40 },
    { category: 'food', title: `小众设计感咖啡馆 & 甜点`, desc: `找一处光线通透的临窗座位小憩，贴合「${params.rhythm}」的旅途节奏。`, duration: '约 1.2 小时', cost: 65 }
  ];

  const pool = preset ? preset.spots : fallbackSpots;
  const nodesPerDay = params.rhythm === '高效打卡' ? 4 : 3;
  const startTimes = params.rhythm === '松弛慢游'
    ? ['10:00', '12:45', '15:30', '18:30']
    : ['09:00', '12:00', '14:30', '18:00'];

  const days = [];
  for (let d = 1; d <= daysCount; d++) {
    const dayTitle = preset && preset.dayThemes[d - 1]
      ? preset.dayThemes[d - 1]
      : d === 1 ? `初遇 ${dest} · 轻盈开启`
      : d === daysCount ? `悠闲收尾与返程`
      : `深度探索 · 第 ${d} 天`;

    const dayNodes = [];
    if (d === 1) {
      dayNodes.push({
        id: `gen-${Date.now()}-${d}-0`,
        time: '13:30',
        category: 'stay',
        title: `入住 ${dest} 市心静谧设计酒店`,
        desc: `交通便利且环境安静，放下行李后即可轻装开启第一段漫步。`,
        duration: '约 1 小时',
        cost: Math.round(params.budget / daysCount * 0.4),
        transitToNext: '步行 10 分钟',
        note: '',
        alternatives: [
          { title: `${dest} 景观 Boutique 民宿`, desc: '视野开阔，设计感更强', cost: Math.round(params.budget / daysCount * 0.45), duration: '约 1 小时' }
        ]
      });
    }

    const count = d === 1 ? Math.max(2, nodesPerDay - 1) : d === daysCount ? 2 : nodesPerDay;
    for (let i = 0; i < count; i++) {
      const src = pool[(d * 2 + i) % pool.length];
      const altSrc = pool[(d * 2 + i + 2) % pool.length];
      const timeIdx = d === 1 ? Math.min(i + 2, 3) : i;
      dayNodes.push({
        id: `gen-${Date.now()}-${d}-${i + 1}`,
        time: startTimes[timeIdx] || '16:00',
        category: d === daysCount && i === count - 1 ? 'transit' : src.category,
        title: d === daysCount && i === count - 1 ? `从容前往车站 / 机场返程` : src.title,
        desc: d === daysCount && i === count - 1
          ? `预留充裕交通时间，带着满满轻松回忆结束 ${dest} 之行。`
          : src.desc,
        duration: src.duration,
        cost: src.cost,
        transitToNext: i < count - 1 ? '步行 / 打车 12 分钟' : '',
        note: '',
        alternatives: [
          { title: altSrc.title, desc: altSrc.desc, cost: altSrc.cost, duration: altSrc.duration },
          { title: `${dest} 自由留白发呆时段`, desc: '不安排具体打卡，随心逛逛周边小店与街道', cost: 40, duration: '约 1.5 小时' }
        ]
      });
    }

    days.push({
      dayNum: d,
      title: dayTitle,
      paceNote: `${params.rhythm} · ${dayNodes.length} 个精选点位 · 顺路少折返`,
      distanceNote: `AI 优化动线 · 约 ${(3.8 + d * 1.4).toFixed(1)} km`,
      nodes: dayNodes
    });
  }

  return {
    id: `trip-${Date.now()}`,
    destination: dest,
    shortName: dest.split('·').pop().trim().slice(0, 6),
    tagline: baseTagline,
    startDate: params.startDate || '2026-05-16',
    daysCount,
    companions: params.companions,
    rhythm: params.rhythm,
    budget: Number(params.budget) || 7500,
    styles: [...params.styles],
    customNote: (params.customNote || '').trim(),
    inputSource: params.inputSource || 'voice',
    artKey: preset ? preset.artKey : 'custom',
    days
  };
}

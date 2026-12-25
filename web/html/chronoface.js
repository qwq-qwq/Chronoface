(() => {
'use strict';

// ─── Color helpers ─────────────────────────────────────────────

const C = (r, g, b, a = 1) => ({ r, g, b, a });
const css = (c) => `rgba(${(c.r * 255) | 0},${(c.g * 255) | 0},${(c.b * 255) | 0},${c.a})`;
const withAlpha = (c, a) => ({ ...c, a });
const gray = (v, a = 1) => C(v, v, v, a);
// The colour at a share k of its strength, opaque: how it looks at alpha k over black.
const dim = (c, k) => C(c.r * k, c.g * k, c.b * k);
const luma = (c) => c.r * 0.299 + c.g * 0.587 + c.b * 0.114;

// ─── Theme definitions ─────────────────────────────────────────

// A theme may set its own strip (the lume strip over hands and marks); the default is LUME_STRIP.
const LUME_STRIP = C(0.7805, 0.9020, 0.7220, 0.35);

const THEME_ORDER = [
    'white', 'turquoise', 'glacier', 'ocean', 'tennis', 'signalBlue', 'salmon', 'yellow',
    'beige', 'pistachio', 'lavender', 'rose', 'skyBlue', 'cream', 'slate', 'noir'
];

const THEMES = {
    // White: steel hands and marks with a light strip; near-white ones were held on the white dial only by their shadow.
    white:      { bg: C(1.0, 1.0, 1.0),       tick: gray(0.15),                 num: gray(0.15),                 hand: C(0.66, 0.68, 0.70), shadow: gray(0, 0.20), dot: gray(0.75), sec: C(0.80, 0.12, 0.12), strip: C(0.90, 0.96, 0.92, 0.55) },
    turquoise:  { bg: C(0.69, 0.89, 0.89),    tick: C(0.08, 0.24, 0.28),       num: C(0.08, 0.24, 0.28),       hand: gray(0.91), shadow: gray(0, 0.15), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    glacier:    { bg: C(0.659, 0.718, 0.749),  tick: C(0.12, 0.16, 0.20, 0.8), num: C(0.12, 0.16, 0.20),       hand: gray(0.91), shadow: gray(0, 0.15), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    ocean:      { bg: C(0.055, 0.125, 0.271),  tick: C(0.50, 0.88, 0.80, 0.7), num: C(0.50, 0.88, 0.80, 0.9),  hand: gray(0.93), shadow: gray(0, 0.4),  dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    tennis:     { bg: C(0.0, 0.451, 0.263),    tick: C(0.45, 0.72, 0.35, 0.7), num: C(0.75, 0.86, 0.12),       hand: gray(0.93), shadow: gray(0, 0.35), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    signalBlue: { bg: C(0.0, 0.624, 0.851),    tick: gray(1.0, 0.65),           num: gray(1.0, 0.85),           hand: gray(0.93), shadow: gray(0, 0.3),  dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    salmon:     { bg: C(0.890, 0.694, 0.561),  tick: C(0.28, 0.13, 0.08, 0.8), num: C(0.28, 0.13, 0.08),       hand: gray(0.91), shadow: gray(0, 0.15), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    yellow:     { bg: C(0.949, 0.745, 0.0),    tick: C(0.30, 0.16, 0.0, 0.85), num: C(0.30, 0.16, 0.0),        hand: gray(0.91), shadow: gray(0, 0.15), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    beige:      { bg: C(0.878, 0.808, 0.624),  tick: C(0.25, 0.18, 0.08, 0.8), num: C(0.25, 0.18, 0.08),       hand: gray(0.91), shadow: gray(0, 0.15), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    pistachio:  { bg: C(0.714, 0.769, 0.639),  tick: C(0.14, 0.20, 0.10, 0.8), num: C(0.14, 0.20, 0.10),       hand: gray(0.91), shadow: gray(0, 0.15), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    lavender:   { bg: C(0.765, 0.788, 0.898),  tick: C(0.12, 0.12, 0.28, 0.8), num: C(0.12, 0.12, 0.28),       hand: gray(0.91), shadow: gray(0, 0.15), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    rose:       { bg: C(0.898, 0.757, 0.796),  tick: C(0.28, 0.08, 0.12, 0.8), num: C(0.28, 0.08, 0.12),       hand: gray(0.91), shadow: gray(0, 0.15), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    skyBlue:    { bg: C(0.733, 0.851, 0.941),  tick: C(0.22, 0.32, 0.50, 0.7), num: C(0.12, 0.20, 0.38),       hand: gray(0.91), shadow: gray(0, 0.15), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    cream:      { bg: C(0.859, 0.851, 0.827),  tick: C(0.20, 0.18, 0.14, 0.8), num: C(0.20, 0.18, 0.14),       hand: gray(0.91), shadow: gray(0, 0.15), dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    slate:      { bg: C(0.275, 0.278, 0.290),  tick: gray(0.75, 0.6),           num: gray(0.85),                 hand: gray(0.93), shadow: gray(0, 0.4),  dot: gray(0.75), sec: C(0.80, 0.12, 0.12) },
    noir:       { bg: C(0.055, 0.055, 0.059),  tick: gray(0.70, 0.6),           num: gray(0.85),                 hand: gray(0.93), shadow: gray(0, 0.5),  dot: gray(0.75), sec: C(0.80, 0.12, 0.12) }
};

// ─── Lume colors ───────────────────────────────────────────────

const LUME_ORDER = [
    'red', 'amber', 'lavender', 'pink', 'sage', 'skyBlue', 'cyan',
    'peach', 'green', 'teal', 'yellow', 'mint', 'iceCyan', 'white'
];

const LUME_COLORS = {
    red:      C(0.988, 0.012, 0.012),
    amber:    C(1.0, 0.533, 0.0),
    lavender: C(0.671, 0.635, 0.976),
    pink:     C(1.0, 0.596, 0.714),
    sage:     C(0.541, 0.796, 0.71),
    skyBlue:  C(0.443, 0.847, 0.973),
    cyan:     C(0.004, 0.906, 1.0),
    peach:    C(1.0, 0.8, 0.604),
    green:    C(0.122, 0.98, 0.098),
    teal:     C(0.0, 0.98, 0.765),
    yellow:   C(0.996, 0.875, 0.267),
    mint:     C(0.588, 1.0, 0.655),
    iceCyan:  C(0.451, 1.0, 1.0),
    white:    C(0.957, 0.957, 0.957)
};

// ─── Cities ────────────────────────────────────────────────────

// Former fixed city list: only needed to migrate a saved `cf-city` to
// `cf-location` and as the default place (Kyiv), as in Chronoface.app.
const CITIES = [
    { name: 'Kyiv',         lat: 50.4501,  lon: 30.5234,   tz: 'Europe/Kyiv' },
    { name: 'Lviv',         lat: 49.8397,  lon: 24.0297,   tz: 'Europe/Kyiv' },
    { name: 'London',       lat: 51.5074,  lon: -0.1278,   tz: 'Europe/London' },
    { name: 'New York',     lat: 40.7128,  lon: -74.0060,  tz: 'America/New_York' },
    { name: 'Los Angeles',  lat: 34.0522,  lon: -118.2437, tz: 'America/Los_Angeles' },
    { name: 'Paris',        lat: 48.8566,  lon: 2.3522,    tz: 'Europe/Paris' },
    { name: 'Berlin',       lat: 52.5200,  lon: 13.4050,   tz: 'Europe/Berlin' },
    { name: 'Tokyo',        lat: 35.6762,  lon: 139.6503,  tz: 'Asia/Tokyo' },
    { name: 'Dubai',        lat: 25.2048,  lon: 55.2708,   tz: 'Asia/Dubai' },
    { name: 'Istanbul',     lat: 41.0082,  lon: 28.9784,   tz: 'Europe/Istanbul' },
    { name: 'Bangkok',      lat: 13.7563,  lon: 100.5018,  tz: 'Asia/Bangkok' },
    { name: 'Singapore',    lat: 1.3521,   lon: 103.8198,  tz: 'Asia/Singapore' },
    { name: 'Sydney',       lat: -33.8688, lon: 151.2093,  tz: 'Australia/Sydney' },
    { name: 'Toronto',      lat: 43.6532,  lon: -79.3832,  tz: 'America/Toronto' },
    { name: 'Barcelona',    lat: 41.3874,  lon: 2.1686,    tz: 'Europe/Madrid' },
    { name: 'Rome',         lat: 41.9028,  lon: 12.4964,   tz: 'Europe/Rome' },
    { name: 'Beijing',      lat: 39.9042,  lon: 116.4074,  tz: 'Asia/Shanghai' },
    { name: 'Seoul',        lat: 37.5665,  lon: 126.9780,  tz: 'Asia/Seoul' },
    { name: 'Tel Aviv',     lat: 32.0853,  lon: 34.7818,   tz: 'Asia/Tel_Aviv' },
    { name: 'Buenos Aires', lat: -34.6037, lon: -58.3816,  tz: 'America/Argentina/Buenos_Aires' },
    { name: 'Baku',         lat: 40.4093,  lon: 49.8671,   tz: 'Asia/Baku' },
    { name: 'Brussels',     lat: 50.8503,  lon: 4.3517,    tz: 'Europe/Brussels' }
];

// ─── Location ──────────────────────────────────────────────────

const isValidTimeZone = (tz) => {
    try {
        new Intl.DateTimeFormat('en-US', { timeZone: tz });
        return true;
    } catch (e) {
        return false;
    }
};

// An older engine may not know a recent IANA id (Europe/Kyiv) and throws a
// RangeError right inside rendering. Then fall back to the zone time by
// longitude: good enough for sunrise and sunset.
const safeTimeZone = (tz, lon) => {
    if (typeof tz === 'string' && tz && isValidTimeZone(tz)) return tz;
    const h = Math.max(-12, Math.min(12, Math.round(lon / 15)));
    return h === 0 ? 'UTC' : `Etc/GMT${h > 0 ? '-' : '+'}${Math.abs(h)}`;
};

const parseLocation = (raw) => {
    try {
        const v = JSON.parse(raw);
        if (v && typeof v.name === 'string' && v.name && Number.isFinite(v.lat) && Number.isFinite(v.lon)) {
            return { name: v.name, lat: v.lat, lon: v.lon, tz: safeTimeZone(v.tz, v.lon) };
        }
    } catch (e) {}
    return null;
};

// The place is read on every frame (auto day/night): parse it only when it changes.
let locationCache = { raw: undefined, value: null };

// ─── Settings (localStorage) ───────────────────────────────────

// Any settings change redraws right away: otherwise Quartz would wait up to
// a second for the next tick.
let lastSettingsChange = -Infinity;
const store = (key, value) => {
    localStorage.setItem(key, value);
    lastSettingsChange = performance.now();
    requestRedraw();
};

const settings = {
    get theme()     { return localStorage.getItem('cf-theme') || 'turquoise'; },
    set theme(v)    { store('cf-theme', v); },
    get movement()  { return localStorage.getItem('cf-mvmt') || 'digital'; },
    set movement(v) { store('cf-mvmt', v); },
    get nightMode() { return localStorage.getItem('cf-night') || 'night'; },
    set nightMode(v){ store('cf-night', v); },
    get lumeColor() { return localStorage.getItem('cf-lume') || 'cyan'; },
    set lumeColor(v){ store('cf-lume', v); },
    get glowIntensity() {
        const v = localStorage.getItem('cf-glow');
        return v !== null ? parseFloat(v) : 0.7;
    },
    set glowIntensity(v) { store('cf-glow', String(v)); },
    // Selected place: { name, lat, lon, tz }. Search and "My Location" write cf-location;
    // the former cf-city (a name from CITIES) is read until a new choice replaces it.
    get location() {
        const raw = localStorage.getItem('cf-location');
        if (raw !== locationCache.raw) {
            const legacy = CITIES.find(c => c.name === localStorage.getItem('cf-city')) || CITIES[0];
            locationCache = {
                raw,
                value: (raw && parseLocation(raw))
                    || Object.assign({}, legacy, { tz: safeTimeZone(legacy.tz, legacy.lon) })
            };
        }
        return locationCache.value;
    },
    set location(v) {
        store('cf-location', JSON.stringify({ name: v.name, lat: v.lat, lon: v.lon, tz: v.tz }));
    },
    get showDate() {
        const v = localStorage.getItem('cf-date');
        return v !== null ? v === 'true' : true;
    },
    set showDate(v) { store('cf-date', String(v)); },
    get showTemp() {
        const v = localStorage.getItem('cf-temp');
        return v !== null ? v === 'true' : true;
    },
    set showTemp(v) { store('cf-temp', String(v)); }
};

// ─── Solar calculation (NOAA simplified) ───────────────────────

const getDayOfYear = () => {
    const now = new Date();
    const start = new Date(now.getFullYear(), 0, 0);
    return Math.floor((now - start) / 86400000);
};

const getTzOffsetHours = (tz) => {
    const now = new Date();
    const utc = new Date(now.toLocaleString('en-US', { timeZone: 'UTC' }));
    const local = new Date(now.toLocaleString('en-US', { timeZone: tz }));
    return (local - utc) / 3600000;
};

const solarTimes = (lat, lon, tz) => {
    const doy = getDayOfYear();
    const gamma = 2 * Math.PI / 365 * (doy - 1);

    const eqTime = 229.18 * (0.000075
        + 0.001868 * Math.cos(gamma)
        - 0.032077 * Math.sin(gamma)
        - 0.014615 * Math.cos(2 * gamma)
        - 0.040849 * Math.sin(2 * gamma));

    const decl = 0.006918
        - 0.399912 * Math.cos(gamma)
        + 0.070257 * Math.sin(gamma)
        - 0.006758 * Math.cos(2 * gamma)
        + 0.000907 * Math.sin(2 * gamma)
        - 0.002697 * Math.cos(3 * gamma)
        + 0.00148  * Math.sin(3 * gamma);

    const latRad = lat * Math.PI / 180;
    const cosHA = Math.cos(90.833 * Math.PI / 180) / (Math.cos(latRad) * Math.cos(decl))
              - Math.tan(latRad) * Math.tan(decl);

    if (cosHA < -1 || cosHA > 1) return { sunrise: 6, sunset: 22 };

    const ha = Math.acos(cosHA) * 180 / Math.PI;
    const tzOff = getTzOffsetHours(tz);

    return {
        sunrise: (720 - 4 * (lon + ha) - eqTime) / 60 + tzOff,
        sunset:  (720 - 4 * (lon - ha) - eqTime) / 60 + tzOff
    };
};

const getHourInTz = (tz) => {
    const parts = new Intl.DateTimeFormat('en-US', {
        hour: 'numeric', minute: 'numeric', hour12: false, timeZone: tz
    }).formatToParts(new Date());
    let h = 0, m = 0;
    for (const p of parts) {
        if (p.type === 'hour') h = parseInt(p.value, 10);
        if (p.type === 'minute') m = parseInt(p.value, 10);
    }
    return h + m / 60;
};

// Auto mode is queried on every frame, and the sun and Intl math is costly: keep the
// result for a minute (or until the place changes), like nightModeCache in Chronoface.app.
let nightModeCache = { minute: -1, location: null, value: false };

const resolveNightMode = () => {
    const mode = settings.nightMode;
    if (mode === 'day') return false;
    if (mode === 'night') return true;
    const loc = settings.location;
    const minute = Math.floor(Date.now() / 60000);
    if (nightModeCache.minute !== minute || nightModeCache.location !== loc) {
        const times = solarTimes(loc.lat, loc.lon, loc.tz);
        const hour = getHourInTz(loc.tz);
        nightModeCache = { minute, location: loc, value: hour < times.sunrise || hour >= times.sunset };
    }
    return nightModeCache.value;
};

// ─── Weather ───────────────────────────────────────────────────

// key: coordinates the temp belongs to; pending: coordinates of the request in flight.
const weather = { temp: null, city: null, key: null, lastFetch: 0, pending: null };

const resetWeather = () => {
    weather.temp = null;
    weather.city = null;
    weather.key = null;
    weather.lastFetch = 0;
    weather.pending = null;
};

const fetchWeather = () => {
    const loc = settings.location;
    const key = `${loc.lat},${loc.lon}`;
    if (weather.pending === key) return;
    if (weather.key === key && Date.now() - weather.lastFetch < 30 * 60 * 1000) return;

    weather.pending = key;
    fetch(`https://api.open-meteo.com/v1/forecast?latitude=${loc.lat}&longitude=${loc.lon}&current=temperature_2m`)
        .then(r => r.json())
        .then(data => {
            // The place changed while waiting: this temperature is no longer about it.
            if (weather.pending !== key) return;
            const t = data.current && data.current.temperature_2m;
            if (typeof t === 'number') {
                weather.temp = `${Math.round(t)}\u00B0`;
                weather.city = loc.name;
                weather.key = key;
                weather.lastFetch = Date.now();
            }
        })
        .catch(() => {})
        .finally(() => { if (weather.pending === key) weather.pending = null; });
};

// ─── City search ───────────────────────────────────────────────

// Like CitySearchController in Chronoface.app: Open-Meteo geocoding (the same service
// as the weather, no keys), English names for the label on the dial.
const GEOCODING_URL = 'https://geocoding-api.open-meteo.com/v1';

// Open-Meteo matches names in the request language: "Київ" is found only with uk.
// So a non-Latin query is repeated in the browser languages.
const browserLanguages = () => {
    const codes = [];
    for (const id of navigator.languages || [navigator.language || '']) {
        const code = id.split(/[-_]/)[0].toLowerCase();
        if (code && code !== 'en' && !codes.includes(code)) codes.push(code);
    }
    return codes.slice(0, 2);
};

const parseMatch = (item, language) => {
    if (typeof item.id !== 'number' || typeof item.name !== 'string' || !item.name
        || !Number.isFinite(item.latitude) || !Number.isFinite(item.longitude)
        || typeof item.timezone !== 'string') {
        return null;
    }
    const detail = [item.admin1, item.country]
        .filter(s => typeof s === 'string' && s && s !== item.name)
        .join(', ');
    return {
        id: item.id,
        location: { name: item.name, lat: item.latitude, lon: item.longitude, tz: item.timezone },
        detail,
        isEnglish: language === 'en'
    };
};

// Resolves to a list of up to 8 places, or null if no request got an answer (offline).
const searchCities = (query, signal) => {
    const nonLatin = /(?![\u0000-\u024F])\p{L}/u.test(query);
    const languages = ['en'].concat(nonLatin ? browserLanguages() : []);
    return Promise.all(languages.map(language => {
        const params = new URLSearchParams({ name: query, count: '12', language, format: 'json' });
        return fetch(`${GEOCODING_URL}/search?${params}`, { signal })
            .then(r => {
                if (!r.ok) throw new Error(`HTTP ${r.status}`);
                return r.json();
            })
            .then(data => (data.results || []).map(item => parseMatch(item, language)).filter(Boolean))
            .catch(err => {
                if (err.name === 'AbortError') throw err;
                return null;
            });
    })).then(lists => {
        if (lists.every(list => list === null)) return null;
        // The same id comes back from several languages, and same-named villages of one
        // region can't be told apart in the list anyway: keep the first.
        const seenIds = new Set();
        const seenLabels = new Set();
        const unique = [];
        for (const match of [].concat(...lists.filter(Boolean))) {
            const label = `${match.location.name}|${match.detail}`;
            if (seenIds.has(match.id) || seenLabels.has(label)) continue;
            seenIds.add(match.id);
            seenLabels.add(label);
            unique.push(match);
        }
        return unique.slice(0, 8);
    });
};

// The label on the dial is always English, even when the place was found by a
// query in another language.
const resolveEnglishName = (match) =>
    fetch(`${GEOCODING_URL}/get?id=${match.id}&language=en`)
        .then(r => r.json())
        .then(data => (typeof data.name === 'string' && data.name
            ? Object.assign({}, match.location, { name: data.name })
            : match.location))
        .catch(() => match.location);

// "My Location": browser geolocation, city name via Nominatim (OpenStreetMap), since
// Open-Meteo has no reverse geocoding. Coordinates are rounded to ~1 km: weather and
// sunrise need no more, and less leaves the device. The time zone is the browser's:
// the device is at that place.
const locateMe = () => new Promise((resolve, reject) => {
    navigator.geolocation.getCurrentPosition(resolve, reject, {
        enableHighAccuracy: false, timeout: 15000, maximumAge: 10 * 60 * 1000
    });
}).then(position => {
    const lat = Math.round(position.coords.latitude * 100) / 100;
    const lon = Math.round(position.coords.longitude * 100) / 100;
    const tz = Intl.DateTimeFormat().resolvedOptions().timeZone;
    const fallback = `${lat.toFixed(2)}, ${lon.toFixed(2)}`;
    const params = new URLSearchParams({
        format: 'jsonv2', lat: String(lat), lon: String(lon), zoom: '12', 'accept-language': 'en'
    });
    return fetch(`https://nominatim.openstreetmap.org/reverse?${params}`)
        .then(r => r.json())
        .then(data => {
            const a = data.address || {};
            return a.city || a.town || a.village || a.municipality || a.county || a.state || fallback;
        })
        .catch(() => fallback)
        .then(name => ({ name, lat, lon, tz }));
});

// ─── Canvas state ──────────────────────────────────────────────

let canvas, ctx;
let nightMode = false;
let theme, lumeCol, glow;
const FONT = '"Futura", "Jost", "Century Gothic", sans-serif';
const IS_BLINK = !!(window.chrome || (navigator.userAgent.includes('Chrome') && !navigator.userAgent.includes('Safari/')));

// ─── Geometry helper ───────────────────────────────────────────

const polar = (cx, cy, angle, r) => {
    const a = angle - Math.PI / 2;
    return { x: cx + Math.cos(a) * r, y: cy + Math.sin(a) * r };
};

const roundRectPath = (x, y, w, h, r) => {
    ctx.beginPath();
    ctx.moveTo(x + r, y);
    ctx.lineTo(x + w - r, y);
    ctx.quadraticCurveTo(x + w, y, x + w, y + r);
    ctx.lineTo(x + w, y + h - r);
    ctx.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
    ctx.lineTo(x + r, y + h);
    ctx.quadraticCurveTo(x, y + h, x, y + h - r);
    ctx.lineTo(x, y + r);
    ctx.quadraticCurveTo(x, y, x + r, y);
    ctx.closePath();
};

// ─── Drawing functions ─────────────────────────────────────────

const drawMinuteTicks = (cx, cy, R) => {
    for (let i = 0; i < 60; i++) {
        if (i % 5 === 0) continue;
        const angle = (i / 60) * Math.PI * 2;
        const inner = polar(cx, cy, angle, R * 0.876);
        const outer = polar(cx, cy, angle, R * 0.92);

        ctx.strokeStyle = css(nightMode ? withAlpha(lumeCol, 0.2) : theme.tick);
        ctx.lineWidth = R * 0.011;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(inner.x, inner.y);
        ctx.lineTo(outer.x, outer.y);
        ctx.stroke();
    }
};

const drawHourCapsules = (cx, cy, R) => {
    for (let i = 0; i < 12; i++) {
        // The marks at 12, 3, 6 and 9 are longer and slightly thicker than the other eight.
        const quarter = i % 3 === 0;
        const w = R * (quarter ? 0.038 : 0.036);
        const angle = (i / 12) * Math.PI * 2;
        const inner = polar(cx, cy, angle, R * (quarter ? 0.78 : 0.805));
        const outer = polar(cx, cy, angle, R * 0.92);

        if (nightMode) {
            ctx.strokeStyle = css(gray(0.12, 0.6));
            ctx.lineWidth = w;
            ctx.lineCap = 'round';
            ctx.beginPath();
            ctx.moveTo(inner.x, inner.y);
            ctx.lineTo(outer.x, outer.y);
            ctx.stroke();

            ctx.save();
            ctx.shadowOffsetX = 0;
            ctx.shadowOffsetY = 0;
            ctx.shadowBlur = w * 3 * glow;
            ctx.shadowColor = css(withAlpha(lumeCol, 0.7 * glow));
            ctx.strokeStyle = css(lumeCol);
            ctx.lineWidth = w * 0.4;
            ctx.lineCap = 'round';
            ctx.beginPath();
            ctx.moveTo(inner.x, inner.y);
            ctx.lineTo(outer.x, outer.y);
            ctx.stroke();
            ctx.restore();
        } else {
            ctx.save();
            ctx.shadowOffsetX = w * 0.2;
            ctx.shadowOffsetY = w * 0.4;
            ctx.shadowBlur = w * 1.2;
            ctx.shadowColor = css(theme.shadow);
            ctx.strokeStyle = css(theme.hand);
            ctx.lineWidth = w;
            ctx.lineCap = 'round';
            ctx.beginPath();
            ctx.moveTo(inner.x, inner.y);
            ctx.lineTo(outer.x, outer.y);
            ctx.stroke();
            ctx.restore();

            ctx.strokeStyle = css(theme.strip || LUME_STRIP);
            ctx.lineWidth = w * 0.4;
            ctx.lineCap = 'round';
            ctx.beginPath();
            ctx.moveTo(inner.x, inner.y);
            ctx.lineTo(outer.x, outer.y);
            ctx.stroke();
        }
    }
};

const drawHourNumbers = (cx, cy, R) => {
    const fs = R * 0.14;
    ctx.font = `bold ${fs}px ${FONT}`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';

    const nums = [12, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
    const col = nightMode ? lumeCol : theme.num;

    for (let i = 0; i < nums.length; i++) {
        const angle = (i / 12) * Math.PI * 2;
        const p = polar(cx, cy, angle, R * 0.65);
        const t = String(nums[i]);

        if (nightMode) {
            ctx.save();
            ctx.shadowOffsetX = 0;
            ctx.shadowOffsetY = 0;
            ctx.shadowBlur = fs * 0.4 * glow;
            ctx.shadowColor = css(withAlpha(lumeCol, 0.6 * glow));
            ctx.fillStyle = css(col);
            ctx.fillText(t, p.x, p.y);
            ctx.restore();
        }
        ctx.fillStyle = css(col);
        ctx.fillText(t, p.x, p.y);
    }
};

const drawMinuteNumbers = (cx, cy, R) => {
    const fs = R * 0.065;
    ctx.font = `500 ${fs}px ${FONT}`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillStyle = css(nightMode ? withAlpha(lumeCol, 0.25) : theme.num);

    const nums = [60, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55];
    for (let i = 0; i < nums.length; i++) {
        const angle = (i / 12) * Math.PI * 2;
        const p = polar(cx, cy, angle, R * 1.02);
        ctx.fillText(String(nums[i]).padStart(2, '0'), p.x, p.y);
    }
};

const drawHand = (cx, cy, angle, length, width, R) => {
    const neckLen = R * 0.085;
    const neckStart = polar(cx, cy, angle, 0);
    const neckEnd = polar(cx, cy, angle, neckLen);
    const tip = polar(cx, cy, angle, length);

    if (nightMode) {
        ctx.strokeStyle = css(gray(0.12, 0.6));
        ctx.lineWidth = width;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(neckEnd.x, neckEnd.y);
        ctx.lineTo(tip.x, tip.y);
        ctx.stroke();

        ctx.lineWidth = width * 0.30;
        ctx.beginPath();
        ctx.moveTo(neckStart.x, neckStart.y);
        ctx.lineTo(neckEnd.x, neckEnd.y);
        ctx.stroke();

        ctx.save();
        ctx.shadowOffsetX = 0;
        ctx.shadowOffsetY = 0;
        ctx.shadowBlur = width * 2.5 * glow;
        ctx.shadowColor = css(withAlpha(lumeCol, 0.7 * glow));
        ctx.strokeStyle = css(lumeCol);
        ctx.lineWidth = width * 0.45;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(neckEnd.x, neckEnd.y);
        ctx.lineTo(tip.x, tip.y);
        ctx.stroke();
        ctx.restore();

        ctx.strokeStyle = css(lumeCol);
        ctx.lineWidth = width * 0.3;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(neckEnd.x, neckEnd.y);
        ctx.lineTo(tip.x, tip.y);
        ctx.stroke();
    } else {
        ctx.save();
        ctx.shadowOffsetX = width * 0.3;
        ctx.shadowOffsetY = width * 0.5;
        ctx.shadowBlur = width * 1.5;
        ctx.shadowColor = css(theme.shadow);
        ctx.strokeStyle = css(theme.hand);
        ctx.lineWidth = width;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(neckEnd.x, neckEnd.y);
        ctx.lineTo(tip.x, tip.y);
        ctx.stroke();
        ctx.restore();

        ctx.strokeStyle = css(theme.hand);
        ctx.lineWidth = width * 0.30;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(neckStart.x, neckStart.y);
        ctx.lineTo(neckEnd.x, neckEnd.y);
        ctx.stroke();

        ctx.strokeStyle = css(theme.strip || LUME_STRIP);
        ctx.lineWidth = width * 0.4;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.moveTo(neckEnd.x, neckEnd.y);
        ctx.lineTo(tip.x, tip.y);
        ctx.stroke();
    }
};

const drawSecondHand = (cx, cy, angle, R) => {
    const tip = polar(cx, cy, angle, R * 0.92);
    const tail = polar(cx, cy, angle + Math.PI, R * 0.15);

    // Night: the lume colour at 45%, opaque (it hides what it crosses, as by day), no glow.
    ctx.strokeStyle = css(nightMode ? dim(lumeCol, 0.45) : theme.sec);
    ctx.lineWidth = R * 0.009;
    ctx.lineCap = 'round';
    ctx.beginPath();
    ctx.moveTo(tail.x, tail.y);
    ctx.lineTo(tip.x, tip.y);
    ctx.stroke();
};

const drawCenterDot = (cx, cy, R) => {
    const r = R * 0.035;
    ctx.fillStyle = css(nightMode ? gray(0.15) : theme.hand);
    ctx.beginPath();
    ctx.arc(cx, cy, r, 0, Math.PI * 2);
    ctx.fill();
};

const drawSecondHandRing = (cx, cy, R) => {
    const r = R * 0.035 * 0.8;
    ctx.fillStyle = css(nightMode ? gray(0.12) : theme.sec);
    ctx.beginPath();
    ctx.arc(cx, cy, r, 0, Math.PI * 2);
    ctx.fill();
};

const drawAxisPin = (cx, cy, R) => {
    const r = R * 0.01;
    ctx.fillStyle = css(gray(0.41));
    ctx.beginPath();
    ctx.arc(cx, cy, r, 0, Math.PI * 2);
    ctx.fill();
};

const drawDateWindow = (cx, cy, R, date) => {
    const day = date.getDate();
    const text = String(day);

    const fs = R * 0.075;
    const wW = R * 0.13;
    const wH = R * 0.09;
    const wX = cx + R * 0.38 - wW / 2;
    const wY = cy - wH / 2;
    const cr = R * 0.012;

    const tx = wX + wW / 2;
    const ty = wY + wH / 2 + (IS_BLINK ? fs * 0.06 : 0);

    if (nightMode) {
        ctx.save();
        ctx.shadowBlur = fs * 0.4 * glow;
        ctx.shadowColor = css(withAlpha(lumeCol, 0.6 * glow));
        ctx.font = `500 ${fs}px ${FONT}`;
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillStyle = css(lumeCol);
        ctx.fillText(text, tx, ty);
        ctx.restore();
        ctx.fillStyle = css(lumeCol);
        ctx.font = `500 ${fs}px ${FONT}`;
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText(text, tx, ty);
        return;
    }

    const isDark = luma(theme.bg) < 0.4;
    let windowBg, textColor;

    if (isDark) {
        const { r, g, b } = theme.bg;
        windowBg = css(C(r * 0.55, g * 0.55, b * 0.55));
        textColor = css(gray(0.88));
    } else {
        windowBg = 'rgba(255,255,255,0.92)';
        textColor = css(C(0.15, 0.15, 0.15));
    }

    if (isDark) {
        roundRectPath(wX, wY, wW, wH, cr);
        ctx.fillStyle = windowBg;
        ctx.fill();

        ctx.save();
        roundRectPath(wX, wY, wW, wH, cr);
        ctx.clip();

        const insetH = wH * 0.35;
        let grad = ctx.createLinearGradient(wX, wY, wX, wY + insetH);
        grad.addColorStop(0, 'rgba(0,0,0,0.4)');
        grad.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = grad;
        ctx.fillRect(wX, wY, wW, insetH);

        const btmH = wH * 0.25;
        grad = ctx.createLinearGradient(wX, wY + wH - btmH, wX, wY + wH);
        grad.addColorStop(0, 'rgba(255,255,255,0)');
        grad.addColorStop(1, 'rgba(255,255,255,0.08)');
        ctx.fillStyle = grad;
        ctx.fillRect(wX, wY + wH - btmH, wW, btmH);

        const leftW = wW * 0.2;
        grad = ctx.createLinearGradient(wX, wY, wX + leftW, wY);
        grad.addColorStop(0, 'rgba(0,0,0,0.2)');
        grad.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = grad;
        ctx.fillRect(wX, wY, leftW, wH);

        ctx.restore();

        ctx.save();
        roundRectPath(wX, wY, wW, wH, cr);
        ctx.clip();
        ctx.lineWidth = 1;
        ctx.strokeStyle = 'rgba(0,0,0,0.35)';
        ctx.beginPath();
        ctx.moveTo(wX + cr, wY);
        ctx.lineTo(wX + wW - cr, wY);
        ctx.stroke();
        ctx.strokeStyle = 'rgba(255,255,255,0.1)';
        ctx.beginPath();
        ctx.moveTo(wX + cr, wY + wH);
        ctx.lineTo(wX + wW - cr, wY + wH);
        ctx.stroke();
        ctx.restore();
    } else {
        ctx.save();
        ctx.shadowOffsetX = R * 0.003;
        ctx.shadowOffsetY = R * 0.005;
        ctx.shadowBlur = R * 0.012;
        ctx.shadowColor = css(theme.shadow);
        roundRectPath(wX, wY, wW, wH, cr);
        ctx.fillStyle = windowBg;
        ctx.fill();
        ctx.restore();

        ctx.save();
        roundRectPath(wX, wY, wW, wH, cr);
        ctx.clip();
        const insetH = wH * 0.3;
        let grad = ctx.createLinearGradient(wX, wY, wX, wY + insetH);
        grad.addColorStop(0, 'rgba(0,0,0,0.12)');
        grad.addColorStop(1, 'rgba(0,0,0,0)');
        ctx.fillStyle = grad;
        ctx.fillRect(wX, wY, wW, insetH);

        const btmH = wH * 0.25;
        grad = ctx.createLinearGradient(wX, wY + wH - btmH, wX, wY + wH);
        grad.addColorStop(0, 'rgba(255,255,255,0)');
        grad.addColorStop(1, 'rgba(255,255,255,0.2)');
        ctx.fillStyle = grad;
        ctx.fillRect(wX, wY + wH - btmH, wW, btmH);
        ctx.restore();

        roundRectPath(wX, wY, wW, wH, cr);
        ctx.strokeStyle = css(withAlpha(theme.num, 0.18));
        ctx.lineWidth = 0.5;
        ctx.stroke();
    }

    ctx.font = `500 ${fs}px ${FONT}`;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillStyle = textColor;
    ctx.fillText(text, tx, ty);
};

const drawTemperature = (W, H, text) => {
    const minSide = Math.min(W, H);
    const margin = minSide * 0.05;
    const rightEdge = W - margin;

    const tempFs = minSide * 0.032;
    ctx.font = `500 ${tempFs}px ${FONT}`;
    ctx.textAlign = 'right';
    ctx.textBaseline = 'bottom';

    if (nightMode) {
        ctx.save();
        ctx.shadowBlur = tempFs * 0.3 * glow;
        ctx.shadowColor = css(withAlpha(lumeCol, 0.5 * glow));
        ctx.fillStyle = css(withAlpha(lumeCol, 0.7));
        ctx.fillText(text, rightEdge, H - margin);
        ctx.restore();

        if (weather.city) {
            const cityFs = minSide * 0.018;
            ctx.font = `500 ${cityFs}px ${FONT}`;
            ctx.fillStyle = css(withAlpha(lumeCol, 0.4));
            ctx.fillText(weather.city, rightEdge, H - margin - tempFs - minSide * 0.004);
        }
        return;
    }

    const a = luma(theme.bg) < 0.4 ? 0.7 : 0.5;

    ctx.fillStyle = css(withAlpha(theme.num, a));
    ctx.fillText(text, rightEdge, H - margin);

    if (weather.city) {
        const cityFs = minSide * 0.018;
        ctx.font = `500 ${cityFs}px ${FONT}`;
        ctx.fillStyle = css(withAlpha(theme.num, a * 0.7));
        ctx.fillText(weather.city, rightEdge, H - margin - tempFs - minSide * 0.004);
    }
};

// ─── Static layer ──────────────────────────────────────────────

// Everything that doesn't move between frames (background, ticks, numbers, date
// window, temperature) is drawn once into an offscreen canvas, like staticLayer in
// Chronoface.app: shadows and glow aren't recomputed every frame, and a frame starts
// with a single drawImage. The layer is rebuilt when its key changes.
let staticLayer = null;
let staticKey = '';
// Bumped when a web font finishes loading (Jost where Futura is missing):
// otherwise the layer would keep the numbers in the fallback font.
let fontsVersion = 0;

const drawStaticLayer = (W, H, dpr, cx, cy, R, now) => {
    const key = [
        canvas.width, canvas.height, settings.theme, settings.lumeColor, glow, nightMode,
        settings.showDate ? now.getDate() : '-',
        settings.showTemp ? `${weather.temp}|${weather.city}` : '-',
        fontsVersion
    ].join('|');

    if (key !== staticKey) {
        if (!staticLayer) staticLayer = document.createElement('canvas');
        staticLayer.width = canvas.width;
        staticLayer.height = canvas.height;
        // The drawing functions write to the shared ctx: swap it while building the layer.
        const mainCtx = ctx;
        ctx = staticLayer.getContext('2d', { alpha: false });
        try {
            ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
            ctx.fillStyle = css(nightMode ? C(0, 0, 0) : theme.bg);
            ctx.fillRect(0, 0, W, H);

            drawMinuteTicks(cx, cy, R);
            drawHourCapsules(cx, cy, R);
            drawHourNumbers(cx, cy, R);
            drawMinuteNumbers(cx, cy, R);

            if (settings.showDate) {
                drawDateWindow(cx, cy, R, now);
            }
            if (settings.showTemp && weather.temp) {
                drawTemperature(W, H, weather.temp);
            }
        } finally {
            ctx = mainCtx;
        }
        staticKey = key;
    }

    ctx.setTransform(1, 0, 0, 1, 0, 0);
    ctx.drawImage(staticLayer, 0, 0);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
};

// ─── Page controls ─────────────────────────────────────────────

// The settings, back and download buttons take their colours from the dial, so they stay
// visible on light themes: tinted with the lume colour at night, theme ink (the numeral
// colour) by day. CSS variables, rewritten only when the look changes.
let chromeKey = '';

const updateChrome = () => {
    const key = nightMode ? `night|${settings.lumeColor}` : `day|${settings.theme}`;
    if (key === chromeKey) return;
    chromeKey = key;
    const mix = (c, t) => C(c.r + (1 - c.r) * t, c.g + (1 - c.g) * t, c.b + (1 - c.b) * t);
    let vars;
    if (nightMode) {
        vars = {
            '--cta-bg': withAlpha(lumeCol, 0.14),
            '--cta-border': withAlpha(lumeCol, 0.35),
            '--cta-bg-hover': withAlpha(lumeCol, 0.24),
            '--cta-border-hover': withAlpha(lumeCol, 0.55),
            '--cta-fg': mix(lumeCol, 0.55),
            '--ui-fg': gray(1),
            '--ui-bg': gray(1, 0.08),
            '--ui-border': gray(1, 0.1),
            '--ui-bg-hover': gray(1, 0.18),
            '--ui-border-hover': gray(1, 0.25)
        };
    } else {
        const ink = withAlpha(theme.num, 1);
        vars = {
            '--cta-bg': ink,
            '--cta-border': ink,
            '--cta-bg-hover': ink,
            '--cta-border-hover': ink,
            '--cta-fg': theme.bg,
            '--ui-fg': ink,
            '--ui-bg': withAlpha(ink, 0.08),
            '--ui-border': withAlpha(ink, 0.18),
            '--ui-bg-hover': withAlpha(ink, 0.16),
            '--ui-border-hover': withAlpha(ink, 0.3)
        };
    }
    const style = document.body.style;
    for (const name in vars) style.setProperty(name, css(vars[name]));
};

// ─── Main draw ─────────────────────────────────────────────────

const draw = () => {
    const dpr = window.devicePixelRatio || 1;
    const W = canvas.clientWidth;
    const H = canvas.clientHeight;

    // Integer buffer size: with a fractional W * dpr the old comparison was always
    // true, and the canvas was reallocated on every frame.
    const bufW = Math.floor(W * dpr);
    const bufH = Math.floor(H * dpr);
    if (canvas.width !== bufW || canvas.height !== bufH) {
        canvas.width = bufW;
        canvas.height = bufH;
    }

    const cx = W / 2;
    const cy = H / 2;
    const R = Math.min(W, H) * 0.44;

    theme = THEMES[settings.theme] || THEMES.turquoise;
    lumeCol = LUME_COLORS[settings.lumeColor] || LUME_COLORS.cyan;
    glow = settings.glowIntensity;
    const nightNow = resolveNightMode();
    // The canvas still holds the last frame of the old mode here: the transition
    // takes its snapshot before the new mode is drawn.
    if (nightNow !== nightMode && !skipModeFade) modeFade.start(nightNow);
    skipModeFade = false;
    nightMode = nightNow;
    updateChrome();

    const now = new Date();
    drawStaticLayer(W, H, dpr, cx, cy, R, now);

    const hours = now.getHours() % 12;
    const minutes = now.getMinutes();
    const seconds = now.getSeconds();
    const frac = now.getMilliseconds() / 1000;

    let secVal;
    switch (settings.movement) {
        case 'quartz':     secVal = seconds; break;
        case 'mechanical': secVal = seconds + Math.floor(frac * 8) / 8; break;
        default:           secVal = seconds + frac;
    }

    const hourAngle   = ((hours + minutes / 60) / 12) * Math.PI * 2;
    const minuteAngle = ((minutes + secVal / 60) / 60) * Math.PI * 2;
    const secondAngle = (secVal / 60) * Math.PI * 2;

    drawHand(cx, cy, hourAngle,   R * 0.63, R * 0.045, R);
    drawHand(cx, cy, minuteAngle, R * 0.88, R * 0.045, R);
    drawCenterDot(cx, cy, R);
    drawSecondHand(cx, cy, secondAngle, R);
    drawSecondHandRing(cx, cy, R);
    drawAxisPin(cx, cy, R);
};

// ─── Day / night transition ────────────────────────────────────

// The switch between day and night plays in two phases over a snapshot of the old
// mode, laid over the canvas; the canvas itself draws the new mode right away and
// its drawing code knows nothing of the transition.
//   Dusk: the snapshot of the day dims under a black sheet, then the two lift
//         together and uncover the night dial: the light goes off, the lume shows.
//   Dawn: the snapshot of the night fades off a dimmed day, then the day brightens.
// A switch the user made (a settings change just before it) takes about half a
// second. The automatic one at sunset and sunrise is slower, and the brightening at
// dawn the slowest: a bright page coming up at once in a dark room is unpleasant.
const MODE_FADE_MS = {
    manual: { dusk: [300, 250], dawn: [250, 300] },
    auto:   { dusk: [1200, 800], dawn: [800, 4200] }
};
const MODE_FADE_DIM = 0.8;        // how far the day dims
const MODE_FADE_OVERLAP = 0.85;   // phase 2 starts at this share of phase 1: no pause between them
const MODE_FADE_EASE = 'cubic-bezier(0.42, 0, 0.58, 1)';

// No transition for the first frame, nor for the first one after the tab was hidden:
// a switch that happened meanwhile is shown as it is, not replayed.
let skipModeFade = true;
document.addEventListener('visibilitychange', () => { skipModeFade = true; });

const modeFade = (() => {
    const group = document.getElementById('mode-fade');
    const snap = document.getElementById('mode-fade-snap');
    const sheet = document.getElementById('mode-fade-sheet');
    const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
    let timers = [];

    const set = (el, opacity, ms) => {
        el.style.transition = ms ? `opacity ${ms}ms ${MODE_FADE_EASE}` : 'none';
        if (!ms) void el.offsetWidth;   // apply the jump before the next transition starts
        el.style.opacity = String(opacity);
    };
    const finish = () => {
        timers.forEach(clearTimeout);
        timers = [];
        group.hidden = true;
        snap.width = snap.height = 0;   // free the snapshot
    };
    const later = (ms, fn) => { timers.push(setTimeout(fn, ms)); };

    return {
        start(toNight) {
            // A second switch during a transition starts over from the picture on the canvas.
            finish();
            if (reducedMotion.matches) return;
            const byUser = performance.now() - lastSettingsChange < 1000;
            const [p1, p2] = MODE_FADE_MS[byUser ? 'manual' : 'auto'][toNight ? 'dusk' : 'dawn'];

            snap.width = canvas.width;
            snap.height = canvas.height;
            snap.getContext('2d').drawImage(canvas, 0, 0);
            group.hidden = false;
            set(group, 1, 0);
            if (toNight) {
                // day snapshot < sheet; then both lift off the night dial
                snap.style.zIndex = '0';
                sheet.style.zIndex = '1';
                set(snap, 1, 0);
                set(sheet, 0, 0);
                void sheet.offsetWidth;
                set(sheet, MODE_FADE_DIM, p1);
                later(p1 * MODE_FADE_OVERLAP, () => set(group, 0, p2));
            } else {
                // sheet < night snapshot, both over the day dial
                sheet.style.zIndex = '0';
                snap.style.zIndex = '1';
                set(sheet, MODE_FADE_DIM, 0);
                set(snap, 1, 0);
                void snap.offsetWidth;
                set(snap, 0, p1);
                later(p1 * MODE_FADE_OVERLAP, () => set(sheet, 0, p2));
            }
            later(p1 * MODE_FADE_OVERLAP + p2 + 50, finish);
        }
    };
})();

// ─── Animation loop ────────────────────────────────────────────

// The frame rate follows the movement, as in Chronoface.app: Quartz redraws once a
// second, Mechanical on each of its 8 steps per second, and between steps the page
// sleeps on a timer. The smooth Digital runs at 30 fps: exactly every second frame
// at 60 Hz and every fourth at 120 Hz, with no judder from uneven steps.
const STEP_MS = { quartz: 1000, mechanical: 125 };
const DIGITAL_FRAME_MS = 1000 / 30;

let frameId = 0;
let stepTimer = 0;
let lastFrameTs = -Infinity;
let dirty = true;

const scheduleFrame = () => {
    if (!frameId) frameId = requestAnimationFrame(animate);
};

// Redraw on the next frame: settings, window size or font changed.
const requestRedraw = () => {
    dirty = true;
    clearTimeout(stepTimer);
    stepTimer = 0;
    scheduleFrame();
};

const animate = (ts) => {
    frameId = 0;
    const step = STEP_MS[settings.movement];
    if (step) {
        draw();
        dirty = false;
        // +2 ms: wake up just past the step boundary; rAF aligns the frame.
        stepTimer = setTimeout(() => {
            stepTimer = 0;
            scheduleFrame();
        }, step - (Date.now() % step) + 2);
        return;
    }
    // 4 ms tolerance: rAF timestamps jitter, without it every other frame would be skipped.
    if (dirty || ts - lastFrameTs >= DIGITAL_FRAME_MS - 4) {
        draw();
        dirty = false;
        lastFrameTs = ts;
    }
    scheduleFrame();
};

// ─── Settings UI ───────────────────────────────────────────────

// The city field behaves as in Chronoface.app: on focus it clears and the current
// name moves to the placeholder; ↑/↓ move through results, Enter picks, Esc cancels.
const initCitySearch = () => {
    const input = document.getElementById('city-input');
    const list = document.getElementById('city-results');
    const status = document.getElementById('city-status');
    const locateBtn = document.getElementById('locate-btn');
    // Cached markup from before city search (with the old <select>): no search,
    // but the rest of the panel and the clock work.
    if (!input || !list || !status || !locateBtn) return;
    const locateLabel = locateBtn.querySelector('span');
    const PLACEHOLDER = 'Search city';

    let current = settings.location;
    let matches = [];
    let selected = -1;
    let debounce = null;
    let controller = null;

    input.value = current.name;

    const showStatus = (text) => {
        status.textContent = text;
        status.hidden = !text;
    };

    const cancelSearch = () => {
        clearTimeout(debounce);
        debounce = null;
        if (controller) {
            controller.abort();
            controller = null;
        }
    };

    const hideResults = () => {
        matches = [];
        selected = -1;
        list.hidden = true;
        list.textContent = '';
        input.setAttribute('aria-expanded', 'false');
        input.removeAttribute('aria-activedescendant');
    };

    const select = (index) => {
        selected = index;
        list.querySelectorAll('[role="option"]').forEach((li, i) => {
            li.classList.toggle('selected', i === index);
            li.setAttribute('aria-selected', String(i === index));
            if (i === index) li.scrollIntoView({ block: 'nearest' });
        });
        if (index >= 0) {
            input.setAttribute('aria-activedescendant', `city-option-${index}`);
        } else {
            input.removeAttribute('aria-activedescendant');
        }
    };

    const applyLocation = (location) => {
        settings.location = location;
        current = settings.location;
        if (document.activeElement !== input) input.value = current.name;
        resetWeather();
        if (settings.showTemp) fetchWeather();
    };

    const pick = (index) => {
        const match = matches[index];
        if (!match) return;
        // Remember the choice first: blur will put it into the field.
        current = match.location;
        input.blur();
        (match.isEnglish ? Promise.resolve(match.location) : resolveEnglishName(match)).then(applyLocation);
    };

    const showResults = (emptyMessage) => {
        list.textContent = '';
        if (matches.length === 0) {
            const li = document.createElement('li');
            li.className = 'empty';
            li.textContent = emptyMessage;
            list.appendChild(li);
        }
        matches.forEach((match, i) => {
            const li = document.createElement('li');
            li.id = `city-option-${i}`;
            li.setAttribute('role', 'option');
            const name = document.createElement('span');
            name.textContent = match.location.name;
            li.appendChild(name);
            if (match.detail) {
                const detail = document.createElement('span');
                detail.className = 'detail';
                detail.textContent = match.detail;
                li.appendChild(detail);
            }
            li.addEventListener('click', () => pick(i));
            list.appendChild(li);
        });
        list.hidden = false;
        input.setAttribute('aria-expanded', 'true');
        select(matches.length ? 0 : -1);
    };

    const search = (query) => {
        cancelSearch();
        const request = new AbortController();
        controller = request;
        searchCities(query, request.signal).then(result => {
            // While waiting, the query changed or editing ended.
            if (controller !== request || document.activeElement !== input) return;
            controller = null;
            matches = result || [];
            showResults(result === null ? 'Search is unavailable offline' : 'No matching cities');
        }).catch(() => {});
    };

    // A click on the list must not take focus from the field, or blur would hide the list before the click.
    list.addEventListener('mousedown', e => e.preventDefault());

    input.addEventListener('focus', () => {
        input.placeholder = current.name;
        input.value = '';
        showStatus('');
    });

    input.addEventListener('blur', () => {
        cancelSearch();
        hideResults();
        input.placeholder = PLACEHOLDER;
        input.value = current.name;
    });

    input.addEventListener('input', () => {
        cancelSearch();
        const query = input.value.trim();
        if (query.length < 2) {
            hideResults();
            return;
        }
        debounce = setTimeout(() => search(query), 300);
    });

    input.addEventListener('keydown', (e) => {
        if (e.isComposing) return;
        const hasResults = !list.hidden && matches.length > 0;
        if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
            if (!hasResults) return;
            e.preventDefault();
            const step = e.key === 'ArrowDown' ? 1 : -1;
            select(Math.min(Math.max(selected + step, 0), matches.length - 1));
        } else if (e.key === 'Enter') {
            e.preventDefault();
            if (hasResults) {
                pick(Math.max(selected, 0));
                return;
            }
            // No answer yet: search right away.
            const query = input.value.trim();
            if (query.length >= 2) search(query);
        } else if (e.key === 'Escape') {
            // Esc cancels typing instead of closing the settings panel.
            e.stopPropagation();
            input.blur();
        }
    });

    // Geolocation is only available in a secure context (https, localhost).
    if (!navigator.geolocation || !window.isSecureContext) {
        locateBtn.hidden = true;
        return;
    }
    locateBtn.addEventListener('click', () => {
        locateBtn.disabled = true;
        locateLabel.textContent = 'Locating…';
        showStatus('');
        locateMe()
            .then(applyLocation, (err) => {
                showStatus(err && err.code === 1
                    ? 'Location access is blocked for this page. Allow it in the browser settings or search for your city.'
                    : 'Your browser couldn\'t determine its location right now. Try again later or search for your city.');
            })
            .then(() => {
                locateBtn.disabled = false;
                locateLabel.textContent = 'My Location';
            });
    });
};

const initUI = () => {
    const panel = document.getElementById('panel');
    const overlay = document.getElementById('overlay');
    const settingsBtn = document.getElementById('settings-btn');

    const openPanel  = () => { panel.classList.add('open'); overlay.classList.add('visible'); };
    const closePanel = () => { panel.classList.remove('open'); overlay.classList.remove('visible'); };

    const panelClose = document.getElementById('panel-close');

    settingsBtn.addEventListener('click', () => {
        panel.classList.contains('open') ? closePanel() : openPanel();
    });
    overlay.addEventListener('click', closePanel);
    if (panelClose) panelClose.addEventListener('click', closePanel);

    document.addEventListener('keydown', (e) => {
        if (e.key === 'Escape') closePanel();
        if ((e.key === 'f' || e.key === 'F') && !panel.classList.contains('open')) {
            if (!document.fullscreenElement) {
                document.documentElement.requestFullscreen().catch(() => {});
            } else {
                document.exitFullscreen();
            }
        }
    });

    // Tabs (Day / Night)
    const tabs = document.querySelectorAll('.tab-bar .tab');
    const tabDay = document.getElementById('tab-day');
    const tabNight = document.getElementById('tab-night');
    const autoCheckbox = document.getElementById('auto-mode');

    const switchTab = (tab) => {
        tabs.forEach(t => t.classList.remove('active'));
        document.querySelector(`.tab[data-tab="${tab}"]`).classList.add('active');
        tabDay.classList.toggle('active', tab === 'day');
        tabNight.classList.toggle('active', tab === 'night');
    };

    const syncFromSettings = () => {
        const mode = settings.nightMode;
        autoCheckbox.checked = mode === 'auto';
        // In Auto the open tab is the mode the clock shows right now.
        const night = mode === 'auto' ? resolveNightMode() : mode === 'night';
        switchTab(night ? 'night' : 'day');
    };
    syncFromSettings();

    // Picking Day or Night is an explicit choice and switches Auto off, as the
    // Day / Night / Auto control in Chronoface.app does.
    tabs.forEach(tab => {
        tab.addEventListener('click', () => {
            const val = tab.dataset.tab;
            switchTab(val);
            autoCheckbox.checked = false;
            settings.nightMode = val;
        });
    });

    autoCheckbox.addEventListener('change', () => {
        if (autoCheckbox.checked) {
            settings.nightMode = 'auto';
            // Open the tab for the mode Auto shows now, so its settings are the ones on screen.
            switchTab(resolveNightMode() ? 'night' : 'day');
        } else {
            const activeTab = document.querySelector('.tab-bar .tab.active').dataset.tab;
            settings.nightMode = activeTab;
        }
    });

    // Theme circles
    const themeGrid = document.getElementById('theme-grid');
    for (const key of THEME_ORDER) {
        const el = document.createElement('div');
        el.className = 'color-swatch' + (settings.theme === key ? ' selected' : '');
        el.style.backgroundColor = css(THEMES[key].bg);
        el.title = key;
        el.addEventListener('click', () => {
            settings.theme = key;
            themeGrid.querySelectorAll('.color-swatch').forEach(c => c.classList.remove('selected'));
            el.classList.add('selected');
        });
        themeGrid.appendChild(el);
    }

    // Lume circles
    const lumeGrid = document.getElementById('lume-grid');
    for (const key of LUME_ORDER) {
        const el = document.createElement('div');
        el.className = 'lume-swatch' + (settings.lumeColor === key ? ' selected' : '');
        el.style.backgroundColor = css(LUME_COLORS[key]);
        el.title = key;
        el.addEventListener('click', () => {
            settings.lumeColor = key;
            lumeGrid.querySelectorAll('.lume-swatch').forEach(c => c.classList.remove('selected'));
            el.classList.add('selected');
        });
        lumeGrid.appendChild(el);
    }

    // Glow slider
    const glowSlider = document.getElementById('glow-slider');
    const glowValue = document.getElementById('glow-value');
    glowSlider.value = Math.round(settings.glowIntensity * 100);
    glowValue.textContent = `${glowSlider.value}%`;
    glowSlider.addEventListener('input', () => {
        settings.glowIntensity = parseInt(glowSlider.value, 10) / 100;
        glowValue.textContent = `${glowSlider.value}%`;
    });

    // Movement buttons
    const movBtns = document.getElementById('movement-btns');
    movBtns.querySelectorAll('button').forEach(btn => {
        if (btn.dataset.value === settings.movement) btn.classList.add('active');
        btn.addEventListener('click', () => {
            settings.movement = btn.dataset.value;
            movBtns.querySelectorAll('button').forEach(b => b.classList.remove('active'));
            btn.classList.add('active');
        });
    });

    initCitySearch();

    // Checkboxes
    const showDateEl = document.getElementById('show-date');
    showDateEl.checked = settings.showDate;
    showDateEl.addEventListener('change', () => { settings.showDate = showDateEl.checked; });

    const showTempEl = document.getElementById('show-temp');
    showTempEl.checked = settings.showTemp;
    showTempEl.addEventListener('change', () => {
        settings.showTemp = showTempEl.checked;
        if (showTempEl.checked) { weather.lastFetch = 0; fetchWeather(); }
    });

    // Cursor auto-hide
    let cursorTimer;
    document.addEventListener('mousemove', () => {
        document.body.classList.add('active');
        clearTimeout(cursorTimer);
        cursorTimer = setTimeout(() => {
            if (!panel.classList.contains('open')) {
                document.body.classList.remove('active');
            }
        }, 3000);
    });

    // Fullscreen on double-click
    canvas.addEventListener('dblclick', () => {
        if (!document.fullscreenElement) {
            document.documentElement.requestFullscreen().catch(() => {});
        } else {
            document.exitFullscreen();
        }
    });
};

// ─── Init ──────────────────────────────────────────────────────

const init = () => {
    canvas = document.getElementById('clock');
    // The frame is always opaque (it starts with the background): the compositor needn't blend it.
    ctx = canvas.getContext('2d', { alpha: false });

    // The clock must start even if the settings panel doesn't match the markup.
    try {
        initUI();
    } catch (e) {
        console.error(e);
    }

    window.addEventListener('resize', requestRedraw);
    if (document.fonts) {
        document.fonts.addEventListener('loadingdone', () => {
            fontsVersion++;
            requestRedraw();
        });
    }

    if (settings.showTemp) fetchWeather();

    setInterval(() => {
        if (settings.showTemp) fetchWeather();
    }, 60000);

    document.body.classList.add('active');
    setTimeout(() => { document.body.classList.remove('active'); }, 3000);

    // Show settings hint on first visit
    const hint = document.getElementById('settings-hint');
    if (hint && !localStorage.getItem('cf-hint-seen')) {
        setTimeout(() => {
            hint.classList.add('visible');
            setTimeout(() => {
                hint.classList.remove('visible');
                localStorage.setItem('cf-hint-seen', '1');
            }, 4000);
        }, 1500);
    }

    const settingsBtn = document.getElementById('settings-btn');
    if (settingsBtn && hint) {
        settingsBtn.addEventListener('click', () => {
            hint.classList.remove('visible');
            localStorage.setItem('cf-hint-seen', '1');
        });
    }

    scheduleFrame();
};

document.addEventListener('DOMContentLoaded', init);

})();
// A short, readable name for the device the speed readout is running on. Pure apart from the inputs
// passed in, so test/perf-meter.test.mjs can check it.
//
// iPhones don't tell web pages their model, so this goes by screen size: each size belongs to a small
// family of phones (Apple's published screen sizes, portrait points). iPads all report as Macs with a
// touch screen, so they show as "iPad" plus their size.

const IPHONE_SIZES = {
  '320x568': 'iPhone SE (1st)',
  '375x667': 'iPhone SE / 6 to 8',
  '414x736': 'iPhone 6 to 8 Plus',
  '375x812': 'iPhone X / XS / 11 Pro / 12 mini / 13 mini',
  '414x896': 'iPhone XR / XS Max / 11 / 11 Pro Max',
  '390x844': 'iPhone 12 / 13 / 14 / 16e',
  '428x926': 'iPhone 12 Pro Max / 13 Pro Max / 14 Plus',
  '393x852': 'iPhone 14 Pro / 15 / 15 Pro / 16',
  '430x932': 'iPhone 14 Pro Max / 15 Plus / 15 Pro Max / 16 Plus',
  '402x874': 'iPhone 16 Pro / 17 / 17 Pro',
  '440x956': 'iPhone 16 Pro Max / 17 Pro Max',
  '420x912': 'iPhone Air',
};

// ua: navigator.userAgent, platform: navigator.platform, touch: navigator.maxTouchPoints,
// sw/sh: screen.width/height, dpr: devicePixelRatio, gpu: WebGL renderer string (may be '').
export function describeDevice({ ua = '', platform = '', touch = 0, sw = 0, sh = 0, dpr = 1, gpu = '' } = {}) {
  const w = Math.min(sw, sh), h = Math.max(sw, sh);
  const size = `${w}x${h}`;
  const scale = `@${Math.round(dpr * 100) / 100}x`;
  const ios = (ua.match(/OS (\d+)[_.](\d+)/) || []).slice(1).join('.');
  let name;
  if (/iPhone/.test(ua)) name = IPHONE_SIZES[size] || 'iPhone';
  else if (/iPad/.test(ua) || (platform === 'MacIntel' && touch > 1)) name = 'iPad';
  else if (/Android/.test(ua)) name = ((ua.match(/Android [\d.]+; ([^;)]+)/) || [])[1] || 'Android').trim();
  else if (/Mac/.test(platform)) name = 'Mac';
  else if (/Win/.test(platform)) name = 'Windows PC';
  else name = 'Computer';
  const os = ios && /iPhone|iPad/.test(ua) ? ` iOS ${ios}` : '';
  return { name, size: `${size}${scale}`, os: os.trim(), gpu: cleanGpu(gpu), line: `${name}${os} · ${size}${scale}` };
}

function cleanGpu(g) {
  return String(g || '')
    .replace(/^ANGLE \(|\)$/g, '')
    .replace(/ Direct3D.*$/, '')
    .slice(0, 40);
}

// Read the inputs from the browser (kept separate so the rest stays pure).
export function readDevice(gl) {
  let gpu = '';
  try {
    const ext = gl && gl.getExtension('WEBGL_debug_renderer_info');
    gpu = ext ? gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) : gl ? gl.getParameter(gl.RENDERER) : '';
  } catch {}
  const s = typeof screen !== 'undefined' ? screen : {};
  const n = typeof navigator !== 'undefined' ? navigator : {};
  return describeDevice({
    ua: n.userAgent || '',
    platform: n.platform || '',
    touch: n.maxTouchPoints || 0,
    sw: s.width || 0,
    sh: s.height || 0,
    dpr: (typeof window !== 'undefined' && window.devicePixelRatio) || 1,
    gpu,
  });
}

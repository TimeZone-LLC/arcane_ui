'use strict';
const one = selector => document.querySelector(selector);
const all = selector => [...document.querySelectorAll(selector)];
const root = document.documentElement;
const frames = () => all(':is(.frame-live,.hero-demo) iframe');
const trigger = one('#theme-trigger');
const picker = one('#theme-picker');
const options = all('#theme-picker button');
const mode = one('#mode');
const feedback = one('#feedback');
const menu = one('#open-menu');
const rail = one('#navigation');
const drawer = one('#drawer');
const page = one('#main');

let messageTimer;
function announce(text) {
  feedback.textContent = text;
  clearTimeout(messageTimer);
  messageTimer = setTimeout(() => feedback.textContent = '', 3000);
}
function remember(key, value) {
  try { localStorage.setItem(key, value); } catch {}
}

function updateFrame(frame) {
  const {theme, mode} = root.dataset;
  frame.contentWindow.postMessage({action:'appearance', theme, mode}, location.origin);
}
for (const frame of frames()) frame.addEventListener('load', () => updateFrame(frame));

// The slot holds its example only while the theme displays it. Unseen, the example
// would start over without any width each time another theme moves the hero.
const heroDemo = one('.hero-demo');
new ResizeObserver(() => {
  if (!heroDemo.clientWidth) return heroDemo.replaceChildren();
  if (heroDemo.firstChild) return;
  const frame = document.createElement('iframe');
  frame.title = one('.hero-title').textContent + ' example';
  frame.src = heroDemo.dataset.src;
  frame.height = parseFloat(root.style.getPropertyValue('--example')) || 200;
  frame.addEventListener('load', () => updateFrame(frame));
  heroDemo.append(frame);
}).observe(heroDemo);

/* Where reading starts below the masthead. Each theme sets its own padding. */
const topEdge = () => parseFloat(getComputedStyle(root).scrollPaddingTop) || 0;

// The browser's own scroll anchoring would correct the position a second time.
function withoutAnchoring(change) {
  root.style.overflowAnchor = 'none';
  change();
  root.style.overflowAnchor = '';
}

const passages = all('.hero,.section h2,.section-body>*');
// A sticky passage stands still while the text around it moves.
const flows = part => getComputedStyle(part).position !== 'sticky';

/** Where a part starts and ends, counted from the reading edge. */
function placeOf(part) {
  const {top, bottom} = part.getBoundingClientRect(), edge = topEdge();
  return {part, start:top - edge, end:bottom - edge};
}
/** The nearest first. */
function placesOf(parts) {
  return parts.filter(flows).map(placeOf).sort((a, b) => Math.abs(a.start) - Math.abs(b.start));
}
let kept;
/** Until the reader scrolls, every change goes by the same passages, so going back is exact. */
function keptPlaces() {
  if (kept) {
    const {start, end} = placeOf(kept.now.part);
    if (Math.abs(start - kept.now.start) > 2 && Math.abs(end - kept.now.end) > 2) kept = undefined;
  }
  return kept?.places || [];
}
function readingPlaces() {
  const places = keptPlaces();
  return places.length || !scrollY ? places : placesOf(passages).filter(({end}) => end > 0);
}

/** Run a change that moves the layout, keep the first of these places in view and tell where it is now. */
function hold(places, change) {
  let held;
  withoutAnchoring(() => {
    change();
    // The new layout may have made the first one sticky.
    const place = places.find(({part}) => flows(part));
    if (!place) return;
    const {start, end} = placeOf(place.part), top = start - place.start;
    // A long passage that is now short would be above the edge altogether.
    // Not scrollBy: Safari on touch repeats it when a frame is added at the same time.
    scrollTo({top:scrollY + (end > top ? top : end - place.end), behavior:'instant'});
    held = {places, now:placeOf(place.part)};
  });
  return held;
}
function keepPlace(change, places = readingPlaces()) {
  kept = hold(places, change);
}

function resizeFrame(frame, height) {
  const {top, bottom} = frame.getBoundingClientRect();
  const below = part => frame.compareDocumentPosition(part) & Node.DOCUMENT_POSITION_FOLLOWING;
  let places = [];
  if (document.activeElement !== frame) {
    places = keptPlaces();
    // Someone reading below the example should not be pushed away by it.
    if (!places.length && top < topEdge() && bottom < innerHeight) places = placesOf(passages.filter(below));
  }
  keepPlace(() => {
    frame.height = height;
    if (heroDemo.contains(frame)) root.style.setProperty('--example', height + 'px');
  }, places);
}

// A theme that sets --columns:2 gets the text of a section and its sources as two
// parts. Slots leave the document in reading order for the other themes. data-split
// is there because Firefox does not restyle :has() when the slot of a child changes.
const sources = all('.section-body>:is(.frame-code,.live-list,.table,.source)');
function splitSections(split) {
  const slot = split ? 'source' : '';
  for (const source of sources) {
    if (source.slot === slot) continue;
    const body = source.parentElement;
    if (!body.shadowRoot) {
      body.attachShadow({mode:'open'}).innerHTML = '<slot part="text"></slot><slot part="source" name="source"></slot>';
    }
    source.slot = slot;
    body.toggleAttribute('data-split', split);
  }
}

// A theme with the hero above the rail, or above the contents, names that part in
// --after-hero. The hero then precedes it for Tab and for screen readers too.
const hero = one('.hero');
const article = one('.article');
function placeHero(name) {
  const next = name && !drawer.contains(rail) ? one('.' + name) : article;
  if (hero.nextElementSibling !== next) next.before(hero);
}

// A name that no line can hold goes on from the words before it. The others move whole to the next line.
const names = all('.name');
function wraps(name) {
  const code = name.firstChild;
  // Not the number of boxes: Chrome can draw several in one line.
  return code.getBoundingClientRect().height > code.getClientRects()[0]?.height * 1.5;
}
function fitNames() {
  for (const name of names) name.classList.remove('wide');
  const wide = names.filter(wraps);
  for (const name of wide) name.classList.add('wide');
}

function arrange(paper = false) {
  const wanted = getComputedStyle(root);
  // Paper is too narrow for two columns and shows no rail.
  splitSections(!paper && wanted.getPropertyValue('--columns') === '2');
  placeHero(paper ? '' : wanted.getPropertyValue('--after-hero'));
  fitNames();
  // A slow font changes what fits.
  if (document.fonts.status === 'loading') document.fonts.ready.then(() => keepPlace(fitNames));
}
// The first sheet can arrive after this script.
one('[data-sheet]').addEventListener('load', () => arrange());
addEventListener('beforeprint', () => keepPlace(() => arrange(true)));
addEventListener('afterprint', () => keepPlace(() => arrange()));

const sheets = new Map(one('[data-sheet]').sheet ? [[root.dataset.theme, Promise.resolve()]] : []);
function loadSheet(key) {
  if (!sheets.has(key)) {
    const link = document.createElement('link');
    link.rel = 'stylesheet';
    link.href = themes[key].css;
    link.dataset.sheet = key;
    sheets.set(key, new Promise((resolve, reject) => {
      link.onload = resolve;
      link.onerror = () => {
        // Forget the failure so that choosing the theme again retries it.
        sheets.delete(key);
        link.remove();
        reject(new Error('Could not load ' + link.href));
      };
    }));
    document.head.append(link);
  }
  return sheets.get(key);
}
function loadFaces(key) {
  const {faces, cuts} = themes[key];
  const fonts = [...faces.map(face => '1em "' + face + '"'), ...cuts].map(font => document.fonts.load(font));
  // A slow font should not hold the switch. Its fallback shows until it arrives.
  return Promise.race([Promise.allSettled(fonts), new Promise(done => setTimeout(done, 1200))]);
}

/** Safari keeps the page's first scrollbar through any later style. It draws the theme's own once the bar has been gone. */
function renewScrollbar() {
  if (!CSS.supports('font', '-apple-system-body') || !matchMedia('(pointer:fine)').matches) return;
  root.style.overflow = 'hidden';
  root.offsetHeight;
  root.style.overflow = '';
}
addEventListener('load', renewScrollbar);

/** Keep the page still behind a dialog, also one of an example. */
function holdPage(held) {
  const width = () => document.body.getBoundingClientRect().width;
  root.style.paddingRight = '';
  const before = width();
  root.toggleAttribute('data-held', held);
  // Safari does not keep a gutter for a scrollbar the theme draws.
  const gained = width() - before;
  if (held && gained > 0) root.style.paddingRight = gained + 'px';
}

function showTheme(key) {
  const {name} = themes[key];
  root.dataset.theme = key;
  arrange();
  for (const item of options) item.setAttribute('aria-checked', item.dataset.value === key);
  trigger.querySelector('.label').textContent = name;
  trigger.title = 'Choose theme · ' + name;
  trigger.setAttribute('aria-label', trigger.title);
}
let latest = 0;
/** Resolves once the theme shows, or right away when a later choice replaces it. */
async function chooseTheme(key) {
  const turn = ++latest;
  trigger.setAttribute('aria-busy', 'true');
  try {
    await Promise.all([loadSheet(key), loadFaces(key)]);
    if (turn !== latest) return;
    keepPlace(() => {
      showTheme(key);
      renewScrollbar();
    });
    trackSection();
    remember('arcane-docs-theme', key);
    frames().forEach(updateFrame);
  } catch {
    if (turn === latest) announce('Could not load ' + themes[key].name + '. Check your connection and choose it again.');
  } finally {
    if (turn === latest) trigger.removeAttribute('aria-busy');
  }
}
function setMode(value) {
  root.dataset.mode = value;
  mode.title = 'Switch to ' + (value === 'dark' ? 'light' : 'dark') + ' mode';
  mode.setAttribute('aria-label', mode.title);
  frames().forEach(updateFrame);
}
showTheme(root.dataset.theme);
setMode(root.dataset.mode);
mode.onclick = () => {
  setMode(root.dataset.mode === 'dark' ? 'light' : 'dark');
  remember('arcane-docs-mode', root.dataset.mode);
};
// Going back can restore a page that was left before the theme changed.
addEventListener('pageshow', event => {
  if (!event.persisted) return;
  try {
    const theme = localStorage.getItem('arcane-docs-theme');
    const saved = localStorage.getItem('arcane-docs-mode');
    if (Object.hasOwn(themes, theme) && theme !== root.dataset.theme) chooseTheme(theme);
    if (saved && saved !== root.dataset.mode) setMode(saved);
  } catch {}
});

function focusOption(item) {
  item.focus({preventScroll:true});
  // Only scroll the menu. Scrolling its ancestors would move the guide.
  const bottom = item.offsetTop + item.offsetHeight;
  if (item.offsetTop < picker.scrollTop) picker.scrollTop = item.offsetTop;
  else if (bottom > picker.scrollTop + picker.clientHeight) picker.scrollTop = bottom - picker.clientHeight;
}
function showPicker() {
  picker.hidden = false;
  trigger.setAttribute('aria-expanded', 'true');
  focusOption(picker.querySelector('[aria-checked=true]'));
}
function hidePicker(restoreFocus = false) {
  picker.hidden = true;
  trigger.setAttribute('aria-expanded', 'false');
  if (restoreFocus) trigger.focus({preventScroll:true});
}
trigger.onclick = () => picker.hidden ? showPicker() : hidePicker();
trigger.onkeydown = event => {
  if (['ArrowDown','ArrowUp'].includes(event.key)) {
    event.preventDefault();
    showPicker();
  }
};
/** The nearest option to the left or the right, for a theme that draws the menu as a grid. */
function besideOption(from, side) {
  const {left, top} = from.getBoundingClientRect();
  return options
    .map(item => ({item, box:item.getBoundingClientRect()}))
    .filter(({box}) => Math.abs(box.top - top) < box.height / 2 && (box.left - left) * side > 1)
    .sort((a, b) => (a.box.left - b.box.left) * side)[0]?.item;
}
picker.onkeydown = event => {
  const index = options.indexOf(document.activeElement);
  const last = options.length - 1;
  const next = {Home:0, End:last, ArrowUp:index ? index-1 : last, ArrowDown:index === last ? 0 : index+1};
  if (Object.hasOwn(next, event.key)) {
    event.preventDefault();
    focusOption(options[next[event.key]]);
  } else if (event.key === 'ArrowLeft' || event.key === 'ArrowRight') {
    event.preventDefault();
    const item = besideOption(document.activeElement, event.key === 'ArrowRight' ? 1 : -1);
    if (item) focusOption(item);
  } else if (event.key === 'Escape') {
    event.preventDefault();
    hidePicker(true);
  } else if (event.key === 'Tab') {
    hidePicker(true);
  }
};
for (const option of options) {
  option.onclick = () => {
    hidePicker(true);
    chooseTheme(option.dataset.value);
  };
}
function dismissPicker(event) {
  if (!picker.hidden && !event.target.closest('.theme-menu')) hidePicker();
}
document.addEventListener('pointerdown', dismissPicker);
document.addEventListener('focusin', dismissPicker);
window.addEventListener('blur', () => hidePicker());

menu.onclick = event => {
  event.preventDefault();
  drawer.append(rail);
  menu.setAttribute('aria-expanded', 'true');
  holdPage(true);
  drawer.showModal();
};
drawer.onclose = () => {
  holdPage(false);
  page.before(rail);
  arrange();
  menu.setAttribute('aria-expanded', 'false');
};
drawer.onclick = event => {
  if (event.target.closest('.rail-close')) event.preventDefault();
  if (event.target === drawer || event.target.closest('a')) drawer.close();
};
addEventListener('resize', () => {
  // Each theme decides at which width its menu button gives way to the rail.
  if (drawer.open && !menu.getClientRects().length) drawer.close();
});

const entries = all('#toc a').map(link => ({link, target:one(link.hash) || page}));
const sectionLabels = all('.slot-section');
let current;
function trackSection() {
  const limit = topEdge() + 72;
  const atEnd = scrollY > 0 && scrollY + innerHeight >= root.scrollHeight - 3;
  const active = (atEnd ? entries.at(-1) :
    entries.findLast(entry => entry.target.getBoundingClientRect().top < limit) || entries[0]).link;
  if (active === current) return;
  current?.removeAttribute('aria-current');
  active.setAttribute('aria-current', 'location');
  current = active;
  for (const label of sectionLabels) label.dataset.text = active.textContent;
  if (!drawer.open) revealEntry(active);
}
function revealEntry(link) {
  if (!link.getClientRects().length) return;
  let box = link.parentElement;
  while (box !== document.body && !/auto|scroll/.test(getComputedStyle(box).overflowY)) box = box.parentElement;
  if (box === document.body) return;
  const y = link.getBoundingClientRect().top - box.getBoundingClientRect().top;
  if (link === entries[0].link) box.scrollTop = 0;
  else if (y < 0 || y + link.offsetHeight > box.clientHeight) box.scrollTop += y - box.clientHeight * .6;
}
let lastPlaces = [], lastWidth = root.clientWidth;
function settle() {
  lastWidth = root.clientWidth;
  lastPlaces = readingPlaces();
  trackSection();
}
/** Remember the places. In Safari a new width moves the text one frame before its event. */
function notePlaces() {
  if (lastWidth === root.clientWidth) lastPlaces = readingPlaces();
  else requestAnimationFrame(settle);
}
addEventListener('scroll', () => {
  notePlaces();
  trackSection();
}, {passive:true});
// Examples and opened sources move the text without a scroll.
new ResizeObserver(notePlaces).observe(page);
addEventListener('resize', () => {
  // The new width has already moved the text here, so go by the last places.
  // A phone that folds its address bar away changes only the height.
  if (lastWidth !== root.clientWidth) keepPlace(() => arrange(), lastPlaces);
  settle();
});
trackSection();

// For a theme that shows the guides and the contents as tabs of one panel.
const railTabs = all('.rail-tabs button');
function showRail(name) {
  rail.dataset.show = name;
  for (const tab of railTabs) tab.setAttribute('aria-pressed', tab.value === name);
  revealEntry(current);
}
for (const tab of railTabs) tab.onclick = () => {
  showRail(tab.value);
  remember('arcane-docs-rail', tab.value);
};
let shown;
try { shown = localStorage.getItem('arcane-docs-rail'); } catch {}
showRail(shown === 'toc' ? 'toc' : 'guides');

for (const button of all('.copy')) {
  const label = button.querySelector('.label');
  button.onclick = async () => {
    const code = button.closest('.frame').querySelector('code');
    try {
      await navigator.clipboard.writeText(code.textContent);
      announce('Code copied');
      label.textContent = 'Copied';
      setTimeout(() => label.textContent = 'Copy', 1700);
    } catch {
      getSelection().selectAllChildren(code);
      announce('Text selected. Use your device’s copy command.');
    }
  };
}

addEventListener('message', event => {
  const frame = frames().find(item => item.contentWindow === event.source);
  if (!frame || event.origin !== location.origin) return;
  if (event.data?.action === 'ready') updateFrame(frame);
  if (event.data?.action === 'search' && !drawer.open && !search.open) openSearch();
  const height = Math.ceil(event.data?.height);
  if (height > 0 && height !== frame.clientHeight) resizeFrame(frame, height);
});

const search = one('#search');
const input = one('#query');
const results = one('#results');
const statusText = one('#status');
const packages = all('.guides [data-package]');
const guides = new Map();
let loading = 0;
function resultItem({href, guide, title}) {
  const item = document.createElement('li');
  const link = document.createElement('a');
  const label = document.createElement('span');
  const text = document.createElement('span');
  link.href = href;
  link.onclick = () => search.close();
  label.className = 'result-guide';
  label.textContent = guide;
  text.className = 'result-title';
  text.textContent = title;
  link.append(label, text);
  item.append(link);
  return item;
}
function renderResults() {
  const terms = input.value.toLowerCase().trim().split(/\s+/).filter(Boolean);
  const matches = [];
  for (const link of packages) {
    const label = link.textContent.trim();
    const pkg = link.dataset.package;
    const entries = terms.length ? (guides.get(pkg) || []) : [{id:'', title:label, text:''}];
    for (const item of entries) {
      const title = item.title.toLowerCase();
      const content = [title, pkg, label, item.text].join(' ').toLowerCase();
      if (!terms.every(term => content.includes(term))) continue;
      const score = terms.reduce((s,t) => s + (title.includes(t) ? 5 : 0) + (pkg.includes(t) ? 1 : 0), 0);
      matches.push({guide:terms.length ? label : pkg, title:item.title, href:link.href + (item.id ? '#' + item.id : ''), score});
    }
  }
  // Results of a guide that loads late must not take the focus off the chosen one.
  const chosen = results.contains(document.activeElement) && document.activeElement.href;
  results.replaceChildren(...matches.sort((a,b) => b.score-a.score).map(resultItem));
  if (chosen) [...results.querySelectorAll('a')].find(link => link.href === chosen).focus();
  let status = !terms.length ? 'Browse packages' : loading ? 'Searching…' :
    matches.length ? matches.length + (matches.length === 1 ? ' result' : ' results') : 'No results. Try a widget or command name.';
  if (!loading && guides.size < packages.length) status += ' Some guides could not load. Reopen search to retry.';
  statusText.textContent = status;
}
function startResults() {
  search.scrollTop = results.scrollTop = 0;
  renderResults();
}
async function openSearch() {
  input.value = '';
  holdPage(true);
  search.showModal();
  input.focus();
  if (loading) return startResults();
  const missing = packages.filter(link => !guides.has(link.dataset.package));
  loading = missing.length;
  startResults();
  await Promise.all(missing.map(async link => {
    try {
      const res = await fetch(new URL('search.json',link.href), {signal:AbortSignal.timeout(9000)});
      if (res.ok) guides.set(link.dataset.package, await res.json());
    } catch {} finally { loading--; }
  }));
  renderResults();
}
// The guides opened in this browser tab, for a theme that lists them as documents.
const openGuides = one('.open-guides ul');
const here = root.dataset.guide;
function readOpened() {
  let names = [];
  try { names = JSON.parse(sessionStorage.getItem('arcane-docs-open')) || []; } catch {}
  names = names.filter(name => packages.some(link => link.dataset.package === name));
  return names.includes(here) ? names : [...names, here];
}
function saveOpened(names) {
  try { sessionStorage.setItem('arcane-docs-open', JSON.stringify(names)); } catch {}
}
function openedItem(name, at, names) {
  const item = document.createElement('li');
  const link = packages.find(link => link.dataset.package === name).cloneNode(true);
  link.removeAttribute('data-package');
  link.title = link.textContent;
  item.append(link);
  if (names.length === 1) return item;
  const close = document.createElement('button');
  close.type = 'button';
  close.append(one('.rail-close .icon').cloneNode(true));
  close.setAttribute('aria-label', 'Close ' + link.textContent);
  close.onclick = () => {
    const rest = names.filter(other => other !== name);
    const next = Math.min(at, rest.length - 1);
    saveOpened(rest);
    if (name === here) return location.assign(packages.find(link => link.dataset.package === rest[next]).href);
    showOpened(rest);
    openGuides.children[next].querySelector('a').focus();
  };
  item.append(close);
  return item;
}
function showOpened(names) {
  saveOpened(names);
  openGuides.replaceChildren(...names.map(openedItem));
}
showOpened(readOpened());
addEventListener('pageshow', event => { if (event.persisted) showOpened(readOpened()); });

input.oninput = startResults;
one('#find').onclick = openSearch;
const launcher = one('#launcher');
const programs = all('#launcher :is(a,button)');
one('#launcher-find').onclick = () => {
  launcher.hidePopover();
  openSearch();
};
launcher.ontoggle = event => {
  if (event.newState === 'open' && !launcher.contains(document.activeElement)) programs[0].focus();
};
one('.launcher').onkeydown = event => {
  const at = programs.indexOf(document.activeElement);
  if (event.key === 'Tab' && at >= 0) launcher.hidePopover();
  const next = {ArrowDown:(at + 1) % programs.length, ArrowUp:Math.max(at, 0) - 1, ...(at >= 0 && {Home:0, End:-1})}[event.key];
  if (next === undefined) return;
  event.preventDefault();
  if (!launcher.matches(':popover-open')) launcher.showPopover();
  programs.at(next).focus();
};
one('.dialog-close').onclick = () => search.close();
search.onclose = () => {
  holdPage(false);
  // Safari does not focus a button on a click, so it has none to go back to.
  if (search.contains(document.activeElement)) one('#find').focus({preventScroll:true});
};
search.addEventListener('click', event => { if (event.target === search) search.close(); });
document.addEventListener('keydown', event => {
  if (event.isComposing || drawer.open) return;
  if (search.open) {
    if (event.key === 'Enter' && event.target === input) results.querySelector('a')?.click();
    // A search field would keep the first press to clear its text.
    if (event.key === 'Escape') {
      event.preventDefault();
      search.close();
    }
    if (['ArrowDown','ArrowUp'].includes(event.key)) {
      event.preventDefault();
      const list = [input, ...results.querySelectorAll('a')];
      const next = list.indexOf(document.activeElement) + (event.key === 'ArrowUp' ? -1 : 1);
      list[(next + list.length) % list.length].focus();
    }
  } else if (event.key === '/' || ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k')) {
    event.preventDefault();
    openSearch();
  }
});

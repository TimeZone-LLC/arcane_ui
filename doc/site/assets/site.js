'use strict';
const one = selector => document.querySelector(selector);
const all = selector => [...document.querySelectorAll(selector)];
const root = document.documentElement;
const demo = one('iframe');
const trigger = one('#theme-trigger');
const picker = one('#theme-picker');
const options = all('#theme-picker button');
const mode = one('#mode');

function updateDemo() {
  const {theme, mode} = root.dataset;
  demo?.contentWindow?.postMessage({
    action:'appearance', theme:theme === 'arcane' ? 'shadcn' : theme, mode
  }, location.origin);
}
demo?.addEventListener('load', updateDemo);

function setTheme(option) {
  root.dataset.theme = option.dataset.value;
  for (const item of options) item.setAttribute('aria-checked', item === option);
  trigger.querySelector('span').textContent = option.textContent;
  trigger.title = 'Choose theme · ' + option.textContent;
  trigger.setAttribute('aria-label', trigger.title);
}
function setMode(value) {
  root.dataset.mode = value;
  mode.title = 'Switch to ' + (value === 'dark' ? 'light' : 'dark') + ' mode';
  mode.setAttribute('aria-label', mode.title);
}
setTheme(options.find(item => item.dataset.value === root.dataset.theme) || options[0]);
setMode(root.dataset.mode);
updateDemo();
mode.onclick = () => {
  setMode(root.dataset.mode === 'dark' ? 'light' : 'dark');
  try { localStorage.setItem('arcane-docs-mode', root.dataset.mode); } catch {}
  updateDemo();
};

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
picker.onkeydown = event => {
  const index = options.indexOf(document.activeElement);
  const last = options.length - 1;
  const next = {Home:0, End:last, ArrowUp:index ? index-1 : last, ArrowDown:index === last ? 0 : index+1};
  if (Object.hasOwn(next, event.key)) {
    event.preventDefault();
    focusOption(options[next[event.key]]);
  } else if (event.key === 'Escape') {
    event.preventDefault();
    hidePicker(true);
  } else if (event.key === 'Tab') {
    hidePicker(true);
  }
};
for (const option of options) {
  option.onclick = () => {
    setTheme(option);
    hidePicker(true);
    try { localStorage.setItem('arcane-docs-theme', root.dataset.theme); } catch {}
    updateDemo();
  };
}
function dismissPicker(event) {
  if (!picker.hidden && !event.target.closest('.theme')) hidePicker();
}
document.addEventListener('pointerdown', dismissPicker);
document.addEventListener('focusin', dismissPicker);
window.addEventListener('blur', () => hidePicker());

const menu = one('#open-menu');
const rail = one('#navigation');
const drawer = one('#drawer');
const page = one('.page');
menu.onclick = event => {
  event.preventDefault();
  drawer.append(rail);
  menu.setAttribute('aria-expanded', 'true');
  drawer.showModal();
};
drawer.onclose = () => {
  page.prepend(rail);
  menu.setAttribute('aria-expanded', 'false');
};
drawer.onclick = event => {
  if (event.target.closest('.nav-title a')) event.preventDefault();
  if (event.target === drawer || event.target.closest('a')) drawer.close();
};
matchMedia('(max-width:61rem)').onchange = () => drawer.close();

const toc = all('#toc a');
const sections = all('article h2');
let current;
function trackSection() {
  const limit = one('header').offsetHeight + 96;
  const last = window.scrollY + innerHeight >= document.body.scrollHeight - 3;
  const active = last ? toc.at(-1) : toc[sections.filter(el => el.getBoundingClientRect().top < limit).length];
  if (active === current) return;
  current?.removeAttribute('aria-current');
  active.setAttribute('aria-current', 'location');
  current = active;
  if (!drawer.open && rail.clientHeight) {
    const y = active.getBoundingClientRect().top - rail.getBoundingClientRect().top;
    if (y + active.offsetHeight > rail.clientHeight || y < 0 || active === toc[0]) {
      rail.scrollTop = active === toc[0] ? 0 : rail.scrollTop + y - rail.clientHeight * .6;
    }
  }
}
addEventListener('scroll', trackSection, {passive:true});
addEventListener('resize', trackSection);
trackSection();

const feedback = one('#feedback');
let messageTimer;
for (const button of all('.copy-btn')) {
  button.onclick = async () => {
    const code = button.closest('.snippet').querySelector('code');
    try {
      await navigator.clipboard.writeText(code.textContent);
      feedback.textContent = 'Code copied';
      button.querySelector('span').textContent = 'Copied';
      setTimeout(() => button.querySelector('span').textContent = 'Copy', 1700);
    } catch {
      const range = document.createRange();
      range.selectNodeContents(code);
      getSelection().removeAllRanges();
      getSelection().addRange(range);
      feedback.textContent = 'Text selected. Use your device’s copy command.';
    }
    clearTimeout(messageTimer);
    messageTimer = setTimeout(() => feedback.textContent = '', 2100);
  };
}

if (demo) addEventListener('message', e => {
  if (e.origin !== location.origin || e.source !== demo.contentWindow) return;
  if (e.data?.action === 'ready') updateDemo();
  if (e.data?.action === 'search' && !drawer.open && !search.open) openSearch();
  if (e.data?.height > 0) {
    demo.height = Math.min(900, Math.max(180, Math.ceil(e.data.height) + 2));
  }
});

const search = one('#search');
const input = one('#query');
const results = one('#results');
const statusText = one('#status');
const packages = all('[data-package]');
const guides = new Map();
let loading = 0;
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
      matches.push({label, pkg, title:item.title, href:link.href + (item.id ? '#' + item.id : ''), score});
    }
  }
  search.scrollTop = 0;
  results.replaceChildren();
  for (const entry of matches.sort((a,b) => b.score-a.score)) {
    const a = document.createElement('a');
    a.href = entry.href;
    const prompt = document.createElement('small');
    prompt.textContent = terms.length ? entry.label : entry.pkg;
    a.append(prompt, entry.title);
    a.onclick = () => search.close();
    results.append(a);
  }
  let status = !terms.length ? 'Browse packages' : loading ? 'Searching…' :
    matches.length ? matches.length + (matches.length === 1 ? ' result' : ' results') : 'No results. Try a widget or command name.';
  if (!loading && guides.size < packages.length) status += ' Some guides could not load. Reopen search to retry.';
  statusText.textContent = status;
}
async function openSearch() {
  input.value = '';
  search.showModal();
  input.focus();
  if (loading) return renderResults();
  const missing = packages.filter(link => !guides.has(link.dataset.package));
  loading = missing.length;
  renderResults();
  await Promise.all(missing.map(async link => {
    try {
      const res = await fetch(new URL('search.json',link.href), {signal:AbortSignal.timeout(9000)});
      if (res.ok) guides.set(link.dataset.package, await res.json());
    } catch {} finally { loading--; }
  }));
  renderResults();
}
input.oninput = renderResults;
one('#find').onclick = openSearch;
one('#search button').onclick = () => search.close();
search.addEventListener('click', event => { if (event.target === search) search.close(); });
document.addEventListener('keydown', event => {
  if (event.isComposing || drawer.open) return;
  if (search.open) {
    if (event.key === 'Enter' && event.target === input) results.firstElementChild?.click();
    if (['ArrowDown','ArrowUp'].includes(event.key)) {
      event.preventDefault();
      const list = [input, ...results.children];
      const next = list.indexOf(document.activeElement) + (event.key === 'ArrowUp' ? -1 : 1);
      list[(next + list.length) % list.length].focus();
    }
  } else if (event.key === '/' || ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k')) {
    event.preventDefault();
    openSearch();
  }
});

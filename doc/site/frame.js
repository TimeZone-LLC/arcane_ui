'use strict';
const root = document.documentElement;
const host = parent === window ? null : frameElement;
root.dataset.mode = matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
try { root.dataset.mode = localStorage.getItem('arcane-docs-mode') || root.dataset.mode; } catch {}

document.addEventListener('keydown', event => {
  const typing = event.target.closest('input,textarea,select,[contenteditable]');
  if ((event.key === '/' && !typing) || ((event.metaKey || event.ctrlKey) && event.key.toLowerCase() === 'k')) {
    event.preventDefault();
    parent.postMessage({action:'search'}, location.origin);
  }
});

let failed = false;
function report() {
  // The guide keeps its reserved height until there is something to measure.
  if (failed || document.querySelector('#mount').childElementCount) {
    parent.postMessage({height:document.body.offsetHeight}, location.origin);
  }
}
addEventListener('error', event => {
  if (event.target.tagName !== 'SCRIPT') return;
  failed = true;
  document.querySelector('#state').textContent = 'This example could not load. Reload the page to try again.';
  report();
}, true);
document.addEventListener('DOMContentLoaded', () => new ResizeObserver(report).observe(document.body));

/* An embedded page is as tall as its content, so anything fixed to its viewport
   can land several screens away from the reader. */
if (host) embed();
function embed() {
  root.dataset.embedded = '';
  const guide = parent.document;
  /** The rows of the frame that no sticky bar of the guide covers. */
  function visiblePart() {
    const {left, width, top, height} = host.getBoundingClientRect();
    const shown = y => guide.elementFromPoint(left + width / 2, y) === host;
    let first = Math.max(0, top);
    let last = Math.min(parent.innerHeight, top + height) - 1;
    while (first < last && !shown(first)) first++;
    while (first < last && !shown(last)) last--;
    return {start:first - top, end:last + 1 - top, height};
  }

  // A dialog gets a frame the size of the visible part, with the content in place.
  const {showModal} = HTMLDialogElement.prototype;
  const closing = new MutationObserver(() => {
    if (document.querySelector('dialog:modal')) return;
    closing.disconnect();
    host.removeAttribute('style');
    host.parentElement.style.height = '';
    parent.holdPage(false);
  });
  HTMLDialogElement.prototype.showModal = function () {
    if (!document.querySelector('dialog:modal')) {
      const {start, end, height} = visiblePart();
      host.parentElement.style.height = height + 'px';
      Object.assign(host.style, {position:'relative', top:start + 'px', height:end - start + 'px'});
      parent.holdPage(true);
      scrollTo({top:start, behavior:'instant'});
      closing.observe(document.body, {subtree:true, childList:true, attributeFilter:['open']});
    }
    showModal.call(this);
  };

  function placeToasts() {
    const stacks = document.querySelectorAll('[data-toast-stack]');
    if (!stacks.length || host.style.height) return;
    const {start, end, height} = visiblePart();
    for (const stack of stacks) {
      stack.style.translate = '0 ' + (stack.dataset.toastStack === 'top' ? start : end - height) + 'px';
    }
  }
  new MutationObserver(placeToasts).observe(document, {subtree:true, childList:true});
  parent.addEventListener('scroll', placeToasts, {passive:true});
}

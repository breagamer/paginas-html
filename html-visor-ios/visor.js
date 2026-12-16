'use strict';
const $ = s => document.querySelector(s);
const stage = $('#stage'), edge = $('#edge'), input = $('#file');
const address = $('#url'), error = $('#error'), outside = $('#outside');
let originPoint, request = 0;

function show({url, html}) {
  document.activeElement.blur();
  const frame = document.createElement('iframe');
  frame.title = 'Contenido HTML';
  frame.allow = 'autoplay; fullscreen; picture-in-picture';
  frame.referrerPolicy = 'no-referrer';
  // Never grant a local document access to the viewer's origin.
  frame.sandbox = 'allow-scripts allow-forms allow-modals' +
    (url && url.origin !== location.origin ? ' allow-same-origin' : '');
  if (url) {
    frame.src = url.href;
    outside.href = url.href;
    outside.hidden = false;
  } else {
    const patch = '<script>(' + installPicker.toString() + ')();<\/script>';
    frame.srcdoc = html.replace(/^(\s*<!doctype[^>]*>)?/i, m => m + patch);
  }
  if (stage.hidden) history.pushState({viewer:true}, '', '#visor');
  $('#stage iframe')?.remove();
  stage.prepend(frame);
  $('main').hidden = true;
  stage.hidden = false;
}

function closeViewer(restore = true) {
  if (stage.hidden) return;
  ++request;
  stage.hidden = true;
  $('#stage iframe')?.remove();
  $('main').hidden = false;
  if (restore && location.hash) history.replaceState(null, '', location.pathname + location.search);
}
if (location.hash) history.replaceState(null, '', location.pathname + location.search);
addEventListener('popstate', () => closeViewer());
$('#close').onclick = () => closeViewer();
addEventListener('keydown', e => { if (e.key === 'Escape') closeViewer(); });
edge.onpointerdown = e => {
  if (!e.isPrimary) return;
  edge.setPointerCapture(e.pointerId);
  originPoint = [e.clientX,e.clientY];
};
edge.onpointermove = e => {
  if (!originPoint || !e.isPrimary) return;
  const dx = e.clientX - originPoint[0];
  if (dx > 55 && dx > Math.abs(e.clientY - originPoint[1])) {
    originPoint = null;
    closeViewer();
  }
};
edge.onpointercancel = edge.onpointerup = () => { originPoint = null; };

address.oninput = () => { error.textContent = ''; outside.hidden = true; };
$('form').onsubmit = e => {
  e.preventDefault();
  ++request;
  const raw = address.value.trim();
  error.textContent = '';
  outside.hidden = true;
  try {
    if (!raw || /[\s\\]/.test(raw) || raw.startsWith('/') ||
        (/^[a-z][\w+.-]*:/i.test(raw) && !/^https?:\/\//i.test(raw) &&
        !/^[\w.-]+:\d+([/?#]|$)/.test(raw))) throw Error();
    const url = new URL(/^https?:\/\//i.test(raw) ? raw : 'https://' + raw);
    if (!url.hostname || url.username || url.password) throw Error();
    if (url.protocol === 'http:' && location.protocol === 'https:') {
      outside.href = url.href;
      outside.hidden = false;
      error.textContent = 'Para HTTP, usa el enlace del navegador o prueba con HTTPS.';
      return;
    }
    show({url});
  } catch {
    error.textContent = 'Introduce un enlace HTTP o HTTPS válido.';
  }
};
$('#pick').onclick = () => { input.value = ''; input.click(); };
input.onchange = async () => {
  const file = input.files[0];
  if (!file) return;
  const current = ++request;
  outside.hidden = true;
  error.textContent = '';
  if (!/\.html?$/i.test(file.name)) {
    error.textContent = 'Selecciona un archivo .html o .htm.';
    return;
  }
  try {
    const html = await file.text();
    if (current === request) show({html});
  } catch {
    error.textContent = 'No se pudo leer el archivo. Vuelve a elegirlo.';
  } finally {
    input.value = '';
  }
};
if ('serviceWorker' in navigator) navigator.serviceWorker.register('./sw.js').catch(() => {});

/* Menyja jonë në vend të asaj të shfletuesit. <select> mbetet në formular; pa JavaScript punon si zakonisht. */
(function () {
  'use strict';
  var hapur = null, nr = 0, paTheks = function (s) { return s.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, ''); };
  var el = function (t, c, a) { var e = document.createElement(t); if (c) e.className = c; for (var k in a || {}) e.setAttribute(k, a[k]); return e; };
  var perde = el('div', 'zm-perde'), kutia = el('div', 'zm'), koka = el('div', 'zm-koka'), kerko = el('input', 'zm-kerko', { type: 'text', autocomplete: 'off', placeholder: 'Kërko', 'aria-label': 'Kërko në listë', role: 'combobox', 'aria-expanded': 'true', 'aria-controls': 'zm-l', 'aria-autocomplete': 'list' });
  var lista = el('ul', 'zm-l', { id: 'zm-l', role: 'listbox', tabindex: '-1' }), asnje = el('p', 'zm-asnje');
  asnje.textContent = 'Asgjë me këtë emër.';
  perde.hidden = kutia.hidden = asnje.hidden = true;
  kutia.append(koka, kerko, lista, asnje);
  document.body.append(perde, kutia);
  var flete = matchMedia('(max-width:699px) and (pointer:coarse)');
  var duken = function () { return [].filter.call(lista.children, function (l) { return !l.hidden; }); };

  function shenjo(l) {
    [].forEach.call(lista.children, function (x) { x.classList.toggle('zm-ak', x === l); });
    var ku = kerko.hidden ? lista : kerko;
    if (l) { ku.setAttribute('aria-activedescendant', l.id); l.scrollIntoView({ block: 'nearest' }); } else ku.removeAttribute('aria-activedescendant');
  }
  function vendos() {
    if (!hapur || flete.matches) { kutia.style.cssText = ''; return; }
    // Aq e gjerë sa fusha, dhe hapet nga ana ku ka më shumë vend
    var b = (hapur.b.closest('.zgj') || hapur.b).getBoundingClientRect(), w = Math.min(Math.max(b.width, 230), innerWidth - 16), posht = innerHeight - b.bottom - 16, lart = b.top - 16, h = Math.min(400, Math.max(posht, lart));
    var nalt = posht < Math.min(kutia.scrollHeight, 300) && lart > posht;
    kutia.style.cssText = 'width:' + w + 'px;left:' + Math.max(8, Math.min(b.left, innerWidth - w - 8)) + 'px;max-height:' + h + 'px;' + (nalt ? 'bottom:' + (innerHeight - b.top + 8) + 'px' : 'top:' + (b.bottom + 8) + 'px');
    kutia.classList.toggle('zm-nalt', nalt);
    if (b.bottom < 0 || b.top > innerHeight) mbyll(false);
  }
  function mbyll(fokus) {
    if (!hapur) return;
    var h = hapur; hapur = null;
    kutia.hidden = perde.hidden = true; h.b.setAttribute('aria-expanded', 'false'); document.documentElement.classList.remove('zm-hapur');
    if (fokus !== false) h.b.focus({ preventScroll: true });
  }
  function hap(z) {
    if (hapur === z) return mbyll();
    mbyll(false);
    if (z.s.disabled) return;
    hapur = z; lista.textContent = ''; kerko.value = ''; asnje.hidden = true;
    koka.textContent = z.emri; lista.setAttribute('aria-label', z.emri);
    kerko.hidden = z.s.options.length < 11;
    [].forEach.call(z.s.options, function (o, i) {
      var l = el('li', '', { role: 'option', id: 'zm-' + i, 'aria-selected': String(o.selected) });
      l.textContent = o.text; l.dataset.i = i; lista.append(l);
    });
    kutia.hidden = false; perde.hidden = false; if (flete.matches) document.documentElement.classList.add('zm-hapur');
    z.b.setAttribute('aria-expanded', 'true');
    vendos();
    shenjo(lista.children[Math.max(0, z.s.selectedIndex)]);
    // Në telefon tastiera nuk hapet vetë
    (kerko.hidden || flete.matches ? lista : kerko).focus({ preventScroll: true });
  }
  function zgjidh(l) {
    if (!l || !hapur) return;
    var s = hapur.s, i = +l.dataset.i, ndryshe = s.selectedIndex !== i;
    mbyll();
    if (ndryshe) { s.selectedIndex = i; ['input', 'change'].forEach(function (e) { s.dispatchEvent(new Event(e, { bubbles: true })); }); }
  }

  lista.addEventListener('click', function (e) { zgjidh(e.target.closest('li')); });
  lista.addEventListener('mousemove', function (e) { var l = e.target.closest('li'); if (l && !l.classList.contains('zm-ak')) { [].forEach.call(lista.children, function (x) { x.classList.toggle('zm-ak', x === l); }); } });
  kerko.addEventListener('input', function () {
    var q = paTheks(kerko.value.trim());
    [].forEach.call(lista.children, function (l) { l.hidden = q !== '' && paTheks(l.textContent).indexOf(q) < 0; });
    var d = duken(); asnje.hidden = d.length > 0; shenjo(d[0]); vendos();
  });
  var shkruar = '', koha = 0;
  kutia.addEventListener('keydown', function (e) {
    var d = duken(), i = d.indexOf(lista.querySelector('.zm-ak')), k = e.key, n = null;
    if (k === 'ArrowDown') n = Math.min(d.length - 1, i + 1);
    else if (k === 'ArrowUp') n = Math.max(0, i - 1);
    else if (k === 'PageDown') n = Math.min(d.length - 1, i + 8);
    else if (k === 'PageUp') n = Math.max(0, i - 8);
    else if (k === 'Home' && kerko.hidden) n = 0;
    else if (k === 'End' && kerko.hidden) n = d.length - 1;
    else if (k === 'Enter' || (k === ' ' && kerko.hidden)) { e.preventDefault(); return zgjidh(d[i]); }
    else if (k === 'Escape') { e.preventDefault(); e.stopPropagation(); return mbyll(); }
    else if (k === 'Tab') { e.preventDefault(); return mbyll(); }
    else if (kerko.hidden && k.length === 1 && !e.ctrlKey && !e.metaKey) {
      var t = Date.now(); shkruar = t - koha > 800 ? k : shkruar + k; koha = t;
      n = d.findIndex(function (l) { return paTheks(l.textContent).indexOf(paTheks(shkruar)) === 0; }); if (n < 0) n = null;
    }
    if (n !== null) { e.preventDefault(); shenjo(d[n]); }
  });
  perde.addEventListener('click', function () { mbyll(); });
  addEventListener('resize', vendos);
  addEventListener('scroll', function (e) { if (hapur && !kutia.contains(e.target)) vendos(); }, true);

  document.querySelectorAll('select').forEach(function (s) {
    var la = s.closest('label'), sp = la && la.querySelector('span'), b = el('button', 'zgjb', { type: 'button', 'aria-haspopup': 'listbox', 'aria-expanded': 'false' }), t = el('span', 'zgjb-t'), z = { s: s, b: b, emri: sp ? sp.textContent : '' };
    b.append(t);
    var fresko = function () { var o = s.options[s.selectedIndex]; t.textContent = o ? o.text : ''; b.disabled = s.disabled; b.setAttribute('aria-label', z.emri + ': ' + t.textContent); };
    // Kur vlera ndërrohet nga kodi i faqes, teksti ndjek
    var v = Object.getOwnPropertyDescriptor(HTMLSelectElement.prototype, 'value');
    Object.defineProperty(s, 'value', { configurable: true, get: function () { return v.get.call(s); }, set: function (x) { v.set.call(s, x); fresko(); } });
    s.classList.add('zgj-f'); s.tabIndex = -1; s.setAttribute('aria-hidden', 'true');
    s.after(b);
    s.addEventListener('change', fresko);
    new MutationObserver(fresko).observe(s, { childList: true, attributes: true, attributeFilter: ['disabled'] });
    if (s.form) s.form.addEventListener('reset', function () { setTimeout(fresko); });
    addEventListener('pageshow', fresko);
    b.addEventListener('click', function (e) { e.preventDefault(); hap(z); });
    b.addEventListener('keydown', function (e) { if (e.key === 'ArrowDown' || e.key === 'ArrowUp') { e.preventDefault(); hap(z); } });
    // Prekja e etiketës mbi fushë e hap po ashtu
    if (la) la.addEventListener('click', function (e) { if (!b.contains(e.target)) { e.preventDefault(); hap(z); } });
    fresko();
  });

  // Fjalëkalimi: shihet çka po shkruhet
  document.querySelectorAll('[data-shfaq]').forEach(function (b) {
    var i = b.previousElementSibling; b.hidden = false;
    b.addEventListener('click', function (e) { e.preventDefault(); var f = i.type === 'password'; i.type = f ? 'text' : 'password'; b.textContent = f ? 'Fshih' : 'Shfaq'; i.focus(); });
  });
})();

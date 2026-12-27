(function () {
  'use strict';
  var $ = function (s, r) { return (r || document).querySelector(s); }, $$ = function (s, r) { return [].slice.call((r || document).querySelectorAll(s)); };
  var qete = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // Menyja
  var mb = $('[data-menu]'), mn = $('#menyja');
  if (mb) {
    var menu = function (h) { mn.hidden = !h; mb.setAttribute('aria-expanded', h); };
    mb.addEventListener('click', function () { menu(mn.hidden); });
    mn.addEventListener('click', function (e) { if (e.target.closest('a')) menu(false); });
    document.addEventListener('keydown', function (e) { if (e.key === 'Escape' && !mn.hidden) { menu(false); mb.focus(); } });
  }

  // Filtrat
  var fb = $('[data-filtrat]'), ff = $('#filtrat');
  if (fb) fb.addEventListener('click', function () { var h = ff.classList.toggle('hapur'); fb.setAttribute('aria-expanded', h); });
  $$('form[data-auto]').forEach(function (f) {
    var pastro = function () { $$('select', f).forEach(function (s) { if (!s.value) s.disabled = true; }); };
    f.addEventListener('submit', pastro);
    // Në kompjuter filtron menjëherë; në telefon zgjidhen të gjitha pastaj shtypet butoni
    if (matchMedia('(min-width:1000px)').matches) f.addEventListener('change', function () { pastro(); f.submit(); });
  });
  var c = $('.cipat [aria-current]'); if (c) c.parentNode.scrollLeft = c.offsetLeft - c.parentNode.clientWidth / 2 + c.offsetWidth / 2;

  // Modelet sipas markës
  $$('form[data-kerkimi]').forEach(function (f) {
    var l = JSON.parse($('[data-modelet]', f).textContent), ma = f.elements.marka, mo = $('[data-modeli]', f);
    ma.addEventListener('change', function () {
      var m = l[ma.value] || [];
      mo.textContent = ''; mo.add(new Option(ma.value ? 'Të gjitha' : 'Zgjidh markën', ''));
      m.forEach(function (x) { mo.add(new Option(x[1], x[0])); }); mo.disabled = !m.length;
    });
    addEventListener('pageshow', function (e) { if (e.persisted) location.reload(); });
  });

  /* Rrjedha e fotove: rrëshqitje natyrale e telefonit, ne vetëm e ndjekim. */
  function rrjedha(el, ndrysho) {
    var tani = 0, raf = 0;
    el.addEventListener('scroll', function () {
      if (raf) return;
      raf = requestAnimationFrame(function () {
        raf = 0;
        var i = Math.round(el.scrollLeft / (el.clientWidth || 1));
        if (i !== tani) { tani = i; ndrysho(i); }
      });
    }, { passive: true });
    return {
      get i() { return tani; }, n: el.children.length,
      shko: function (i, menj) {
        i = Math.max(0, Math.min(el.children.length - 1, i));
        el.scrollTo({ left: i * el.clientWidth, behavior: menj || qete || Math.abs(i - tani) > 3 ? 'instant' : 'smooth' });
        if (menj) { tani = i; ndrysho(i); }
      }
    };
  }
  // Fotoja që mungon te Encar nuk lë vend bosh
  document.addEventListener('error', function (e) {
    var t = e.target; if (t.tagName !== 'IMG') return;
    if (t.closest('.rap')) { t.remove(); return; }
    var kg = t.closest('[data-galeri-karte]');
    if (kg && kg.children.length > 1) { t.closest('a').remove(); var kn = kg.parentNode.querySelector('[data-numri]'); if (kn) kn.textContent = '1 / ' + kg.children.length; return; }
    t.style.visibility = 'hidden';
  }, true);

  $$('[data-galeri-karte]').forEach(function (g) {
    var nr = g.parentNode.querySelector('[data-numri]'); if (!nr) return;
    rrjedha(g, function (i) { nr.textContent = (i + 1) + ' / ' + g.children.length; });
  });

  var gal = $('[data-galeria]');
  if (gal) {
    var nr = $('[data-numri]', gal), mini = $('[data-mini]'), pr = $('[data-prapa]', gal), tj = $('[data-tjetra]', gal);
    var r = rrjedha($('[data-rruga]', gal), function (i) {
      nr.textContent = (i + 1) + ' / ' + r.n;
      if (pr) { pr.disabled = i === 0; tj.disabled = i === r.n - 1; }
      if (mini) $$('button', mini).forEach(function (b, k) {
        if (k === i) { b.setAttribute('aria-current', 'true'); mini.scrollTo({ left: b.offsetLeft - mini.clientWidth / 2 + 42, behavior: qete ? 'auto' : 'smooth' }); }
        else b.removeAttribute('aria-current');
      });
    });
    if (pr) { pr.disabled = true; pr.onclick = function () { r.shko(r.i - 1); }; tj.onclick = function () { r.shko(r.i + 1); }; }
    if (mini) mini.addEventListener('click', function (e) { var b = e.target.closest('button'); if (b) r.shko(+b.dataset.shko); });
    var tast = function (rr) { return function (e) { if (e.key === 'ArrowRight') { e.preventDefault(); rr.shko(rr.i + 1); } if (e.key === 'ArrowLeft') { e.preventDefault(); rr.shko(rr.i - 1); } }; };
    gal.addEventListener('keydown', tast(r));

    var d = $('[data-plote]'), dr = $('[data-rruga-p]', d), dn = $('[data-numri-p]', d), nga = null;
    var ngarko = function (i) { [i, i + 1, i - 1].forEach(function (k) { var m = dr.children[k] && dr.children[k].querySelector('img[data-src]'); if (m) { m.src = m.dataset.src; m.removeAttribute('data-src'); } }); };
    var p = rrjedha(dr, function (i) { dn.textContent = (i + 1) + ' / ' + p.n; ngarko(i); $('[data-prapa-p]', d).disabled = i === 0; $('[data-tjetra-p]', d).disabled = i === p.n - 1; });
    gal.addEventListener('click', function (e) {
      var b = e.target.closest('[data-hap]'); if (!b) return;
      nga = b; var i = b.dataset.hap === 'tani' ? r.i : +b.dataset.hap;
      d.showModal(); document.documentElement.style.overflow = 'hidden'; p.shko(i, true); ngarko(i);
    });
    $('[data-prapa-p]', d).onclick = function () { p.shko(p.i - 1); };
    $('[data-tjetra-p]', d).onclick = function () { p.shko(p.i + 1); };
    $('[data-mbyll]', d).onclick = function () { d.close(); };
    d.addEventListener('keydown', tast(p));
    d.addEventListener('close', function () { document.documentElement.style.overflow = ''; r.shko(p.i, true); if (nga) nga.focus({ preventScroll: true }); });
    addEventListener('resize', function () { r.shko(r.i, true); if (d.open) p.shko(p.i, true); });
  }

  // Raporti: merret pasi hapet faqja
  var ra = $('[data-raporti]');
  if (ra && ra.dataset.rifresko === '1') {
    var bosh = !!$('[data-ngarko]', ra);
    fetch('/raporti/' + ra.dataset.raporti, { headers: { Accept: 'application/json' } }).then(function (x) { return x.json(); }).then(function (j) {
      if (!j.ok) throw 0;
      ra.innerHTML = j.html;
      var a = $('[data-aksident]'); a.hidden = false; a.className = 'sh ' + (j.aksident ? 'sh-k' : 'sh-m'); a.textContent = j.aksident ? 'Ka aksident në strukturë' : 'Pa aksident';
    }).catch(function () { if (bosh) { $('[data-ngarko]', ra).hidden = true; $('[data-pa-raport]', ra).hidden = false; } });
  }

  // Financimi: këst mujor me normë efektive
  var fi = $('[data-financimi]');
  if (fi) {
    var pa = $('[data-para]', fi), af = $('[data-afati]', fi), nf = new Intl.NumberFormat('de-DE', { maximumFractionDigits: 0 });
    var llog = function () {
      var cm = +fi.dataset.cmimi, k = cm * (1 - pa.value / 100), m = Math.pow(1 + fi.dataset.norma / 100, 1 / 12) - 1, n = +af.value;
      $('[data-kesti]', fi).textContent = nf.format(k * m / (1 - Math.pow(1 + m, -n)));
      $('[data-kredia]', fi).textContent = nf.format(k);
      $('[data-para-e]', fi).textContent = pa.value + '% (' + nf.format(cm - k) + ' €)'; $('[data-afati-e]', fi).textContent = n + ' muaj';
    };
    pa.oninput = af.oninput = llog; llog();
  }

  // Kërkesat
  $$('form[data-kerkesa]').forEach(function (f) {
    f.addEventListener('submit', function (e) {
      e.preventDefault();
      var g = $('.gabimi', f), b = $('button[type=submit]', f), t = b.textContent;
      g.hidden = true; $$('.ka-g', f).forEach(function (x) { x.classList.remove('ka-g'); });
      b.disabled = true; b.textContent = 'Po dërgohet…';
      var gab = function (m, fu) {
        b.disabled = false; b.textContent = t; g.textContent = m; g.hidden = false;
        var i = fu && f.elements[fu]; if (i) { i.closest('.fusha').classList.add('ka-g'); i.focus(); }
      };
      fetch(f.action, { method: 'POST', body: new FormData(f), headers: { Accept: 'application/json' } }).then(function (r) { return r.json(); }).then(function (j) {
        if (!j.ok) return gab(j.gabimi, j.fusha);
        var s = document.createElement('div'); s.className = 'sukses'; s.tabIndex = -1; s.setAttribute('role', 'status');
        s.innerHTML = '<h3>Kërkesa u dërgua</h3><p>Ju kontaktojmë së shpejti në numrin që latë.</p>';
        if (j.wa) { var a = document.createElement('a'); a.className = 'btn-v'; a.href = j.wa; a.textContent = 'Vazhdo në WhatsApp'; s.appendChild(a); }
        f.replaceWith(s); s.focus();
      }).catch(function () { gab('Kërkesa nuk u dërgua. Kontrolloni internetin dhe provoni përsëri.'); });
    });
  });
})();

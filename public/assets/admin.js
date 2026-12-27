(function () {
  'use strict';
  var $ = function (s, r) { return (r || document).querySelector(s); }, $$ = function (s, r) { return [].slice.call((r || document).querySelectorAll(s)); };
  var csrf = $('meta[name=csrf]').content;
  function dergo(url, fd) {
    return fetch(url, { method: 'POST', body: fd, headers: { Accept: 'application/json', 'X-CSRF': csrf } }).then(function (r) {
      return r.json().then(function (j) { if (r.status === 401) location.href = '/admin/hyr'; if (!j.ok) throw new Error(j.gabimi); return j; });
    });
  }
  $$('[data-dergo]').forEach(function (s) { s.addEventListener('change', function () { s.form.submit(); }); });
  $$('form[data-konfirmo]').forEach(function (f) { f.addEventListener('submit', function (e) { if (!confirm(f.dataset.konfirmo)) e.preventDefault(); }); });

  // Çmimet në listë
  var pa = 0;
  $$('form[data-cmimi]').forEach(function (f) {
    var b = $('button', f), gj = function () { return ['cmimi', 'dogana', 'statusi'].map(function (k) { return f.elements[k].value; }).join('|'); }, fill = gj();
    f.addEventListener('input', function () { var n = gj() !== fill; if (n !== f.classList.contains('ndryshuar')) pa += n ? 1 : -1; f.classList.toggle('ndryshuar', n); b.disabled = !n; b.textContent = 'Ruaj'; });
    f.addEventListener('submit', function (e) {
      e.preventDefault(); if (b.disabled) return; b.disabled = true; b.textContent = 'Po ruhet…';
      dergo(f.action, new FormData(f)).then(function () {
        ['cmimi', 'dogana'].forEach(function (k) { var n = f.elements[k].value.replace(/\D/g, ''); f.elements[k].value = n ? (+n).toLocaleString('de-DE') : ''; });
        fill = gj(); pa--; f.classList.remove('ndryshuar'); b.textContent = 'U ruajt';
      }).catch(function (x) { b.disabled = false; b.textContent = 'Ruaj'; alert(x.message || 'Nuk u ruajt. Provoni përsëri.'); });
    });
  });

  // Kërkesat
  $$('form[data-kerkesa-a]').forEach(function (f) {
    var b = $('button', f), ruaj = function () {
      b.textContent = 'Po ruhet…';
      dergo(f.action, new FormData(f)).then(function (j) {
        b.textContent = 'U ruajt'; var s = f.elements.statusi, i = $('[data-st]', f.closest('.kerk'));
        i.className = 'st st-' + s.value; i.textContent = s.options[s.selectedIndex].text;
        var t = $('[data-te-reja]'); t.textContent = j.te_reja; t.hidden = !j.te_reja;
      }).catch(function (x) { b.textContent = 'Ruaj'; alert(x.message || 'Nuk u ruajt.'); });
    };
    f.addEventListener('submit', function (e) { e.preventDefault(); ruaj(); });
    f.elements.statusi.addEventListener('change', ruaj);
    f.elements.shenimi.addEventListener('input', function () { b.textContent = 'Ruaj'; });
  });

  // Ndryshimi i veturës
  var vf = $('form[data-vetura-forma]');
  if (vf) {
    var fu = vf.elements.fotot, en = vf.elements.encar_id, vend = $('[data-fotot]', vf), gje = $('[data-gjendja]', vf), l = JSON.parse(fu.value || '[]'), prek = false;
    var eid = function () { var m = (vf.elements.foto_id.value + ' ' + en.value).match(/\d{7,9}/); return m ? m[0] : ''; };
    var url = function (f) {
      if (typeof f === 'string') return f;
      var e = eid(), p = e.slice(0, 4), n = +p.slice(-1) || 10;
      return 'https://ci.encar.com/carpicture/carpicture' + String(n).padStart(2, '0') + '/pic' + p + '/' + e + '_' + String(f).padStart(3, '0') + '.jpg?impolicy=heightRate&rh=180&cw=300&ch=180&cg=Center';
    };
    var viz = function () {
      fu.value = JSON.stringify(l); vend.textContent = '';
      l.forEach(function (f, i) {
        var g = document.createElement('figure'), m = new Image(), c = document.createElement('figcaption');
        m.src = url(f); m.alt = 'Fotoja ' + (i + 1); m.loading = 'lazy';
        [['Para', i === 0, function () { l.splice(i - 1, 0, l.splice(i, 1)[0]); }], ['Kryesore', i === 0, function () { l.unshift(l.splice(i, 1)[0]); }], ['Hiqe', false, function () { l.splice(i, 1); }]].forEach(function (x) {
          var b = document.createElement('button'); b.type = 'button'; b.textContent = x[0]; b.disabled = x[1]; b.onclick = function () { x[2](); prek = true; viz(); }; c.appendChild(b);
        });
        g.append(m, c); vend.appendChild(g);
      });
    };
    viz();
    $('[data-merr]', vf).onclick = function () {
      if (!eid()) { gje.textContent = 'Shkruani së pari ID-në e Encar-it.'; en.focus(); return; }
      gje.textContent = 'Po kërkohen fotot…'; var ok = [], mbet = 50, b = this; b.disabled = true;
      for (var i = 1; i <= 50; i++) (function (i) {
        var m = new Image(), koh = setTimeout(function () { m.onload = m.onerror = null; fund(0); }, 15000);
        function fund(o) { clearTimeout(koh); if (o) ok.push(i); if (--mbet) return; b.disabled = false; ok.sort(function (a, z) { return a - z; });
          if (ok.length) { l = ok.concat(l.filter(function (x) { return typeof x === 'string'; })); prek = true; viz(); gje.textContent = 'U gjetën ' + ok.length + ' foto. Mos harroni t’i ruani.'; } else gje.textContent = 'Nuk u gjet asnjë foto për këtë ID.'; }
        m.onload = function () { fund(m.naturalWidth > 1); }; m.onerror = function () { fund(0); }; m.src = url(i);
      })(i);
    };
    var zvogelo = function (f) {
      return createImageBitmap(f).then(function (b) {
        var s = Math.min(1, 2000 / Math.max(b.width, b.height)), c = document.createElement('canvas'); c.width = Math.round(b.width * s); c.height = Math.round(b.height * s);
        c.getContext('2d').drawImage(b, 0, 0, c.width, c.height);
        return new Promise(function (r) { c.toBlob(function (x) { r(x || f); }, 'image/jpeg', 0.85); });
      }, function () { return f; });
    };
    $('[data-ngarko]', vf).onchange = function () {
      var fs = [].slice.call(this.files), n = 0, inp = this, gab = '';
      fs.reduce(function (p, f) {
        return p.then(function () { gje.textContent = 'Po ngarkohet ' + (++n) + ' nga ' + fs.length + '…'; return zvogelo(f); }).then(function (x) { var d = new FormData(); d.append('foto', x, 'foto.jpg'); return dergo('/admin/foto', d); }).then(function (j) { l.push(j.foto); prek = true; viz(); }).catch(function (e) { gab = e.message || 'Një foto nuk u ngarkua.'; });
      }, Promise.resolve()).then(function () { gje.textContent = gab || 'Fotot u ngarkuan. Mos harroni t’i ruani.'; inp.value = ''; });
    };
    vf.addEventListener('input', function () { prek = true; });
    vf.addEventListener('submit', function () { prek = false; });
    addEventListener('beforeunload', function (e) { if (prek) e.preventDefault(); });
  }
  addEventListener('beforeunload', function (e) { if (pa > 0) e.preventDefault(); });
})();

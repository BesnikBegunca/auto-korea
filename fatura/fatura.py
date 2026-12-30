"""Fatura: PDF me logon, vulën, kodin QR dhe nënshkrimin e marrësit, e nënshkruar digjitalisht.

Nënshkrimi digjital bëhet me certifikatën e firmës. Në ndezjen e parë krijohet një vetë dhe ruhet te DATA;
certifikata e blerë nga një lëshues i njohur vendoset me FATURA_P12 (base64) dhe FATURA_P12_FJALEKALIMI.
"""
import base64, hashlib, io, json, math, os
from datetime import datetime, timedelta, timezone
from pathlib import Path
from zoneinfo import ZoneInfo

from reportlab.graphics.barcode import code128, qr
from reportlab.graphics.shapes import Drawing
from reportlab.graphics import renderPDF
from reportlab.lib.colors import Color, HexColor
from reportlab.lib.pagesizes import A4
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.pdfgen import canvas


def euro(n) -> str:
    return f"{round(n):,}".replace(",", ".") + " €"


for _n, _f in (("Titull", "Archivo-700"), ("Gjere", "ArchivoLogo-800"), ("Fort", "Figtree-700"), ("Tekst", "Figtree-400")):
    pdfmetrics.registerFont(TTFont(_n, str(Path(__file__).parent / "shkronjat" / f"{_f}.ttf")))

AMBER, ZI, GRI, VIJE, VULE = (HexColor(x) for x in ("#FFB547", "#151619", "#565A63", "#DDDFE4", "#1F3A93"))
BARDHE = HexColor("#ffffff")
W, H = A4
M = 40
MUAJT = "janar shkurt mars prill maj qershor korrik gusht shtator tetor nëntor dhjetor".split()


def dita(iso: str) -> str:
    d = datetime.fromisoformat(iso).astimezone(ZoneInfo("Europe/Belgrade"))
    return f"{d.day} {MUAJT[d.month - 1]} {d.year}"


def gjurma(f: dict) -> str:
    """Gjurma e të dhënave: e njëjta del në letër dhe te faqja e verifikimit."""
    t = json.dumps({k: f[k] for k in ("nr", "data", "kodi", "klienti", "vetura", "biznesi")}, ensure_ascii=False, sort_keys=True)
    s = hashlib.sha256(t.encode()).hexdigest()[:16].upper()
    return " ".join(s[i:i + 4] for i in range(0, 16, 4))


# ---------- vizatimi ----------
def _t(c, x, y, s, f="Tekst", m=10.0, ng=ZI, afr=0.0, djathtas=False, qender=False):
    w = pdfmetrics.stringWidth(s, f, m) + afr * max(len(s) - 1, 0)
    if djathtas:
        x -= w
    if qender:
        x -= w / 2
    o = c.beginText(x, y)
    o.setFont(f, m); o.setFillColor(ng); o.setCharSpace(afr)
    o.textOut(s)
    o.setCharSpace(0)
    c.drawText(o)
    return w


def _nxe(s: str, f: str, m: float, w: float) -> str:
    if pdfmetrics.stringWidth(s, f, m) <= w:
        return s
    while s and pdfmetrics.stringWidth(s + "…", f, m) > w:
        s = s[:-1]
    return s.rstrip() + "…"


def _rreshta(s: str, f: str, m: float, w: float, n: int) -> list[str]:
    l, r = [], ""
    for x in s.split():
        if r and pdfmetrics.stringWidth(f"{r} {x}", f, m) > w:
            l.append(r); r = x
        else:
            r = f"{r} {x}".strip()
    l.append(r)
    if len(l) > n:
        l = l[:n - 1] + [" ".join(l[n - 1:])]
    return [_nxe(x, f, m, w) for x in l]


def _ne_rreth(c, s, f, m, r, mes, ng, poshte=False, afr=0.0):
    """Tekst përgjatë rrethit; `mes` është këndi i mesit në gradë."""
    w = [pdfmetrics.stringWidth(ch, f, m) + afr for ch in s]
    sh = -1 if not poshte else 1
    a = math.radians(mes) - sh * sum(w) / 2 / r
    c.setFillColor(ng); c.setFont(f, m)
    for ch, x in zip(s, w):
        b = a + sh * x / 2 / r
        c.saveState()
        c.translate(r * math.cos(b), r * math.sin(b))
        c.rotate(math.degrees(b) + (90 if poshte else -90))
        c.drawCentredString(0, 0, ch)
        c.restoreState()
        a += sh * x / r


def _vula(c, x, y, r, data):
    ng = Color(VULE.red, VULE.green, VULE.blue, alpha=.92)
    c.saveState()
    c.translate(x, y); c.rotate(-11)
    c.setStrokeColor(ng)
    for q, w in ((r, 2.6), (r - 4.6, .8), (r * .635, .8)):
        c.setLineWidth(w); c.circle(0, 0, q, stroke=1, fill=0)
    m = r * .152
    _ne_rreth(c, "AUTO KOREA", "Gjere", m * 1.12, r * .725, 90, ng, afr=1.6)
    _ne_rreth(c, "E VULOSUR", "Gjere", m, r * .835, 270, ng, poshte=True, afr=.9)
    for a in (199, 341):
        c.saveState(); c.rotate(a); c.setFillColor(ng); c.rect(r * .745, -2.1, 4.2, 4.2, stroke=0, fill=1); c.restoreState()
    _t(c, 0, -r * .12, "A", "Gjere", r * .74, ng, qender=True)
    _t(c, 0, -r * .42, data, "Fort", r * .125, ng, qender=True)
    c.restoreState()


def _nenshkrimi(c, vijat, x, y, w, h):
    """Vijat e gishtit (0–1 në të dy boshtet, raporti 2.4:1) si vijë e lëmuar."""
    pts = [p for v in vijat for p in v]
    if not pts:
        return
    r = 2.4
    x0, x1 = min(p[0] for p in pts) * r, max(p[0] for p in pts) * r
    y0, y1 = min(p[1] for p in pts), max(p[1] for p in pts)
    k = min(w / max(x1 - x0, .15), h / max(y1 - y0, .15), h * 1.6)
    ox, oy = x + (w - (x1 - x0) * k) / 2, y + (h - (y1 - y0) * k) / 2
    c.saveState()
    c.setStrokeColor(HexColor("#0B1A8C")); c.setLineWidth(1.7); c.setLineCap(1); c.setLineJoin(1)
    for v in vijat:
        q = [(ox + (a * r - x0) * k, oy + (y1 - b) * k) for a, b in v]
        if len(q) == 1:
            q.append((q[0][0] + .1, q[0][1]))
        p = c.beginPath(); p.moveTo(*q[0])
        for i in range(1, len(q)):
            a, b, d, e = q[max(i - 2, 0)], q[i - 1], q[i], q[min(i + 1, len(q) - 1)]
            p.curveTo(b[0] + (d[0] - a[0]) / 6, b[1] + (d[1] - a[1]) / 6, d[0] - (e[0] - b[0]) / 6, d[1] - (e[1] - b[1]) / 6, *d)
        c.drawPath(p, stroke=1, fill=0)
    c.restoreState()


VULA = (W / 2 + 14, 158, 62)  # x, y, rrezja


def vizato(f: dict) -> bytes:
    b, v, k = f["biznesi"], f["vetura"], f["klienti"]
    out = io.BytesIO()
    c = canvas.Canvas(out, pagesize=A4, pageCompression=1)
    c.setTitle(f"Fatura {f['nr']}"); c.setAuthor(b["emri"]); c.setSubject(f"Porosia {f['kodi']}"); c.setCreator("Auto Korea")

    # Koka
    top = H - 200
    c.setFillColor(ZI); c.rect(0, top, W, 200, stroke=0, fill=1)
    _t(c, M, H - 56, "AUTO KOREA", "Gjere", 23, BARDHE, -.3)
    _t(c, M, H - 73, "Egzon Sahiti", "Tekst", 11.5, HexColor("#C9CCD3"))
    _t(c, W - M, H - 52, f"Nr. {f['nr']}", "Fort", 15, BARDHE, djathtas=True)
    _t(c, W - M, H - 69, dita(f["data"]), "Tekst", 11, HexColor("#C9CCD3"), djathtas=True)
    _t(c, M - 3, top + 26, "Fatura", "Titull", 64, AMBER, -1.6)
    bar = code128.Code128(f["kodi"], barHeight=38, barWidth=.95, quiet=0, humanReadable=False)
    c.setFillColor(BARDHE); c.roundRect(W - M - bar.width - 20, top + 24, bar.width + 20, 68, 8, stroke=0, fill=1)
    c.setFillColor(ZI); bar.drawOn(c, W - M - bar.width - 10, top + 46)
    _t(c, W - M - bar.width / 2 - 10, top + 32, f["kodi"], "Fort", 9.5, ZI, .9, qender=True)

    # Kush, nga kush, çka
    y, kol = top - 32, (W - 2 * M - 40) / 3
    for i, (t, l) in enumerate((
        ("Klienti", [k["emri"], k["telefoni"]]),
        ("Shitësi", [b["emri"], *([f"NUI {b['nui']}"] if b.get("nui") else []), *_rreshta(b.get("adresa", ""), "Tekst", 10.5, kol, 2), b.get("telefoni", "")]),
        ("Dorëzimi", ["Kore – Prishtinë", *([f"Arriti më {dita(f['dorezuar'])}"] if f.get("dorezuar") else [])]),
    )):
        x = M + i * (kol + 20)
        _t(c, x, y, t, "Tekst", 10, GRI)
        l = [r for r in l if r]
        emri = _rreshta(l[0], "Fort", 12.5, kol, 2)
        for n, r in enumerate(emri + l[1:]):
            f_, m_ = ("Fort", 12.5) if n < len(emri) else ("Tekst", 10.5)
            _t(c, x, y - 17 - n * 14.5, _nxe(r, f_, m_, kol), f_, m_)

    # Rreshtat
    y = top - 132
    c.setStrokeColor(ZI); c.setLineWidth(1.6); c.line(M, y, W - M, y)
    _t(c, M, y - 17, "Përshkrimi", "Tekst", 10, GRI)
    _t(c, W - M, y - 17, "Shuma", "Tekst", 10, GRI, djathtas=True)
    y -= 27
    hollesi = ", ".join(x for x in (str(v["viti"] or ""), f"{v['km']:,} km".replace(",", ".") if v.get("km") else "", v.get("karburanti", ""), v.get("ngjyra", "")) if x)
    for t, n, s in ((v["emri"], [hollesi, f"Shasia {v['shasia']}" if v.get("shasia") else ""], euro(v["cmimi"])), ("Transporti Kore – Prishtinë", [], "Përfshirë"),
                    ("Dogana dhe TVSH", [], euro(v["dogana"]) if v.get("dogana") else "Paguhet veç")):
        c.setStrokeColor(VIJE); c.setLineWidth(.8); c.line(M, y, W - M, y)
        l = _rreshta(t, "Fort", 13, W - 2 * M - 130, 2)
        for i, r in enumerate(l):
            _t(c, M, y - 22 - i * 15, r, "Fort", 13)
        n = [x for x in n if x]
        for i, r in enumerate(n):
            _t(c, M, y - 22 - len(l) * 15 - i * 14, _nxe(r, "Tekst", 10.5, W - 2 * M - 130), "Tekst", 10.5, GRI)
        _t(c, W - M, y - 22, s, "Fort", 13, djathtas=True)
        y -= 36 + (len(l) - 1) * 15 + len(n) * 14 + (3 if n else 0)

    # Totali
    hh = 74
    y -= hh + 8
    c.setFillColor(AMBER); c.roundRect(M, y, W - 2 * M, hh, 14, stroke=0, fill=1)
    _t(c, M + 20, y + hh - 30, "Totali", "Fort", 16, ZI)
    _t(c, M + 20, y + 21, "Me transport, doganë dhe TVSH" if v.get("dogana") else "Me transport deri në Prishtinë, pa doganë", "Tekst", 10.5, HexColor("#4A3000"))
    _t(c, W - M - 20, y + 22, euro(v["cmimi"] + (v.get("dogana") or 0)), "Titull", 44, ZI, -.9, djathtas=True)
    if b.get("llogaria"):
        _t(c, M, y - 18, f"Llogaria: {b['llogaria']}", "Tekst", 10, GRI)

    # Marrësi, vula, verifikimi
    vy = 124
    n = f.get("nenshkrimi") or {}
    if n.get("vijat"):
        _nenshkrimi(c, n["vijat"], M + 6, vy + 6, 176, 60)
    c.setStrokeColor(ZI); c.setLineWidth(1.2); c.line(M, vy, M + 190, vy)
    _t(c, M, vy - 15, _nxe(n.get("emri") or "Marrësi", "Fort", 11.5, 190), "Fort", 11.5)
    _t(c, M, vy - 29, f"E mori veturën më {dita(n['data'])}" if n.get("data") else "Emri, nënshkrimi dhe data", "Tekst", 9.5, GRI)
    _vula(c, *VULA, dita(f["data"]))
    q = qr.QrCodeWidget(f["url"], barLevel="M", barBorder=0)
    x0, y0, x1, y1 = q.getBounds()
    m = 82
    d = Drawing(m, m, transform=[m / (x1 - x0), 0, 0, m / (y1 - y0), 0, 0]); d.add(q)
    renderPDF.draw(d, c, W - M - m, vy)
    _t(c, W - M, vy - 15, "Skano dhe verifikoje", "Fort", 10, djathtas=True)
    _t(c, W - M, vy - 29, gjurma(f), "Tekst", 9, GRI, .3, djathtas=True)

    # Fundi
    c.setFillColor(ZI); c.rect(0, 0, W, 48, stroke=0, fill=1)
    _t(c, M, 19, "E nënshkruar digjitalisht. Çdo ndryshim në PDF e prish nënshkrimin.", "Tekst", 9.5, BARDHE)
    if b.get("instagram"):
        _t(c, W - M, 19, "@" + b["instagram"], "Fort", 9.5, AMBER, djathtas=True)
    if f.get("shembull"):
        c.saveState(); c.translate(W / 2, H / 2 - 40); c.rotate(32)
        c.setFillColor(Color(.07, .07, .07, alpha=.09)); c.setFont("Gjere", 86); c.drawCentredString(0, 0, "SHEMBULL"); c.restoreState()
    c.showPage(); c.save()
    return out.getvalue()


# ---------- nënshkrimi digjital ----------
class Vulosesi:
    def __init__(self, dosja: Path, fjalekalimi: str):
        from pyhanko.sign import signers

        if os.environ.get("FATURA_P12"):
            raw, fj = base64.b64decode(os.environ["FATURA_P12"]), os.environ.get("FATURA_P12_FJALEKALIMI", "")
        else:
            p, fj = dosja / "vula.p12", fjalekalimi
            if not p.is_file():
                p.write_bytes(self._e_re(fj)); p.chmod(0o600)
            raw = p.read_bytes()
        self.nenshkruesi = signers.SimpleSigner.load_pkcs12_data(raw, other_certs=[], passphrase=fj.encode())
        if self.nenshkruesi is None:
            raise RuntimeError("Certifikata e faturave nuk u hap.")

    @staticmethod
    def _e_re(fj: str) -> bytes:
        from cryptography import x509
        from cryptography.hazmat.primitives import hashes, serialization
        from cryptography.hazmat.primitives.asymmetric import rsa
        from cryptography.hazmat.primitives.serialization import pkcs12
        from cryptography.x509.oid import NameOID

        k = rsa.generate_private_key(public_exponent=65537, key_size=3072)
        n = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, "Auto Korea"), x509.NameAttribute(NameOID.COUNTRY_NAME, "XK")])
        t = datetime.now(timezone.utc)
        c = (x509.CertificateBuilder().subject_name(n).issuer_name(n).public_key(k.public_key()).serial_number(x509.random_serial_number())
             .not_valid_before(t - timedelta(days=1)).not_valid_after(t + timedelta(days=3650))
             .add_extension(x509.BasicConstraints(ca=False, path_length=None), True)
             .add_extension(x509.KeyUsage(True, True, False, False, False, False, False, False, False), True)
             .sign(k, hashes.SHA256()))
        return pkcs12.serialize_key_and_certificates(b"fatura", k, c, None, serialization.BestAvailableEncryption(fj.encode()))

    def vulos(self, pdf: bytes, nr: str) -> bytes:
        from pyhanko.pdf_utils.incremental_writer import IncrementalPdfFileWriter
        from pyhanko.sign import fields, signers

        meta = signers.PdfSignatureMetadata(field_name="Vula", md_algorithm="sha256", reason=f"Fatura {nr}", location="Kosovë", name="Auto Korea",
                                            certify=True, docmdp_permissions=fields.MDPPerm.NO_CHANGES, subfilter=fields.SigSeedSubFilter.PADES)
        return signers.sign_pdf(IncrementalPdfFileWriter(io.BytesIO(pdf)), meta, signer=self.nenshkruesi).getvalue()


def foto(pdf: bytes) -> bytes:
    """Faqja si PNG, për ta parë në aplikacion."""
    import pypdfium2

    d = pypdfium2.PdfDocument(pdf)
    try:
        b = io.BytesIO()
        d[0].render(scale=2.4).to_pil().save(b, "PNG", optimize=True)
        return b.getvalue()
    finally:
        d.close()


def main():
    """stdin: {"dosja", "f"} → shkruan <nr>.pdf dhe <nr>.png, kthen gjurmën."""
    import secrets, sys

    j = json.load(sys.stdin)
    dosja, f = Path(j["dosja"]), j["f"]
    dosja.mkdir(parents=True, exist_ok=True)
    fj = dosja / "vula.fj"
    if not fj.is_file():
        fj.write_text(secrets.token_urlsafe(32)); fj.chmod(0o600)
    pdf = Vulosesi(dosja, fj.read_text()).vulos(vizato(f), f["nr"])
    for lloji, b in (("png", foto(pdf)), ("pdf", pdf)):
        p = dosja / f"{f['nr']}.{lloji}.tmp"
        p.write_bytes(b); p.replace(dosja / f"{f['nr']}.{lloji}")
    print(json.dumps({"ok": True, "gjurma": gjurma(f)}))


if __name__ == "__main__":
    main()

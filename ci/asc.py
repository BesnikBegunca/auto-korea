"""App Store Connect për Auto Korea.

  python3 asc.py pergatit          regjistron bundle ID-në dhe kontrollon që aplikacioni është hapur
  python3 asc.py shpernda <numri>  pret derisa build-i të jetë gati për testuesit e brendshëm
  python3 asc.py jashte <numri>    grupi "Prova" me lidhje publike, pas kontrollit beta të Apple-it

Mjedisi: KID, ISS, P8. Testuesit e brendshëm (grupi "Ekipi") i merr vetvetiu çdo build.
"""
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import jwt

BUNDLE = "com.besnikbegunca.autokorea"
FAQJA = "https://auto-korea-production.up.railway.app"
KID, ISS = os.environ["KID"].strip(), os.environ["ISS"].strip()
KEY = os.environ["P8"].replace("\r", "").strip() + "\n"
PERSHKRIMI = """Auto Korea: vetura nga Korea e Jugut deri në Prishtinë. Version prove, i përgatitur si propozim për pronarin.

Provoni: kërkoni një veturë, hapeni raportin teknik në shqip, ruajeni me zemër dhe dërgoni një kërkesë."""
SHENIM = """Car import catalogue for Kosovo, shown in Albanian. Browsing, saving cars and sending an enquiry need no account.
"Hyrja për Egzonin" (tab Unë) is only for the shop owner's staff. The Porosia tab opens with a tracking code that the shop gives to a buyer.
Cars are bought offline by contract; there are no payments in the app."""


def call(method, path, body=None):
    now = int(time.time())
    t = jwt.encode({"iss": ISS, "iat": now, "exp": now + 900, "aud": "appstoreconnect-v1"}, KEY, algorithm="ES256", headers={"kid": KID, "typ": "JWT"})
    req = urllib.request.Request("https://api.appstoreconnect.apple.com" + path, method=method, data=json.dumps(body).encode() if body else None,
                                 headers={"Authorization": f"Bearer {t}", "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            x = r.read()
            return json.loads(x) if x else {}
    except urllib.error.HTTPError as e:
        raise RuntimeError(f"{method} {path.split('?')[0]}: {e.code} {e.read().decode()[:900]}")


def merr(path, **q):
    return call("GET", path + "?" + urllib.parse.urlencode({k.replace("__", "[") + ("]" if "__" in k else ""): v for k, v in q.items()}))["data"]


def aplikacioni():
    l = [a for a in merr("/v1/apps", filter__bundleId=BUNDLE) if a["attributes"]["bundleId"] == BUNDLE]
    return l[0]["id"] if l else None


def pergatit():
    for b, emri in ((BUNDLE, "Auto Korea"), (BUNDLE + ".widget", "Auto Korea Widget")):
        if not any(x["attributes"]["identifier"] == b for x in merr("/v1/bundleIds", filter__identifier=b, limit=50)):
            call("POST", "/v1/bundleIds", {"data": {"type": "bundleIds", "attributes": {"identifier": b, "name": emri, "platform": "IOS"}}})
            print("Bundle ID u regjistrua:", b)
    if not aplikacioni():
        sys.exit(f"MUNGON APLIKACIONI: hape te App Store Connect (Apps, +, New App) me bundle ID {BUNDLE}, pastaj nise prapë.")
    print("Aplikacioni ekziston. Gati për ndërtim.")


def prit(numri):
    app = aplikacioni()
    for _ in range(80):
        b = merr("/v1/builds", filter__app=app, filter__version=numri)
        s = b[0]["attributes"]["processingState"] if b else "ende s'është parë"
        print("Build", numri, s, flush=True)
        if s == "VALID":
            break
        if s in ("FAILED", "INVALID"):
            sys.exit("Apple e refuzoi build-in.")
        time.sleep(30)
    else:
        sys.exit("Build-i nuk u përpunua me kohë.")
    return app, b[0]["id"]


def shpernda(numri):
    app, build = prit(numri)
    d = call("GET", f"/v1/builds/{build}/buildBetaDetail")["data"]["attributes"]
    print("Gjendja e brendshme:", d.get("internalBuildState"))


def jashte(numri):
    app, build = prit(numri)

    g = [x for x in merr(f"/v1/apps/{app}/betaGroups", limit=50) if x["attributes"]["name"] == "Prova"]
    if not g:
        g = [call("POST", "/v1/betaGroups", {"data": {"type": "betaGroups", "attributes": {"name": "Prova", "publicLinkEnabled": True, "publicLinkLimitEnabled": True, "publicLinkLimit": 20, "feedbackEnabled": True},
                                                      "relationships": {"app": {"data": {"type": "apps", "id": app}}}}})["data"]]
    grup = g[0]["id"]

    l = merr(f"/v1/apps/{app}/betaAppLocalizations")
    te_dhena = {"description": PERSHKRIMI, "privacyPolicyUrl": FAQJA + "/privatesia"}
    if l:
        call("PATCH", f"/v1/betaAppLocalizations/{l[0]['id']}", {"data": {"type": "betaAppLocalizations", "id": l[0]["id"], "attributes": te_dhena}})
        mungon_email = not l[0]["attributes"].get("feedbackEmail")
    else:
        mungon_email = True
    d = call("GET", f"/v1/apps/{app}/betaAppReviewDetail")["data"]
    call("PATCH", f"/v1/betaAppReviewDetails/{d['id']}", {"data": {"type": "betaAppReviewDetails", "id": d["id"], "attributes": {"notes": SHENIM, "demoAccountRequired": False}}})

    try:
        call("POST", f"/v1/betaGroups/{grup}/relationships/builds", {"data": [{"type": "builds", "id": build}]})
        print("Build-i u vu te grupi Prova.")
    except RuntimeError as e:
        print(e)
    a = d["attributes"]
    if mungon_email or not all(a.get(k) for k in ("contactFirstName", "contactLastName", "contactPhone", "contactEmail")):
        print("MUNGON KONTAKTI: te TestFlight, Test Information plotëso emrin, telefonin dhe emailin, pastaj nise prapë.")
    else:
        try:
            call("POST", "/v1/betaAppReviewSubmissions", {"data": {"type": "betaAppReviewSubmissions", "relationships": {"build": {"data": {"type": "builds", "id": build}}}}})
            print("U dërgua te kontrolli beta i Apple-it.")
        except RuntimeError as e:
            print("Kontrolli beta:", e)
    print("LIDHJA:", call("GET", f"/v1/betaGroups/{grup}")["data"]["attributes"].get("publicLink"))


if __name__ == "__main__":
    {"pergatit": lambda: pergatit(), "shpernda": lambda: shpernda(sys.argv[2]), "jashte": lambda: jashte(sys.argv[2])}[sys.argv[1]]()

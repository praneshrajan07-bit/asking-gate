# -*- coding: utf-8 -*-
import os
import psycopg2, psycopg2.extras, yaml
from flask import Flask, request, session, redirect, render_template, send_from_directory, abort
from werkzeug.security import check_password_hash
import wisla_taryfy                       # Tomek: osobny katalog, uzywa go tez arkusz

K = yaml.safe_load(open(os.environ["WISLA_KONFIG"], encoding="utf-8"))
app = Flask(__name__)
app.secret_key = K["klucz_sesji"]


def q(sql, *a, one=False):
    c = psycopg2.connect(K["baza"]["dsn"])
    try:
        with c, c.cursor(cursor_factory=psycopg2.extras.DictCursor) as k:
            k.execute(sql, a)
            r = k.fetchall() if k.description else None
            return (r[0] if r else None) if one else r
    finally:
        c.close()


@app.before_request
def brama():
    if request.path != "/login" and "kto" not in session:
        return redirect("/login")


@app.route("/login", methods=["GET", "POST"])
def login():
    if request.method == "POST":
        u = q("SELECT haslo, imie FROM uzytkownicy WHERE login=%s AND aktywny", request.form["login"], one=True)
        if u and check_password_hash(u["haslo"], request.form["haslo"]):
            session["kto"] = request.form["login"]
            return redirect("/")
        return "Błędny login lub hasło", 403
    return '<form method="post"><input name="login"><input name="haslo" type="password"><button>Zaloguj</button></form>'


@app.route("/")
def lista():
    return render_template("lista.html", z=q("SELECT * FROM zlecenia ORDER BY id DESC LIMIT 30"), k=K)


@app.route("/klienci")
def klienci():
    return "\n".join(r["nazwa"] for r in q("SELECT nazwa FROM klienci ORDER BY nazwa")), 200, {"Content-Type": "text/plain; charset=utf-8"}


@app.route("/klienci/nowy", methods=["POST"])
def nowy_klient():
    try:
        r = q("INSERT INTO klienci (nazwa, nip) VALUES (%s,%s) RETURNING id", request.form["nazwa"], request.form["nip"], one=True)
    except psycopg2.errors.RaiseException as e:
        return "Zły NIP: " + e.diag.message_primary, 422
    return "Dodano %d" % r[0]


@app.route("/szukaj")
def szukaj():
    r = q("SELECT numer, opis FROM zlecenia WHERE to_tsvector(opis) @@ plainto_tsquery(%s) ORDER BY id", request.args["q"])
    return "\n".join("%s %s" % (x[0], x[1]) for x in r), 200, {"Content-Type": "text/plain; charset=utf-8"}


@app.route("/archiwum/<int:rok>")
def archiwum(rok):
    return "\n".join("%s %s" % (x[0], x[1]) for x in q("SELECT numer, opis FROM archiwum WHERE rok=%s ORDER BY numer", rok)), 200, {"Content-Type": "text/plain; charset=utf-8"}


@app.route("/zlecenie", methods=["POST"])
def zlecenie():
    f = request.form
    cena = wisla_taryfy.cena(f["skad"], f["dokad"], float(f["waga"]))
    r = q("INSERT INTO zlecenia (klient, opis, waga, cena, data) VALUES (%s,%s,%s,%s,%s) RETURNING numer", f["klient"], f["opis"], f["waga"], cena, f["data"], one=True)
    return "Zlecenie %s, cena %.2f zł" % (r[0], cena)


@app.route("/dokument/<path:p>")
def dokument(p):
    return send_from_directory(K["dokumenty"], p)


# grudzien 2026: etykiety z kodem QR na palety (Kasia prosila)
@app.route("/etykieta/<path:numer>.svg")
def etykieta(numer):
    import io, segno
    z = q("SELECT z.numer, z.waga, k.nazwa FROM zlecenia z JOIN klienci k ON k.id=z.klient WHERE z.numer=%s", numer, one=True)
    if not z:
        abort(404)
    b = io.BytesIO()
    segno.make("%s|%s|%s" % (z["numer"], z["nazwa"], z["waga"]), micro=False).save(b, kind="svg", title=K["etykiety"]["firma"] + " " + z["numer"])
    return b.getvalue(), 200, {"Content-Type": "image/svg+xml"}

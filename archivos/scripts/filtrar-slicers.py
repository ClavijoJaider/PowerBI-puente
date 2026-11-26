"""Los filtros de facultad y programa de Caracterización muestran solo valores con datos."""
import zipfile, json, re, secrets
slicers = ["3a1742603004ad7388dc", "bf9663c2989126ba0cd8"]
prop = "Registros con apoyo"
col = lambda ref: {"Measure": {"Expression": {"SourceRef": ref}, "Property": prop}}
src = zipfile.ZipFile("compartida/filantropia-antes-filtro.pbix"); n = 0
with zipfile.ZipFile("compartida/filantropia-filtrado.pbix", "w") as z:
    for i in src.infolist():
        name = i.filename
        if name == "SecurityBindings": continue
        b = src.read(i)
        if name == "[Content_Types].xml": b = re.sub(rb'<Override PartName="/SecurityBindings"[^>]*/>', b"", b)
        if name.endswith("visual.json") and name.split("/")[-2] in slicers:
            d = json.loads(b.decode("utf-8-sig"))
            d.setdefault("filterConfig", {}).setdefault("filters", []).append({
                "name": secrets.token_hex(10), "field": col({"Entity": "Filantropía"}), "type": "Advanced",
                "filter": {"Version": 2, "From": [{"Name": "f", "Entity": "Filantropía", "Type": 0}],
                    "Where": [{"Condition": {"Comparison": {"ComparisonKind": 1, "Left": col({"Source": "f"}),
                        "Right": {"Literal": {"Value": "0L"}}}}}]}})
            b = json.dumps(d, ensure_ascii=False, indent=2).encode("utf-8"); n += 1
        z.writestr(i, b)
assert n == 2 and zipfile.ZipFile("compartida/filantropia-filtrado.pbix").testzip() is None
print("filtros agregados:", n)

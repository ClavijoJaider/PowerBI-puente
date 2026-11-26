import zipfile, json, glob
bim = json.load(open(sorted(glob.glob("compartida/filantropia-antes-*.bim"))[-1], encoding="utf-8-sig"))
tablas = [t["name"] for t in bim["model"]["tables"]]
dp, = [t for t in tablas if t.startswith("Dim_Programa")]
df, = [t for t in tablas if t.startswith("Dim_Facultad")]
nuevo = {"Programa": (dp, "nombre_oficial"), "Facultad": (df, "facultad")}

def viejo(o):  # contiene una referencia a una columna eliminada
    if isinstance(o, dict): return o.get("Property") in nuevo or any(map(viejo, o.values()))
    return isinstance(o, list) and any(map(viejo, o))

def corregir(d):
    v = d.get("visual", {})
    objs = v.get("objects", {})
    for g in objs.get("general", []):  # texto buscado en el filtro
        if viejo(g.get("properties", {}).get("selfFilter")): del g["properties"]["selfFilter"]
    if "dataPoint" in objs: objs["dataPoint"] = [x for x in objs["dataPoint"] if not viejo(x.get("selector"))]
    refs = {}
    def walk(o):
        if isinstance(o, dict):
            col = o.get("field", {}).get("Column") if isinstance(o.get("field"), dict) else None
            if col and col["Property"] in nuevo and "queryRef" in o:
                t, c = nuevo[col["Property"]]
                refs[o["queryRef"]] = f"{t}.{c}"
                if "nativeQueryRef" in o: o["nativeQueryRef"] = c
            if o.get("Property") in nuevo:
                t, c = nuevo[o["Property"]]
                o["Property"] = c; o["Expression"] = {"SourceRef": {"Entity": t}}
            for x in o.values(): walk(x)
        elif isinstance(o, list):
            for x in o: walk(x)
    walk(d)
    s = json.dumps(d, ensure_ascii=False, indent=2)
    for a, b in refs.items(): s = s.replace(json.dumps(a, ensure_ascii=False), json.dumps(b, ensure_ascii=False))
    return s

src = zipfile.ZipFile("compartida/filantropia-guardado.pbix")
out = "compartida/filantropia-corregido.pbix"; n = 0
with zipfile.ZipFile(out, "w") as z:
    for i in src.infolist():
        if i.filename == "SecurityBindings": continue  # Desktop rechaza el archivo editado si queda
        b = src.read(i)
        if i.filename == "[Content_Types].xml":
            import re; b = re.sub(rb'<Override PartName="/SecurityBindings"[^>]*/>', b"", b)
        if i.filename.startswith("Report/definition") and i.filename.endswith(".json"):
            d = json.loads(b.decode("utf-8-sig"))
            if viejo(d): b = corregir(d).encode("utf-8"); n += 1; assert not viejo(json.loads(b)), i.filename
        z.writestr(i, b)
chk = zipfile.ZipFile(out); assert chk.testzip() is None
assert chk.read("DataModel") == zipfile.ZipFile(src.filename).read("DataModel")  # writestr altera los ZipInfo
print("archivos corregidos:", n, "| tablas:", dp, df)

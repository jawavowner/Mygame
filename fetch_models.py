# Модели Poly Haven (CC0). Подбираются по названию; если не нашлась, в игре будет простой блок.
import json, os, urllib.request

def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Station2049-build"})
    return urllib.request.urlopen(req, timeout=60).read()

SLOTS = {"bed": ["bed"], "desk": ["desk", "table"], "chair": ["chair"],
         "shelf": ["shelf", "cabinet"], "barrel": ["barrel"],
         "crate": ["crate", "box"], "radio": ["radio", "television"]}
assets = json.loads(get("https://api.polyhaven.com/assets?type=models"))
for slot, words in SLOTS.items():
    found = [i for w in words for i in sorted(assets) if w in i.lower().split("_")
             or i.lower().startswith(w)]
    for aid in found[:5]:
        try:
            g = json.loads(get("https://api.polyhaven.com/files/" + aid))["gltf"]["1k"]["gltf"]
            files = {"model.gltf": g["url"]}
            files.update({p: f["url"] for p, f in g.get("include", {}).items()})
            for path, url in files.items():
                full = os.path.join("models", slot, path)
                os.makedirs(os.path.dirname(full), exist_ok=True)
                open(full, "wb").write(get(url))
            print(slot, "<-", aid)
            break
        except Exception as e:
            print("skip", aid, e)

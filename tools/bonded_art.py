"""Deterministic exports of the retained generated case master; creates no artwork."""
from pathlib import Path
import hashlib
import json
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets-source/0.9/bonded-case-master.png"

def main():
    rows = []
    with Image.open(SOURCE) as raw:
        image = raw.convert("RGBA")
        alpha = image.getchannel("A")
        assert alpha.getextrema()[0] == 0, "Generated master must retain transparency"
        # Ignore faint generated edge noise when measuring the visible object;
        # retain the original alpha/pixels inside that crop.
        bounds = alpha.point(lambda value: 255 if value > 64 else 0).getbbox()
        assert bounds is not None
        image = image.crop(bounds)
        side = max(image.size)
        canvas = Image.new("RGBA", (side, side))
        canvas.alpha_composite(image, ((side-image.width)//2, (side-image.height)//2))
        for suffix, size in [("_70x70", 70), ("", 140)]:
            # Five percent transparent margin preserves the object edge at native scale.
            body = round(size * .9)
            target = Image.new("RGBA", (size, size))
            target.alpha_composite(canvas.resize((body, body), Image.Resampling.LANCZOS), ((size-body)//2, (size-body)//2))
            path = ROOT / ("mod/gfx/ui/items/old_exchange/bonded_case" + suffix + ".png")
            path.parent.mkdir(parents=True, exist_ok=True)
            target.save(path)
            rows.append({"path": path.relative_to(ROOT).as_posix(), "size": [size,size], "sha256": hashlib.sha256(path.read_bytes()).hexdigest()})
    manifest = {"master": SOURCE.relative_to(ROOT).as_posix(), "master_sha256": hashlib.sha256(SOURCE.read_bytes()).hexdigest(), "source_alpha_bounds": list(bounds), "exports": rows}
    (SOURCE.parent / "exports.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
    print(json.dumps(manifest))

if __name__ == "__main__":
    main()

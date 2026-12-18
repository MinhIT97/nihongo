import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATASETS_DIR = ROOT / "datasets"
WEB_DIR = ROOT / "apps" / "web" / "src" / "datasets"
MOBILE_DIR = ROOT / "apps" / "mobile" / "assets" / "datasets"

EXPECTED_FILES = [
    "kana.json",
    "kanji_n5.json",
    "vocab_n5.json",
    "grammar_n5.json",
    "dialogues_n5.json",
]


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def check_unique_ids(items: list[dict], name: str, errors: list[str]) -> None:
    seen: set[str] = set()
    for idx, item in enumerate(items):
        item_id = item.get("id")
        if not isinstance(item_id, str) or not item_id.strip():
            errors.append(f"{name}[{idx}] missing valid 'id'")
            continue
        if item_id in seen:
            errors.append(f"{name} duplicate id: {item_id}")
        seen.add(item_id)


def main() -> int:
    errors: list[str] = []

    for filename in EXPECTED_FILES:
        src = DATASETS_DIR / filename
        web = WEB_DIR / filename
        mob = MOBILE_DIR / filename
        if not src.exists():
            errors.append(f"Missing dataset: {src}")
            continue
        if not web.exists():
            errors.append(f"Missing web dataset copy: {web}")
        elif src.read_bytes() != web.read_bytes():
            errors.append(f"Web dataset out of sync: {filename}")
        if not mob.exists():
            errors.append(f"Missing mobile dataset copy: {mob}")
        elif src.read_bytes() != mob.read_bytes():
            errors.append(f"Mobile dataset out of sync: {filename}")

    if errors:
        for e in errors:
            print(f"[ERROR] {e}", file=sys.stderr)
        return 1

    kanas = load_json(DATASETS_DIR / "kana.json")
    kanjis = load_json(DATASETS_DIR / "kanji_n5.json")
    vocabs = load_json(DATASETS_DIR / "vocab_n5.json")
    grammars = load_json(DATASETS_DIR / "grammar_n5.json")
    dialogues = load_json(DATASETS_DIR / "dialogues_n5.json")

    check_unique_ids(kanas, "kana", errors)
    check_unique_ids(kanjis, "kanji_n5", errors)
    check_unique_ids(vocabs, "vocab_n5", errors)
    check_unique_ids(grammars, "grammar_n5", errors)
    check_unique_ids(dialogues, "dialogues_n5", errors)

    for k in kanjis:
        if not k.get("topic") or not k.get("character") or not k.get("meaning_vi"):
            errors.append(f"kanji invalid fields: {k.get('id')}")

    for v in vocabs:
        if not v.get("topic") or not v.get("word") or not v.get("meaning_vi"):
            errors.append(f"vocab invalid fields: {v.get('id')}")

    for g in grammars:
        if not g.get("topic") or not g.get("pattern") or not g.get("examples"):
            errors.append(f"grammar invalid fields: {g.get('id')}")
            continue
        for ex in g["examples"]:
            chunks = ex.get("chunks")
            if not isinstance(chunks, list) or len(chunks) < 2:
                errors.append(f"grammar {g['id']} missing phrase chunks for: {ex.get('ja')}")
            elif "".join(chunks) != ex.get("ja"):
                errors.append(f"grammar {g['id']} chunks do not join to 'ja': {chunks}")

    for d in dialogues:
        lines = d.get("lines")
        if not d.get("topic") or not isinstance(lines, list) or len(lines) < 4:
            errors.append(f"dialogue invalid: {d.get('id')}")
            continue
        for line in lines:
            if not line.get("speaker") or not line.get("ja") or not line.get("vi"):
                errors.append(f"dialogue {d.get('id')} has incomplete line")

    if errors:
        for e in errors:
            print(f"[ERROR] {e}", file=sys.stderr)
        return 1

    print(
        f"Datasets valid: kanas={len(kanas)}, kanjis={len(kanjis)}, "
        f"vocabularies={len(vocabs)}, grammars={len(grammars)}, dialogues={len(dialogues)}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATASETS_DIR = ROOT / "datasets"
WEB_DIR = ROOT / "apps" / "web" / "src" / "datasets"
MOBILE_DIR = ROOT / "apps" / "mobile" / "assets" / "datasets"

LEVELS = ["n5", "n4", "n3", "n2", "n1"]
CATEGORIES = ["kanji", "vocab", "grammar", "dialogues"]

EXPECTED_FILES = ["kana.json"] + [
    f"{category}_{level}.json" for level in LEVELS for category in CATEGORIES
]


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def check_unique_ids(
    items: list[dict], name: str, global_seen: dict[str, str], errors: list[str]
) -> None:
    for idx, item in enumerate(items):
        item_id = item.get("id")
        if not isinstance(item_id, str) or not item_id.strip():
            errors.append(f"{name}[{idx}] missing valid 'id'")
            continue
        prev = global_seen.get(item_id)
        if prev is not None:
            errors.append(f"{name} duplicate id '{item_id}' (already in {prev})")
        else:
            global_seen[item_id] = name


def check_level_field(items: list[dict], expected_level: str, name: str, errors: list[str]) -> None:
    for item in items:
        level = item.get("jlpt_level")
        if level != expected_level:
            errors.append(
                f"{name} item '{item.get('id')}' has jlpt_level={level!r}, expected {expected_level!r}"
            )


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

    global_seen: dict[str, str] = {}
    counts = {
        "kanas": 0,
        "kanjis": 0,
        "vocabularies": 0,
        "grammars": 0,
        "dialogues": 0,
    }

    kanas = load_json(DATASETS_DIR / "kana.json")
    check_unique_ids(kanas, "kana.json", global_seen, errors)
    counts["kanas"] = len(kanas)

    for level in LEVELS:
        expected_level = level.upper()

        kanji_file = f"kanji_{level}.json"
        kanjis = load_json(DATASETS_DIR / kanji_file)
        check_unique_ids(kanjis, kanji_file, global_seen, errors)
        check_level_field(kanjis, expected_level, kanji_file, errors)
        for k in kanjis:
            if not k.get("topic") or not k.get("character") or not k.get("meaning_vi"):
                errors.append(f"{kanji_file} invalid fields: {k.get('id')}")
        counts["kanjis"] += len(kanjis)

        vocab_file = f"vocab_{level}.json"
        vocabs = load_json(DATASETS_DIR / vocab_file)
        check_unique_ids(vocabs, vocab_file, global_seen, errors)
        check_level_field(vocabs, expected_level, vocab_file, errors)
        for v in vocabs:
            if not v.get("topic") or not v.get("word") or not v.get("meaning_vi"):
                errors.append(f"{vocab_file} invalid fields: {v.get('id')}")
        counts["vocabularies"] += len(vocabs)

        grammar_file = f"grammar_{level}.json"
        grammars = load_json(DATASETS_DIR / grammar_file)
        check_unique_ids(grammars, grammar_file, global_seen, errors)
        check_level_field(grammars, expected_level, grammar_file, errors)
        for g in grammars:
            if not g.get("topic") or not g.get("pattern") or not g.get("examples"):
                errors.append(f"{grammar_file} invalid fields: {g.get('id')}")
                continue
            for ex in g["examples"]:
                chunks = ex.get("chunks")
                if not isinstance(chunks, list) or len(chunks) < 2:
                    errors.append(
                        f"{grammar_file} {g['id']} missing phrase chunks for: {ex.get('ja')}"
                    )
                elif "".join(chunks) != ex.get("ja"):
                    errors.append(
                        f"{grammar_file} {g['id']} chunks do not join to 'ja': {chunks}"
                    )
        counts["grammars"] += len(grammars)

        dialogue_file = f"dialogues_{level}.json"
        dialogues = load_json(DATASETS_DIR / dialogue_file)
        check_unique_ids(dialogues, dialogue_file, global_seen, errors)
        check_level_field(dialogues, expected_level, dialogue_file, errors)
        for d in dialogues:
            lines = d.get("lines")
            if not d.get("topic") or not isinstance(lines, list) or len(lines) < 4:
                errors.append(f"{dialogue_file} invalid: {d.get('id')}")
                continue
            for line in lines:
                if not line.get("speaker") or not line.get("ja") or not line.get("vi"):
                    errors.append(f"{dialogue_file} {d.get('id')} has incomplete line")
        counts["dialogues"] += len(dialogues)

    if errors:
        for e in errors:
            print(f"[ERROR] {e}", file=sys.stderr)
        return 1

    total = sum(counts.values())
    print(
        f"Datasets valid ({len(EXPECTED_FILES)} files, {total} unique items): "
        f"kanas={counts['kanas']}, kanjis={counts['kanjis']}, "
        f"vocabularies={counts['vocabularies']}, grammars={counts['grammars']}, "
        f"dialogues={counts['dialogues']}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

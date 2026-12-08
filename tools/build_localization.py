#!/usr/bin/env python3
"""Build the app-owned bilingual catalog from reviewed translation fragments."""

import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FRAGMENTS = ROOT / "tools/localization"
CATALOG = ROOT / "ios/OpenPocketCine/Resources/Localizable.xcstrings"
FORMAT = re.compile(r"%(?:(\d+)\$)?[-+ #0]*(?:\d+)?(?:\.\d+)?(lld|llu|ld|lu|[A-Za-z@])")
CONVERSIONS = {"lld", "llu", "ld", "lu", "d", "u", "f", "g", "@"}


def format_arguments(text):
    """Map each printf argument to its type; positional reorderings are safe."""
    arguments = {}
    automatic = 1
    positional = None
    literal_percentages = 0
    cursor = 0
    while (start := text.find("%", cursor)) >= 0:
        cursor = start + 1
        if cursor == len(text):
            literal_percentages += 1
            continue
        next_character = text[cursor]
        if next_character == "%":
            literal_percentages += 1
            cursor += 1
            continue
        match = FORMAT.match(text, start)
        # A percentage followed by prose ('100% and') is not a space-flag conversion.
        prose = match is not None and next_character.isspace() and text[match.end():match.end() + 1].isalpha()
        if prose or (match is None and (next_character.isspace() or next_character in ".,;:!?)，。；：！）")):
            literal_percentages += 1
            continue
        if match is None or match[2] not in CONVERSIONS:
            raise ValueError(f"Unsupported format conversion: {text!r}")
        explicit = match[1] is not None
        if positional is not None and positional != explicit:
            raise ValueError(f"Mixed positional format arguments: {text!r}")
        positional = explicit
        index = int(match[1]) if explicit else automatic
        if index < 1 or (index in arguments and arguments[index] != match[2]):
            raise ValueError(f"Conflicting format argument: {text!r}")
        arguments[index] = match[2]
        automatic += 1
        cursor = match.end()
    return sorted(arguments.items()), literal_percentages


def unique_pairs(pairs):
    result = {}
    for key, value in pairs:
        if key in result and result[key] != value:
            raise ValueError(f"Conflicting duplicate translation: {key!r}")
        result[key] = value
    return result


def build():
    translations = {}
    inputs = sorted(FRAGMENTS.glob("*.zh-Hans.json"))
    if not inputs:
        raise ValueError("No translation fragments")
    for file in inputs:
        fragment = json.loads(file.read_text(encoding="utf-8"), object_pairs_hook=unique_pairs)
        if not isinstance(fragment, dict):
            raise ValueError(f"Expected a translation object: {file.name}")
        for source, chinese in fragment.items():
            if not isinstance(chinese, str) or not source.strip() or not chinese.strip():
                raise ValueError(f"Empty or invalid translation: {file.name}: {source!r}")
            if format_arguments(source) != format_arguments(chinese):
                raise ValueError(f"Format mismatch: {file.name}: {source!r}")
            if source in translations and translations[source] != chinese:
                raise ValueError(f"Conflicting translation: {source!r}")
            translations[source] = chinese
    strings = {}
    for source, chinese in sorted(translations.items()):
        strings[source] = {
            "extractionState": "manual",
            "localizations": {
                language: {"stringUnit": {"state": "translated", "value": value}}
                for language, value in (("en", source), ("zh-Hans", chinese))
            },
        }
    return {"sourceLanguage": "en", "strings": strings, "version": "1.0"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    catalog = build()
    if args.check:
        if json.loads(CATALOG.read_text(encoding="utf-8")) != catalog:
            raise SystemExit("Localization catalog is stale; run tools/build_localization.py")
    else:
        CATALOG.parent.mkdir(parents=True, exist_ok=True)
        CATALOG.write_text(json.dumps(catalog, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"Verified {len(catalog['strings'])} English / Simplified Chinese entries")


if __name__ == "__main__":
    main()

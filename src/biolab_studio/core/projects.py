"""Portable project directories and SQLite provenance storage."""

from __future__ import annotations

import hashlib
import json
import shutil
import sqlite3
from datetime import datetime, timezone
from pathlib import Path

from biolab_studio import __version__
from biolab_studio.bioinformatics.sequences import SequenceRecord

PROJECT_LAYOUT = ("input/sequences", "input/datasets", "processed", "results", "figures", "reports")


def create_project(
    directory: str | Path, name: str, description: str = "", objective: str = "", organism: str = ""
) -> Path:
    root = Path(directory).expanduser().resolve()
    if root.exists() and any(root.iterdir()):
        raise FileExistsError(f"Project folder is not empty: {root}")
    root.mkdir(parents=True, exist_ok=True)
    for child in PROJECT_LAYOUT:
        (root / child).mkdir(parents=True, exist_ok=True)
    metadata = {
        "name": name,
        "description": description,
        "objective": objective,
        "organism": organism,
        "created_at": utc_now(),
        "app_version": __version__,
    }
    (root / "project.json").write_text(json.dumps(metadata, indent=2), encoding="utf-8")
    with sqlite3.connect(root / "project.sqlite") as db:
        db.executescript("""
            CREATE TABLE IF NOT EXISTS sequences (
                id INTEGER PRIMARY KEY, identifier TEXT NOT NULL, description TEXT NOT NULL,
                sequence TEXT NOT NULL, molecule_type TEXT NOT NULL, source_file TEXT NOT NULL,
                qualities_json TEXT, imported_at TEXT NOT NULL
            );
            CREATE TABLE IF NOT EXISTS analyses (
                id INTEGER PRIMARY KEY, kind TEXT NOT NULL, input_json TEXT NOT NULL,
                parameters_json TEXT NOT NULL, result_json TEXT NOT NULL, created_at TEXT NOT NULL
            );
            CREATE TABLE IF NOT EXISTS sources (
                id INTEGER PRIMARY KEY, source_file TEXT NOT NULL, sha256 TEXT NOT NULL,
                imported_at TEXT NOT NULL, record_count INTEGER NOT NULL
            );
        """)
    return root


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat()


def load_project(directory: str | Path) -> dict:
    root = Path(directory).expanduser().resolve()
    manifest = root / "project.json"
    if not manifest.is_file() or not (root / "project.sqlite").is_file():
        raise ValueError("This folder is missing project.json or project.sqlite")
    return json.loads(manifest.read_text(encoding="utf-8"))


def import_records(project: str | Path, source: str | Path, records: list[SequenceRecord]) -> int:
    root, src = Path(project), Path(source)
    dest_dir = root / "input" / "sequences"
    dest_dir.mkdir(parents=True, exist_ok=True)
    dest = dest_dir / src.name
    if dest.exists():
        digest = hashlib.sha256(src.read_bytes()).hexdigest()[:10]
        dest = dest_dir / f"{src.stem}_{digest}{src.suffix}"
    shutil.copy2(src, dest)
    digest = hashlib.sha256(dest.read_bytes()).hexdigest()
    now = utc_now()
    with sqlite3.connect(root / "project.sqlite") as db:
        db.execute(
            "INSERT INTO sources(source_file,sha256,imported_at,record_count) VALUES(?,?,?,?)",
            (str(dest.relative_to(root)), digest, now, len(records)),
        )
        db.executemany(
            """INSERT INTO sequences
            (identifier,description,sequence,molecule_type,source_file,qualities_json,imported_at)
            VALUES(?,?,?,?,?,?,?)""",
            [
                (
                    r.identifier,
                    r.description,
                    r.sequence,
                    r.molecule_type,
                    str(dest.relative_to(root)),
                    json.dumps(r.qualities) if r.qualities is not None else None,
                    now,
                )
                for r in records
            ],
        )
    return len(records)


def list_sequences(project: str | Path, query: str = "") -> list[dict]:
    sql = "SELECT id,identifier,description,sequence,molecule_type,source_file FROM sequences"
    args: tuple = ()
    if query:
        sql += " WHERE identifier LIKE ? OR description LIKE ?"
        args = (f"%{query}%", f"%{query}%")
    sql += " ORDER BY id"
    with sqlite3.connect(Path(project) / "project.sqlite") as db:
        db.row_factory = sqlite3.Row
        return [dict(row) for row in db.execute(sql, args)]


def save_analysis(
    project: str | Path, kind: str, inputs: dict, parameters: dict, result: dict
) -> int:
    with sqlite3.connect(Path(project) / "project.sqlite") as db:
        cur = db.execute(
            "INSERT INTO analyses(kind,input_json,parameters_json,result_json,created_at) VALUES(?,?,?,?,?)",
            (kind, json.dumps(inputs), json.dumps(parameters), json.dumps(result), utc_now()),
        )
        return int(cur.lastrowid)


def backup_project(project: str | Path, destination: str | Path) -> Path:
    root, dest = Path(project), Path(destination)
    if dest.exists():
        raise FileExistsError(f"Backup destination already exists: {dest}")
    shutil.copytree(root, dest)
    return dest

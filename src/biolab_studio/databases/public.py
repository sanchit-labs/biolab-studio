"""Small optional NCBI and UniProt clients using their public HTTPS APIs."""

from __future__ import annotations

import hashlib
import json
import sqlite3
import time
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode
from urllib.request import Request, urlopen


class DatabaseError(RuntimeError):
    """A public database request failed or returned an unusable response."""


def _get(
    url: str, accept: str = "application/json", cache_database: str | Path | None = None
) -> tuple[bytes, str, bool, str]:
    key = hashlib.sha256(url.encode("utf-8")).hexdigest()
    if cache_database:
        with sqlite3.connect(cache_database) as db:
            db.execute(
                "CREATE TABLE IF NOT EXISTS database_cache (cache_key TEXT PRIMARY KEY, url TEXT NOT NULL, response BLOB NOT NULL, retrieved_at TEXT NOT NULL)"
            )
            row = db.execute(
                "SELECT response,url,retrieved_at FROM database_cache WHERE cache_key=?", (key,)
            ).fetchone()
            if row:
                return bytes(row[0]), row[1], True, row[2]
    request = Request(
        url, headers={"User-Agent": "BioLabStudio/0.1 (desktop research tool)", "Accept": accept}
    )
    try:
        with urlopen(request, timeout=15) as response:
            payload, final_url = response.read(), response.geturl()
    except (HTTPError, URLError, TimeoutError, OSError) as exc:
        raise DatabaseError(f"Database request failed: {exc}") from exc
    retrieved = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    if cache_database:
        with sqlite3.connect(cache_database) as db:
            db.execute(
                "INSERT OR REPLACE INTO database_cache(cache_key,url,response,retrieved_at) VALUES(?,?,?,?)",
                (key, final_url, payload, retrieved),
            )
    return payload, final_url, False, retrieved


def ncbi_fetch(
    accession: str, database: str = "nuccore", cache_database: str | Path | None = None
) -> dict:
    """Fetch a GenBank record from NCBI by accession, preserving returned text."""
    if database not in {"nuccore", "protein", "gene"}:
        raise ValueError("NCBI database must be nuccore, protein, or gene")
    query = urlencode({"db": database, "id": accession, "rettype": "gb", "retmode": "text"})
    url = "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?" + query
    payload, final_url, cached, retrieved = _get(url, "text/plain", cache_database)
    text = payload.decode("utf-8", errors="replace")
    if not text.strip() or "<ERROR>" in text:
        raise DatabaseError("NCBI returned no usable record for that accession")
    return {
        "database": database,
        "accession": accession,
        "url": final_url,
        "retrieved_at": retrieved,
        "cached": cached,
        "record": text,
    }


def uniprot_search(query: str, limit: int = 10, cache_database: str | Path | None = None) -> dict:
    if not query.strip():
        raise ValueError("Enter a UniProt search query")
    params = urlencode({"query": query, "format": "json", "size": max(1, min(limit, 100))})
    url = "https://rest.uniprot.org/uniprotkb/search?" + params
    payload, final_url, cached, retrieved = _get(url, cache_database=cache_database)
    try:
        parsed = json.loads(payload)
    except json.JSONDecodeError as exc:
        raise DatabaseError("UniProt returned invalid JSON") from exc
    results = []
    for item in parsed.get("results", []):
        organism = item.get("organism", {}).get("scientificName", "")
        protein = (
            item.get("proteinDescription", {})
            .get("recommendedName", {})
            .get("fullName", {})
            .get("value", "")
        )
        results.append(
            {
                "accession": item.get("primaryAccession", ""),
                "protein_name": protein,
                "organism": organism,
                "sequence": item.get("sequence", {}).get("value", ""),
                "raw": item,
            }
        )
    return {"url": final_url, "retrieved_at": retrieved, "cached": cached, "results": results}

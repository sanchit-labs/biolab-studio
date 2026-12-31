# Data sources

- NCBI Entrez E-utilities `efetch.fcgi` supports user-entered nuccore, protein,
  and gene accessions. Response text and final URL are retained in the result
  returned by the client.
- UniProt REST `uniprotkb/search` supports a user-entered query and returns
  accession, protein name, organism, sequence, and the raw JSON item.

Remote endpoints can change or be unavailable. Requests have a 15 second
timeout and errors are surfaced to the caller. Results are cached by exact
request URL in the active project's SQLite database; the cache has no automatic
expiry, so a cached record is a preserved snapshot, not a current record. Follow
the resources' current usage and citation guidance when using them in research.

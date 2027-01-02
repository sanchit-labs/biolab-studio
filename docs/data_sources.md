# Data sources

## v0.2.0

| Service | Used for |
| --- | --- |
| NCBI Entrez E-utilities | Nucleotide, Protein, Gene, and BioSample records, PubMed searches and abstracts, and open-access full text from PubMed Central |
| UniProt REST | UniProtKB entries and keyword searches |
| European Nucleotide Archive | Accession lookups and keyword searches |
| DDBJ getentry | Accession lookups |
| Europe PMC REST | Literature searches |

Searches send the text or accession you entered. Records are shown as the
service returned them and are not cached. While the app is open, it also asks
NCBI about every 30 seconds whether the service can be reached. Follow each
service's current usage and citation guidance when using its data in research.

## v0.1.x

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

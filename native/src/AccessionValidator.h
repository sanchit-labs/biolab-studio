#pragma once

#include <QString>

// Validates accession format before turning it into a clickable link, so the
// project/reader integration layer never stores or displays a broken link
// built from a malformed accession string.
namespace AccessionValidator
{

enum class Database
{
    Ncbi,
    Ena,
    Ddbj,
    UniProt,
};

// Parses a database name as used elsewhere in this codebase (NCBI/ENA/DDBJ/UniProt,
// case-insensitive). Returns false if the name isn't recognized.
bool parseDatabaseName(const QString &name, Database &outDatabase);

// True if `accession` matches the known accession format for `database`.
// NCBI/ENA/DDBJ all accept the shared INSDC nucleotide accession conventions
// (classic 1+5 / 2+6 digit accessions and WGS-style accessions, each with an
// optional ".version" suffix); NCBI additionally accepts RefSeq's
// "XX_digits" prefix convention, which ENA/DDBJ do not assign.
// UniProt uses its own distinct, documented accession format.
bool isValidAccession(const QString &accession, Database database);

// Returns the canonical human-readable browser URL for a validated accession,
// using the same endpoint host conventions this project's provider clients
// already call (see EnaClient/DdbjClient/UniProtClient/NcbiClient). Returns
// an empty string if the accession does not pass isValidAccession() for
// that database — callers must not construct a link from an invalid accession.
QString canonicalUrl(const QString &accession, Database database);

} // namespace AccessionValidator

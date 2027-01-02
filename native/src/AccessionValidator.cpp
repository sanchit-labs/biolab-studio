#include "AccessionValidator.h"

#include <QRegularExpression>

namespace AccessionValidator
{

namespace
{

// Shared INSDC nucleotide accession conventions (GenBank/ENA/DDBJ all mirror
// the same records, so these three formats apply to any of the three):
//   - classic: 1 letter + 5 digits (U12345), or 2 letters + 6 digits (AB123456)
//   - WGS/newer: 4-6 letters + 8-10 digits (e.g. JXYZ01000001)
// All accept an optional ".version" suffix.
bool matchesInsdcAccession(const QString &accession)
{
    static const QRegularExpression classic1(QStringLiteral("^[A-Za-z][0-9]{5}(\\.[0-9]+)?$"));
    static const QRegularExpression classic2(QStringLiteral("^[A-Za-z]{2}[0-9]{6}(\\.[0-9]+)?$"));
    static const QRegularExpression wgs(QStringLiteral("^[A-Za-z]{4,6}[0-9]{8,10}(\\.[0-9]+)?$"));

    return classic1.match(accession).hasMatch()
        || classic2.match(accession).hasMatch()
        || wgs.match(accession).hasMatch();
}

// RefSeq accessions, NCBI-curated only (e.g. NM_000546.6, NC_000001.11).
bool matchesRefSeqAccession(const QString &accession)
{
    static const QRegularExpression refSeq(QStringLiteral("^[A-Za-z]{2}_[0-9]{6,9}(\\.[0-9]+)?$"));
    return refSeq.match(accession).hasMatch();
}

// Official UniProtKB accession format, per UniProt's published accession
// number documentation: either a 6-character or 10-character accession.
bool matchesUniProtAccession(const QString &accession)
{
    static const QRegularExpression uniProt(QStringLiteral(
        "^([A-NR-Z][0-9]([A-Z][A-Z0-9]{2}[0-9]){1,2})|([OPQ][0-9][A-Z0-9]{3}[0-9])$"));
    return uniProt.match(accession.toUpper()).hasMatch();
}

} // namespace

bool parseDatabaseName(const QString &name, Database &outDatabase)
{
    const QString normalized = name.trimmed().toLower();
    if (normalized == QStringLiteral("ncbi")) {
        outDatabase = Database::Ncbi;
        return true;
    }
    if (normalized == QStringLiteral("ena")) {
        outDatabase = Database::Ena;
        return true;
    }
    if (normalized == QStringLiteral("ddbj")) {
        outDatabase = Database::Ddbj;
        return true;
    }
    if (normalized == QStringLiteral("uniprot")) {
        outDatabase = Database::UniProt;
        return true;
    }
    return false;
}

bool isValidAccession(const QString &accession, Database database)
{
    const QString trimmed = accession.trimmed();
    if (trimmed.isEmpty())
        return false;

    switch (database) {
    case Database::Ncbi:
        return matchesInsdcAccession(trimmed) || matchesRefSeqAccession(trimmed);
    case Database::Ena:
    case Database::Ddbj:
        return matchesInsdcAccession(trimmed);
    case Database::UniProt:
        return matchesUniProtAccession(trimmed);
    }
    return false;
}

QString canonicalUrl(const QString &accession, Database database)
{
    const QString trimmed = accession.trimmed();
    if (!isValidAccession(trimmed, database))
        return QString();

    switch (database) {
    case Database::Ncbi:
        return QStringLiteral("https://www.ncbi.nlm.nih.gov/nuccore/%1").arg(trimmed);
    case Database::Ena:
        return QStringLiteral("https://www.ebi.ac.uk/ena/browser/view/%1").arg(trimmed);
    case Database::Ddbj:
        return QStringLiteral("https://ddbj.nig.ac.jp/get-entry/%1").arg(trimmed);
    case Database::UniProt:
        return QStringLiteral("https://www.uniprot.org/uniprotkb/%1").arg(trimmed.toUpper());
    }
    return QString();
}

} // namespace AccessionValidator

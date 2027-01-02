#include "SequenceAlignment.h"

#include <QHash>
#include <QVector>
#include <algorithm>

namespace SequenceAlignment
{

namespace
{

int scoreOf(QChar x, QChar y, int matchScore, int mismatchScore)
{
    return (x.toUpper() == y.toUpper()) ? matchScore : mismatchScore;
}

double computeIdentity(const QString &alignedA, const QString &alignedB)
{
    int compared = 0;
    int matches = 0;
    for (int i = 0; i < alignedA.size(); ++i) {
        QChar ca = alignedA[i];
        QChar cb = alignedB[i];
        if (ca == QLatin1Char('-') || cb == QLatin1Char('-'))
            continue;
        ++compared;
        if (ca.toUpper() == cb.toUpper())
            ++matches;
    }
    return compared > 0 ? static_cast<double>(matches) / static_cast<double>(compared) : 0.0;
}

} // namespace

AlignmentResult globalAlign(const QString &a, const QString &b,
                             int matchScore, int mismatchScore, int gapPenalty)
{
    const int n = a.size();
    const int m = b.size();

    QVector<QVector<int>> dp(n + 1, QVector<int>(m + 1, 0));
    for (int i = 0; i <= n; ++i)
        dp[i][0] = i * gapPenalty;
    for (int j = 0; j <= m; ++j)
        dp[0][j] = j * gapPenalty;

    for (int i = 1; i <= n; ++i) {
        for (int j = 1; j <= m; ++j) {
            int diag = dp[i - 1][j - 1] + scoreOf(a[i - 1], b[j - 1], matchScore, mismatchScore);
            int up = dp[i - 1][j] + gapPenalty;
            int left = dp[i][j - 1] + gapPenalty;
            dp[i][j] = std::max({diag, up, left});
        }
    }

    QString alignedA;
    QString alignedB;
    int i = n;
    int j = m;
    while (i > 0 || j > 0) {
        if (i > 0 && j > 0
            && dp[i][j] == dp[i - 1][j - 1] + scoreOf(a[i - 1], b[j - 1], matchScore, mismatchScore)) {
            alignedA.prepend(a[i - 1]);
            alignedB.prepend(b[j - 1]);
            --i; --j;
        } else if (i > 0 && dp[i][j] == dp[i - 1][j] + gapPenalty) {
            alignedA.prepend(a[i - 1]);
            alignedB.prepend(QLatin1Char('-'));
            --i;
        } else {
            alignedA.prepend(QLatin1Char('-'));
            alignedB.prepend(b[j - 1]);
            --j;
        }
    }

    AlignmentResult result;
    result.alignedA = alignedA;
    result.alignedB = alignedB;
    result.score = dp[n][m];
    result.identity = computeIdentity(alignedA, alignedB);
    return result;
}

AlignmentResult localAlign(const QString &a, const QString &b,
                            int matchScore, int mismatchScore, int gapPenalty)
{
    const int n = a.size();
    const int m = b.size();

    QVector<QVector<int>> dp(n + 1, QVector<int>(m + 1, 0));
    int bestScore = 0;
    int bestI = 0;
    int bestJ = 0;

    for (int i = 1; i <= n; ++i) {
        for (int j = 1; j <= m; ++j) {
            int diag = dp[i - 1][j - 1] + scoreOf(a[i - 1], b[j - 1], matchScore, mismatchScore);
            int up = dp[i - 1][j] + gapPenalty;
            int left = dp[i][j - 1] + gapPenalty;
            dp[i][j] = std::max({0, diag, up, left});

            if (dp[i][j] > bestScore) {
                bestScore = dp[i][j];
                bestI = i;
                bestJ = j;
            }
        }
    }

    QString alignedA;
    QString alignedB;
    int i = bestI;
    int j = bestJ;
    while (i > 0 && j > 0 && dp[i][j] > 0) {
        if (dp[i][j] == dp[i - 1][j - 1] + scoreOf(a[i - 1], b[j - 1], matchScore, mismatchScore)) {
            alignedA.prepend(a[i - 1]);
            alignedB.prepend(b[j - 1]);
            --i; --j;
        } else if (dp[i][j] == dp[i - 1][j] + gapPenalty) {
            alignedA.prepend(a[i - 1]);
            alignedB.prepend(QLatin1Char('-'));
            --i;
        } else {
            alignedA.prepend(QLatin1Char('-'));
            alignedB.prepend(b[j - 1]);
            --j;
        }
    }

    AlignmentResult result;
    result.alignedA = alignedA;
    result.alignedB = alignedB;
    result.score = bestScore;
    result.identity = computeIdentity(alignedA, alignedB);
    return result;
}

QVector<qint64> findMotifPositions(const QString &sequence, const QString &motif)
{
    QVector<qint64> positions;
    if (motif.isEmpty() || motif.size() > sequence.size())
        return positions;

    const QString seqUpper = sequence.toUpper();
    const QString motifUpper = motif.toUpper();

    int from = 0;
    while (true) {
        int idx = seqUpper.indexOf(motifUpper, from);
        if (idx < 0)
            break;
        positions.append(static_cast<qint64>(idx) + 1); // one-based
        from = idx + 1; // overlapping: advance by one, not by motif length
    }

    return positions;
}

QVector<double> columnConservation(const QVector<QString> &alignedSequences)
{
    QVector<double> conservation;
    if (alignedSequences.isEmpty())
        return conservation;

    const int columns = alignedSequences.first().size();
    conservation.resize(columns);

    for (int col = 0; col < columns; ++col) {
        QHash<QChar, int> counts;
        int nonGap = 0;

        for (const QString &seq : alignedSequences) {
            if (col >= seq.size())
                continue;
            QChar c = seq[col].toUpper();
            if (c == QLatin1Char('-'))
                continue;
            ++counts[c];
            ++nonGap;
        }

        if (nonGap == 0) {
            conservation[col] = 0.0;
            continue;
        }

        int best = 0;
        for (auto it = counts.constBegin(); it != counts.constEnd(); ++it)
            best = std::max(best, it.value());

        conservation[col] = static_cast<double>(best) / static_cast<double>(nonGap);
    }

    return conservation;
}

} // namespace SequenceAlignment

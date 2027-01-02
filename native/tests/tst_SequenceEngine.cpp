#include "../src/SequenceFormats.h"
#include "../src/SequenceOps.h"
#include "../src/SequenceAlignment.h"

#include <QtTest>
#include <zlib.h>

class SequenceEngineTest final : public QObject
{
    Q_OBJECT

private:
    // Produces real gzip-format bytes (magic header + trailer), as opposed to
    // Qt's own qCompress format, so gunzip() can be exercised against
    // standards-compliant input the way real downloaded .gz files would be.
    static QByteArray gzipCompress(const QByteArray &input)
    {
        z_stream stream;
        memset(&stream, 0, sizeof(stream));
        deflateInit2(&stream, Z_DEFAULT_COMPRESSION, Z_DEFLATED, 15 + 16, 8, Z_DEFAULT_STRATEGY);

        stream.next_in = reinterpret_cast<Bytef *>(const_cast<char *>(input.constData()));
        stream.avail_in = static_cast<uInt>(input.size());

        QByteArray output;
        char buffer[4096];
        int result;
        do {
            stream.next_out = reinterpret_cast<Bytef *>(buffer);
            stream.avail_out = sizeof(buffer);
            result = deflate(&stream, Z_FINISH);
            output.append(buffer, static_cast<int>(sizeof(buffer) - stream.avail_out));
        } while (result != Z_STREAM_END);

        deflateEnd(&stream);
        return output;
    }

private slots:
    void testParseFasta()
    {
        const QString fasta =
            ">seq1 first test record\n"
            "ACGT\n"
            "acgt\n"
            ">seq2 second record\n"
            "TTTTGGGG\n";

        auto records = SequenceFormats::parseFasta(fasta);
        QCOMPARE(records.size(), 2);
        QCOMPARE(records[0].id, QStringLiteral("seq1"));
        QCOMPARE(records[0].description, QStringLiteral("first test record"));
        QCOMPARE(records[0].sequence, QStringLiteral("ACGTACGT"));
        QCOMPARE(records[1].id, QStringLiteral("seq2"));
        QCOMPARE(records[1].sequence, QStringLiteral("TTTTGGGG"));
    }

    void testParseFastq()
    {
        const QString fastq =
            "@read1\n"
            "ACGT\n"
            "+\n"
            "IIII\n"
            "@read2\n"
            "TTGG\n"
            "+\n"
            "!!!!\n";

        auto records = SequenceFormats::parseFastq(fastq);
        QCOMPARE(records.size(), 2);
        QCOMPARE(records[0].id, QStringLiteral("read1"));
        QCOMPARE(records[0].sequence, QStringLiteral("ACGT"));
        QCOMPARE(records[0].qualities, QStringLiteral("IIII"));
        QCOMPARE(records[1].sequence, QStringLiteral("TTGG"));
    }

    void testParseGenBank()
    {
        const QString genBank =
            "LOCUS       TESTLOC        9 bp    DNA\n"
            "DEFINITION  Test definition text.\n"
            "ORIGIN\n"
            "        1 atgaaataa\n"
            "//\n";

        auto records = SequenceFormats::parseGenBank(genBank);
        QCOMPARE(records.size(), 1);
        QCOMPARE(records[0].id, QStringLiteral("TESTLOC"));
        QCOMPARE(records[0].description, QStringLiteral("Test definition text."));
        QCOMPARE(records[0].sequence, QStringLiteral("ATGAAATAA"));
    }

    void testParseEmbl()
    {
        const QString embl =
            "ID   TESTLOC; SV 1; linear; genomic DNA\n"
            "DE   Test definition text.\n"
            "SQ   Sequence 9 BP;\n"
            "     atgaaataa                                                      9\n"
            "//\n";

        auto records = SequenceFormats::parseEmbl(embl);
        QCOMPARE(records.size(), 1);
        QCOMPARE(records[0].id, QStringLiteral("TESTLOC"));
        QCOMPARE(records[0].description, QStringLiteral("Test definition text."));
        QCOMPARE(records[0].sequence, QStringLiteral("ATGAAATAA"));
    }

    // Files saved on Windows end each line with CR LF.
    void testWindowsLineEndings()
    {
        const auto windowsText = [](const char *text) {
            return QString::fromLatin1(text).replace(QLatin1Char('\n'), QStringLiteral("\r\n"));
        };

        const auto fasta = SequenceFormats::parseFasta(windowsText(">seq1 first\nACGT\nACGT\n>seq2\nTTTT\n"));
        QCOMPARE(fasta.size(), 2);
        QCOMPARE(fasta[0].description, QStringLiteral("first"));
        QCOMPARE(fasta[0].sequence, QStringLiteral("ACGTACGT"));
        QCOMPARE(fasta[1].id, QStringLiteral("seq2"));

        const auto fastq = SequenceFormats::parseFastq(windowsText("@read1\nACGT\n+\nIIII\n"));
        QCOMPARE(fastq.size(), 1);
        QCOMPARE(fastq[0].id, QStringLiteral("read1"));
        QCOMPARE(fastq[0].qualities, QStringLiteral("IIII"));

        const auto genBank = SequenceFormats::parseGenBank(windowsText(
            "LOCUS       ONE   4 bp    DNA\nDEFINITION  First.\nORIGIN\n        1 acgt\n//\n"
            "LOCUS       TWO   4 bp    DNA\nDEFINITION  Second.\nORIGIN\n        1 ttgg\n//\n"));
        QCOMPARE(genBank.size(), 2);
        QCOMPARE(genBank[0].sequence, QStringLiteral("ACGT"));
        QCOMPARE(genBank[1].description, QStringLiteral("Second."));

        const auto embl = SequenceFormats::parseEmbl(windowsText(
            "ID   ONE; SV 1\nDE   First.\nSQ   Sequence 4 BP;\n     acgt   4\n//\n"));
        QCOMPARE(embl.size(), 1);
        QCOMPARE(embl[0].description, QStringLiteral("First."));
        QCOMPARE(embl[0].sequence, QStringLiteral("ACGT"));
    }

    void testGzipRoundTrip()
    {
        const QByteArray original = ">seq1\nACGTACGTACGT\n";
        QByteArray compressed = gzipCompress(original);

        QVERIFY(SequenceFormats::isGzipData(compressed));

        bool ok = false;
        QByteArray decompressed = SequenceFormats::gunzip(compressed, &ok);
        QVERIFY(ok);
        QCOMPARE(decompressed, original);
    }

    void testTranscribeComplementReverseComplement()
    {
        QCOMPARE(SequenceOps::transcribe(QStringLiteral("ATGC")), QStringLiteral("AUGC"));
        QCOMPARE(SequenceOps::complement(QStringLiteral("ATGC")), QStringLiteral("TACG"));
        QCOMPARE(SequenceOps::reverseComplement(QStringLiteral("ATGC")), QStringLiteral("GCAT"));
    }

    void testTranslate()
    {
        QCOMPARE(SequenceOps::translate(QStringLiteral("ATGGCCTAA")), QStringLiteral("MA*"));
    }

    void testFindOrfs()
    {
        auto orfs = SequenceOps::findOrfs(QStringLiteral("ATGAAATAA"));

        bool foundExpected = false;
        for (const OrfCandidate &orf : orfs) {
            if (orf.strand == QLatin1String("+") && orf.frame == 1
                && orf.start == 1 && orf.end == 9
                && orf.proteinSequence == QStringLiteral("MK")) {
                foundExpected = true;
            }
        }
        QVERIFY(foundExpected);
    }

    void testGlobalAlignment()
    {
        AlignmentResult result = SequenceAlignment::globalAlign(
            QStringLiteral("AC"), QStringLiteral("AG"));

        QCOMPARE(result.alignedA, QStringLiteral("AC"));
        QCOMPARE(result.alignedB, QStringLiteral("AG"));
        QCOMPARE(result.score, 0);
        QVERIFY(qAbs(result.identity - 0.5) < 1e-9);
    }

    void testLocalAlignment()
    {
        AlignmentResult result = SequenceAlignment::localAlign(
            QStringLiteral("TGATCG"), QStringLiteral("GATC"));

        QCOMPARE(result.alignedA, QStringLiteral("GATC"));
        QCOMPARE(result.alignedB, QStringLiteral("GATC"));
        QCOMPARE(result.score, 4);
        QVERIFY(qAbs(result.identity - 1.0) < 1e-9);
    }

    void testMotifSearchOverlapping()
    {
        auto positions = SequenceAlignment::findMotifPositions(QStringLiteral("AAAA"), QStringLiteral("AA"));
        QCOMPARE(positions, (QVector<qint64>{1, 2, 3}));
    }

    void testColumnConservation()
    {
        QVector<QString> aligned = {
            QStringLiteral("ACGT"),
            QStringLiteral("ACGA"),
            QStringLiteral("ACGT"),
        };

        auto conservation = SequenceAlignment::columnConservation(aligned);
        QCOMPARE(conservation.size(), 4);
        QVERIFY(qAbs(conservation[0] - 1.0) < 1e-9);
        QVERIFY(qAbs(conservation[1] - 1.0) < 1e-9);
        QVERIFY(qAbs(conservation[2] - 1.0) < 1e-9);
        QVERIFY(qAbs(conservation[3] - (2.0 / 3.0)) < 1e-9);
    }
};

QTEST_GUILESS_MAIN(SequenceEngineTest)
#include "tst_SequenceEngine.moc"

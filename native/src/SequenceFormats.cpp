#include "SequenceFormats.h"

#include <QRegularExpression>
#include <QStringList>

#include <cstring>

#include <zlib.h>

namespace SequenceFormats
{

bool isGzipData(const QByteArray &data)
{
    return data.size() >= 2
        && static_cast<unsigned char>(data[0]) == 0x1f
        && static_cast<unsigned char>(data[1]) == 0x8b;
}

QByteArray gunzip(const QByteArray &data, bool *ok)
{
    if (ok)
        *ok = false;

    if (data.isEmpty())
        return {};

    z_stream stream;
    std::memset(&stream, 0, sizeof(stream));
    stream.next_in = reinterpret_cast<Bytef *>(const_cast<char *>(data.constData()));
    stream.avail_in = static_cast<uInt>(data.size());

    // windowBits = 15 + 16 tells zlib to expect/produce a gzip header and trailer.
    if (inflateInit2(&stream, 15 + 16) != Z_OK)
        return {};

    QByteArray output;
    char buffer[16384];
    int result = Z_OK;
    do {
        stream.next_out = reinterpret_cast<Bytef *>(buffer);
        stream.avail_out = sizeof(buffer);
        result = inflate(&stream, Z_NO_FLUSH);
        if (result != Z_OK && result != Z_STREAM_END) {
            inflateEnd(&stream);
            return {};
        }
        output.append(buffer, static_cast<int>(sizeof(buffer) - stream.avail_out));
    } while (result != Z_STREAM_END);

    inflateEnd(&stream);
    if (ok)
        *ok = true;
    return output;
}

static QString stripWhitespace(const QString &s)
{
    QString result = s;
    result.remove(QRegularExpression(QStringLiteral("\\s")));
    return result;
}

QVector<SequenceRecord> parseFasta(const QString &text)
{
    QVector<SequenceRecord> records;
    const QStringList lines = text.split(QLatin1Char('\n'));

    SequenceRecord current;
    bool inRecord = false;

    auto flush = [&]() {
        if (inRecord) {
            current.sequence = current.sequence.toUpper();
            records.append(current);
        }
    };

    for (QString line : lines) {
        line = line.trimmed();
        if (line.isEmpty())
            continue;

        if (line.startsWith(QLatin1Char('>'))) {
            flush();
            current = SequenceRecord();
            inRecord = true;

            QString header = line.mid(1);
            int spacePos = header.indexOf(QLatin1Char(' '));
            if (spacePos >= 0) {
                current.id = header.left(spacePos);
                current.description = header.mid(spacePos + 1).trimmed();
            } else {
                current.id = header;
            }
        } else if (inRecord) {
            current.sequence += stripWhitespace(line);
        }
    }
    flush();

    return records;
}

QVector<FastqRecord> parseFastq(const QString &text)
{
    QVector<FastqRecord> records;
    QStringList lines = text.split(QLatin1Char('\n'));

    // Drop trailing empty lines so the 4-line grouping below is not thrown off.
    while (!lines.isEmpty() && lines.last().trimmed().isEmpty())
        lines.removeLast();

    for (int i = 0; i + 3 < lines.size(); i += 4) {
        QString header = lines[i].trimmed();
        QString seq = stripWhitespace(lines[i + 1]);
        QString plus = lines[i + 2].trimmed();
        QString quals = stripWhitespace(lines[i + 3]);

        if (!header.startsWith(QLatin1Char('@')) || !plus.startsWith(QLatin1Char('+')))
            continue;
        if (seq.length() != quals.length())
            continue;

        FastqRecord record;
        record.id = header.mid(1);
        record.sequence = seq.toUpper();
        record.qualities = quals;
        records.append(record);
    }

    return records;
}

QVector<SequenceRecord> parseGenBank(const QString &text)
{
    QVector<SequenceRecord> records;
    const QStringList blocks = text.split(QRegularExpression(QStringLiteral("^//\\s*$"),
                                                              QRegularExpression::MultilineOption));

    for (const QString &block : blocks) {
        if (block.trimmed().isEmpty())
            continue;

        SequenceRecord record;
        record.moleculeType = QStringLiteral("DNA");

        const QStringList lines = block.split(QLatin1Char('\n'));
        bool inOrigin = false;
        QStringList definitionLines;

        for (const QString &rawLine : lines) {
            if (rawLine.startsWith(QLatin1String("LOCUS"))) {
                QStringList parts = rawLine.split(QRegularExpression(QStringLiteral("\\s+")),
                                                   Qt::SkipEmptyParts);
                if (parts.size() > 1)
                    record.id = parts[1];
            } else if (rawLine.startsWith(QLatin1String("DEFINITION"))) {
                definitionLines << rawLine.mid(QStringLiteral("DEFINITION").length()).trimmed();
            } else if (!definitionLines.isEmpty() && rawLine.startsWith(QLatin1String("            "))) {
                definitionLines << rawLine.trimmed();
            } else if (rawLine.startsWith(QLatin1String("ORIGIN"))) {
                inOrigin = true;
            } else if (inOrigin) {
                QString seqPart = rawLine;
                seqPart.remove(QRegularExpression(QStringLiteral("[0-9]")));
                record.sequence += stripWhitespace(seqPart);
            }
        }

        record.description = definitionLines.join(QLatin1Char(' ')).trimmed();
        record.sequence = record.sequence.toUpper();

        if (!record.id.isEmpty() || !record.sequence.isEmpty())
            records.append(record);
    }

    return records;
}

QVector<SequenceRecord> parseEmbl(const QString &text)
{
    QVector<SequenceRecord> records;
    const QStringList blocks = text.split(QRegularExpression(QStringLiteral("^//\\s*$"),
                                                              QRegularExpression::MultilineOption));

    for (const QString &block : blocks) {
        if (block.trimmed().isEmpty())
            continue;

        SequenceRecord record;
        record.moleculeType = QStringLiteral("DNA");

        const QStringList lines = block.split(QLatin1Char('\n'));
        bool inSequence = false;
        QStringList descriptionLines;

        for (const QString &rawLine : lines) {
            if (rawLine.startsWith(QLatin1String("ID"))) {
                QStringList parts = rawLine.mid(2).split(QLatin1Char(';'));
                if (!parts.isEmpty())
                    record.id = parts[0].trimmed();
            } else if (rawLine.startsWith(QLatin1String("DE"))) {
                descriptionLines << rawLine.mid(2).trimmed();
            } else if (rawLine.startsWith(QLatin1String("SQ"))) {
                inSequence = true;
            } else if (inSequence) {
                QString seqPart = rawLine;
                seqPart.remove(QRegularExpression(QStringLiteral("[0-9]")));
                record.sequence += stripWhitespace(seqPart);
            }
        }

        record.description = descriptionLines.join(QLatin1Char(' ')).trimmed();
        record.sequence = record.sequence.toUpper();

        if (!record.id.isEmpty() || !record.sequence.isEmpty())
            records.append(record);
    }

    return records;
}

} // namespace SequenceFormats

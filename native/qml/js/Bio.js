.pragma library

// Presentation helpers for sequence records. The C++ parsers return
// id, description, sequence and length; organism, accession and source are
// read from the header or flat-file text here and left empty when unknown.

function groupDigits(n) {
    return String(Math.round(n)).replace(/\B(?=(\d{3})+(?!\d))/g, ",")
}

function plural(n, word, pluralWord) {
    return groupDigits(n) + " " + (n === 1 ? word : (pluralWord || word + "s"))
}

function lengthText(n, type) {
    if (!n)
        return ""
    return groupDigits(n) + (type === "Protein" ? " aa" : type === "RNA" ? " nt" : " bp")
}

function sizeText(bytes) {
    return bytes < 1000000 ? Math.max(1, Math.round(bytes / 1000)) + " KB" : (bytes / 1000000).toFixed(1) + " MB"
}

// ------------------------------------------------------------
// Format and molecule type
// ------------------------------------------------------------

function detectFormat(text) {
    var head = text.substring(0, 400).replace(/^\s+/, "")
    if (head.charAt(0) === ">")
        return "FASTA"
    if (head.charAt(0) === "@")
        return "FASTQ"
    if (/^LOCUS\s/.test(head))
        return "GenBank"
    if (/^ID\s{3}/.test(head))
        return "EMBL"
    if (/^[A-Za-z*\-\s\d]+$/.test(head) && !/[a-z]{2,}\s+[a-z]{2,}\s+[a-z]{2,}/.test(head.substring(0, 60).replace(/[acgtun]{10}/g, "")))
        return "Plain sequence"
    return ""
}

// Returns "DNA", "RNA" or "Protein" from the letters alone.
function inferType(sequence) {
    var s = sequence.substring(0, 4000).toUpperCase().replace(/[^A-Z*]/g, "")
    if (!s.length)
        return ""
    if (/^[ACGTUNRYKMSWBDHV]+$/.test(s)) {
        // IUPAC ambiguity codes are mostly valid residues too, so plain bases
        // have to dominate before this counts as a nucleotide sequence.
        var plain = s.replace(/[^ACGTUN]/g, "").length
        if (plain / s.length > 0.85)
            return s.indexOf("U") >= 0 && s.indexOf("T") < 0 ? "RNA" : "DNA"
    }
    return "Protein"
}

// ------------------------------------------------------------
// Headers
// ------------------------------------------------------------

// Definition lines usually open with the scientific name, but GenBank entries
// may use a common one ("Human insulin gene"), which is not an organism name.
function _binomial(text) {
    var m = /^(?:PREDICTED:\s+|TPA(?:_[a-z]+)?:\s+|UNVERIFIED:\s+)?([A-Z][a-z]+) ([a-z]{3,})(?: (?:subsp\.|var\.|str\.) \S+)?(?=[\s,.;]|$)/.exec(text)
    if (!m || /^(Human|Mouse|Rat|Bovine|Chicken|Rabbit|Pig|Sheep|Goat|Dog|Cat|Horse|Yeast|Maize|Rice|Wheat|Barley|Potato|Tomato|Synthetic|Cloning|Expression|Uncultured|Sequence|Complete|Partial|Chimpanzee|Monkey|Hamster|Frog|Zebrafish|Soybean|Influenza|Hepatitis|Unidentified)$/.test(m[1]))
        return ""
    return m[1] + " " + m[2]
}

function parseHeader(id, description) {
    var out = { accession: "", organism: "", source: "", title: "" }
    var word = id || ""
    var parts = word.split("|")
    var rest = description || ""
    if (rest.indexOf(word) === 0)
        rest = rest.substring(word.length).replace(/^\s+/, "")
    out.title = rest

    if (parts.length >= 2 && /^(sp|tr)$/.test(parts[0])) {
        out.accession = parts[1]
        out.source = parts[0] === "sp" ? "UniProtKB/Swiss-Prot" : "UniProtKB/TrEMBL"
    } else if (parts.length >= 2 && parts[0] === "ENA") {
        out.accession = parts[2] || parts[1]
        out.source = "ENA"
    } else {
        var candidate = word
        for (var i = 0; i < parts.length - 1; ++i) {
            if (/^(ref|gb|emb|dbj|pir|pdb)$/.test(parts[i])) {
                candidate = parts[i + 1]
                break
            }
        }
        if (/^[A-Z]{2}_\d{6,}(\.\d+)?$/.test(candidate)) {
            out.accession = candidate
            out.source = "NCBI RefSeq"
        } else if (/^([A-Z]\d{5}|[A-Z]{2}\d{6}|[A-Z]{2}\d{8}|[A-Z]{3}\d{5,7}|[A-Z]{4,6}\d{8,11})(\.\d+)?$/.test(candidate)) {
            out.accession = candidate
            out.source = "GenBank / ENA / DDBJ"
        }
    }

    var bracket = /\[([A-Z][^\[\]]+)\]\s*$/.exec(rest)
    var os = /\bOS=(.+?)\s+(?:OX|GN|PE|SV)=/.exec(rest)
    if (os) {
        out.organism = os[1]
        out.title = rest.substring(0, os.index).trim()
    } else if (bracket) {
        out.organism = bracket[1]
    } else if (out.accession) {
        out.organism = _binomial(rest)
    }
    return out
}

// ------------------------------------------------------------
// Flat files: one metadata object per record, in file order
// ------------------------------------------------------------

function _joined(text, pattern) {
    var m = pattern.exec(text)
    return m ? m[1].replace(/\s*\n\s*/g, " ").trim() : ""
}

function parseGenBankText(text) {
    return text.split(/^\/\/\s*$/m).filter(function (t) { return /^LOCUS/m.test(t) }).map(function (t) {
        var locus = /^LOCUS\s+(\S+)\s+(\d+)\s+(bp|aa|rc)\s*(\S*)/m.exec(t) || []
        var molecule = locus[4] || ""
        return {
            accession: (/^VERSION\s+(\S+)/m.exec(t) || /^ACCESSION\s+(\S+)/m.exec(t) || ["", ""])[1],
            title: _joined(t, /^DEFINITION\s+([^\n]*(?:\n {12}[^\n]*)*)/m).replace(/\.$/, ""),
            organism: (/^ {2}ORGANISM\s+([^\n]+)/m.exec(t) || ["", ""])[1].trim(),
            type: locus[3] === "aa" ? "Protein" : /RNA/i.test(molecule) ? "RNA" : molecule ? "DNA" : ""
        }
    })
}

function parseEmblText(text) {
    return text.split(/^\/\/\s*$/m).filter(function (t) { return /^ID {3}/m.test(t) }).map(function (t) {
        var id = (/^ID {3}([^\n]+)/m.exec(t) || ["", ""])[1].split(";").map(function (s) { return s.trim() })
        var version = (/SV (\d+)/.exec(id[1] || "") || [])[1]
        return {
            accession: id[0] ? id[0] + (version ? "." + version : "") : "",
            title: (t.match(/^DE {3}[^\n]*/gm) || []).map(function (l) { return l.substring(5).trim() }).join(" "),
            organism: (/^OS {3}([^\n(]+)/m.exec(t) || ["", ""])[1].trim(),
            type: /RNA/i.test(id[3] || "") ? "RNA" : id[3] ? "DNA" : ""
        }
    })
}

// ------------------------------------------------------------
// Records
// ------------------------------------------------------------

// Turns one parser record into the row shown in Sequence Explorer. `meta` is
// the matching flat-file metadata, when there is any.
function normalise(record, format, meta, origin) {
    var header = parseHeader(record.id, record.description)
    var declared = meta && meta.type ? meta.type : ""
    var source = header.source
    if (!source && meta && meta.accession)
        source = parseHeader(meta.accession, "").source
    return {
        name: record.id || (meta && meta.accession) || "Untitled",
        accession: (meta && meta.accession) || header.accession,
        title: (meta && meta.title) || header.title,
        organism: (meta && meta.organism) || header.organism,
        type: declared || inferType(record.sequence),
        typeInferred: !declared,
        length: record.length,
        source: source,
        format: format,
        origin: origin || "",
        sequence: record.sequence
    }
}

function toFasta(record) {
    var lines = [">" + record.name + (record.title ? " " + record.title : "")]
    for (var i = 0; i < record.sequence.length; i += 70)
        lines.push(record.sequence.substring(i, i + 70))
    return lines.join("\n") + "\n"
}

// Letters only: drops a FASTA header, position numbers and whitespace.
function cleanSequence(text) {
    return text.replace(/^\s*>[^\n]*\n?/, "").replace(/[\s\d]/g, "").toUpperCase()
}

// ------------------------------------------------------------
// Dates
// ------------------------------------------------------------

function relativeDate(iso) {
    var then = new Date(iso)
    if (isNaN(then.getTime()))
        return ""
    var now = new Date()
    var minutes = Math.round((now - then) / 60000)
    if (minutes < 1)
        return "Just now"
    if (minutes < 60)
        return minutes + " min ago"
    var startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate())
    if (then >= startOfToday)
        return "Today, " + Qt.formatTime(then, "hh:mm")
    if (then >= new Date(startOfToday.getTime() - 86400000))
        return "Yesterday, " + Qt.formatTime(then, "hh:mm")
    return Qt.formatDate(then, "d MMM yyyy")
}

function escapeHtml(text) {
    return String(text).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
}

// ------------------------------------------------------------
// Service errors: says what happened without the request URL Qt includes
// ------------------------------------------------------------

function networkMessage(error) {
    if (/not found$|\b404\b/i.test(error) && !/host/i.test(error))
        return "No record was found."
    if (/bad request/i.test(error))
        return "The service did not accept this search. Check the spelling and format."
    if (/too many requests/i.test(error))
        return "The service is limiting requests. Wait a few seconds and try again."
    if (/host .*not found|network (is )?unreachable|temporary failure|connection (refused|closed)/i.test(error))
        return "The service could not be reached. Check your connection."
    // Over HTTP/2 a refusal arrives without the words that explain it.
    if (/server replied:\s*$/i.test(error))
        return "The service did not accept this request. Check the spelling and format."
    return error.replace(/^Error transferring \S+ - server replied: ?/i, "The service reported an error: ")
}

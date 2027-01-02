.pragma library
.import "Bio.js" as Bio

// Describes the databases Database Explorer can query, and turns each
// service's answer into the rows it lists. Every row has accession, title,
// organism, length, unit, updated, url and details (label/value pairs); the
// rest depends on the database.

var databases = [
    { key: "nuccore", name: "NCBI Nucleotide", organism: true, curated: "RefSeq only", modes: [
        { kind: "keyword", text: "Keyword", hint: "Gene, product or topic, such as insulin mRNA" },
        { kind: "accession", text: "Accession", hint: "NM_000207.3" } ] },
    { key: "protein", name: "NCBI Protein", organism: true, curated: "RefSeq only", modes: [
        { kind: "keyword", text: "Keyword", hint: "Protein or topic, such as tumor antigen p53" },
        { kind: "accession", text: "Accession", hint: "NP_000198.1" } ] },
    { key: "gene", name: "NCBI Gene", organism: true, curated: "", modes: [
        { kind: "keyword", text: "Keyword", hint: "Gene, product or phenotype" },
        { kind: "symbol", text: "Symbol", hint: "TP53" },
        { kind: "id", text: "Gene ID", hint: "7157" } ] },
    { key: "biosample", name: "NCBI BioSample", organism: false, curated: "", modes: [
        { kind: "accession", text: "Accession", hint: "SAMN02981385" } ] },
    { key: "uniprot", name: "UniProtKB", organism: true, curated: "Reviewed only", modes: [
        { kind: "keyword", text: "Keyword", hint: "Protein, function or disease" },
        { kind: "symbol", text: "Gene name", hint: "INS" },
        { kind: "accession", text: "Accession", hint: "P01308" } ] },
    { key: "ena", name: "ENA", organism: true, curated: "", modes: [
        { kind: "keyword", text: "Description", hint: "Words in the record description" },
        { kind: "accession", text: "Accession", hint: "M10051 or ERR164407" } ] },
    { key: "ddbj", name: "DDBJ", organism: false, curated: "", modes: [
        { kind: "accession", text: "Accession", hint: "J00265" } ] }
]

function _quoted(text) { return "\"" + text.replace(/"/g, "") + "\"" }

// The search text sent to the service for one form.
function query(database, kind, term, organism, curated) {
    var text = term
    switch (database) {
    case "nuccore":
    case "protein":
    case "gene":
        if (kind === "symbol")
            text = term + "[sym]"
        else if (kind === "id")
            text = term.replace(/\D/g, "") + "[uid]"
        else if (organism || curated)
            text = "(" + term + ")"
        if (kind === "id")
            return text
        return text + (organism ? " AND " + _quoted(organism) + "[Organism]" : "") + (curated ? " AND refseq[filter]" : "")
    case "uniprot":
        text = kind === "symbol" ? "(gene:" + term + ")" : "(" + term + ")"
        return text + (organism ? " AND (organism_name:" + _quoted(organism) + ")" : "") + (curated ? " AND (reviewed:true)" : "")
    case "ena":
        if (!organism)
            return term
        if (!/[=(]/.test(term))
            text = "description=\"*" + term.replace(/"/g, "") + "*\""
        return text + " AND tax_name(" + _quoted(organism) + ")"
    }
    return term
}

function _day(text) {
    return String(text || "").substring(0, 10).replace(/\//g, "-")
}

function _records(result) {
    return (result.uids || []).map(function (uid) { return result[uid] }).filter(function (r) { return r && !r.error })
}

// NCBI names the ends a partial record has or lacks.
function _completeness(code, type) {
    var start = type === "Protein" ? "N-terminus" : "5′ end", end = type === "Protein" ? "C-terminus" : "3′ end"
    return { "complete": "Complete", "partial": "Partial", "no-left": "No " + start, "no-right": "No " + end,
             "no-ends": "Both ends missing", "has-left": "Includes " + start, "has-right": "Includes " + end }[code] || code
}

function _sequenceType(r) {
    return r.moltype === "aa" ? "Protein" : /rna/i.test(r.biomol || r.moltype || "") ? "RNA" : "DNA"
}

function fromSequenceSummary(result, database) {
    return _records(result).map(function (r) {
        var type = database === "protein" ? "Protein" : _sequenceType(r)
        return {
            accession: r.accessionversion || r.caption,
            title: r.title,
            organism: r.organism,
            length: r.slen,
            unit: type === "Protein" ? "Protein" : "DNA",
            updated: _day(r.updatedate),
            url: "https://www.ncbi.nlm.nih.gov/" + database + "/" + (r.accessionversion || r.uid),
            details: [
                { label: "Molecule", value: { mRNA: "mRNA", rRNA: "rRNA", tRNA: "tRNA", genomic: "Genomic DNA" }[r.biomol] || r.biomol || (type === "Protein" ? "" : r.moltype), optional: true },
                { label: "Topology", value: r.topology, optional: true },
                { label: "Completeness", value: _completeness(r.completeness, type), optional: true },
                { label: "Collection", value: r.sourcedb === "refseq" ? "RefSeq" : r.sourcedb === "insd" ? "GenBank / ENA / DDBJ" : r.sourcedb, optional: true },
                { label: "First public", value: _day(r.createdate), optional: true },
                { label: "Updated", value: _day(r.updatedate) },
                { label: "Taxonomy ID", value: r.taxid, optional: true }
            ]
        }
    })
}

function fromGeneSummary(result) {
    return _records(result).map(function (r) {
        var place = (r.genomicinfo || [])[0]
        var organism = (r.organism || {}).scientificname || ""
        var span = ""
        if (place)
            span = place.chraccver + ": " + Bio.groupDigits(Math.min(place.chrstart, place.chrstop) + 1)
                + "–" + Bio.groupDigits(Math.max(place.chrstart, place.chrstop) + 1)
                + (place.chrstart > place.chrstop ? " (complement)" : "")
        return {
            accession: String(r.uid),
            symbol: r.name,
            title: r.description || r.nomenclaturename,
            organism: organism,
            location: r.maplocation || (r.chromosome ? "Chr " + r.chromosome : ""),
            url: "https://www.ncbi.nlm.nih.gov/gene/" + r.uid,
            note: r.summary || "",
            noteTitle: "Summary",
            details: [
                { label: "Chromosome", value: r.chromosome, optional: true },
                { label: "Location", value: r.maplocation, optional: true },
                { label: "Coordinates", value: span, optional: true },
                { label: "Exons", value: place && place.exoncount ? place.exoncount : "", optional: true },
                { label: "Also known as", value: r.otheraliases, optional: true },
                { label: "OMIM", value: (r.mim || []).join(", "), optional: true }
            ]
        }
    })
}

// Plain-text BioSample record.
function fromBioSampleText(text) {
    var accession = (/^Accession:\s*(\S+)/m.exec(text) || [])[1]
    if (!accession)
        return []
    var attributes = []
    var pattern = /^\s+\/([^=\n]+)="([^"]*)"/gm
    var m
    while ((m = pattern.exec(text)) !== null) {
        if (!/^(missing|not applicable|not collected)$/i.test(m[2]))
            attributes.push({ label: m[1].charAt(0).toUpperCase() + m[1].substring(1), value: m[2] })
    }
    return [{
        accession: accession,
        title: (/^1:\s*([^\n]+)/m.exec(text) || ["", ""])[1].trim(),
        organism: (/^Organism:\s*([^\n]+)/m.exec(text) || ["", ""])[1].trim(),
        url: "https://www.ncbi.nlm.nih.gov/biosample/" + accession,
        details: [{ label: "Identifiers", value: (/^Identifiers:\s*([^\n]+)/m.exec(text) || ["", ""])[1], optional: true }].concat(attributes),
        text: text.trim() + "\n"
    }]
}

// UniProtKB entries, which carry their sequence.
function fromUniProt(entries) {
    return (entries || []).filter(function (e) { return e.primaryAccession }).map(function (e) {
        var names = e.proteinDescription || {}
        var name = ((names.recommendedName || (names.submissionNames || [])[0] || {}).fullName || {}).value || e.uniProtkbId
        var gene = (((e.genes || [])[0] || {}).geneName || {}).value || ""
        var reviewed = /Swiss-Prot/.test(e.entryType || "")
        var organism = (e.organism || {}).scientificName || ""
        var sequence = e.sequence || {}
        var audit = e.entryAudit || {}
        var functions = (e.comments || []).filter(function (c) { return c.commentType === "FUNCTION" && c.texts })
            .map(function (c) { return c.texts.map(function (t) { return t.value }).join(" ") }).join("\n\n")
        return {
            accession: e.primaryAccession,
            title: name,
            gene: gene,
            organism: organism,
            length: sequence.length,
            unit: "Protein",
            status: reviewed ? "Reviewed" : "Unreviewed",
            updated: audit.lastAnnotationUpdateDate || "",
            url: "https://www.uniprot.org/uniprotkb/" + e.primaryAccession,
            note: functions.replace(/ \(PubMed:[^)]*\)/g, ""),
            noteTitle: "Function",
            fasta: sequence.value ? _uniProtFasta(e, name, gene, reviewed, organism) : "",
            json: JSON.stringify(e, null, 2),
            details: [
                { label: "Entry name", value: e.uniProtkbId, mono: true },
                { label: "Gene", value: gene, optional: true },
                { label: "Status", value: reviewed ? "Reviewed (Swiss-Prot)" : "Unreviewed (TrEMBL)" },
                { label: "Mass", value: sequence.molWeight ? Bio.groupDigits(sequence.molWeight) + " Da" : "", optional: true },
                { label: "Evidence", value: (e.proteinExistence || "").replace(/^\d+:\s*/, ""), optional: true },
                { label: "Updated", value: audit.lastAnnotationUpdateDate, optional: true }
            ]
        }
    })
}

function _uniProtFasta(e, name, gene, reviewed, organism) {
    var level = (/^\d/.exec(e.proteinExistence || "") || [""])[0]
    var version = (e.entryAudit || {}).sequenceVersion
    return ">" + (reviewed ? "sp" : "tr") + "|" + e.primaryAccession + "|" + e.uniProtkbId + " " + name
        + (organism ? " OS=" + organism : "") + ((e.organism || {}).taxonId ? " OX=" + e.organism.taxonId : "")
        + (gene ? " GN=" + gene : "") + (level ? " PE=" + level : "") + (version ? " SV=" + version : "")
        + "\n" + e.sequence.value.replace(/(.{60})(?=.)/g, "$1\n") + "\n"
}

function fromEna(result) {
    return (result.results || []).map(function (r) {
        var run = /^[ESD]RR\d+$/.test(r.accession)
        return {
            accession: r.accession,
            title: r.description,
            organism: r.scientific_name,
            length: parseInt(r.base_count) || 0,
            unit: "DNA",
            updated: r.last_updated,
            run: run,
            url: "https://www.ebi.ac.uk/ena/browser/view/" + r.accession,
            details: [
                { label: "Record type", value: run ? "Sequencing run" : "Sequence" },
                { label: "First public", value: r.first_public, optional: true },
                { label: "Updated", value: r.last_updated, optional: true }
            ]
        }
    })
}

// A DDBJ flat file is the record itself.
function fromDdbjFlatFile(text, accession) {
    return Bio.parseGenBankText(text).slice(0, 1).map(function (r) {
        var months = "JAN FEB MAR APR MAY JUN JUL AUG SEP OCT NOV DEC".split(" ")
        var locus = /^LOCUS\s+\S+\s+(\d+)\s+\S+\s+(.*?)\s+(\d{2}-[A-Z]{3}-\d{4})\s*$/m.exec(text) || []
        var day = (locus[3] || "").split("-")
        var updated = day.length === 3 ? day[2] + "-" + ("0" + (months.indexOf(day[1]) + 1)).slice(-2) + "-" + day[0] : ""
        return {
            accession: r.accession || accession,
            title: r.title,
            organism: r.organism,
            length: parseInt(locus[1]) || 0,
            unit: r.type,
            updated: updated,
            url: "https://getentry.ddbj.nig.ac.jp/getentry/na/" + accession,
            requested: accession,
            details: [
                { label: "Molecule", value: r.type },
                { label: "Updated", value: updated, optional: true },
                { label: "Keywords", value: (/^KEYWORDS\s+([^\n]+(?:\n {12}[^\n]+)*)/m.exec(text) || ["", ""])[1].replace(/\s*\n\s*/g, " ").replace(/\.$/, ""), optional: true }
            ],
            text: text
        }
    })
}

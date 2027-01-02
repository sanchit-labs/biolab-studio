.pragma library

// Turns PubMed, Europe PMC and PMC responses into plain objects for the
// Literature and Paper Reader views.

var _named = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'", nbsp: " " }

function decodeEntities(text) {
    return text.replace(/&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z]+);/g, function (whole, name) {
        if (name.charAt(0) === "#") {
            var code = name.charAt(1) === "x" ? parseInt(name.substring(2), 16) : parseInt(name.substring(1), 10)
            return code > 0 && code <= 0x10ffff ? String.fromCodePoint(code) : whole
        }
        return _named[name] !== undefined ? _named[name] : whole
    })
}

function stripTags(text) {
    return decodeEntities(String(text || "")
        .replace(/<\/(h\d|p)>/gi, "\n")
        .replace(/<[^>]+>/g, ""))
        .replace(/[ \t]+/g, " ").replace(/\s*\n\s*/g, "\n").trim()
}

// ------------------------------------------------------------
// Result lists
// ------------------------------------------------------------

// The first `limit` names of a comma-separated author list.
function firstAuthors(authors, limit) {
    var names = (authors || "").split(", ")
    return names.length > limit ? names.slice(0, limit).join(", ") + " and " + (names.length - limit) + " more" : authors || ""
}

function _reference(volume, issue, pages) {
    return (volume || "") + (issue ? "(" + issue + ")" : "") + (pages ? ":" + pages : "")
}

function fromPubMedSummary(result) {
    return (result.uids || []).map(function (uid) { return result[uid] }).filter(function (r) {
        return r && !r.error
    }).map(function (r) {
        var ids = {}
        ;(r.articleids || []).forEach(function (a) { ids[a.idtype] = a.value })
        return {
            title: stripTags(r.title).replace(/\.$/, ""),
            authors: (r.authors || []).map(function (a) { return a.name }).join(", "),
            journal: r.fulljournalname || r.source || "",
            date: r.pubdate || "",
            year: parseInt((/\d{4}/.exec(r.pubdate || "") || [])[0]) || 0,
            reference: _reference(r.volume, r.issue, r.pages),
            kind: (r.pubtype || []).filter(function (t) { return t !== "Journal Article" && !/^Research Support/.test(t) }).join(", "),
            pmid: String(r.uid || ""),
            doi: ids.doi || "",
            pmcid: (/PMC\d+/.exec(ids.pmc || ids.pmcid || "") || [""])[0],
            abstractText: "",
            source: "PubMed"
        }
    })
}

function fromEuropePmc(result) {
    return ((result.resultList || {}).result || []).map(function (r) {
        var journal = r.journalInfo || {}
        return {
            title: stripTags(r.title).replace(/\.$/, ""),
            authors: (r.authorString || "").replace(/\.$/, ""),
            journal: (journal.journal || {}).title || (r.bookOrReportDetails || {}).publisher || "",
            date: r.firstPublicationDate || journal.dateOfPublication || r.pubYear || "",
            year: parseInt(r.pubYear) || 0,
            reference: _reference(journal.volume, journal.issue, r.pageInfo),
            kind: r.source === "PPR" ? "Preprint" : "",
            pmid: r.pmid || "",
            doi: r.doi || "",
            pmcid: r.pmcid || "",
            // Structured abstracts mark their headings with tags; write them
            // the way PubMed does, as "Methods: " at the start of a line.
            abstractText: stripTags((r.abstractText || "").replace(/<h\d>\s*(.*?)\s*:?\s*<\/h\d>/gi, "\n$1: ")).replace(/^(ABSTRACT[:.]?|Abstract[:.])\s+/, ""),
            source: "Europe PMC"
        }
    })
}

// PubMed returns abstracts as one plain-text document in which every record
// ends with its PMID line. Returns {pmid: abstract}.
function splitPubMedAbstracts(text) {
    var out = {}
    var notAbstract = /^(Author information:|Collaborators?:|Comment (in|on)|Update (in|of)|Erratum (in|for)|Copyright|©|DOI:|PMCID:|PMID:|Conflict of interest|Publisher:|Republished|Retract|Expression of concern|Summary for patients)/i
    var record = ""
    text.split(/\n{3,}/).forEach(function (part) {
        record += "\n\n" + part
        var m = /^PMID: (\d+)/m.exec(record)
        if (!m)
            return
        var blocks = record.split(/\n\s*\n/).map(function (b) {
            return b.replace(/^\n+|\n+$/g, "")
        }).filter(function (b) { return b.length && !/^\[Article in /.test(b) })
        record = ""

        // Citation, title and author list come first, then any affiliations.
        var first = 3
        for (var i = first; i < blocks.length; ++i)
            if (/^Author information:/.test(blocks[i]))
                first = i + 1
        var body = blocks.slice(first).filter(function (b) { return !notAbstract.test(b) })
        if (body.length) {
            out[m[1]] = body.map(function (b) {
                // Rejoin hard-wrapped lines, keeping structured headings apart.
                return b.split(/\n(?=[A-Z][A-Z ,\/&-]{3,}: )/).map(function (p) {
                    return p.replace(/\s*\n\s*/g, " ")
                }).join("\n")
            }).join("\n")
        }
    })
    return out
}

// ------------------------------------------------------------
// PMC full text (JATS XML)
// ------------------------------------------------------------

// A tokenizer, not a validating parser: enough for the well-formed documents
// PMC serves, since QML has no DOMParser.
function _parseXml(xml) {
    var root = { tag: "", attrs: {}, children: [] }
    var stack = [root]
    var token = /<!--[\s\S]*?-->|<!\[CDATA\[([\s\S]*?)\]\]>|<\?[\s\S]*?\?>|<!DOCTYPE[^>]*>|<\/([^\s>]+)\s*>|<([^\s\/>!?]+)((?:\s+[^\s=>\/]+\s*=\s*(?:"[^"]*"|'[^']*'))*)\s*(\/?)>|([^<]+)/g
    var m
    while ((m = token.exec(xml)) !== null) {
        var top = stack[stack.length - 1]
        if (m[1] !== undefined && m[1].length) {
            top.children.push(m[1])
        } else if (m[2]) {
            for (var i = stack.length - 1; i > 0; --i) {
                if (stack[i].tag === m[2]) {
                    stack.length = i
                    break
                }
            }
        } else if (m[3]) {
            var node = { tag: m[3], attrs: {}, children: [] }
            var attribute = /([^\s=]+)\s*=\s*(?:"([^"]*)"|'([^']*)')/g
            var a
            while ((a = attribute.exec(m[4] || "")) !== null)
                node.attrs[a[1]] = decodeEntities(a[2] !== undefined ? a[2] : a[3] || "")
            top.children.push(node)
            if (!m[5])
                stack.push(node)
        } else if (m[6]) {
            top.children.push(decodeEntities(m[6]))
        }
    }
    return root
}

function _find(node, tag) {
    if (!node)
        return null
    for (var i = 0; i < node.children.length; ++i) {
        var c = node.children[i]
        if (typeof c === "string")
            continue
        if (c.tag === tag)
            return c
        var deeper = _find(c, tag)
        if (deeper)
            return deeper
    }
    return null
}

function _all(node, tag, out) {
    out = out || []
    if (!node)
        return out
    node.children.forEach(function (c) {
        if (typeof c === "string")
            return
        if (c.tag === tag)
            out.push(c)
        else
            _all(c, tag, out)
    })
    return out
}

function _child(node, tag) {
    return node ? node.children.filter(function (c) { return c.tag === tag })[0] || null : null
}

function _text(node) {
    if (!node)
        return ""
    return node.children.map(function (c) { return typeof c === "string" ? c : c.tag === "tex-math" ? "" : _text(c) }).join("").replace(/\s+/g, " ").trim()
}

function _escape(text) {
    return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
}

// ------------------------------------------------------------
// Formulas: MathML written on one line, with fractions as a/(b c)
// ------------------------------------------------------------

var _accents = { "→": "\u20d7", "^": "\u0302", "ˆ": "\u0302", "~": "\u0303", "˜": "\u0303", "˙": "\u0307", ".": "\u0307" }

function _mathTag(node) {
    return typeof node === "string" ? "" : node.tag.replace(/^.*:/, "")
}

function _mathParts(node) {
    return node.children.filter(function (c) { return typeof c !== "string" })
}

// The node that matters inside wrappers holding a single part.
function _mathCore(node) {
    while (/^(mrow|mstyle|mpadded|math)$/.test(_mathTag(node))) {
        var parts = _mathParts(node).filter(function (c) { return _mathTag(c) !== "mspace" })
        if (parts.length !== 1)
            break
        node = parts[0]
    }
    return node
}

// Brackets a part that would read differently once it stands on one line.
function _mathGroup(node, wholeProducts) {
    var core = _mathCore(node)
    var html = _math(core).trim()
    var tag = _mathTag(core)
    if (/^(mfrac|munderover)$/.test(tag))
        return "(" + html + ")"
    if (!/^(mrow|mstyle|mpadded|math)$/.test(tag))
        return html
    var plain = html.replace(/<su([bp])>.*?<\/su\1>|<[^>]*>/g, "")
    var depth = 0, outside = "", closesEarly = false
    for (var i = 0; i < plain.length; ++i) {
        var c = plain.charAt(i)
        if (/[(\[{]/.test(c))
            ++depth
        else if (/[)\]}]/.test(c))
            closesEarly = --depth === 0 && i < plain.length - 1 || closesEarly
        else if (depth === 0)
            outside += c
    }
    if (/^[(\[{]/.test(plain) && !closesEarly && !outside.length)
        return html
    if (/^[\d.,]+$/.test(plain) || (!wholeProducts && !/[\/=<>&≤≥≈≠+−±∑∏∫,;:]/.test(outside)))
        return html
    return "(" + html + ")"
}

// Whether the part at this place multiplies the one before it.
function _mathFactor(nodes, at) {
    var spaced = false
    while (_mathTag(nodes[at] || "") === "mspace") {
        spaced = true
        ++at
    }
    if (at >= nodes.length)
        return false
    var tag = _mathTag(nodes[at]), text = _text(nodes[at])
    if (tag === "mo")
        return /^([(\[{∑∏∫]|[A-Za-z]{2,})$/.test(text)
    return text.length > 0 && !/^[.,;:)\]}]/.test(text) && !(spaced && tag === "mtext")
        && !/^[)\]}=+−,.;]/.test(_math(nodes[at]).replace(/<[^>]*>/g, "").trim())
}

function _mathRow(nodes) {
    var out = ""
    nodes.forEach(function (c, i) {
        var tag = _mathTag(c)
        var piece = _math(c)
        // A fraction that multiplies what follows it, or that a function
        // applies to: (1/2) x and log (a/b).
        if (_mathTag(_mathCore(c)) === "mfrac") {
            if (_mathFactor(nodes, i + 1))
                piece = "(" + piece + ") "
            else if (i > 0 && /^(log|ln|exp|lg|sin|cos|tan|max|min|lim)$/.test(_text(nodes[i - 1])))
                piece = " (" + piece + ")"
        }
        if (tag === "mo") {
            var unary = /(^|[(\[{=,;:+−±×≤≥\/]|&[lg]t;)\s*$/.test(out.replace(/<[^>]*>/g, ""))
            if (/^([=≠≈≡≤≥≪≫≳≲∼→←↔∈×·±+−]|&lt;|&gt;)$/.test(piece) && !(unary && /^[+−±∼]$/.test(piece)))
                piece = " " + piece + " "
            else if (/^[,;]$/.test(piece))
                piece += " "
        }
        var word = /^(mi|mo|mtext)$/.test(tag) && /^(<[^>]*>)*[A-Za-z]{2,}/.test(piece)
        if (word && /([A-Za-z0-9]|<\/\w+>)$/.test(out))
            out += " "
        else if (/^(mi|mo|mtext)$/.test(_mathTag(nodes[i - 1] || "")) && /[A-Za-z]{2,}$/.test(out) && /^(<[^>]*>)*[A-Za-z0-9\u0370-\u03ff]/.test(piece))
            out += " "
        out += piece
    })
    return out.replace(/ {2,}/g, " ")
}

function _math(node) {
    if (typeof node === "string")
        return _escape(node.replace(/\s+/g, " "))
    var parts = _mathParts(node)
    // Rich text has one level of raised and lowered letters, so a script inside
    // a script is written x_i.
    function script(i) {
        return parts[i] ? _math(parts[i]).replace(/ /g, "").replace(/<sub>/g, "_").replace(/<sup>/g, "^").replace(/<\/su[bp]>/g, "\u2009")
            .replace(/\u2009(?=(<[^>]*>)*([_^)\]},;=≠|]|$))/g, "") : ""
    }
    function raised(i) { return /^[′″‴]?$/.test(script(i)) ? script(i) : "<sup>" + script(i) + "</sup>" }
    function lowered(i) { return script(i).length ? "<sub>" + script(i) + "</sub>" : "" }

    switch (_mathTag(node)) {
    case "mi":
    case "mn":
    case "mtext": {
        var text = _escape(node.children.join("").replace(/\s+/g, " "))
        var variant = node.attrs.mathvariant || (_mathTag(node) === "mi" && /^[A-Za-z\u0370-\u03ff∂ℓ]$/.test(text) ? "italic" : "")
        if (/italic/.test(variant) && !/^[.,;]$/.test(text))
            text = "<i>" + text + "</i>"
        return /bold/.test(variant) ? "<b>" + text + "</b>" : text
    }
    case "mo":
        return _escape(node.children.join("").trim().replace(/^-$/, "−").replace(/[\u2061-\u2064]/g, ""))
    case "mspace":
        return parseFloat(node.attrs.width) > 0 ? " " : ""
    case "mfrac":
        return _mathGroup(parts[0], false) + "/" + _mathGroup(parts[1], true)
    case "msub":
    case "munder":
        return _mathGroup(parts[0], true) + lowered(1)
    case "msup":
        return _mathGroup(parts[0], true) + raised(1)
    case "msubsup":
    case "munderover":
        return _mathGroup(parts[0], true) + lowered(1) + raised(2)
    case "mover": {
        var base = _math(parts[0]), mark = _text(parts[1])
        if (/^[¯‾_―—]$/.test(mark))
            return "<span style=\"text-decoration:overline\">" + base + "</span>"
        if (_accents[mark])
            return base.replace(/^((?:<[^>]*>)*)(&\w+;|[\ud800-\udbff][\udc00-\udfff]|[^<&])/, function (all, tags, letter) { return tags + letter + _accents[mark] })
        return _mathGroup(parts[0], true) + raised(1)
    }
    case "msqrt": {
        var inside = parts.length === 1 ? _mathGroup(parts[0], true) : "(" + _mathRow(parts) + ")"
        return "√" + inside
    }
    case "mroot":
        return raised(1) + "√" + _mathGroup(parts[0], true)
    case "mfenced": {
        var separators = node.attrs.separators === undefined ? "," : node.attrs.separators.replace(/\s/g, "")
        return _escape(node.attrs.open === undefined ? "(" : node.attrs.open) + parts.map(function (c, i) {
            var separator = separators.charAt(Math.min(i, separators.length - 1))
            return _math(c).trim() + (i < parts.length - 1 && separator ? _escape(separator) + " " : "")
        }).join("") + _escape(node.attrs.close === undefined ? ")" : node.attrs.close)
    }
    case "mtable":
        return parts.map(_math).filter(Boolean).join("<br>")
    case "mtr":
    case "mlabeledtr":
        return parts.map(function (c) { return _math(c).trim() }).filter(Boolean).join(" ")
    case "semantics":
        return parts.length ? _math(parts[0]) : ""
    case "mphantom":
    case "annotation":
    case "annotation-xml":
        return ""
    }
    return _mathRow(parts)
}

// A formula element offers MathML, TeX or a picture, often side by side.
function _formula(node) {
    var math = _find(node, "mml:math") || _find(node, "math")
    var html = math ? _math(math).trim() : ""
    if (!html.length)
        html = _html({ children: node.children.filter(function (c) { return c.tag !== "label" }) }).trim()
    if (!html.length) {
        var tex = (_all(node, "tex-math")[0] || { children: [] }).children.join("")
        var body = /\\begin\{document\}([\s\S]*?)\\end\{document\}/.exec(tex)
        html = _escape((body ? body[1] : tex).replace(/\$\$?/g, "").replace(/\s+/g, " ").trim())
    }
    return html
}

// Keeps emphasis, superscript and subscript; any other inline markup
// contributes its text only.
// `raised` is true inside a superscript. Some journals leave their citation
// numbers bare and raise them by style sheet, which would otherwise read as
// part of the word before them, so those are raised here.
function _html(node, raised) {
    var wrap = { italic: "i", bold: "b", sup: "sup", sub: "sub" }
    var out = ""
    var afterCitation = false
    node.children.forEach(function (c, i) {
        // Line breaks and paragraphs only reach here inside a table cell.
        if (c.tag === "break" || (out.trim().length && /^(p|list|list-item)$/.test(c.tag || "")))
            out += "<br>"
        if (typeof c === "string") {
            var joins = afterCitation && /^[,–-]$/.test(c) && (node.children[i + 1] || {}).tag === "xref"
            out += joins ? "<sup>" + c + "</sup>" : _escape(c.replace(/\s+/g, " "))
            afterCitation = joins
            return
        }
        if (/^(fig|table-wrap|graphic|inline-graphic|tex-math)$/.test(c.tag))
            return
        if (c.tag === "inline-formula" || /^(mml:)?math$/.test(c.tag)) {
            out += c.tag === "inline-formula" ? _formula(c) || "[formula]" : _math(c).trim()
            afterCitation = false
            return
        }
        var inner = _html(c, raised === true || c.tag === "sup")
        var citation = raised !== true && c.tag === "xref" && c.attrs["ref-type"] === "bibr" && /^\d{1,3}$/.test(inner)
            && (afterCitation || (/[^\s(\[–-]$/.test(out) && !/(\brefs?\.?|[\d>],)$/i.test(out)))
        var adjacent = afterCitation && (node.children[i - 1] || {}).tag === "xref"
        afterCitation = citation
        out += citation ? "<sup>" + (adjacent ? "," : "") + inner + "</sup>" : wrap[c.tag] ? "<" + wrap[c.tag] + ">" + inner + "</" + wrap[c.tag] + ">" : inner
    })
    return out
}

function _tableRows(node) {
    return _all(node, "tr").map(function (row) {
        return row.children.filter(function (c) { return c.tag === "td" || c.tag === "th" }).map(function (c) {
            return { html: _html(c).trim(), length: _text(c).length, head: c.tag === "th", span: parseInt(c.attrs.colspan) || 1, rowSpan: parseInt(c.attrs.rowspan) || 1 }
        })
    }).filter(function (r) { return r.length > 0 })
}

function _float(node, kind, out) {
    var caption = _child(node, "caption")
    var title = _child(caption, "title")
    out.push({
        kind: kind,
        label: _text(_child(node, "label")),
        title: title ? _html(title) : "",
        html: _all(caption, "p").map(function (p) { return _html(p) }).join(" ").trim(),
        rows: kind === "table" ? _tableRows(node) : []
    })
}

function _floatsIn(node, out) {
    node.children.forEach(function (c) {
        if (c.tag === "fig")
            _float(c, "figure", out)
        else if (c.tag === "table-wrap")
            _float(c, "table", out)
        else if (typeof c !== "string")
            _floatsIn(c, out)
    })
}

// A paragraph may hold lists, formulas and figures between its sentences.
// Each run of text becomes one block, made by `wrap`, in reading order.
function _flow(node, out, level, wrap, depth) {
    var run = { children: [] }
    function flush() {
        var html = _html(run).trim()
        if (html.length)
            out.push(wrap(html))
        run = { children: [] }
    }
    node.children.forEach(function (c) {
        if (!/^(p|list|disp-formula|fig|fig-group|table-wrap|disp-quote|boxed-text)$/.test(c.tag || "")) {
            run.children.push(c)
            return
        }
        flush()
        if (c.tag === "p")
            _flow(c, out, level, wrap, depth)
        else if (c.tag === "list")
            _list(c, out, level, (depth || 0) + 1)
        else
            _blocks({ children: [c] }, out, level)
    })
    flush()
    _floatsIn({ children: node.children.filter(function (c) {
        return typeof c !== "string" && !/^(p|list|disp-formula|fig|fig-group|table-wrap|disp-quote|boxed-text)$/.test(c.tag)
    }) }, out)
}

function _list(node, out, level, depth) {
    var ordered = node.attrs["list-type"] === "order"
    node.children.filter(function (c) { return c.tag === "list-item" }).forEach(function (item, i) {
        var mark = _text(_child(item, "label")) || (ordered ? (i + 1) + "." : "•")
        _flow({ children: item.children.filter(function (c) { return c.tag !== "label" }) }, out, level, function (html) {
            // Some publishers type the number into the text of a bulleted list.
            var typed = mark === "•" ? /^(\d{1,2}[.)])\s+/.exec(html) : null
            if (typed) {
                mark = typed[1]
                html = html.substring(typed[0].length)
            }
            var block = { kind: "li", html: html, mark: mark, depth: depth }
            mark = ""
            return block
        }, depth)
    })
}

function _blocks(node, out, level) {
    node.children.forEach(function (c) {
        if (typeof c === "string")
            return
        switch (c.tag) {
        case "title":
            var heading = _text(c).replace(/\s*:$/, "")
            if (heading.length)
                out.push({ kind: "h", level: Math.max(1, level), text: heading, html: _html(c).trim().replace(/\s*:$/, "") })
            break
        case "sec":
            _blocks(c, out, level + 1)
            break
        case "p":
            _flow(c, out, level, function (html) { return { kind: "p", html: html } })
            break
        case "fig":
            _float(c, "figure", out)
            break
        case "table-wrap":
            _float(c, "table", out)
            break
        case "fig-group":
            _floatsIn(c, out)
            break
        case "list":
            _list(c, out, level, 1)
            break
        case "disp-formula":
            var number = _text(_child(c, "label"))
            out.push({ kind: "formula", html: (_formula(c) || "[This formula is a picture in the original article]") + (number ? "&nbsp;&nbsp;&nbsp;" + _escape(number) : "") })
            break
        case "disp-quote":
        case "boxed-text":
            _blocks(c, out, level + 1)
            break
        }
    })
}

// The running text of a mixed citation. Publishers punctuate most of it
// themselves but often leave nothing between the parts of a name.
function _citationText(node) {
    if (typeof node === "string")
        return node
    if (node.tag === "pub-id")
        return ""
    if (node.tag === "etal")
        return "et al"
    if (/^(italic|bold|sup|sub|sc|ext-link)$/.test(node.tag))
        return _text(node)
    var out = ""
    node.children.forEach(function (c, i) {
        var piece = _citationText(c)
        var before = node.children[i - 1]
        if (before && piece.length && /\S$/.test(out)) {
            var person = /^(name|string-name|etal)$/
            if (typeof c !== "string" && typeof before !== "string")
                out += person.test(c.tag) && person.test(before.tag) ? ", " : /^\w/.test(piece) ? " " : ""
            else if (typeof c === "string" ? /^[A-Z][a-z]/.test(c) : c.tag === "year" && /[a-z]$/.test(out))
                out += " "
        }
        out += piece
    })
    return out
}

function _parseReference(ref) {
    var body = _find(ref, "element-citation") || _find(ref, "mixed-citation")
    var label = _text(_child(ref, "label")).replace(/\.$/, "")
    if (!body)
        return { label: label, text: _text(ref), doi: "", pmid: "" }
    var ids = {}
    _all(body, "pub-id").forEach(function (p) { ids[p.attrs["pub-id-type"]] = _text(p) })
    var text
    if (body.tag === "mixed-citation") {
        text = _citationText(body).replace(/\s+/g, " ").replace(/ ([.,;:])(?= |$)/g, "$1").trim()
    } else {
        // Authors only: editors come in a person-group of their own.
        var people = _all(body, "person-group").filter(function (g) { return g.attrs["person-group-type"] !== "editor" })[0] || body
        var names = people.children.filter(function (c) { return c.tag === "name" || c.tag === "collab" }).map(function (n) {
            return n.tag === "collab" ? _text(n) : (_text(_child(n, "surname")) + " " + _text(_child(n, "given-names"))).trim()
        })
        if (_find(people, "etal") || names.length > 6)
            names = names.slice(0, 6).concat("et al")
        var part = function (tag) { return _text(_find(body, tag)).replace(/\.$/, "") }
        var pages = part("fpage") + (part("lpage") && part("lpage") !== part("fpage") ? "–" + part("lpage") : "")
        var publisher = [part("publisher-name"), part("publisher-loc")].filter(Boolean).join(", ")
        var source = part("source")
        if (publisher)
            source += ". " + publisher
        if (part("year"))
            source += (publisher ? ", " : source ? " " : "") + part("year")
        if (part("volume"))
            source += ";" + part("volume")
        if (pages)
            source += ":" + pages
        text = [names.join(", ").replace(/\.$/, ""), part("article-title") || part("chapter-title"), source, part("comment")]
            .filter(Boolean).join(". ") || _text(body)
    }
    return { label: label, text: text, doi: ids.doi || "", pmid: ids.pmid || "" }
}

// Returns {title, authors, journal, date, year, doi, pmid, pmcid, blocks,
// sections, figureCount, referenceCount, bodyAvailable}, or null when the
// response holds no article. bodyAvailable is false when the publisher lets
// PMC share the abstract only.
function parseJats(xml) {
    var article = _find(_parseXml(xml), "article")
    if (!article)
        return null
    var front = _find(article, "front") || article
    var meta = _find(front, "article-meta") || front
    var ids = {}
    meta.children.forEach(function (c) {
        if (c.tag === "article-id")
            ids[c.attrs["pub-id-type"]] = _text(c)
    })

    var authors = _all(meta, "contrib").filter(function (c) {
        return !c.attrs["contrib-type"] || c.attrs["contrib-type"] === "author"
    }).map(function (c) {
        var name = _find(c, "name")
        return name ? (_text(_child(name, "given-names")) + " " + _text(_child(name, "surname"))).trim() : _text(_find(c, "collab"))
    }).filter(function (n) { return n.length > 0 })

    var dates = _all(meta, "pub-date")
    var date = dates.filter(function (d) {
        return /epub|electronic/.test(d.attrs["pub-type"] || d.attrs["publication-format"] || "")
    })[0] || dates[0] || null
    var months = ["", "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    var year = _text(_child(date, "year"))
    var month = _text(_child(date, "month"))

    var blocks = []
    meta.children.forEach(function (c) {
        if (c.tag !== "abstract" || (c.attrs["abstract-type"] && !/^(summary|structured)$/.test(c.attrs["abstract-type"])))
            return
        var title = _text(_child(c, "title"))
        if (!title.length)
            blocks.push({ kind: "h", level: 1, text: "Abstract" })
        _blocks(c, blocks, 1)
    })

    var body = _find(article, "body")
    if (body) {
        var start = blocks.length
        _blocks(body, blocks, 0)
        if (blocks.length > start && blocks[start].kind !== "h")
            blocks.splice(start, 0, { kind: "h", level: 1, text: "Main text" })
    }

    // Older deposits keep figures and tables in a group after the text.
    var floats = _find(article, "floats-group")
    if (floats) {
        blocks.push({ kind: "h", level: 1, text: "Figures and tables" })
        _floatsIn(floats, blocks)
    }

    var references = []
    _all(article, "ref-list").forEach(function (list) {
        _all(list, "ref").forEach(function (r) { references.push(_parseReference(r)) })
    })
    if (references.length) {
        blocks.push({ kind: "h", level: 1, text: "References" })
        references.forEach(function (r, i) {
            blocks.push({ kind: "ref", label: r.label || String(i + 1), text: r.text, doi: r.doi, pmid: r.pmid })
        })
    }

    var sections = []
    blocks.forEach(function (b, i) {
        if (b.kind === "h" && b.level <= 2)
            sections.push({ text: b.text, level: b.level, index: i })
    })
    return {
        title: [_text(_find(meta, "article-title")), _text(_find(meta, "subtitle"))].filter(function (t) { return !!t }).join(": "),
        authors: authors,
        journal: _text(_find(front, "journal-title")),
        date: [_text(_child(date, "day")).replace(/^0/, ""), months[parseInt(month)] || month, year].filter(function (t) { return t.length > 0 }).join(" "),
        year: parseInt(year) || 0,
        doi: ids.doi || "",
        pmid: ids.pmid || "",
        pmcid: ids.pmcid || (ids.pmc ? "PMC" + ids.pmc.replace(/^PMC/, "") : ""),
        blocks: blocks,
        sections: sections,
        figureCount: blocks.filter(function (b) { return b.kind === "figure" }).length,
        referenceCount: references.length,
        bodyAvailable: body !== null
    }
}

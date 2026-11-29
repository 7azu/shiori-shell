.pragma library

// Fuzzy matching shared by the app launcher and the pickers (music, wallpaper, task manager, trash,
// shortcuts, VPN countries, language library). Moved here from services/LauncherSearch.qml.
// Every text that CONTAINS the query still matches (score > 0), so a fuzzy search never finds less
// than a plain substring search; it only finds more ("gx" -> Galaxy, "vsc" -> Visual Studio Code).
// All inputs are expected in lower case.

// How well the text fits the query, 0 (not at all) to 100 (the same)
function score(query, text) {
    if (query === "")
        return 1;

    if (text === "")
        return 0;

    if (text === query)
        return 100;

    if (text.startsWith(query))
        return 90;

    const at = text.indexOf(query);
    if (at > 0)
        return /[\s\-_.:\/(]/.test(text.charAt(at - 1)) ? 80 : 60;

    // First letters of the words: "vsc" finds "Visual Studio Code"
    const words = text.split(/[\s\-_.]+/);
    let initials = "";
    for (const w of words) initials += w.charAt(0);
    if (query.length >= 2 && initials.startsWith(query))
        return 70;

    // The letters in this order with gaps: "fx" finds "Firefox". The first one has to start the text.
    if (query.length < 2 || text.charAt(0) !== query.charAt(0))
        return 0;

    let pos = 0;
    let gaps = 0;
    for (let i = 0; i < query.length; i++) {
        const next = text.indexOf(query.charAt(i), pos);
        if (next === -1)
            return 0;

        gaps += next - pos;
        pos = next + 1;
    }
    return Math.max(12, 45 - 3 * gaps);
}

// Several words have to fit all (each one anywhere in hay): for texts made of several parts
function scoreWords(query, hay) {
    let total = 0;
    for (const word of query.split(/\s+/)) {
        if (word === "")
            continue;

        const s = score(word, hay) || (hay.includes(" " + word) ? 75 : (hay.includes(word) ? 55 : 0));
        if (s === 0)
            return 0;

        total += s;
    }
    return total;
}

// Score of a query against several texts of one entry (name, title …): the best one counts
function best(query, texts) {
    let top = 0;
    for (const t of texts) top = Math.max(top, scoreWords(query, t || ""));
    return top;
}

// Filter + sort by score (best first); entries with the same score keep their order (sort is stable).
// textsOf(entry) returns the lower-case texts to match. Empty query: the list unchanged.
function rank(list, query, textsOf) {
    const q = query.trim().toLowerCase();
    if (q === "")
        return list;

    const scored = [];
    for (let i = 0; i < list.length; i++) {
        const s = best(q, textsOf(list[i]));
        if (s > 0)
            scored.push({ "e": list[i], "s": s });
    }
    scored.sort((a, b) => b.s - a.s);
    return scored.map((x) => x.e);
}

// Filter only (the order stays): for lists with their own sorting or grouping
function filter(list, query, textsOf) {
    const q = query.trim().toLowerCase();
    if (q === "")
        return list;

    return list.filter((e) => best(q, textsOf(e)) > 0);
}

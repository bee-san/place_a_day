.pragma library
.import "PlacesData.js" as PlacesData

function loadCatalog() {
    if (!Array.isArray(PlacesData.entries)) {
        throw new Error("Generated catalog module is invalid");
    }

    return PlacesData.entries;
}

function findEntryById(id) {
    if (!id) {
        return null;
    }

    var entries = loadCatalog();
    for (var i = 0; i < entries.length; ++i) {
        if (entries[i].id === id) {
            return entries[i];
        }
    }

    return null;
}

function regionsInCatalogOrder() {
    var entries = loadCatalog();
    var seen = {};
    var regions = [];

    for (var i = 0; i < entries.length; ++i) {
        var region = entries[i].region || "";
        if (!region || seen[region]) {
            continue;
        }

        seen[region] = true;
        regions.push(region);
    }

    return regions;
}

function entriesForRegion(region) {
    if (!region) {
        return [];
    }

    var entries = loadCatalog();
    var matches = [];

    for (var i = 0; i < entries.length; ++i) {
        if (entries[i].region === region) {
            matches.push(entries[i]);
        }
    }

    return matches;
}

function regionForPlaceId(id) {
    var entry = findEntryById(id);
    return entry ? (entry.region || "") : "";
}

function resolveEntriesForIds(ids) {
    var entries = [];
    if (!ids || typeof ids === "string" || typeof ids.length !== "number") {
        return entries;
    }

    var seen = {};
    for (var i = 0; i < ids.length; ++i) {
        var id = ids[i];
        if (!id || seen[id]) {
            continue;
        }

        var entry = findEntryById(id);
        if (!entry) {
            continue;
        }

        seen[id] = true;
        entries.push(entry);
    }

    return entries;
}

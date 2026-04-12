.pragma library

function _firstPage(response) {
    if (!response || !response.query || !Array.isArray(response.query.pages) || response.query.pages.length === 0) {
        throw new Error("Wikipedia response did not include any pages");
    }

    return response.query.pages[0];
}

function _stripHtml(value) {
    if (!value) {
        return "";
    }

    var withoutTags = value.replace(/<[^>]*>/g, " ");
    return withoutTags.replace(/\s+/g, " ").trim();
}

function _articleUrl(title) {
    return "https://en.wikipedia.org/wiki/" + encodeURIComponent(title.replace(/ /g, "_"));
}

function ensureCommonsFileTitle(title) {
    if (!title) {
        return "";
    }

    return title.indexOf("File:") === 0 ? title : "File:" + title;
}

function normalizeWikipediaPage(entry, response) {
    var page = _firstPage(response);
    var extract = (page.extract || "").trim();
    if (!extract) {
        throw new Error("Wikipedia extract was empty for " + entry.wikipediaTitle);
    }

    var commonsFileTitle = ensureCommonsFileTitle(entry.preferredImageTitle || page.pageimage || "");
    if (!commonsFileTitle) {
        throw new Error("Wikipedia page did not expose a usable lead image");
    }

    return {
        title: page.title || entry.wikipediaTitle,
        displayName: entry.displayName,
        region: entry.region,
        kind: entry.kind,
        extract: extract,
        articleUrl: _articleUrl(page.title || entry.wikipediaTitle),
        commonsFileTitle: commonsFileTitle
    };
}

function normalizeCommonsImage(response) {
    var page = _firstPage(response);
    if (!Array.isArray(page.imageinfo) || page.imageinfo.length === 0) {
        throw new Error("Commons response did not include image metadata");
    }

    var imageInfo = page.imageinfo[0];
    var metadata = imageInfo.extmetadata || {};
    var author = _stripHtml(metadata.Artist ? metadata.Artist.value : "");
    var licenseName = _stripHtml(metadata.LicenseShortName ? metadata.LicenseShortName.value : "");
    var licenseUrl = metadata.LicenseUrl ? metadata.LicenseUrl.value : "";
    var filePageUrl = imageInfo.descriptionurl || imageInfo.descriptionshorturl || imageInfo.url || "";
    var imageUrl = imageInfo.thumburl || imageInfo.url || "";
    var imageWidth = imageInfo.thumbwidth || imageInfo.width || 0;
    var imageHeight = imageInfo.thumbheight || imageInfo.height || 0;

    if (!imageUrl) {
        throw new Error("Commons response did not include an image URL");
    }

    return {
        imageUrl: imageUrl,
        imageWidth: imageWidth,
        imageHeight: imageHeight,
        creditHtmlOrText: author || "Wikimedia Commons contributor",
        licenseName: licenseName || "License unavailable",
        licenseUrl: licenseUrl,
        filePageUrl: filePageUrl
    };
}

function buildPayload(dateKey, entry, wikipediaResponse, commonsResponse) {
    var base = normalizeWikipediaPage(entry, wikipediaResponse);
    var image = normalizeCommonsImage(commonsResponse);

    return {
        dateKey: dateKey,
        title: base.title,
        displayName: base.displayName,
        region: base.region,
        kind: base.kind,
        extract: base.extract,
        articleUrl: base.articleUrl,
        imageUrl: image.imageUrl,
        imageWidth: image.imageWidth,
        imageHeight: image.imageHeight,
        commonsFileTitle: base.commonsFileTitle,
        creditHtmlOrText: image.creditHtmlOrText,
        licenseName: image.licenseName,
        licenseUrl: image.licenseUrl,
        filePageUrl: image.filePageUrl
    };
}

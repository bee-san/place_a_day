.pragma library

function _encodeParams(params) {
    var parts = [];
    var keys = Object.keys(params);
    for (var i = 0; i < keys.length; ++i) {
        var key = keys[i];
        if (params[key] === undefined || params[key] === null || params[key] === "") {
            continue;
        }
        parts.push(encodeURIComponent(key) + "=" + encodeURIComponent(params[key]));
    }
    return parts.join("&");
}

function _buildUrl(baseUrl, params) {
    return baseUrl + "?" + _encodeParams(params);
}

function wikipediaSummaryUrl(title, thumbWidth) {
    return _buildUrl("https://en.wikipedia.org/w/api.php", {
        action: "query",
        format: "json",
        formatversion: 2,
        origin: "*",
        redirects: 1,
        prop: "extracts|pageimages",
        exintro: 1,
        explaintext: 1,
        exsentences: 3,
        piprop: "name|thumbnail",
        pithumbsize: thumbWidth,
        titles: title
    });
}

function commonsImageUrl(fileTitle, thumbWidth) {
    return _buildUrl("https://commons.wikimedia.org/w/api.php", {
        action: "query",
        format: "json",
        formatversion: 2,
        origin: "*",
        redirects: 1,
        prop: "imageinfo",
        iiprop: "url|extmetadata",
        iiurlwidth: thumbWidth,
        extmetadatafilter: "Artist|LicenseShortName|LicenseUrl",
        titles: fileTitle
    });
}

function requestJson(url, success, failure) {
    var xhr = new XMLHttpRequest();
    xhr.open("GET", url);
    xhr.setRequestHeader("Accept", "application/json");
    xhr.setRequestHeader("Api-User-Agent", "Place a Day Plasma Widget/0.1 (https://skerritt.blog/my-moe-desktop-rice-2026/)");

    xhr.onreadystatechange = function() {
        if (xhr.readyState !== XMLHttpRequest.DONE) {
            return;
        }

        if (xhr.status >= 200 && xhr.status < 300) {
            try {
                success(JSON.parse(xhr.responseText));
            } catch (error) {
                failure(new Error("Invalid JSON response"));
            }
            return;
        }

        failure(new Error("HTTP " + xhr.status + " for " + url));
    };

    xhr.onerror = function() {
        failure(new Error("Network error while requesting " + url));
    };

    xhr.send();
}

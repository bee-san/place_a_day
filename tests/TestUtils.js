.pragma library

function loadJson(url) {
    var xhr = new XMLHttpRequest();
    xhr.open("GET", url, false);
    xhr.send();

    if (xhr.status !== 0 && (xhr.status < 200 || xhr.status >= 300)) {
        throw new Error("Unable to load fixture: HTTP " + xhr.status);
    }

    return JSON.parse(xhr.responseText);
}

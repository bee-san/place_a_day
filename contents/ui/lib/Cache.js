.pragma library

function parsePayload(payloadJson) {
    if (!payloadJson) {
        return null;
    }

    try {
        return JSON.parse(payloadJson);
    } catch (error) {
        return null;
    }
}

function serializePayload(payload) {
    return payload ? JSON.stringify(payload) : "";
}

function isFreshForDateKey(payload, dateKey) {
    return !!payload && payload.dateKey === dateKey;
}

function bestAvailablePayload(dateKey, primaryPayload, cachedPayload) {
    if (isFreshForDateKey(primaryPayload, dateKey)) {
        return primaryPayload;
    }

    if (isFreshForDateKey(cachedPayload, dateKey)) {
        return cachedPayload;
    }

    return null;
}

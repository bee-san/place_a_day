.pragma library

var LEAP_DAY_SLOT_INDEX = 59;
var SCHEDULE_UNIT_HOURS = 0;
var SCHEDULE_UNIT_DAYS = 1;

function isLeapYear(year) {
    if (year % 400 === 0) {
        return true;
    }

    if (year % 100 === 0) {
        return false;
    }

    return year % 4 === 0;
}

function startOfLocalDay(date) {
    return new Date(date.getFullYear(), date.getMonth(), date.getDate());
}

function dateKey(date) {
    var day = startOfLocalDay(date);
    var month = (day.getMonth() + 1).toString().padStart(2, "0");
    var dayOfMonth = day.getDate().toString().padStart(2, "0");
    return day.getFullYear().toString() + "-" + month + "-" + dayOfMonth;
}

function dayOfYear(date) {
    var start = new Date(date.getFullYear(), 0, 1);
    var today = startOfLocalDay(date);
    var diffMs = today.getTime() - start.getTime();
    return Math.floor(diffMs / 86400000) + 1;
}

function catalogIndexForDate(date) {
    var ordinal = dayOfYear(date);

    if (isLeapYear(date.getFullYear())) {
        return ordinal - 1;
    }

    if (ordinal <= LEAP_DAY_SLOT_INDEX) {
        return ordinal - 1;
    }

    return ordinal;
}

function entryForDate(catalog, date) {
    if (!catalog || !catalog.length) {
        return null;
    }

    var index = catalogIndexForDate(date);
    if (index < 0 || index >= catalog.length) {
        return null;
    }

    return catalog[index];
}

function millisecondsUntilNextMidnight(fromDate) {
    var current = fromDate || new Date();
    var nextMidnight = new Date(
        current.getFullYear(),
        current.getMonth(),
        current.getDate() + 1,
        0,
        0,
        1,
        0
    );
    return Math.max(1000, nextMidnight.getTime() - current.getTime());
}

function scheduleIntervalMilliseconds(value, unit) {
    var numericValue = Math.floor(Number(value));
    if (!isFinite(numericValue) || numericValue < 1) {
        numericValue = 1;
    }

    if (unit === SCHEDULE_UNIT_DAYS) {
        return numericValue * 86400000;
    }

    return numericValue * 3600000;
}

function _parseInstant(value, fallbackDate) {
    if (value instanceof Date) {
        return isNaN(value.getTime()) ? fallbackDate : value;
    }

    if (!value) {
        return fallbackDate;
    }

    var parsed = new Date(value);
    return isNaN(parsed.getTime()) ? fallbackDate : parsed;
}

function scheduledRotationIndex(startValue, intervalMilliseconds, entryCount, nowValue) {
    if (entryCount <= 0 || intervalMilliseconds <= 0) {
        return -1;
    }

    var now = _parseInstant(nowValue, new Date());
    var start = _parseInstant(startValue, now);
    var elapsed = now.getTime() - start.getTime();
    if (elapsed < 0) {
        return 0;
    }

    return Math.floor(elapsed / intervalMilliseconds) % entryCount;
}

function millisecondsUntilNextScheduledChange(startValue, intervalMilliseconds, nowValue) {
    if (intervalMilliseconds <= 0) {
        return 1000;
    }

    var now = _parseInstant(nowValue, new Date());
    var start = _parseInstant(startValue, now);
    var elapsed = now.getTime() - start.getTime();
    if (elapsed < 0) {
        return Math.max(1000, start.getTime() - now.getTime());
    }

    var completedIntervals = Math.floor(elapsed / intervalMilliseconds);
    var nextChange = start.getTime() + ((completedIntervals + 1) * intervalMilliseconds);
    return Math.max(1000, nextChange - now.getTime());
}

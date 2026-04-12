pragma ComponentBehavior: Bound

import QtQuick
import QtCore

import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import "lib/Api.js" as Api
import "lib/Cache.js" as Cache
import "lib/Catalog.js" as Catalog
import "lib/DateUtils.js" as DateUtils
import "lib/Normalize.js" as Normalize

PlasmoidItem {
    id: root

    readonly property string todayKey: DateUtils.dateKey(new Date())
    readonly property int imageWidthTarget: Math.max(1200, Math.round(width * Screen.devicePixelRatio))
    readonly property bool showingTodayPlace: Plasmoid.configuration.selectionMode === 0
    readonly property bool showingSpecificPlace: Plasmoid.configuration.selectionMode === 1
    readonly property bool showingScheduledPlace: Plasmoid.configuration.selectionMode === 2
    readonly property string selectedPlaceId: Plasmoid.configuration.selectedPlaceId || ""
    readonly property string specificPayloadKey: selectedPlaceId ? "specific:" + selectedPlaceId : ""
    readonly property var schedulePlaceIds: Plasmoid.configuration.schedulePlaceIds || []
    readonly property int scheduleIntervalValue: Math.max(1, Number(Plasmoid.configuration.scheduleIntervalValue) || 1)
    readonly property int scheduleIntervalUnit: Number(Plasmoid.configuration.scheduleIntervalUnit) === DateUtils.SCHEDULE_UNIT_HOURS
        ? DateUtils.SCHEDULE_UNIT_HOURS
        : DateUtils.SCHEDULE_UNIT_DAYS
    readonly property string scheduleStartIsoUtc: Plasmoid.configuration.scheduleStartIsoUtc || ""
    readonly property int scheduledIntervalMs: DateUtils.scheduleIntervalMilliseconds(scheduleIntervalValue, scheduleIntervalUnit)
    property var catalog: []
    property var payload: null
    property var todayPayload: null
    property string status: "loading"
    property string statusMessage: ""
    property bool stale: false
    property int todayRequestToken: 0
    property int specificRequestToken: 0
    property int scheduledRequestToken: 0
    property string todayStatusMessage: ""
    property bool todayStale: false

    implicitWidth: Kirigami.Units.gridUnit * 22
    implicitHeight: Kirigami.Units.gridUnit * 28

    Plasmoid.backgroundHints: PlasmaCore.Types.DefaultBackground
    Plasmoid.title: payload && payload.displayName ? payload.displayName : i18n("Place a Day")

    fullRepresentation: Item {
        anchors.fill: parent

        PlaceCard {
            anchors.fill: parent
            visible: root.status === "ready" && !!root.payload
            payload: root.payload || ({})
            stale: root.stale
            networkMessage: root.statusMessage
        }

        StatusCard {
            anchors.fill: parent
            visible: root.status !== "ready"
            title: root.status === "error"
                ? (root.showingTodayPlace
                    ? i18n("Unable to load today’s place")
                    : (root.showingScheduledPlace ? i18n("Unable to load scheduled place") : i18n("Unable to load place")))
                : (root.showingTodayPlace
                    ? i18n("Loading today’s place")
                    : (root.showingScheduledPlace ? i18n("Loading scheduled place") : i18n("Loading place")))
            message: root.statusMessage
            busy: root.status === "loading"
        }
    }

    Settings {
        id: storage
        category: "DailyPlace"
        property string cachedPayloadJson: ""
    }

    Timer {
        id: refreshTimer
        repeat: false
        interval: DateUtils.millisecondsUntilNextMidnight(new Date())
        onTriggered: root.handleAutomaticRefresh()
    }

    function loadCatalogOnce() {
        if (catalog.length > 0) {
            return;
        }

        catalog = Catalog.loadCatalog();
    }

    function applyTodayStateToView() {
        if (!todayPayload) {
            return;
        }

        payload = todayPayload;
        status = "ready";
        statusMessage = todayStatusMessage;
        stale = todayStale;
    }

    function scheduledEntries() {
        loadCatalogOnce();
        return Catalog.resolveEntriesForIds(schedulePlaceIds);
    }

    function scheduledPayloadKeyForEntry(entry) {
        return entry ? "scheduled:" + entry.id : "";
    }

    function currentScheduledEntry() {
        var entries = scheduledEntries();
        if (!entries.length) {
            return null;
        }

        var index = DateUtils.scheduledRotationIndex(scheduleStartIsoUtc, scheduledIntervalMs, entries.length, new Date());
        if (index < 0 || index >= entries.length) {
            return null;
        }

        return entries[index];
    }

    function currentScheduledPayloadKey() {
        return scheduledPayloadKeyForEntry(currentScheduledEntry());
    }

    function stopRefreshTimer() {
        refreshTimer.stop();
    }

    function scheduleNextRefresh() {
        refreshTimer.stop();

        if (showingSpecificPlace) {
            return;
        }

        if (showingScheduledPlace) {
            var entries;
            try {
                entries = scheduledEntries();
            } catch (error) {
                return;
            }

            if (!entries.length) {
                return;
            }

            refreshTimer.interval = DateUtils.millisecondsUntilNextScheduledChange(scheduleStartIsoUtc, scheduledIntervalMs, new Date());
            refreshTimer.start();
            return;
        }

        refreshTimer.interval = DateUtils.millisecondsUntilNextMidnight(new Date());
        refreshTimer.start();
    }

    function cachedPayload() {
        return Cache.parsePayload(storage.cachedPayloadJson);
    }

    function primeFromCache() {
        var cached = cachedPayload();
        if (Cache.isFreshForDateKey(cached, todayKey)) {
            todayPayload = cached;
            todayStatusMessage = i18n("Refreshing in the background…");
            todayStale = true;
            if (showingTodayPlace) {
                applyTodayStateToView();
            }
        }
    }

    function showErrorState(message) {
        payload = null;
        status = "error";
        statusMessage = message;
        stale = false;
    }

    function requestPayloadForEntry(entry, payloadKey, onSuccess, onFailure) {
        Api.requestJson(Api.wikipediaSummaryUrl(entry.wikipediaTitle, imageWidthTarget), function(wikipediaResponse) {
            var article;
            try {
                article = Normalize.normalizeWikipediaPage(entry, wikipediaResponse);
            } catch (error) {
                onFailure(error);
                return;
            }

            Api.requestJson(Api.commonsImageUrl(article.commonsFileTitle, imageWidthTarget), function(commonsResponse) {
                try {
                    onSuccess(Normalize.buildPayload(payloadKey, entry, wikipediaResponse, commonsResponse));
                } catch (error) {
                    onFailure(error);
                }
            }, function(error) {
                onFailure(error);
            });
        }, function(error) {
            onFailure(error);
        });
    }

    function refreshForCurrentDay() {
        var currentDate = new Date();
        var dateKey = DateUtils.dateKey(currentDate);
        var token = ++todayRequestToken;

        try {
            loadCatalogOnce();
        } catch (error) {
            showErrorState(error.message);
            return;
        }

        var entry = DateUtils.entryForDate(catalog, currentDate);
        if (!entry) {
            if (showingTodayPlace) {
                showErrorState(i18n("The place catalog is missing an entry for today."));
            }
            return;
        }

        if (showingTodayPlace && (!payload || payload.dateKey !== dateKey)) {
            status = "loading";
            statusMessage = i18n("Contacting Wikipedia and Wikimedia Commons…");
            stale = false;
        }

        requestPayloadForEntry(entry, dateKey, function(nextPayload) {
            if (token !== todayRequestToken) {
                return;
            }

            todayPayload = nextPayload;
            todayStatusMessage = "";
            todayStale = false;
            storage.cachedPayloadJson = Cache.serializePayload(nextPayload);

            if (showingTodayPlace) {
                applyTodayStateToView();
            }

            scheduleNextRefresh();
        }, function(error) {
            if (token !== todayRequestToken) {
                return;
            }
            root.handleRefreshFailure(dateKey, error.message);
        });
    }

    function handleRefreshFailure(dateKey, message) {
        var fallback = Cache.bestAvailablePayload(dateKey, todayPayload, cachedPayload());

        if (fallback) {
            todayPayload = fallback;
            todayStatusMessage = message;
            todayStale = true;
            if (showingTodayPlace) {
                applyTodayStateToView();
            }
        } else if (showingTodayPlace) {
            showErrorState(message);
        } else {
            todayStatusMessage = message;
            todayStale = true;
        }

        scheduleNextRefresh();
    }

    function refreshSpecificPlace() {
        if (!selectedPlaceId) {
            showErrorState(i18n("Choose a specific place in the widget settings."));
            return;
        }

        var entry;
        try {
            entry = Catalog.findEntryById(selectedPlaceId);
        } catch (error) {
            showErrorState(error.message);
            return;
        }

        if (!entry) {
            showErrorState(i18n("The configured place could not be found in the catalog."));
            return;
        }

        status = "loading";
        statusMessage = i18n("Loading %1…", entry.displayName || entry.wikipediaTitle);
        stale = false;
        var token = ++specificRequestToken;

        requestPayloadForEntry(entry, specificPayloadKey, function(nextPayload) {
            if (token !== specificRequestToken || !showingSpecificPlace || selectedPlaceId !== entry.id) {
                return;
            }

            payload = nextPayload;
            status = "ready";
            statusMessage = "";
            stale = false;
        }, function(error) {
            if (token !== specificRequestToken || !showingSpecificPlace || selectedPlaceId !== entry.id) {
                return;
            }

            if (payload && payload.dateKey === specificPayloadKey) {
                status = "ready";
                statusMessage = error.message;
                stale = true;
                return;
            }

            showErrorState(error.message);
        });
    }

    function refreshScheduledPlace() {
        var entry;
        var payloadKey;
        try {
            entry = currentScheduledEntry();
            payloadKey = scheduledPayloadKeyForEntry(entry);
        } catch (error) {
            showErrorState(error.message);
            stopRefreshTimer();
            return;
        }

        if (!entry || !payloadKey) {
            showErrorState(i18n("Add places in Schedule settings."));
            stopRefreshTimer();
            return;
        }

        if (payload && payload.dateKey === payloadKey) {
            status = "ready";
            statusMessage = "";
            stale = false;
            scheduleNextRefresh();
            return;
        }

        status = "loading";
        statusMessage = i18n("Loading %1…", entry.displayName || entry.wikipediaTitle);
        stale = false;
        var token = ++scheduledRequestToken;

        requestPayloadForEntry(entry, payloadKey, function(nextPayload) {
            if (token !== scheduledRequestToken || !showingScheduledPlace || currentScheduledPayloadKey() !== payloadKey) {
                return;
            }

            payload = nextPayload;
            status = "ready";
            statusMessage = "";
            stale = false;
            scheduleNextRefresh();
        }, function(error) {
            if (token !== scheduledRequestToken || !showingScheduledPlace || currentScheduledPayloadKey() !== payloadKey) {
                return;
            }

            if (payload && payload.dateKey === payloadKey) {
                status = "ready";
                statusMessage = error.message;
                stale = true;
                scheduleNextRefresh();
                return;
            }

            showErrorState(error.message);
            scheduleNextRefresh();
        });
    }

    function refreshForCurrentSelection() {
        stopRefreshTimer();

        if (showingScheduledPlace) {
            refreshScheduledPlace();
            return;
        }

        if (showingSpecificPlace) {
            refreshSpecificPlace();
            return;
        }

        if (todayPayload) {
            applyTodayStateToView();
        } else {
            status = "loading";
            statusMessage = i18n("Contacting Wikipedia and Wikimedia Commons…");
            stale = false;
        }

        refreshForCurrentDay();
    }

    function handleAutomaticRefresh() {
        if (showingScheduledPlace) {
            refreshScheduledPlace();
            return;
        }

        if (showingTodayPlace) {
            refreshForCurrentDay();
            return;
        }

        stopRefreshTimer();
    }

    Connections {
        target: Plasmoid.configuration

        function onSelectionModeChanged() {
            root.refreshForCurrentSelection();
        }

        function onSelectedPlaceIdChanged() {
            if (root.showingSpecificPlace) {
                root.refreshSpecificPlace();
            }
        }

        function onSchedulePlaceIdsChanged() {
            if (root.showingScheduledPlace) {
                root.refreshScheduledPlace();
            }
        }

        function onScheduleIntervalValueChanged() {
            if (root.showingScheduledPlace) {
                root.refreshScheduledPlace();
            }
        }

        function onScheduleIntervalUnitChanged() {
            if (root.showingScheduledPlace) {
                root.refreshScheduledPlace();
            }
        }

        function onScheduleStartIsoUtcChanged() {
            if (root.showingScheduledPlace) {
                root.refreshScheduledPlace();
            }
        }
    }

    Component.onCompleted: {
        primeFromCache();
        refreshForCurrentSelection();
    }
}

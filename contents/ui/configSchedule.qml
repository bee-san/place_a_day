import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kcmutils
import org.kde.kirigami as Kirigami

import "lib/Catalog.js" as Catalog

SimpleKCM {
    id: root

    property var cfg_schedulePlaceIds
    property alias cfg_scheduleIntervalValue: intervalSpin.value
    property alias cfg_scheduleIntervalUnit: intervalUnitCombo.currentIndex
    property string cfg_scheduleStartIsoUtc
    property string selectedRegion: ""
    property bool syncingSelection: false
    property bool syncingSchedule: false
    property bool initializing: true

    function scheduleIdsFromModel() {
        var ids = [];
        for (var i = 0; i < scheduledPlaceModel.count; ++i) {
            ids.push(scheduledPlaceModel.get(i).placeId);
        }
        return ids;
    }

    function scheduleIndexForPlaceId(placeId) {
        for (var i = 0; i < scheduledPlaceModel.count; ++i) {
            if (scheduledPlaceModel.get(i).placeId === placeId) {
                return i;
            }
        }

        return -1;
    }

    function indexForRegion(region) {
        for (var i = 0; i < regionModel.count; ++i) {
            if (regionModel.get(i).regionName === region) {
                return i;
            }
        }

        return -1;
    }

    function indexForPlaceId(placeId) {
        for (var i = 0; i < placeModel.count; ++i) {
            if (placeModel.get(i).placeId === placeId) {
                return i;
            }
        }

        return -1;
    }

    function currentPickerPlaceId() {
        if (placeCombo.currentIndex < 0 || placeCombo.currentIndex >= placeModel.count) {
            return "";
        }

        return placeModel.get(placeCombo.currentIndex).placeId;
    }

    function markScheduleDirty() {
        if (initializing || syncingSchedule) {
            return;
        }

        cfg_scheduleStartIsoUtc = new Date().toISOString();
    }

    function syncCfgSchedulePlaceIds(markDirty) {
        var ids = scheduleIdsFromModel();
        syncingSchedule = true;
        cfg_schedulePlaceIds = ids;
        syncingSchedule = false;

        if (markDirty) {
            markScheduleDirty();
        }
    }

    function setScheduledEntries(entries, markDirty) {
        scheduledPlaceModel.clear();

        for (var i = 0; i < entries.length; ++i) {
            var entry = entries[i];
            scheduledPlaceModel.append({
                placeId: entry.id,
                title: entry.displayName || entry.wikipediaTitle || "",
                subtitle: [entry.region, entry.kind].filter(function(part) {
                    return !!part;
                }).join(" · ")
            });
        }

        syncCfgSchedulePlaceIds(markDirty);
    }

    function loadStoredSchedule() {
        var entries = Catalog.resolveEntriesForIds(cfg_schedulePlaceIds);
        setScheduledEntries(entries, false);
    }

    function populateRegionModel() {
        var regions = Catalog.regionsInCatalogOrder();
        regionModel.clear();

        for (var i = 0; i < regions.length; ++i) {
            regionModel.append({
                regionName: regions[i]
            });
        }
    }

    function populatePlaceModel(region) {
        var entries = Catalog.entriesForRegion(region);
        placeModel.clear();

        for (var i = 0; i < entries.length; ++i) {
            var entry = entries[i];
            placeModel.append({
                placeId: entry.id,
                label: [entry.displayName, entry.kind].filter(function(part) {
                    return !!part;
                }).join(" · ")
            });
        }
    }

    function ensureSelectedRegion() {
        if (!regionModel.count) {
            selectedRegion = "";
            return;
        }

        if (!selectedRegion || indexForRegion(selectedRegion) < 0) {
            selectedRegion = regionModel.get(0).regionName;
        }
    }

    function ensureSelectedPlaceForRegion() {
        if (!placeModel.count) {
            placeCombo.currentIndex = -1;
            return;
        }

        var selectedPlaceId = currentPickerPlaceId();
        if (!selectedPlaceId || indexForPlaceId(selectedPlaceId) < 0) {
            placeCombo.currentIndex = 0;
        }
    }

    function syncRegionComboBox() {
        var nextIndex = indexForRegion(selectedRegion);
        regionCombo.currentIndex = nextIndex >= 0 ? nextIndex : 0;
    }

    function syncPlaceComboBox() {
        if (!placeModel.count) {
            placeCombo.currentIndex = -1;
            return;
        }

        if (placeCombo.currentIndex < 0 || placeCombo.currentIndex >= placeModel.count) {
            placeCombo.currentIndex = 0;
        }
    }

    function selectRegion(region) {
        if (!region || selectedRegion === region) {
            return;
        }

        syncingSelection = true;
        selectedRegion = region;
        populatePlaceModel(selectedRegion);
        ensureSelectedPlaceForRegion();
        syncRegionComboBox();
        syncPlaceComboBox();
        syncingSelection = false;
    }

    function addSelectedPlace() {
        var placeId = currentPickerPlaceId();
        if (!placeId || scheduleIndexForPlaceId(placeId) >= 0) {
            return;
        }

        var entry = Catalog.findEntryById(placeId);
        if (!entry) {
            return;
        }

        scheduledPlaceModel.append({
            placeId: entry.id,
            title: entry.displayName || entry.wikipediaTitle || "",
            subtitle: [entry.region, entry.kind].filter(function(part) {
                return !!part;
            }).join(" · ")
        });
        syncCfgSchedulePlaceIds(true);
    }

    function moveScheduledPlace(index, delta) {
        var targetIndex = index + delta;
        if (index < 0 || index >= scheduledPlaceModel.count || targetIndex < 0 || targetIndex >= scheduledPlaceModel.count) {
            return;
        }

        var entries = Catalog.resolveEntriesForIds(scheduleIdsFromModel());
        var movedEntry = entries.splice(index, 1)[0];
        entries.splice(targetIndex, 0, movedEntry);
        setScheduledEntries(entries, true);
    }

    function removeScheduledPlace(index) {
        if (index < 0 || index >= scheduledPlaceModel.count) {
            return;
        }

        var entries = Catalog.resolveEntriesForIds(scheduleIdsFromModel());
        entries.splice(index, 1);
        setScheduledEntries(entries, true);
    }

    ListModel {
        id: regionModel
    }

    ListModel {
        id: placeModel
    }

    ListModel {
        id: scheduledPlaceModel
    }

    Component.onCompleted: {
        populateRegionModel();
        ensureSelectedRegion();
        populatePlaceModel(selectedRegion);
        syncRegionComboBox();
        syncPlaceComboBox();

        if (intervalSpin.value < 1) {
            intervalSpin.value = 1;
        }
        if (intervalUnitCombo.currentIndex < 0 || intervalUnitCombo.currentIndex > 1) {
            intervalUnitCombo.currentIndex = 1;
        }

        loadStoredSchedule();
        initializing = false;
    }

    onCfg_schedulePlaceIdsChanged: {
        if (!initializing && !syncingSchedule) {
            loadStoredSchedule();
        }
    }

    ColumnLayout {
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: Kirigami.Units.largeSpacing

        Kirigami.FormLayout {
            Layout.fillWidth: true

            ComboBox {
                id: regionCombo
                Kirigami.FormData.label: i18n("Prefecture:")
                Layout.fillWidth: true
                model: regionModel
                textRole: "regionName"

                onActivated: function(index) {
                    if (index >= 0) {
                        root.selectRegion(regionModel.get(index).regionName);
                    }
                }
            }

            ComboBox {
                id: placeCombo
                Kirigami.FormData.label: i18n("Place:")
                Layout.fillWidth: true
                model: placeModel
                textRole: "label"
            }

            Button {
                Kirigami.FormData.label: ""
                text: i18n("Add place")
                enabled: !!root.currentPickerPlaceId() && root.scheduleIndexForPlaceId(root.currentPickerPlaceId()) < 0
                onClicked: root.addSelectedPlace()
            }

            Label {
                Kirigami.FormData.label: ""
                visible: !!root.currentPickerPlaceId() && root.scheduleIndexForPlaceId(root.currentPickerPlaceId()) >= 0
                wrapMode: Text.Wrap
                text: i18n("This place is already in the schedule.")
            }

            RowLayout {
                Kirigami.FormData.label: i18n("Every:")
                Layout.fillWidth: true

                SpinBox {
                    id: intervalSpin
                    from: 1
                    to: 999
                    editable: true
                    onValueModified: root.markScheduleDirty()
                }

                ComboBox {
                    id: intervalUnitCombo
                    Layout.fillWidth: true
                    model: [i18n("Hours"), i18n("Days")]
                    onActivated: root.markScheduleDirty()
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: Kirigami.Units.smallSpacing

            Label {
                Layout.fillWidth: true
                text: i18n("Rotation order")
                font.weight: Font.DemiBold
            }

            Frame {
                Layout.fillWidth: true

                ColumnLayout {
                    anchors.fill: parent
                    spacing: Kirigami.Units.smallSpacing

                    Label {
                        Layout.fillWidth: true
                        visible: scheduledPlaceModel.count === 0
                        wrapMode: Text.Wrap
                        text: i18n("Add places to build the rotation list.")
                    }

                    Repeater {
                        model: scheduledPlaceModel

                        delegate: Frame {
                            required property int index
                            required property string title
                            required property string subtitle

                            Layout.fillWidth: true

                            RowLayout {
                                anchors.fill: parent
                                spacing: Kirigami.Units.smallSpacing

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Label {
                                        Layout.fillWidth: true
                                        text: title
                                        font.weight: Font.DemiBold
                                        wrapMode: Text.Wrap
                                    }

                                    Label {
                                        Layout.fillWidth: true
                                        text: subtitle
                                        color: Kirigami.Theme.neutralTextColor
                                        wrapMode: Text.Wrap
                                    }
                                }

                                ToolButton {
                                    icon.name: "go-up"
                                    enabled: index > 0
                                    onClicked: root.moveScheduledPlace(index, -1)
                                }

                                ToolButton {
                                    icon.name: "go-down"
                                    enabled: index < scheduledPlaceModel.count - 1
                                    onClicked: root.moveScheduledPlace(index, 1)
                                }

                                ToolButton {
                                    icon.name: "edit-delete"
                                    onClicked: root.removeScheduledPlace(index)
                                }
                            }
                        }
                    }
                }
            }

            Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: i18n("Changes to the rotation list or interval restart the schedule from the first place when you apply the settings.")
            }
        }
    }
}

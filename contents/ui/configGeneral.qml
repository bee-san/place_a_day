import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import org.kde.kcmutils
import org.kde.kirigami as Kirigami

import "lib/Catalog.js" as Catalog

SimpleKCM {
    id: root

    property int cfg_selectionMode
    property string cfg_selectedPlaceId
    property string selectedRegion: ""
    property bool syncingSelection: false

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
            cfg_selectedPlaceId = "";
            return;
        }

        if (!cfg_selectedPlaceId || indexForPlaceId(cfg_selectedPlaceId) < 0) {
            cfg_selectedPlaceId = placeModel.get(0).placeId;
        }
    }

    function syncRegionComboBox() {
        var nextIndex = indexForRegion(selectedRegion);
        regionCombo.currentIndex = nextIndex >= 0 ? nextIndex : 0;
    }

    function syncPlaceComboBox() {
        var nextIndex = indexForPlaceId(cfg_selectedPlaceId);
        placeCombo.currentIndex = nextIndex >= 0 ? nextIndex : 0;
    }

    ListModel {
        id: regionModel
    }

    ListModel {
        id: placeModel
    }

    function syncSelectionFromPlaceId() {
        if (!regionModel.count) {
            return;
        }

        syncingSelection = true;
        var nextRegion = Catalog.regionForPlaceId(cfg_selectedPlaceId);
        if (!nextRegion || indexForRegion(nextRegion) < 0) {
            ensureSelectedRegion();
            nextRegion = selectedRegion;
        }

        selectedRegion = nextRegion;
        populatePlaceModel(selectedRegion);
        ensureSelectedPlaceForRegion();
        syncRegionComboBox();
        syncPlaceComboBox();
        syncingSelection = false;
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

    Component.onCompleted: {
        populateRegionModel();

        if (cfg_selectionMode === 1) {
            syncSelectionFromPlaceId();
            return;
        }

        ensureSelectedRegion();
        populatePlaceModel(selectedRegion);
        syncRegionComboBox();
        syncPlaceComboBox();
    }

    onCfg_selectionModeChanged: {
        if (cfg_selectionMode === 1) {
            syncSelectionFromPlaceId();
        }
    }

    onCfg_selectedPlaceIdChanged: {
        if (cfg_selectionMode === 1 && !syncingSelection) {
            syncSelectionFromPlaceId();
        }
    }

    Kirigami.FormLayout {
        anchors.fill: parent

        RadioButton {
            Kirigami.FormData.label: i18n("Show:")
            text: i18n("Place of the day")
            checked: cfg_selectionMode === 0
            onToggled: if (checked) {
                cfg_selectionMode = 0;
            }
        }

        RadioButton {
            text: i18n("Specific place")
            checked: cfg_selectionMode === 1
            onToggled: if (checked) {
                cfg_selectionMode = 1;
            }
        }

        RadioButton {
            text: i18n("Scheduled rotation")
            checked: cfg_selectionMode === 2
            onToggled: if (checked) {
                cfg_selectionMode = 2;
            }
        }

        ComboBox {
            id: regionCombo
            Kirigami.FormData.label: i18n("Prefecture:")
            Layout.fillWidth: true
            enabled: cfg_selectionMode === 1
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
            enabled: cfg_selectionMode === 1
            model: placeModel
            textRole: "label"

            onActivated: function(index) {
                if (index >= 0) {
                    cfg_selectedPlaceId = placeModel.get(index).placeId;
                }
            }
        }

        Label {
            Kirigami.FormData.label: ""
            Layout.fillWidth: true
            enabled: cfg_selectionMode === 1
            wrapMode: Text.Wrap
            text: i18n("Pick a prefecture, then choose one of its curated places or landmarks.")
        }

        Label {
            Kirigami.FormData.label: ""
            Layout.fillWidth: true
            visible: cfg_selectionMode === 2
            wrapMode: Text.Wrap
            text: i18n("Configure the rotation list and interval in the Schedule tab.")
        }
    }
}

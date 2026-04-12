import QtQuick 2.15
import QtTest 1.3

import "../contents/ui/lib/Catalog.js" as Catalog
import "../contents/ui/lib/DateUtils.js" as DateUtils
import "TestUtils.js" as TestUtils

TestCase {
    name: "Catalog"

    function adminCount(entries) {
        var adminKinds = {
            "Prefecture": true,
            "City": true,
            "Town": true,
            "Village": true,
            "Ward": true,
            "Metropolis": true
        }
        var count = 0
        for (var i = 0; i < entries.length; ++i) {
            if (adminKinds[entries[i].kind]) {
                count += 1
            }
        }
        return count
    }

    function test_placesJsonHas366Entries() {
        var entries = TestUtils.loadJson(Qt.resolvedUrl("../contents/data/places.json"))
        compare(entries.length, 366)
    }

    function test_generatedCatalogModuleMatchesJsonCount() {
        var entries = TestUtils.loadJson(Qt.resolvedUrl("../contents/data/places.json"))
        compare(Catalog.loadCatalog().length, entries.length)
    }

    function test_findEntryById_returnsMatchingEntry() {
        var entries = Catalog.loadCatalog()
        compare(Catalog.findEntryById(entries[0].id).displayName, entries[0].displayName)
        compare(Catalog.findEntryById("missing-place-id"), null)
    }

    function test_regionsInCatalogOrder_returnsStableFirstSeenOrder() {
        var regions = Catalog.regionsInCatalogOrder()
        compare(regions.length, 45)
        compare(regions[0], "Hokkaido")
        compare(regions[1], "Aomori")
        compare(regions[2], "Iwate")
    }

    function test_entriesForRegion_returnsOnlyMatchingEntries() {
        var hokkaidoEntries = Catalog.entriesForRegion("Hokkaido")
        verify(hokkaidoEntries.length > 0)
        compare(hokkaidoEntries[0].displayName, "Goryokaku")
        compare(hokkaidoEntries[1].displayName, "Sapporo")
        for (var i = 0; i < hokkaidoEntries.length; ++i) {
            compare(hokkaidoEntries[i].region, "Hokkaido")
        }
        compare(Catalog.entriesForRegion("Missing Region").length, 0)
    }

    function test_regionForPlaceId_returnsEntryRegion() {
        compare(Catalog.regionForPlaceId("sapporo"), "Hokkaido")
        compare(Catalog.regionForPlaceId("missing-place-id"), "")
    }

    function test_resolveEntriesForIds_filtersMissingAndDuplicateIds() {
        var entries = Catalog.resolveEntriesForIds(["sapporo", "missing-place-id", "hakodate", "sapporo"])
        compare(entries.length, 2)
        compare(entries[0].id, "sapporo")
        compare(entries[1].id, "hakodate")
    }

    function test_catalogMajorityIsNotAdministrative() {
        var entries = TestUtils.loadJson(Qt.resolvedUrl("../contents/data/places.json"))
        verify(adminCount(entries) < entries.length / 2)
    }

    function test_entryForDate_nonLeapYearSkipsLeapDaySlot() {
        var entries = TestUtils.loadJson(Qt.resolvedUrl("../contents/data/places.json"))
        compare(DateUtils.entryForDate(entries, new Date(2025, 1, 28)).displayName, entries[58].displayName)
        compare(DateUtils.entryForDate(entries, new Date(2025, 2, 1)).displayName, entries[60].displayName)
    }

    function test_entryForDate_leapYearUsesDedicatedLeapSlot() {
        var entries = TestUtils.loadJson(Qt.resolvedUrl("../contents/data/places.json"))
        compare(DateUtils.entryForDate(entries, new Date(2024, 1, 29)).displayName, entries[59].displayName)
    }
}

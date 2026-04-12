import QtQuick 2.15
import QtTest 1.3

import "../contents/ui/lib/Cache.js" as Cache

TestCase {
    name: "Cache"

    function test_isFreshForDateKey() {
        var payload = { dateKey: "2026-04-12", title: "Yakushima" }
        verify(Cache.isFreshForDateKey(payload, "2026-04-12"))
        verify(!Cache.isFreshForDateKey(payload, "2026-04-13"))
    }

    function test_bestAvailablePayload_prefersFreshPrimary() {
        var primary = { dateKey: "2026-04-12", title: "Naoshima" }
        var cached = { dateKey: "2026-04-12", title: "Miyajima" }
        compare(Cache.bestAvailablePayload("2026-04-12", primary, cached).title, "Naoshima")
    }

    function test_bestAvailablePayload_fallsBackToCached() {
        var primary = { dateKey: "2026-04-11", title: "Nara" }
        var cached = { dateKey: "2026-04-12", title: "Kagoshima" }
        compare(Cache.bestAvailablePayload("2026-04-12", primary, cached).title, "Kagoshima")
    }

    function test_bestAvailablePayload_returnsNullWhenNothingMatches() {
        compare(Cache.bestAvailablePayload("2026-04-12", { dateKey: "2026-04-11" }, null), null)
    }
}

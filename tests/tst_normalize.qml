import QtQuick 2.15
import QtTest 1.3

import "../contents/ui/lib/Normalize.js" as Normalize
import "TestUtils.js" as TestUtils

TestCase {
    name: "Normalize"

    readonly property var entry: ({
        id: "himeji-castle",
        wikipediaTitle: "Himeji Castle",
        displayName: "Himeji Castle",
        kind: "Castle",
        region: "Kansai"
    })

    function expectThrows(callback) {
        var didThrow = false
        try {
            callback()
        } catch (error) {
            didThrow = true
        }
        verify(didThrow)
    }

    function test_buildPayload_fromFixtures() {
        var article = TestUtils.loadJson(Qt.resolvedUrl("fixtures/article-success.json"))
        var commons = TestUtils.loadJson(Qt.resolvedUrl("fixtures/commons-success.json"))
        var payload = Normalize.buildPayload("2026-04-12", entry, article, commons)

        compare(payload.dateKey, "2026-04-12")
        compare(payload.title, "Himeji Castle")
        compare(payload.displayName, "Himeji Castle")
        compare(payload.region, "Kansai")
        compare(payload.kind, "Castle")
        verify(payload.extract.length > 20)
        compare(payload.commonsFileTitle, "File:Himeji_Castle_The_Keep_Towers.jpg")
        compare(payload.creditHtmlOrText, "Example Photographer")
        compare(payload.licenseName, "CC BY-SA 4.0")
        verify(payload.filePageUrl.indexOf("commons.wikimedia.org") !== -1)
    }

    function test_missingExtractThrows() {
        var article = TestUtils.loadJson(Qt.resolvedUrl("fixtures/article-missing-extract.json"))
        var commons = TestUtils.loadJson(Qt.resolvedUrl("fixtures/commons-success.json"))
        expectThrows(function() {
            Normalize.buildPayload("2026-04-12", entry, article, commons)
        })
    }

    function test_missingThumbnailThrowsWithoutOverride() {
        var article = TestUtils.loadJson(Qt.resolvedUrl("fixtures/article-missing-thumbnail.json"))
        expectThrows(function() {
            Normalize.normalizeWikipediaPage(entry, article)
        })
    }

    function test_redirectUsesResolvedTitle() {
        var article = TestUtils.loadJson(Qt.resolvedUrl("fixtures/article-redirect.json"))
        var normalized = Normalize.normalizeWikipediaPage(entry, article)
        compare(normalized.title, "Tokyo Imperial Palace")
        verify(normalized.articleUrl.indexOf("Tokyo_Imperial_Palace") !== -1)
    }

    function test_brokenCommonsMetadataFallsBackToSafeText() {
        var article = TestUtils.loadJson(Qt.resolvedUrl("fixtures/article-success.json"))
        var commons = TestUtils.loadJson(Qt.resolvedUrl("fixtures/commons-broken-metadata.json"))
        var payload = Normalize.buildPayload("2026-04-12", entry, article, commons)
        compare(payload.creditHtmlOrText, "Wikimedia Commons contributor")
        compare(payload.licenseName, "License unavailable")
    }
}

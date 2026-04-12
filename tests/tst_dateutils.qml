import QtQuick 2.15
import QtTest 1.3

import "../contents/ui/lib/DateUtils.js" as DateUtils

TestCase {
    name: "DateUtils"

    function test_catalogIndexForDate_nonLeapYearSkipsLeapSlot() {
        compare(DateUtils.catalogIndexForDate(new Date(2025, 1, 28)), 58)
        compare(DateUtils.catalogIndexForDate(new Date(2025, 2, 1)), 60)
    }

    function test_catalogIndexForDate_leapYearUsesLeapSlot() {
        compare(DateUtils.catalogIndexForDate(new Date(2024, 1, 28)), 58)
        compare(DateUtils.catalogIndexForDate(new Date(2024, 1, 29)), 59)
        compare(DateUtils.catalogIndexForDate(new Date(2024, 2, 1)), 60)
    }

    function test_dateKey() {
        compare(DateUtils.dateKey(new Date(2026, 3, 12, 18, 45)), "2026-04-12")
    }

    function test_millisecondsUntilNextMidnight_positive() {
        verify(DateUtils.millisecondsUntilNextMidnight(new Date(2026, 3, 12, 23, 59, 30)) > 0)
    }

    function test_scheduleIntervalMilliseconds_supportsHoursAndDays() {
        compare(DateUtils.scheduleIntervalMilliseconds(6, DateUtils.SCHEDULE_UNIT_HOURS), 21600000)
        compare(DateUtils.scheduleIntervalMilliseconds(2, DateUtils.SCHEDULE_UNIT_DAYS), 172800000)
    }

    function test_scheduledRotationIndex_usesAnchorAndInterval() {
        var interval = DateUtils.scheduleIntervalMilliseconds(6, DateUtils.SCHEDULE_UNIT_HOURS)
        var start = "2026-04-12T00:00:00.000Z"
        compare(DateUtils.scheduledRotationIndex(start, interval, 4, new Date("2026-04-12T00:00:00.000Z")), 0)
        compare(DateUtils.scheduledRotationIndex(start, interval, 4, new Date("2026-04-12T06:00:00.000Z")), 1)
        compare(DateUtils.scheduledRotationIndex(start, interval, 4, new Date("2026-04-12T18:00:00.000Z")), 3)
        compare(DateUtils.scheduledRotationIndex(start, interval, 4, new Date("2026-04-13T00:00:00.000Z")), 0)
    }

    function test_scheduledRotationIndex_beforeAnchorUsesFirstPlace() {
        var interval = DateUtils.scheduleIntervalMilliseconds(1, DateUtils.SCHEDULE_UNIT_DAYS)
        compare(DateUtils.scheduledRotationIndex("2026-04-12T00:00:00.000Z", interval, 3, new Date("2026-04-11T12:00:00.000Z")), 0)
    }

    function test_millisecondsUntilNextScheduledChange_usesNextBoundary() {
        var interval = DateUtils.scheduleIntervalMilliseconds(6, DateUtils.SCHEDULE_UNIT_HOURS)
        compare(DateUtils.millisecondsUntilNextScheduledChange("2026-04-12T00:00:00.000Z", interval, new Date("2026-04-12T05:30:00.000Z")), 1800000)
    }
}

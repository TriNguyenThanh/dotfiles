import QtQuick
import QtTest
import "../../dynamic-island/contents/ui" as Island

TestCase {
    id: testCase
    name: "CalendarCard"
    visible: true
    width: 430
    height: 560
    when: windowShown

    QtObject {
        id: mockRoot
        property string uiFont: "sans-serif"
        property var calendarPlugins: []
        function cancelCollapse() {}
        function scheduleCollapse() {}
        function activateCalendar() {}
    }

    Island.CalendarCard {
        id: card
        width: 420
        islandRoot: mockRoot
    }

    function calendarView() {
        for (let i = 0; i < card.children.length; ++i) {
            let column = card.children[i];
            for (let j = 0; j < column.children.length; ++j) {
                if (typeof column.children[j].resetToToday === "function")
                    return column.children[j];
            }
        }
        fail("Native calendar view not found");
    }

    function test_agendaFormatting() {
        card.agenda = [{
            title: "<b>Event title</b>",
            isAllDay: false,
            startDateTime: new Date(2026, 10, 24, 9, 0),
            endDateTime: new Date(2026, 10, 24, 10, 0),
            eventColor: "#3ddc97"
        }];
        tryVerify(function() { return findChild(card, "calendarEventTitle") !== null; });
        const title = findChild(card, "calendarEventTitle");
        compare(title.text, "<b>Event title</b>");
        compare(title.textFormat, Text.PlainText);
        const time = findChild(card, "calendarEventTime");
        compare(time.text, new Date(2026, 10, 24, 9, 0).toLocaleTimeString(Qt.locale(), Locale.ShortFormat)
            + " – " + new Date(2026, 10, 24, 10, 0).toLocaleTimeString(Qt.locale(), Locale.ShortFormat));
        card.refreshAgenda();
        compare(card.agenda.length, 0);
    }

    function test_monthNavigationAndToday() {
        let view = calendarView();
        let initialMonth = view.selectedMonth;
        mouseClick(view.viewHeader.nextButton);
        tryVerify(function() { return view.selectedMonth !== initialMonth; });
        mouseClick(view.viewHeader.previousButton);
        tryCompare(view, "selectedMonth", initialMonth);
        view.currentDate = new Date(2026, 0, 1);
        mouseClick(view.viewHeader.todayButton);
        compare(view.currentDate.toDateString(), new Date().toDateString());
        wait(500);
        let today = new Date();
        let day = findChild(card, "calendarCell-" + today.getFullYear() + "-" + (today.getMonth()+1) + "-15");
        verify(day !== null);
        mouseClick(day);
        compare(view.currentDate.getDate(), 15);
        compare(card.agenda.length, 0);
        verify(card.implicitHeight > 350);
    }
}

import QtQuick
import QtTest
import Quickshell
import "../../configs/spectrum-shell" as Shell

Scope {
    Shell.EvolutionCalendarState {
        id: state
        month: "2026-11"
        backendDir: Quickshell.env("SPECTRUM_CALENDAR_FIXTURE")
    }
    SignalSpy { id: launched; target:state; signalName:"launchRequested" }
    FloatingWindow {
        id: window
        visible: true
        implicitWidth: 640
        implicitHeight: 700
        Shell.QuestlineCalendar {
            id: calendar
            width: parent.width
            today: new Date(2026,10,24,12)
            theme: ({fontSize:14,fontFamily:"sans-serif",colors:{
                foreground:"#ffffff",muted:"#cccccc",surface:"#222222",surface_alt:"#333333",accent:"#88aaee"
            }})
            evolution: state
            appointments: state.events
        }
    }
    TestCase {
        name:"EvolutionCalendarState"
        when:true
        onCompletedChanged: if (completed) { console.log("Calendar integration UI:",qtest_results.passCount,"passed",qtest_results.failCount,"failed");Qt.quit(); }
        function init() { tryCompare(state,"busy",false,5000); }
        function test_01_load_sources_and_events() {
            state.active=true;
            tryVerify(()=>state.loaded && state.available && !state.busy,5000);
            compare(state.calendars.length,2);
            compare(state.events[0].date,"2026-11-24");
        }
        function test_02_source_selection_and_open_route() {
            state.select("work",false);
            tryVerify(()=>!state.busy && !state.calendars[0].selected,5000);
            compare(state.events.length,0);
            state.select("work",true);
            tryVerify(()=>!state.busy && state.events.length===1,5000);
            state.openEvent(state.events[0]);
            tryCompare(launched,"count",1,5000);
            verify(launched.signalArguments[0][0].startsWith("calendar:?"));
            tryCompare(state,"busy",false,5000);
        }
        function test_03_late_month_result_is_discarded() {
            state.month="2026-10";
            tryCompare(state,"busy",true,5000);
            state.month="2026-11";
            tryVerify(()=>!state.busy && state.events.length===1 && state.events[0].date==="2026-11-24",5000);
        }
        function test_04_right_click_creates_in_chosen_calendar() {
            const day = findChild(calendar,"calendar-day-2026-11-25");
            const editor = findChild(calendar,"calendar-event-editor");
            verify(day && editor);
            mouseClick(day,day.width/2,day.height/2,Qt.RightButton);
            tryCompare(editor,"visible",true);
            compare(calendar.selectedDate,"2026-11-25");
            findChild(editor,"calendar-event-title").text="Fixture appointment";
            const source = findChild(editor,"calendar-event-source");
            compare(source.currentIndex,-1);
            source.currentIndex=1;
            findChild(editor,"calendar-repeat-unit").currentIndex=1;
            findChild(editor,"calendar-repeat-interval").text="3";
            const save = findChild(editor,"calendar-save-event");
            mouseClick(save);
            tryCompare(editor,"visible",false,5000);
            tryVerify(()=>calendar.selectedEntries.some(event => event.source_uid==="personal" && event.title==="Fixture appointment"),5000);
        }
        function test_05_edit_existing_event() {
            const agenda = findChild(calendar,"calendar-agenda");
            const edit = findChild(agenda.itemAtIndex(0),"calendar-edit-event");
            const editor = findChild(calendar,"calendar-event-editor");
            verify(edit && editor);
            mouseClick(edit);
            tryCompare(editor,"visible",true);
            const title = findChild(editor,"calendar-event-title");
            compare(title.text,"Fixture appointment");
            title.text="Updated appointment";
            mouseClick(findChild(editor,"calendar-save-event"));
            tryCompare(editor,"visible",false,5000);
            tryVerify(()=>calendar.selectedEntries.some(event => event.title==="Updated appointment"),5000);
        }
        function test_06_link_calendar_and_deduplicate_agenda() {
            calendar.questline={available:true,campaigns:[{id:"project",name:"Project"}],
                                tasks:[{id:"linked-task",title:"Task copy",due_date:"2026-11-25",campaign:"Project"}]};
            state.profile="fixture:";
            tryCompare(state,"busy",false,5000);
            mouseClick(findChild(calendar,"calendar-links-toggle"));
            findChild(calendar,"calendar-link-calendar").currentIndex=1;
            findChild(calendar,"calendar-link-project").currentIndex=0;
            mouseClick(findChild(calendar,"calendar-link-save"));
            tryVerify(()=>state.calendarLinks.length===1 && state.taskPairs.length===1,5000);
            compare(calendar.selectedEntries.length,1);
            compare(calendar.selectedEntries[0].source_uid,"personal");
            calendar.appointments=[];
            compare(calendar.selectedEntries[0].taskId,"linked-task");
        }
        function test_07_closed_dashboard_drops_event_data() {
            state.active=false;
            compare(state.events.length,0);
            compare(state.poll.running,false);
        }
    }
}

import QtQuick
import QtTest
import Spectrum.Igor 1.0 as Runtime
import "../../configs/spectrum-shell" as Shell
import "../../configs/spectrum-shell/IgorPlacement.js" as Placement

Item {
    width: 400
    height: 300
    QtObject {
        id: routine
        property bool visiting: false
        property bool gamingActive: false
        property string selectedMonitor: "DP-1"
        property string edge: "bottom"
        property real position: 0.5
        property string celebrationMessage: ""
        function place(nextEdge, nextPosition) { edge = nextEdge; position = nextPosition; }
        function retreat() { visiting = false; }
    }
    Shell.IgorSpace {
        id: space
        routine: routine
        monitorName: "DP-1"
        stage: ({width: 1920, height: 1080, left: 57, top: 8, right: 8, bottom: 8, size: 180, clearance: 22})
    }
    Runtime.IgorStage {
        id: realStage
        width: 1920; height: 1080
        leftInset: 57; topInset: 8; rightInset: 8; bottomInset: 8
        cornerClearance: 22; catSize: 180
    }
    TestCase {
        name: "IgorSpace"
        when: windowShown
        readonly property rect leftPanel: Qt.rect(57, 8, 500, 1064)
        readonly property rect bottomPanel: Qt.rect(600, 600, 720, 472)
        function init() {
            routine.visiting = false;
            routine.gamingActive = false;
            routine.selectedMonitor = "DP-1";
            space.recording = false;
            space.panels = [];
            tryCompare(space, "blocked", false, 3000);
            routine.edge = "bottom";
            routine.position = 0.5;
        }
        function current() { return Placement.bounds(space.stage, routine.edge, routine.position); }
        function test_a_widget_elsewhere_leaves_him_alone() {
            routine.visiting = true;
            space.panels = [leftPanel];
            verify(!space.blocked);
            compare(routine.edge, "bottom");
            compare(routine.position, 0.5);
        }
        function test_an_overlapping_widget_sends_him_away_then_allows_a_return() {
            routine.visiting = true;
            space.panels = [bottomPanel];
            verify(space.blocked);
            routine.visiting = false;
            tryCompare(space, "blocked", false, 3000);
        }
        function test_requested_greetings_also_leave_when_covered() {
            // El runtime ignora el bloqueo en los saludos manuales; aquí nadie más lo retira.
            routine.visiting = true;
            space.panels = [bottomPanel];
            verify(!routine.visiting);
        }
        function test_bounds_cover_the_real_perch_on_every_edge() {
            const perch = findChild(realStage, "igorPerch");
            for (const edge of ["top", "bottom", "left", "right"])
                for (const position of [0.02, 0.3, 0.5, 0.98]) {
                    realStage.edge = edge;
                    realStage.position = position;
                    const area = Placement.bounds(space.stage, edge, position);
                    const x = perch.parent.x + perch.x, y = perch.parent.y + perch.y;
                    const slack = realStage.shellOverlap + 0.01;
                    verify(area.x <= x + slack && area.y <= y + slack, edge + position);
                    verify(area.x + area.width >= x + perch.width - slack && area.y + area.height >= y + perch.height - slack, edge + position);
                }
        }
        function test_another_monitor_is_not_affected() {
            routine.selectedMonitor = "HDMI-A-1";
            routine.visiting = true;
            space.panels = [bottomPanel];
            verify(!space.blocked);
        }
        function test_arrivals_choose_a_free_spot() {
            space.panels = [bottomPanel, leftPanel];
            for (let round = 0; round < 40; round++) {
                routine.visiting = false;
                routine.edge = "bottom";
                routine.position = 0.5;
                routine.visiting = true;
                verify(!space.blocked);
                verify(!Placement.touches(current(), space.panels, space.margin));
            }
        }
        function test_no_room_and_recording_block_the_monitor() {
            space.panels = [Qt.rect(0, 0, 1920, 1080)];
            verify(space.blocked);
            space.panels = [];
            verify(!space.blocked);
            space.recording = true;
            verify(space.blocked);
        }
        function test_gaming_only_uses_the_bottom_edge() {
            routine.gamingActive = true;
            space.panels = [bottomPanel];
            routine.visiting = true;
            compare(routine.edge, "bottom");
            verify(!Placement.touches(current(), space.panels, space.margin));
            space.panels = [Qt.rect(0, 800, 1920, 280)];
            verify(space.blocked);
        }
    }
}

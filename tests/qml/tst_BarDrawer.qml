import QtQuick
import QtTest
import "../../configs/spectrum-shell" as Shell

Item {
    id: host
    width: 400; height: 768
    property real progressAtSwitch: -1
    Connections { target: drawer; function onHalfChanged() { host.progressAtSwitch = motion.progress; } }
    Shell.BarDrawer {
        id: drawer
        openDelay: 40; hideDelay: 80; peekDuration: 120
        progress: motion.progress
    }
    Item { id: surface; width: 52; height: 768 }
    Shell.ShellMotion {
        id: motion
        surface: surface; edge: "left"; viewportWidth: 52; viewportHeight: 768
        duration: 60; bounceEnabled: false
        expanded: drawer.expanded
    }
    Shell.BarEdgeZones { id: zones; width: 8; height: 768; marks: [{key: "battery", color: "#ff0000"}, {key: "recording", color: "#00ff00"}] }
    Shell.BarIslands { id: islands; horizontal: false; width: 52; height: 768; groups: [{start: 20, length: 200}] }

    TestCase {
        name: "BarDrawer"
        when: windowShown
        function init() {
            drawer.edgeHalf = ""; drawer.barHalf = ""; drawer.barHovered = false;
            drawer.held = false; drawer.blocked = false;
            drawer.available = false;
            drawer.available = true;
            tryCompare(drawer, "presented", false);
        }
        function test_quick_pass_does_not_open() {
            drawer.edgeHalf = "start"; wait(10); drawer.edgeHalf = "";
            wait(80);
            verify(!drawer.presented);
        }
        function test_hover_opens_each_half_and_leaving_hides() {
            for (const half of ["start", "end"]) {
                drawer.edgeHalf = half;
                tryCompare(drawer, "open", true);
                compare(drawer.half, half);
                drawer.edgeHalf = ""; drawer.barHovered = true;
                wait(150);
                verify(drawer.open);
                drawer.barHovered = false;
                tryCompare(drawer, "presented", false);
            }
        }
        function test_switching_never_shows_both_and_stays_presented() {
            drawer.edgeHalf = "start";
            tryCompare(motion, "progress", 1);
            drawer.edgeHalf = "end";
            tryCompare(drawer, "pendingHalf", "end");
            compare(drawer.half, "start");
            verify(drawer.presented);
            tryCompare(drawer, "half", "end");
            verify(host.progressAtSwitch <= 0.001);
            tryCompare(motion, "progress", 1);
        }
        function test_returning_before_the_switch_keeps_the_half() {
            drawer.edgeHalf = "start";
            tryCompare(motion, "progress", 1);
            drawer.edgeHalf = "end";
            tryCompare(drawer, "pendingHalf", "end");
            drawer.show("start");
            compare(drawer.pendingHalf, "");
            tryCompare(motion, "progress", 1);
            compare(drawer.half, "start");
        }
        function test_open_widget_holds_it_and_blocks_a_hidden_one() {
            drawer.show("end");
            drawer.held = true;
            wait(200);
            verify(drawer.open);
            drawer.held = false;
            tryCompare(drawer, "presented", false);
            drawer.held = true;
            drawer.edgeHalf = "start";
            wait(120);
            verify(!drawer.presented);
        }
        function test_widget_opened_while_hiding_brings_it_back() {
            drawer.show("end");
            tryCompare(motion, "progress", 1);
            drawer.close();
            tryVerify(() => motion.progress < 0.9);
            drawer.held = true;
            verify(drawer.open);
            compare(drawer.half, "end");
        }
        function test_fullscreen_blocks_hover_and_peek_but_not_the_shortcut() {
            drawer.blocked = true;
            drawer.edgeHalf = "start";
            wait(100);
            verify(!drawer.presented);
            drawer.peek();
            verify(!drawer.presented);
            drawer.show("start");
            verify(drawer.open);
        }
        function test_peek_shows_workspaces_briefly() {
            drawer.peek();
            compare(drawer.half, "start");
            verify(drawer.open);
            wait(60);
            verify(drawer.open);
            tryCompare(drawer, "presented", false);
        }
        function test_peek_does_not_replace_an_open_half() {
            drawer.show("end");
            drawer.barHovered = true;
            drawer.peek();
            compare(drawer.half, "end");
            compare(drawer.pendingHalf, "");
        }
        function test_leaving_the_profile_closes_it() {
            drawer.show("start");
            drawer.available = false;
            verify(!drawer.open);
            verify(!drawer.presented);
        }
        function test_edge_zones_split_the_edge_and_show_marks() {
            zones.vertical = true; zones.centerGap = 0;
            compare(zones.startZone.height, 384);
            compare(zones.endZone.y, 384);
            for (const key of ["battery", "recording"]) verify(findChild(zones, "bar-edge-mark-" + key) !== null);
            zones.vertical = false; zones.width = 1366; zones.height = 8; zones.centerGap = 260;
            compare(zones.startZone.width, 553);
            compare(zones.endZone.x, 813);
            zones.width = 8; zones.height = 768;
        }
        function test_single_half_attaches_only_to_its_own_corner() {
            islands.attachStart = true; islands.attachFinish = false;
            compare(islands.segments[0].start, 0);
            verify(islands.segments[0].end < 300);
            islands.attachStart = false; islands.attachFinish = true;
            verify(islands.segments[0].start > 0);
            compare(islands.segments[0].end, 768);
        }
    }
}

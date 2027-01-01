import QtQuick
import QtTest
import Quickshell
import "../../configs/spectrum-shell" as Shell

FloatingWindow {
    implicitWidth: 560
    implicitHeight: 860
    color: "#222222"
    TestCase {
        id: tests
        name: "SystemWidgets"
        visible: true
        anchors { fill: parent; margins: 22 }
        when: true
        QtObject {
            id: shellTheme
            property string fontFamily: "sans-serif"
            property int fontSize: 14
            property var colors: ({background:"#111111", surface:"#222222", surface_alt:"#333333", foreground:"#eeeeee", muted:"#aaaaaa", accent:"#66ccee", accent_alt:"#ee9966"})
            property bool igorEnabled: true
            property bool animationsEnabled: false
            property string barPosition: "top"
            property string barStyle: "full"
            property bool checkingStableUpdates: false
            property var stableUpdates: ({packages:[], installed_packages:[], error:""})
            property var calls: []
            property bool guideHidden: false
            function setGuideHidden(value) { guideHidden = value; }
            function toggleIgor() { igorEnabled = !igorEnabled; }
            function setBarPosition(value) { barPosition = value; }
            function setBarStyle(value) { barStyle = value; }
            property string barProfile: "standard"
            property var barProfiles: ({})
            property bool gamingActive: false
            function setBarProfile(value, monitor) { barProfiles = {[monitor]: value}; }
            function runAction(command) { calls = calls.concat([command.join(" ")]); }
        }
        onCompletedChanged: if (completed) { console.log("System widgets UI:", qtest_results.passCount, "passed", qtest_results.failCount, "failed"); Qt.quit(); }
        Shell.SystemHealth {
            id: health
            anchors.fill: parent
            theme: shellTheme
            backendDir: Quickshell.env("IGOR_FIXTURE")
            active: true
        }
        Shell.WelcomeGuide {
            id: guide
            anchors.fill: parent
            theme: shellTheme
            backendDir: Quickshell.env("IGOR_FIXTURE")
        }
        Shell.WelcomePanel {
            id: welcome
            screen: Quickshell.screens[0]
            theme: shellTheme
            backendDir: Quickshell.env("IGOR_FIXTURE")
        }
        SignalSpy { id: healthClosed; target: health; signalName: "closeRequested" }
        SignalSpy { id: healthOpened; target: health; signalName: "widgetRequested" }
        SignalSpy { id: guideClosed; target: guide; signalName: "closeRequested" }
        SignalSpy { id: guideOpened; target: guide; signalName: "widgetRequested" }
        function part(root, name) { const found = findChild(root, name); verify(found, name); return found; }
        function guarded(name, run) { try { run(); } catch (error) { console.warn(name, error.message, error.stack); throw error; } }
        function init() {
            shellTheme.calls = []; healthClosed.clear(); healthOpened.clear(); guideClosed.clear(); guideOpened.clear();
            guide.step = 0; guide.choiceMade = false; shellTheme.guideHidden = false;
            tryVerify(() => health.loaded, 5000);
            tryVerify(() => part(health, "health-refresh").enabled, 5000);
        }
        function test_health_shows_problems_and_their_repairs() {
            guarded("health", () => {
                compare(health.attention, 3);
                compare(part(health, "health-summary").text, "Things to review: 3");
                verify(part(health, "health-last-restore").text.startsWith("Going back did not work"));
                verify(!part(health, "health-action-packages").visible);
                part(health, "health-action-disk").activate();
                verify(shellTheme.calls[0].endsWith("/package-cache-clean"));
                compare(healthClosed.count, 1);
                part(health, "health-action-shell-qt").activate();
                compare(healthOpened.signalArguments[0][0], "updates");
                part(health, "health-action-services").activate();
                verify(!part(health, "health-refresh").enabled);
                tryVerify(() => part(health, "health-refresh").enabled, 5000);
            });
        }
        function test_going_back_needs_a_second_step() {
            guarded("restore", () => {
                const first = "20261228T024744Z-pre-upgrade", second = "20261225T234709Z-pre-upgrade";
                verify(part(health, "restore-point-" + first).label.endsWith("different packages: 4"));
                verify(part(health, "restore-point-" + second).label.endsWith("same packages as now"));
                verify(!part(health, "restore-confirm-" + first).visible);
                part(health, "restore-point-" + first).activate();
                compare(shellTheme.calls.length, 0);
                verify(part(health, "restore-confirm-" + first).visible && !part(health, "restore-confirm-" + second).visible);
                part(health, "restore-confirm-" + first).activate();
                verify(shellTheme.calls[0].endsWith("/restore-points go-back " + first));
                health.active = false;
                compare(health.selectedPoint, "");
                health.active = true;
                health.restore = Object.assign({}, health.restore, {bootable:false});
                verify(!part(health, "restore-point-" + first).enabled);
            });
        }
        function test_report_is_copied_and_shown_for_review() {
            guarded("report", () => {
                verify(!part(health, "health-report-text").visible);
                part(health, "health-report").activate();
                tryVerify(() => part(health, "health-report-text").visible, 5000);
                compare(part(health, "health-report-text").text, "REPORT");
                compare(shellTheme.calls[0], "wl-copy -- REPORT");
                compare(health.attention, 3);
                health.active = false;
                verify(!part(health, "health-report-text").visible);
                health.active = true;
            });
        }
        function test_guide_offers_the_hybrid_bar_on_small_screens() {
            guarded("hybrid", () => {
                guide.step = 2; guide.monitorName = "eDP-1"; guide.screenHeight = 768;
                verify(part(guide, "welcome-bar-tip").visible);
                verify(guide.implicitHeight <= 520, guide.implicitHeight);
                part(guide, "welcome-profile-hybrid").activate();
                compare(shellTheme.barProfiles["eDP-1"], "hybrid");
                compare(guide.barProfile, "hybrid");
                shellTheme.barProfiles = {}; guide.screenHeight = 1080;
                verify(!part(guide, "welcome-bar-tip").visible);
                shellTheme.gamingActive = true;
                verify(!part(guide, "welcome-profile-hybrid").enabled);
                shellTheme.gamingActive = false;
            });
        }
        function test_guide_walks_through_every_step() {
            guarded("guide", () => {
                const seen = [];
                for (let index = 0; index < guide.steps.length; ++index) {
                    seen.push(guide.current.key);
                    verify(guide.implicitHeight <= 520, guide.current.key + " " + guide.implicitHeight);
                    if (index < guide.steps.length - 1) part(guide, "welcome-next").activate();
                }
                compare(seen.join(), "hello,look,bar,shortcuts,gaming,questline,safety");
                compare(part(guide, "welcome-next").label, "Finish");
                part(guide, "welcome-next").activate();
                compare(guideClosed.count, 1);
                compare(guide.step, 0);
                verify(shellTheme.guideHidden);
                shellTheme.guideHidden = false;
                part(guide, "welcome-back").activate();
                compare(guideClosed.count, 2);
                verify(!shellTheme.guideHidden);
            });
        }
        function test_guide_window_is_centered_and_steps_aside() {
            guarded("window", () => {
                const view = welcome.screen, area = () => welcome.panelGeometry;
                for (const edge of ["top", "bottom", "left", "right"]) {
                    shellTheme.barPosition = edge;
                    welcome.companionAreas = [];
                    welcome.expanded = true;
                    const left = edge === "left" ? 52 : 0, right = edge === "right" ? 52 : 0;
                    compare(area().x, (view.width + left - right - area().width) / 2);
                    compare(area().y + area().height, view.height - (edge === "bottom" ? 34 : 8));
                    // Widget pegado a la izquierda que invade el centro por poco.
                    const reach = Math.floor(area().x + 20);
                    welcome.companionAreas = [Qt.rect(0, 0, reach, view.height)];
                    if (reach + 40 + area().width <= view.width - right - 8) compare(area().x, reach + 40);
                    // Sin lugar a los lados conserva el centro.
                    welcome.companionAreas = [Qt.rect(0, 0, view.width, view.height)];
                    compare(area().x, (view.width + left - right - area().width) / 2);
                    verify(welcome.expanded);
                }
                shellTheme.barPosition = "top";
                welcome.companionAreas = [];
                if (Quickshell.env("IGOR_SHOT")) {
                    wait(1500);
                    const surface = part(welcome.contentItem, "welcome-surface");
                    let saved = false;
                    surface.grabToImage(image => { saved = image.saveToFile(Quickshell.env("IGOR_SHOT")); });
                    tryVerify(() => saved, 3000);
                }
                part(welcome.contentItem, "welcome-close").activate();
                verify(!welcome.expanded);
            });
        }
        function test_guide_can_be_silenced_and_igor_waves() {
            guarded("silence", () => {
                const box = part(guide, "welcome-hide");
                box.clicked();
                verify(shellTheme.guideHidden && box.checked);
                box.clicked();
                verify(!shellTheme.guideHidden);
                guide.step = guide.steps.length - 1;
                part(guide, "welcome-next").activate();
                verify(!shellTheme.guideHidden);
                const igor = part(guide, "welcome-igor");
                if (igor.status !== Loader.Ready) return;
                verify(igor.item.waving);
                guide.step = 2;
                verify(!igor.item.waving);
            });
        }
        function test_guide_choices_apply_right_away() {
            guarded("choices", () => {
                part(guide, "welcome-igor-visits").activate();
                verify(!shellTheme.igorEnabled);
                guide.step = 1;
                part(guide, "welcome-surprise").activate();
                verify(shellTheme.calls[0].endsWith("/theme-adapter random"));
                part(guide, "welcome-wallpapers").activate();
                guide.step = 2;
                part(guide, "welcome-bar-left").activate();
                part(guide, "welcome-style-islands").activate();
                compare(shellTheme.barPosition + shellTheme.barStyle, "leftislands");
                for (const step of [3, 4, 5, 6]) { guide.step = step; part(guide, "welcome-open").activate(); }
                compare(guideOpened.signalArguments.map(entry => entry[0]).join(), "wallpapers,shortcuts,game-mode,questline,system-health");
            });
        }
    }
}

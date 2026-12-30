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
        name: "GameMode"
        visible: true
        anchors { fill: parent; margins: 22 }
        when: true
        QtObject {
            id: shellTheme
            property string fontFamily: "sans-serif"
            property int fontSize: 14
            property var colors: ({background:"#111111", surface:"#222222", surface_alt:"#333333", foreground:"#eeeeee", muted:"#aaaaaa", accent:"#66ccee"})
            property bool gamingActive: false
            property bool gamingOptionsBusy: false
            property bool igorEnabled: true
            property var gamingOptions: ({})
            property var gamingStatus: ({active:false, error:""})
            property var calls: []
            function toggleGamemode() { calls = calls.concat(["toggle"]); }
            function setGamingOption(key, enabled) { calls = calls.concat([key + "=" + enabled]); }
            function runAction(command) { calls = calls.concat([command.join(" ")]); }
        }
        onCompletedChanged: if (completed) { console.log("Game Mode UI:", qtest_results.passCount, "passed", qtest_results.failCount, "failed"); Qt.quit(); }
        Shell.GameMode {
            id: widget
            anchors.fill: parent
            theme: shellTheme
            backendDir: Quickshell.env("IGOR_FIXTURE")
            active: true
        }
        SignalSpy { id: closed; target: widget; signalName: "closeRequested" }
        readonly property var keys: ["power", "animations", "blur", "transparency", "display", "tearing", "desktop", "sounds", "hydration", "igor"]
        function option(key) { return findChild(widget, "gaming-option-" + key); }
        function init() {
            shellTheme.calls = []; shellTheme.gamingOptions = {}; shellTheme.gamingActive = false; shellTheme.gamingStatus = {active:false, error:""};
            closed.clear();
            tryVerify(() => widget.loaded, 5000);
        }
        function test_options_show_choice_and_activity() {
            try {
                for (const key of keys) {
                    verify(option(key), key);
                    compare(option(key).optionEnabled, key !== "tearing");
                    verify(!option(key).label.startsWith("✓"));
                }
                option("blur").activate();
                option("tearing").activate();
                compare(shellTheme.calls.join(), "blur=false,tearing=true");
                shellTheme.gamingOptions = {blur:false, sounds:false};
                shellTheme.gamingActive = true;
                shellTheme.gamingStatus = {active:true, error:"", powerApplied:true, desktopOverrides:{animations:true, transparency:true}};
                compare(keys.filter(key => option(key).label.startsWith("✓")).join(), "power,animations,transparency,desktop,hydration");
                widget.igorAvailable = true;
                verify(option("igor").optionActive);
                const hint = findChild(widget, "game-mode-windowed");
                shellTheme.gamingStatus = {active:true, error:"", desktopOverrides:{display:true}};
                verify(!hint.visible);
                widget.state = Object.assign({}, widget.state, {fullscreen:false});
                verify(hint.visible);
            } catch (error) { console.warn("test_options_show_choice_and_activity", error.message, error.stack); throw error; }
        }
        function test_fps_test_starts_and_shows_progress() {
            try {
                compare(findChild(widget, "game-mode-game").text, "Playing: Test Game");
                const button = findChild(widget, "gaming-benchmark");
                tryVerify(() => button.enabled);
                verify(!findChild(widget, "game-mode-benchmark-help").visible);
                button.activate();
                verify(shellTheme.calls[0].endsWith("/gaming-benchmark start"));
                compare(closed.count, 1);
                widget.state = Object.assign({}, widget.state, {benchmark:{phase:"measuring", remaining:42}});
                verify(!button.enabled);
                compare(button.label, "Measuring… 42 s left");
                widget.state = Object.assign({}, widget.state, {benchmark:null, ready:false});
                verify(!button.enabled && findChild(widget, "game-mode-benchmark-help").visible);
            } catch (error) { console.warn("test_fps_test_starts_and_shows_progress", error.message, error.stack); throw error; }
        }
        function test_only_missing_tools_offer_installation() {
            try {
                const button = findChild(widget, "gaming-tools-install");
                tryVerify(() => button.enabled);
                compare(button.label, "Install missing tools");
                button.activate();
                verify(shellTheme.calls[0].endsWith("/gaming-tools-install"));
                const before = widget.tools;
                widget.tools = before.map(tool => ({name:tool.name, installed:true}));
                verify(!button.enabled);
                compare(button.label, "All gaming tools are installed");
                widget.tools = before;
            } catch (error) { console.warn("test_only_missing_tools_offer_installation", error.message, error.stack); throw error; }
        }
        function test_results_compare_runs() {
            try {
                compare(widget.signed(6.5), "+6.5");
                compare(widget.signed(-2), "-2.0");
                compare(widget.state.results.length, 2);
            } catch (error) { console.warn("test_results_compare_runs", error.message, error.stack); throw error; }
        }
        function test_z_picture() {
            try {
                const path = Quickshell.env("IGOR_PICTURE");
                if (!path) return;
                shellTheme.gamingActive = true;
                shellTheme.gamingStatus = {active:true, error:"", powerApplied:true, desktopOverrides:{animations:true, blur:true, transparency:true, display:true}};
                wait(200);
                grabImage(tests).save(path);
            } catch (error) { console.warn("test_z_picture", error.message, error.stack); throw error; }
        }
    }
}

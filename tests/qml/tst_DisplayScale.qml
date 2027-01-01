import QtQuick
import QtTest
import "../../configs/spectrum-shell" as Shell

TestCase {
    id: tests
    name: "DisplayScale"
    width: 1000; height: 850
    visible: true
    when: windowShown
    QtObject {
        id: theme
        property var colors: ({foreground:"#eeeeee", background:"#111111", surface:"#222222", surface_alt:"#333333", muted:"#aaaaaa", accent:"#66ccee"})
        property string fontFamily: "sans-serif"
        property int fontSize: 14
        property bool actionBusy: false
        property var displays: ({arrangement:"right",monitors:[{},{}]})
        property var workspaceAssignments: ({workspace_monitors:{}})
        property var brightness: ({devices:[], error:""})
        property string brightnessActionError: ""
        property var screensaverSettings: ({})
        property bool screensaverBusy: false
        property string screensaverError: ""
        property var commands: []
        function backend(name) { return "/usr/lib/spectrumos/" + name; }
        function runAction(command) { commands = commands.concat([command]); }
    }
    Shell.DisplayScaleControl { id: first; width: 480; theme: theme; monitorName: "DP-1"; currentScale: 1 }
    Shell.DisplayScaleControl { id: second; y: 100; width: 480; theme: theme; monitorName: "HDMI-A-1"; currentScale: 2 }
    Shell.DisplayArrangementControl { id: arrangement; y: 240; width: 480; theme: theme }
    Shell.DisplayWidgetContent { id: displayWidget; x: 500; width: 480; theme: theme }

    function test_resolution_highlights_each_monitor_active_mode() {
        const mode = (value, selected) => ({value: value, label: value, selected: selected});
        theme.displays = {monitors: [
            {name: "DP-1", primary: true, scale: "1×", mode_choices: [mode("3840x2160@60.00", true), mode("1920x1080@60.00", false)]},
            {name: "HDMI-A-1", scale: "1×", mode_choices: [mode("1920x1080@59.94", true)]}
        ]};
        const chip = (name, value) => findChild(displayWidget, "display-mode-" + name + "-" + value);
        tryVerify(() => chip("DP-1", "3840x2160@60.00") !== null);
        verify(chip("DP-1", "3840x2160@60.00").selected);
        verify(chip("HDMI-A-1", "1920x1080@59.94").selected);
        verify(!chip("DP-1", "1920x1080@60.00").selected);
        compare(chip("HDMI-A-1", "1920x1080@59.94").backgroundColor, displayWidget.featureAccent);
    }

    function test_monitor_power_buttons_follow_readback() {
        const firstMonitor = {name:"DP-1", primary:true, scale:"1×", disabled:false};
        const secondMonitor = {name:"HDMI-A-1", primary:false, scale:"1×", disabled:false};
        theme.displays = {monitors:[firstMonitor, secondMonitor]};
        wait(20);
        const power = name => findChild(displayWidget, "display-power-" + name);
        compare(power("HDMI-A-1").label, "Turn off");
        mouseClick(power("HDMI-A-1"));
        compare(theme.commands[0], ["/usr/lib/spectrumos/control-adapter", "display", "enabled", "HDMI-A-1", "no"]);
        theme.displays = {monitors:[firstMonitor, Object.assign({}, secondMonitor, {disabled:true})]};
        wait(20);
        verify(!power("DP-1").enabled);
        compare(power("HDMI-A-1").label, "Turn on");
        verify(!findChild(displayWidget, "display-scale-current-HDMI-A-1").visible);
        mouseClick(power("HDMI-A-1"));
        compare(theme.commands[1], ["/usr/lib/spectrumos/control-adapter", "display", "enabled", "HDMI-A-1", "yes"]);
    }

    function test_arrangement_highlight_follows_readback() {
        theme.displays = {arrangement:"right",monitors:[{name:"HDMI-A-1"},{name:"DP-1",primary:true}]};
        const right = findChild(arrangement,"display-arrange-right");
        const left = findChild(arrangement,"display-arrange-left");
        verify(right.selected); verify(!left.selected);
        compare(right.label, "Right of DP-1");
        compare(right.backgroundColor,theme.colors.accent);
        mouseClick(left);
        compare(theme.commands[theme.commands.length-1],["/usr/lib/spectrumos/control-adapter","display","left"]);
        verify(right.selected);
        theme.displays = {arrangement:"left",monitors:[{},{}]};
        verify(left.selected); verify(!right.selected);
        theme.displays = {arrangement:"",monitors:[{},{}]};
        verify(!left.selected); verify(!right.selected);
    }
    function init() { theme.commands = []; theme.actionBusy = false; first.currentScale = 1; first.width = 480; }
    function test_each_preset_targets_its_monitor() {
        for (const scale of [1,1.5,1.75,2]) {
            mouseClick(findChild(first,"display-scale-DP-1-"+scale));
            compare(theme.commands[theme.commands.length-1], ["/usr/lib/spectrumos/control-adapter","display","scale","DP-1",String(scale)]);
        }
        mouseClick(findChild(second,"display-scale-HDMI-A-1-1.5"));
        compare(theme.commands[4], ["/usr/lib/spectrumos/control-adapter","display","scale","HDMI-A-1","1.5"]);
    }
    function test_mode_specific_choices_send_exact_scale() {
        first.scaleChoices = [1, 1.6, 1.77777778, 2];
        wait(20);
        verify(!findChild(first,"display-scale-DP-1-1.5"));
        const button = findChild(first,"display-scale-DP-1-1.6");
        mouseClick(button);
        compare(theme.commands[0], ["/usr/lib/spectrumos/control-adapter","display","scale","DP-1","1.6"]);
        first.scaleChoices = [1, 1.25, 1.5, 1.75, 2];
        wait(20);
    }
    function test_selection_follows_monitor_readback() {
        const one = findChild(first,"display-scale-DP-1-1");
        const half = findChild(first,"display-scale-DP-1-1.5");
        verify(one.selected); verify(!half.selected);
        mouseClick(half);
        verify(one.selected); verify(!half.selected);
        first.currentScale = 1.5;
        verify(!one.selected); verify(half.selected);
        compare(half.backgroundColor,theme.colors.accent);
        verify(findChild(second,"display-scale-HDMI-A-1-2").selected);
    }
    function test_busy_disables_changes() {
        theme.actionBusy = true;
        const button = findChild(first,"display-scale-DP-1-2");
        verify(!button.enabled); mouseClick(button); compare(theme.commands.length,0);
    }
    function test_adjusted_scale_shows_actual_value() {
        first.currentScale = 1.6666666;
        compare(findChild(first,"display-scale-current-DP-1").text,"Scaling · current 1.67×");
        verify(!findChild(first,"display-scale-DP-1-1.75").selected);
    }
    function test_narrow_width_wraps_without_clipping() {
        first.width = 180;
        wait(30);
        const last = findChild(first,"display-scale-DP-1-2");
        verify(last.y > 0);
        verify(first.height >= last.mapToItem(first,0,last.height).y);
        verify(last.x + last.width <= first.width);
    }
}

import QtQuick

QtObject {
    id: state
    required property string backendDir
    property bool active: false
    property string month: Qt.formatDate(new Date(), "yyyy-MM")
    property string profile: ""
    property bool available: false
    property bool loaded: false
    property var calendars: []
    property var events: []
    property var failures: []
    property var calendarLinks: []
    property var taskPairs: []
    property bool limited: false
    property bool pending: false
    property string submittedMonth: ""
    readonly property bool busy: backend.busy
    readonly property bool writingEvent: backend.action === "create" || backend.action === "update"
    readonly property bool savingEvent: busy && writingEvent
    readonly property string error: backend.error && !writingEvent && backend.action !== "set-link" ? (backend.action === "edit"
        ? qsTranslate("Spectrum", "Could not open the event for editing.")
        : qsTranslate("Spectrum", "Could not read Evolution calendars. Open Evolution to check your accounts.")) : ""
    readonly property string saveError: !writingEvent || !backend.error ? ""
        : backend.error === "calendar_read_only" ? qsTranslate("Spectrum", "This calendar is read-only. Choose another calendar.")
        : backend.error === "event_requires_evolution" ? qsTranslate("Spectrum", "Open this event in Evolution to edit it.")
        : backend.error === "event_changed" ? qsTranslate("Spectrum", "This event changed. Close the editor and reopen the event.")
        : backend.error === "invalid_event_time" ? qsTranslate("Spectrum", "Enter valid times on this date, with the end after the start.")
        : qsTranslate("Spectrum", "Could not confirm that the event was saved. Check the calendar before trying again.")
    signal launchRequested(string uri)
    signal eventSaved()
    signal eventEditorRequested(var event)
    signal linksChanged()
    signal linkedTasksChanged()
    readonly property string linkError: backend.action !== "set-link" || !backend.error ? ""
        : backend.error === "calendar_link_in_use" ? qsTranslate("Spectrum", "That calendar or project already has a link.")
        : backend.error === "calendar_read_only" ? qsTranslate("Spectrum", "Choose a calendar you can edit.")
        : backend.error === "calendar_sync_busy" ? qsTranslate("Spectrum", "Calendar sync is running. Try again in a moment.")
        : qsTranslate("Spectrum", "Could not change the calendar link.")

    function refresh(): void {
        pending = true;
        if (active && !busy) delay.restart();
    }
    function select(uid, selected): void {
        if (busy || !active) return;
        pending = false;
        submittedMonth = month;
        backend.call("set-selection", {uid:uid,selected:selected,month:month,profile:profile});
    }
    function setLink(calendar, project, enabled): void {
        if (busy || !active || !profile) return;
        backend.call("set-link", {calendar:calendar,project:project,enabled:enabled,profile:profile});
    }
    function openEvent(event): void {
        if (busy || !active) return;
        backend.call("open", {source_uid:event.source_uid,uid:event.uid,recurrence_id:event.recurrence_id || ""});
    }
    function editEvent(event): void {
        if (busy || !active) return;
        backend.call("edit", {source_uid:event.source_uid,uid:event.uid,recurrence_id:event.recurrence_id || ""});
    }
    function saveEvent(event): void {
        if (busy || !active) return;
        backend.call(event.uid ? "update" : "create", event);
    }
    function clearSaveError(): void {
        if (!busy && writingEvent) backend.error = "";
    }
    onMonthChanged: { events = []; refresh(); }
    onProfileChanged: { calendarLinks = []; taskPairs = []; refresh(); }
    onActiveChanged: {
        if (active) refresh();
        else { pending = false; delay.stop(); events = []; }
    }
    Component.onCompleted: if (active) refresh()
    property Timer delay: Timer {
        interval: 120
        onTriggered: {
            if (!state.active || state.busy) return;
            state.pending = false;
            state.submittedMonth = state.month;
            backend.call("snapshot", {month:state.month,profile:state.profile});
        }
    }
    property Timer poll: Timer {
        interval: state.calendarLinks.length ? 12000 : 60000
        repeat: true
        running: state.active
        onTriggered: state.refresh()
    }
    property BackendRequest backend: BackendRequest {
        executable: state.backendDir + "/calendar-adapter"
        onBusyChanged: if (!busy && state.pending && state.active) state.delay.restart()
        onCompleted: result => {
            if (!state.active) return;
            if (result.link_changed) {
                state.linksChanged();
                state.refresh();
                return;
            }
            if (result.created || result.updated) {
                state.eventSaved();
                state.refresh();
                return;
            }
            if (result.editor) { state.eventEditorRequested(result.editor); return; }
            if (result.uri) { state.launchRequested(result.uri); return; }
            if (result.month !== state.month) { state.pending = true; return; }
            state.available = result.available === true;
            state.loaded = true;
            const sources = result.calendars || [];
            if (JSON.stringify(state.calendars) !== JSON.stringify(sources)) state.calendars = sources;
            state.events = result.events || [];
            state.failures = result.errors || [];
            state.limited = result.limited === true;
            if ((result.profile || "") === state.profile) {
                state.calendarLinks = result.links || [];
                const pairs = result.pairs || [];
                if (JSON.stringify(state.taskPairs) !== JSON.stringify(pairs)) {
                    state.taskPairs = pairs;
                    state.linkedTasksChanged();
                }
            }
        }
    }
}

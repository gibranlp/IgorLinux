import QtQuick

// Carga la escena de Igor solo si hay GPU y runtime; `fallback` avisa cuándo toca mostrar la versión anterior.
Loader {
    id: loader
    required property var colors
    property string mode: "igor"
    property bool running: false
    property int bookmark: 0
    signal chapterReached(int stop)
    readonly property bool gpu: GraphicsInfo.api !== GraphicsInfo.Unknown && GraphicsInfo.api !== GraphicsInfo.Software
    readonly property bool live: !!item && item.ready
    readonly property bool fallback: GraphicsInfo.api === GraphicsInfo.Software
        || status === Loader.Error || (!!item && item.failed)
    active: gpu
    onActiveChanged: load()
    Component.onCompleted: load()
    function load(): void {
        if (active && !item)
            setSource("ScreensaverIgor.qml", {colors: loader.colors, mode: loader.mode});
    }
    onLoaded: {
        item.colors = Qt.binding(() => loader.colors);
        item.mode = Qt.binding(() => loader.mode);
        item.bookmark = Qt.binding(() => loader.bookmark);
        item.chapterReached.connect(loader.chapterReached);
        item.running = Qt.binding(() => loader.running);
    }
}

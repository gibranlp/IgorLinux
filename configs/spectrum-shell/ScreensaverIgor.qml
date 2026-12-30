import QtQuick
import Spectrum.Igor 1.0 as Runtime
import "ShellPalette.js" as ShellPalette
import "ScreensaverAscii.js" as Ascii

// Motor de caracteres de los protectores Igor, Matrix, Questline Atlas y Black Hole. Igor solo sale en el suyo y cayendo al hoyo.
Item {
    id: scene
    required property var colors
    property string mode: "igor"
    property bool running: false
    readonly property bool animating: running && visible
    property real elapsed: 0
    property int firstOutfit: 0
    readonly property var outfits: ["none"].concat(Runtime.RuntimeInfo.freeOutfitIds)
    // Igor cambia de ropa mientras está escondido.
    readonly property real visitLength: 16
    readonly property real stayLength: 15.4
    readonly property real enterLength: 1.3
    readonly property int visit: Math.floor(elapsed / visitLength)
    readonly property real visitTime: elapsed - visit * visitLength
    readonly property string outfit: outfits[(firstOutfit + visit) % outfits.length]
    readonly property real presence: ease(visitTime / enterLength) * ease((stayLength - visitTime) / enterLength)
    readonly property bool failed: cellPass.status === ShaderEffect.Error || glyphPass.status === ShaderEffect.Error
    readonly property bool ready: glyphAtlas.ready && !failed

    readonly property int cellHeight: Math.max(12, Math.round(5 + Math.min(width, height) / 135))
    readonly property int cellWidth: Math.round(cellHeight * 0.58)
    readonly property int columns: Math.max(1, Math.ceil(width / cellWidth))
    readonly property int rows: Math.max(1, Math.ceil(height / cellHeight))
    // Orden fijo que esperan los shaders: 16 densidades, 4 trazos, 6 símbolos del mapa, la lluvia y al final la frase.
    readonly property string glyphs: " .:-=+?x7$#%&8@M" + "-\\|/" + "~^*o\"Y"
        + "0123456789ABCDEFGHJKLNPRTUVXYZ<>*+=$#ｱｲｳｴｵｶｷｸｹｺｻｼｽｾｿﾀﾁﾂﾃﾄﾅﾆﾇﾈﾉ" + phrase

    property color background: colors.background
    property color foreground: colors.foreground
    property color accent: ShellPalette.accent(colors, "accent")
    property color secondary: ShellPalette.accent(colors, "accent_alt")
    property color blend: ShellPalette.accent(colors, "accent_4")
    Behavior on background { ColorAnimation { duration: 1800 } }
    Behavior on foreground { ColorAnimation { duration: 1800 } }
    Behavior on accent { ColorAnimation { duration: 1800 } }
    Behavior on secondary { ColorAnimation { duration: 1800 } }
    Behavior on blend { ColorAnimation { duration: 1800 } }

    // El viajero se queda en cada parada mientras se cuenta su parte del libro; la cámara va con él.
    readonly property bool atlas: mode === "atlas"
    readonly property real stopSpacing: 0.82
    readonly property var moment: atlas ? Ascii.moment(elapsed) : ({ stop: 0, page: 0, typed: 0, act: 0, walk: 0 })
    readonly property int currentStop: moment.stop
    readonly property int page: moment.page
    readonly property int typed: moment.typed
    readonly property real travelerX: (currentStop + ease(moment.walk)) * stopSpacing
    readonly property real cameraX: travelerX - width / Math.max(1, height) * 0.46
    readonly property var chapter: storyAt(currentStop)
    // Parada y página salen del mismo instante; por separado, al cambiar de parada se desfasan.
    readonly property string pageText: storyAt(moment.stop).pages[moment.page]
    readonly property string pageProgress: Ascii.progress(moment.stop, moment.page)
    // La siguiente vez arranca al principio del capítulo que se quedó a medias.
    property int bookmark: 0
    readonly property int chapterStop: Ascii.chapterStart(currentStop)
    signal chapterReached(int stop)
    onChapterStopChanged: if (running && atlas) chapterReached(chapterStop)

    // Matrix: de vez en cuando uno de los chorros baja deletreando la frase.
    readonly property string phrase: "IGOR LINUX"
    readonly property real phraseInterval: 45
    readonly property int phraseTurn: Math.floor(elapsed / phraseInterval)
    readonly property real phraseTime: elapsed - phraseTurn * phraseInterval
        - (phraseTurn === 0 ? 4 : 2 + 26 * chance(phraseTurn, 50))
    readonly property int phraseColumn: Math.floor(columns * (0.12 + 0.76 * chance(phraseTurn, 51)))
    // Fila de la última letra; al terminar ya salieron de la pantalla la frase y su estela.
    readonly property real phraseHead: mode === "matrix" && phraseTime >= 0 && phraseTime < 13
        ? phraseTime / 13 * (rows + phrase.length + 26) : -1

    // Black Hole: tres turnos de planetas y tres de Igor; cada Igor trae otra ropa, otro tamaño y otro rumbo.
    readonly property bool blackHole: mode === "blackhole"
    readonly property real fallLength: 21
    readonly property int fallCount: Math.floor(elapsed / (fallLength / 3))
    readonly property var bodies: blackHole
        ? [0, 1, 2, 3, 4, 5].map(slot => fallingBody(slotNumber(slot % 3), slot > 2)) : []
    // Los mundos de Interstellar llegan de uno en uno, le dan vuelta y media al hoyo y se van.
    readonly property var worlds: [
        { name: "MILLER'S PLANET", size: 1.2, lean: 0.20 },
        { name: "MANN'S PLANET", size: 1.5, lean: -0.14 },
        { name: "EDMUNDS' PLANET", size: 1.1, lean: 0.10 }
    ]
    // El shader aleja la cámara igual en pantallas angostas.
    readonly property real spaceScale: Math.max(1, 1.45 * art.height / Math.max(1, art.width))
    readonly property real worldInterval: 120
    readonly property real worldStay: 84
    readonly property int worldTurn: Math.floor(elapsed / worldInterval)
    readonly property int worldIndex: worldTurn % worlds.length
    readonly property var orbiter: blackHole ? orbitAt(elapsed - worldTurn * worldInterval - 1) : null
    property real chanceSeed: 0
    // Baraja de ropa: nadie repite hasta que ya cayeron todos los atuendos.
    property var wardrobe: outfits

    clip: true

    function slotNumber(slot): int { return fallCount - (fallCount - slot + 3) % 3; }
    function chance(number, salt): real {
        const value = Math.sin(number * 127.1 + salt * 311.7 + chanceSeed * 74.7) * 43758.5453;
        return value - Math.floor(value);
    }
    function floatingOutfit(number): string {
        return wardrobe[((number % wardrobe.length) + wardrobe.length) % wardrobe.length];
    }
    function shuffled(list): var {
        const deck = list.slice();
        for (let last = deck.length - 1; last > 0; --last) {
            const pick = Math.floor(Math.random() * (last + 1));
            [deck[last], deck[pick]] = [deck[pick], deck[last]];
        }
        return deck;
    }
    // Lugar del mundo en turno y dónde se ve en pantalla. Usa la misma cámara que el shader.
    function orbitAt(life): var {
        if (life <= 0 || life >= worldStay) return null;
        const world = worlds[worldIndex];
        const along = life / worldStay;
        // Lejos va despacio y cerca va rápido; entra por la izquierda y pasa primero por atrás.
        const angle = Math.PI * (0.5 + 3 * (along - 0.4 * Math.sin(along * 2 * Math.PI) / (2 * Math.PI)));
        const radius = 10.8 + 12 * (1 - ease(life / 11)) + 12 * ease((life - worldStay + 11) / 11);
        const azimuth = elapsed * 0.012, tilt = 0.135 + 0.055 * Math.sin(elapsed * 0.07), roll = -0.13 + 0.03 * Math.sin(elapsed * 0.05);
        const eye = Qt.vector3d(Math.cos(azimuth) * Math.cos(tilt), Math.sin(tilt), Math.sin(azimuth) * Math.cos(tilt));
        const right = eye.times(-1).crossProduct(Qt.vector3d(0, 1, 0)).normalized();
        const up = right.crossProduct(eye.times(-1));
        // Al frente pasa un poco abajo del centro para no tapar el hoyo.
        const near = eye.times(Math.cos(0.19)).minus(up.times(Math.sin(0.19)));
        const side = right.times(-0.88 * Math.cos(world.lean)).plus(up.times(Math.sin(world.lean)));
        const place = near.times(Math.cos(angle)).plus(side.times(Math.sin(angle))).times(radius);
        const seen = place.minus(eye.times(17));
        const depth = Math.max(0.1, -seen.dotProduct(eye));
        // De frente se achica un poco para no llenar la pantalla.
        const size = world.size * Math.min(1, seen.length() / 13) * ease(life / 4) * ease((worldStay - life) / 4);
        const flatX = seen.dotProduct(right) / depth / 1.12, flatY = seen.dotProduct(up) / depth / 1.12;
        const x = flatX * Math.cos(roll) + flatY * Math.sin(roll), y = flatY * Math.cos(roll) - flatX * Math.sin(roll);
        // La luz se dobla y la imagen se ve más afuera de donde está el mundo; el nombre la sigue.
        const spread = Math.hypot(flatX, flatY) * 1.12;
        const around = Math.acos(Math.max(-1, Math.min(1, place.dotProduct(eye) / place.length())));
        const bend = spread < 0.05 ? 1 : Math.tan(Math.min(1.2, Math.atan(spread) + Math.tan(Math.min(1.45, around / 2)) / 17)) / spread;
        return {
            bend, place: Qt.vector4d(place.x, place.y, place.z, size), radius, depth, x, y, reach: size / depth / 1.12,
            // Detrás del hoyo la imagen se estira en arco y el nombre ya no tendría a qué apuntar.
            clear: depth < 15 ? 1 : ease((Math.hypot(x, y) - 0.36) / 0.14)
        };
    }
    function fallingBody(number, cat): var {
        const salt = cat ? 20 : 0;
        const delay = number === 0 ? 0 : 3 * chance(number, salt + 1);
        const life = elapsed - number * fallLength / 3 - delay;
        const left = Math.max(0.0001, 1 - Math.max(0, Math.min(1, life / (fallLength - delay))));
        // La espiral gira cada vez más rápido, pero se acerca al horizonte con calma para que se vea cómo se lo traga.
        const radius = 1 + 12.5 * Math.pow(left, 0.7);
        const turn = 4.6 * (1 - Math.pow(left, 0.325));
        // Entra por cualquier lado menos junto a la cámara, y desde ahí la órbita puede ir a cualquier rumbo.
        const side = number * fallLength / 3 * 0.012 + 1.25 + chance(number, salt + 2) * 3.78;
        const height = (chance(number, salt + 3) - 0.5) * (cat ? 1.7 : 1.1);
        const heading = 6.2832 * chance(number, salt + 4);
        const start = Qt.vector3d(Math.cos(side) * Math.cos(height), Math.sin(height), Math.sin(side) * Math.cos(height));
        const east = Qt.vector3d(-Math.sin(side), 0, Math.cos(side));
        const north = Qt.vector3d(-Math.cos(side) * Math.sin(height), Math.cos(height), -Math.sin(side) * Math.sin(height));
        const course = east.times(Math.cos(heading)).plus(north.times(Math.sin(heading)));
        const place = start.times(Math.cos(turn)).plus(course.times(Math.sin(turn))).times(radius);
        // Solo uno de cada quince Igors, más o menos, llega gigante.
        const giant = chance(number, 41) < 0.07;
        const size = cat ? (giant ? 3.3 : 1.3) + (giant ? 1 : 1.4) * chance(number, salt + 5) : 0.4 + 1.1 * Math.pow(chance(number, salt + 5), 2);
        // Si pasa cerca de la cámara se achica para que no tape toda la pantalla.
        const camera = Qt.vector3d(17 * Math.cos(elapsed * 0.012), 2.3, 17 * Math.sin(elapsed * 0.012));
        const fit = Math.min(1, camera.minus(place).length() / 11);
        // Entre más grande, desde más lejos empieza a escurrirse; al llegar al horizonte ya no queda nada.
        const drain = ease((radius - 1) / (1.2 + 0.9 * size));
        const absent = life <= 0 || size * drain < 0.02 || cat && number !== 0 && chance(number, 40) < 0.78;
        return {
            number, radius, size,
            place: Qt.vector4d(place.x, place.y, place.z, size * fit * drain * ease(life / 2.8)),
            kind: absent ? -1 : cat ? 10 + (number % 3 + 3) % 3 : Math.floor(chance(number, 6) * 4)
        };
    }
    // Misma curva que routeY en el shader.
    function routeY(x): real { return 0.62 + 0.06 * Math.sin(x * 1.9) + 0.03 * Math.sin(x * 4.3 + 1); }
    function storyAt(stop): var { return Ascii.storyAt(stop); }

    function ease(value): real {
        const bounded = Math.max(0, Math.min(1, value));
        return bounded * bounded * (3 - 2 * bounded);
    }
    function advance(seconds): void {
        // Tras cuatro horas vuelve a empezar para que el shader no pierda precisión.
        if (animating) elapsed = (elapsed + Math.max(0, Math.min(0.1, seconds))) % 14400;
    }
    onRunningChanged: if (running) {
        elapsed = atlas ? Ascii.arrivals[Ascii.chapterStart(bookmark)] : 0;
        firstOutfit = Math.floor(Math.random() * outfits.length);
        chanceSeed = Math.random();
        wardrobe = shuffled(outfits);
    }

    Item {
        id: art
        width: scene.columns * scene.cellWidth
        height: scene.rows * scene.cellHeight
        Loader {
            anchors.fill: parent
            active: scene.mode === "igor"
            sourceComponent: Item {
                Runtime.IgorIllustration {
                    objectName: "screensaver-igor"
                    width: Math.min(scene.width * 0.82, scene.height * 1.42)
                    height: width * 164 / 400
                    x: (scene.width - width) / 2
                    y: scene.height + 2 - height * (scene.presence * 1.22 - 0.22)
                    active: scene.animating
                    outfitSelection: ({mode: "manual", outfitId: scene.outfit})
                    headphonesColor: scene.accent
                    headphonesHighlight: scene.secondary
                    headTilt: 5 * Math.sin(scene.elapsed * 0.7)
                    headLift: 4 * Math.sin(scene.elapsed * 0.5)
                    breath: 0.5 + 0.5 * Math.sin(scene.elapsed * 1.5)
                    gazing: true
                    gaze: Qt.point(Math.sin(scene.elapsed * 0.6), 0.35 * Math.sin(scene.elapsed * 0.43))
                    blink: scene.elapsed % 4.7 > 4.55 ? 1 : 0
                }
            }
        }
        Repeater {
            model: scene.stopsInView
            ScreensaverLandmark {
                required property int index
                readonly property int stop: scene.stopFor(index)
                readonly property var entry: scene.storyAt(stop)
                readonly property real worldX: stop * scene.stopSpacing
                objectName: "screensaver-landmark-" + index
                kind: entry.art
                growth: entry.growth ?? 1
                clock: scene.elapsed
                // Adelante todavía no pasa nada; atrás ya terminó de pasar.
                active: stop === scene.currentStop
                act: stop < scene.currentStop ? 99 : active ? scene.moment.act : 0
                height: scene.height * (["tree", "council"].includes(kind) ? 0.47 : 0.32)
                width: height
                x: (worldX - scene.cameraX) * scene.height - width / 2
                y: scene.routeY(worldX) * scene.height - height - scene.cellHeight * 0.8
                visible: stop >= 0
                // Sale de la niebla conforme se acerca el viajero.
                opacity: scene.ease(1.25 - (worldX - scene.travelerX) / 0.55)
            }
        }
    }
    // Cada parada conserva su dibujo mientras cruza la pantalla; solo se anima la que se está contando.
    readonly property int stopsInView: atlas ? Math.ceil(width / Math.max(1, height) / stopSpacing) + 2 : 0
    readonly property int firstStop: Math.floor(cameraX / stopSpacing)
    function stopFor(slot): int {
        const count = Math.max(1, stopsInView);
        return firstStop + ((slot - firstStop) % count + count) % count;
    }
    Item {
        id: floatingArt
        width: art.width
        height: art.height
        Loader {
            anchors.fill: parent
            active: scene.blackHole
            sourceComponent: Item {
                Repeater {
                    model: 3
                    // Cada Igor ocupa un cuarto de la textura.
                    Item {
                        id: berth
                        required property int index
                        readonly property int number: scene.slotNumber(index)
                        readonly property bool falling: scene.bodies.length > 0 && scene.bodies[index + 3].kind >= 0
                        x: index % 2 * width
                        y: Math.floor(index / 2) * height
                        width: floatingArt.width / 2
                        height: floatingArt.height / 2
                        clip: true
                        Runtime.IgorIllustration {
                            objectName: "screensaver-igor"
                            // El retrato completo ocupa 400 × 262 unidades contando gorros y barbilla.
                            width: 0.94 * Math.min(berth.width, berth.height * 400 / 262)
                            height: width * 164 / 400
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: -width * 11 / 400
                            visible: berth.falling
                            showPaws: false
                            active: scene.animating && berth.falling
                            outfitSelection: ({mode: "manual", outfitId: scene.floatingOutfit(berth.number)})
                            headphonesColor: scene.accent
                            headphonesHighlight: scene.secondary
                            gazing: true
                            gaze: Qt.point(Math.sin(scene.elapsed * 0.9 + berth.index * 2), 0.5 * Math.cos(scene.elapsed * 0.7 + berth.index))
                            blink: (scene.elapsed + berth.index * 1.3) % 3.9 > 3.75 ? 1 : 0
                        }
                    }
                }
            }
        }
    }
    ShaderEffectSource {
        id: artTexture
        sourceItem: scene.blackHole ? floatingArt : art
        hideSource: true
        visible: false
        textureSize: Qt.size(scene.columns * 4, scene.rows * 4)
    }
    Canvas {
        id: glyphAtlas
        objectName: "screensaver-ascii-atlas"
        property bool ready: false
        width: scene.glyphs.length * scene.cellWidth
        height: scene.cellHeight
        renderStrategy: Canvas.Immediate
        onAvailableChanged: if (available) requestPaint()
        onWidthChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.fillStyle = "white";
            ctx.font = "bold " + Math.round(scene.cellHeight * 0.92) + "px \"DejaVu Sans Mono\", monospace";
            ctx.textAlign = "center";
            ctx.textBaseline = "middle";
            for (let index = 0; index < scene.glyphs.length; index++)
                ctx.fillText(scene.glyphs[index], (index + 0.5) * scene.cellWidth, scene.cellHeight * 0.52);
        }
        onPainted: { ready = true; atlasTexture.scheduleUpdate(); }
    }
    ShaderEffectSource {
        id: atlasTexture
        sourceItem: glyphAtlas
        hideSource: true
        live: false
        visible: false
        smooth: false
    }
    ShaderEffect {
        id: cellPass
        width: scene.columns
        height: scene.rows
        blending: false
        property var art: artTexture
        property real elapsed: scene.elapsed
        property real sceneKind: scene.atlas ? 2 : scene.mode === "matrix" ? 1 : 0
        property real cameraX: scene.cameraX
        property real travelerX: scene.travelerX
        property real rainGlyphs: scene.glyphs.length - 26 - scene.phrase.length
        property real phraseLetters: scene.phrase.length
        property real phraseColumn: scene.phraseColumn
        property real phraseHead: scene.phraseHead
        property size grid: Qt.size(scene.columns, scene.rows)
        property size cell: Qt.size(scene.cellWidth, scene.cellHeight)
        property color backgroundColor: scene.background
        property color foregroundColor: scene.foreground
        property color accentColor: scene.accent
        property color secondaryColor: scene.secondary
        property color blendColor: scene.blend
        property vector4d bodyA: scene.bodies.length ? scene.bodies[0].place : Qt.vector4d(0, 0, 0, 0)
        property vector4d bodyB: scene.bodies.length ? scene.bodies[1].place : Qt.vector4d(0, 0, 0, 0)
        property vector4d bodyC: scene.bodies.length ? scene.bodies[2].place : Qt.vector4d(0, 0, 0, 0)
        property vector4d bodyD: scene.bodies.length ? scene.bodies[3].place : Qt.vector4d(0, 0, 0, 0)
        property vector4d bodyE: scene.bodies.length ? scene.bodies[4].place : Qt.vector4d(0, 0, 0, 0)
        property vector4d bodyF: scene.bodies.length ? scene.bodies[5].place : Qt.vector4d(0, 0, 0, 0)
        property vector3d planetKinds: scene.bodies.length
            ? Qt.vector3d(scene.bodies[0].kind, scene.bodies[1].kind, scene.bodies[2].kind) : Qt.vector3d(-1, -1, -1)
        property vector3d igorKinds: scene.bodies.length
            ? Qt.vector3d(scene.bodies[3].kind, scene.bodies[4].kind, scene.bodies[5].kind) : Qt.vector3d(-1, -1, -1)
        property vector4d orbiter: scene.orbiter ? scene.orbiter.place : Qt.vector4d(0, 0, 0, 0)
        property real orbiterKind: scene.worldIndex
        fragmentShader: scene.blackHole ? "screensaver-ascii-blackhole.frag.qsb" : "screensaver-ascii-cells.frag.qsb"
    }
    ShaderEffectSource {
        id: cellTexture
        sourceItem: cellPass
        hideSource: true
        visible: false
        smooth: false
        textureSize: Qt.size(scene.columns, scene.rows)
    }
    ShaderEffect {
        id: glyphPass
        width: art.width
        height: art.height
        property var cells: cellTexture
        property var atlas: atlasTexture
        property real slots: scene.glyphs.length
        property size grid: Qt.size(scene.columns, scene.rows)
        property color backgroundColor: scene.background
        fragmentShader: "screensaver-ascii-glyphs.frag.qsb"
    }
    component Caption: Rectangle {
        property alias text: label.text
        property alias ink: label.color
        width: label.implicitWidth + scene.cellWidth * 2
        height: label.implicitHeight + scene.cellHeight * 0.5
        color: Qt.alpha(scene.background, 0.88)
        Text {
            id: label
            anchors.centerIn: parent
            textFormat: Text.PlainText
            font { family: "DejaVu Sans Mono"; pixelSize: Math.round(scene.cellHeight * 1.15); bold: true }
        }
    }
    Repeater {
        model: scene.stopsInView
        Caption {
            required property int index
            readonly property int stop: scene.stopFor(index)
            readonly property real worldX: stop * scene.stopSpacing
            visible: stop >= 0
            text: (stop === scene.currentStop ? "[*] " : "[o] ") + scene.storyAt(stop).place
            ink: stop === scene.currentStop ? scene.accent : scene.foreground
            opacity: stop <= scene.currentStop ? 1 : 0.45
            x: (worldX - scene.cameraX) * scene.height - width / 2
            y: scene.routeY(worldX) * scene.height + scene.cellHeight * 1.4
        }
    }
    Caption {
        objectName: "screensaver-world"
        readonly property var orb: scene.orbiter || ({ x: 0, y: 0, bend: 1, reach: 0, clear: 0 })
        visible: orb.clear > 0
        text: scene.worlds[scene.worldIndex].name
        ink: scene.foreground
        opacity: 0.85 * orb.clear
        x: art.width / 2 + orb.x * orb.bend / scene.spaceScale * art.height - width / 2
        y: Math.min(scene.height - height, art.height * (0.5 - (orb.y * orb.bend - orb.reach) / scene.spaceScale) + scene.cellHeight * 0.4)
    }
    Rectangle {
        objectName: "screensaver-story"
        visible: scene.atlas
        readonly property real margin: scene.cellHeight
        readonly property real letter: storyMetrics.advanceWidth / Ascii.storyColumns
        readonly property int columns: Math.max(16, Math.min(Ascii.storyColumns,
            Math.floor((scene.width - scene.cellWidth * 10 - margin * 2) / letter)))
        readonly property var lines: Ascii.wrap(scene.pageText, columns)
        width: Math.ceil(columns * letter) + margin * 2
        height: storyText.y + Math.max(Ascii.storyRows, lines.length) * storyText.lineHeight + margin * 0.8
        x: (scene.width - width) / 2
        y: scene.height - height - scene.cellHeight * 3
        color: Qt.alpha(scene.background, 0.9)
        TextMetrics { id: storyMetrics; text: "M".repeat(Ascii.storyColumns); font { family: "DejaVu Sans Mono"; pixelSize: Math.round(scene.cellHeight * 1.8) } }
        Text {
            id: storyTitle
            x: parent.margin
            y: parent.margin * 0.7
            width: parent.width - parent.margin * 3 - storyProgress.width
            elide: Text.ElideRight
            text: scene.chapter.chapter
            textFormat: Text.PlainText
            color: scene.accent
            font { family: "DejaVu Sans Mono"; pixelSize: storyMetrics.font.pixelSize; bold: true }
        }
        Text {
            id: storyProgress
            anchors { right: parent.right; rightMargin: parent.margin; verticalCenter: storyTitle.verticalCenter }
            text: scene.pageProgress
            textFormat: Text.PlainText
            color: scene.secondary
            font { family: "DejaVu Sans Mono"; pixelSize: Math.round(scene.cellHeight * 1.15); bold: true }
        }
        Text {
            id: storyText
            objectName: "screensaver-story-text"
            x: parent.margin
            y: storyTitle.y + storyTitle.height + parent.margin * 0.6
            text: parent.lines.join("\n").slice(0, scene.typed) + (scene.elapsed % 1 < 0.5 ? "_" : "")
            textFormat: Text.PlainText
            color: scene.foreground
            font { family: "DejaVu Sans Mono"; pixelSize: storyMetrics.font.pixelSize }
            lineHeightMode: Text.FixedHeight
            lineHeight: Math.round(font.pixelSize * 1.4)
        }
    }
    FrameAnimation {
        objectName: "screensaver-igor-clock"
        running: scene.animating
        onTriggered: scene.advance(frameTime)
    }
}

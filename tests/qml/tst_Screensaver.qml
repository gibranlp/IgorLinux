import QtQuick
import QtTest
import "../../configs/spectrum-shell" as Shell
import "../../configs/spectrum-shell/ScreensaverAscii.js" as Ascii

Item {
    width: 600; height: 700
    Shell.ScreensaverState { id: saverState }
    QtObject { id: selectedPlayer; property bool isPlaying: false }
    QtObject { id: videoPlayer; property bool isPlaying: false; property bool canControl: false }
    QtObject { id: videoWindow; property bool fullscreen: false }
    Shell.ScreensaverActivity { id: activity; players: [selectedPlayer, videoPlayer]; windows: [videoWindow] }
    QtObject {
        id: theme
        property var colors: ({foreground: "#eeeeee", background: "#111111", surface_alt: "#333333", accent: "#66ccee", muted: "#aaaaaa"})
        property string fontFamily: "sans-serif"
        property int fontSize: 14
        property bool actionBusy: false
        property bool screensaverBusy: false
        property string screensaverError: ""
        property var screensaverSettings: ({enabled: true, timeout: 180})
        property var commands: []
        function configureScreensaver(key, value) { commands = commands.concat([[key, value]]); }
        function previewScreensaver() { commands = commands.concat([["preview"]]); }
    }
    Shell.ScreensaverControls { id: controls; width: 400; theme: theme }
    Shell.ScreensaverScene {
        id: scene
        y: 490; width: 600; height: 210
        colors: theme.colors
    }
    Shell.ScreensaverAscii {
        id: ascii
        width: 600; height: 395
        colors: theme.colors
        effect: "igor"
        visible: false
    }
    Shell.ScreensaverIgor {
        id: igorScene
        width: 600; height: 395
        colors: theme.colors
        visible: false
    }
    Shell.ScreensaverIgorLoader {
        id: igorLoader
        width: 600; height: 395
        colors: theme.colors
        visible: false
    }
    TestCase {
        name: "Screensaver"
        when: windowShown
        function init() {
            saverState.dismiss(); saverState.enabled = true; saverState.blocked = false;
            saverState.idle = false; saverState.armed = true; saverState.sessionAllowed = true;
            theme.commands = []; theme.screensaverBusy = false;
            theme.screensaverSettings = {enabled: true, timeout: 180};
            scene.running = false; scene.visible = true;
            ascii.running = false; ascii.visible = false;
            selectedPlayer.isPlaying = false; videoPlayer.isPlaying = false; videoWindow.fullscreen = false;
            activity.players = [selectedPlayer, videoPlayer]; activity.windows = [videoWindow];
        }
        function test_requires_real_idle_for_automatic_start() {
            verify(!saverState.start(false)); saverState.idle = true;
            verify(saverState.start(false)); verify(saverState.active);
            saverState.idle = false; verify(!saverState.active);
        }
        function test_any_playing_player_blocks_even_with_paused_selected_player() {
            verify(!activity.blocked);
            videoPlayer.isPlaying = true;
            verify(activity.mediaPlaying); verify(activity.blocked);
            verify(!selectedPlayer.isPlaying); verify(!videoPlayer.canControl);
            videoPlayer.isPlaying = false;
            verify(!activity.blocked);
        }
        function test_fullscreen_blocks_even_without_media_metadata() {
            activity.players = []; videoWindow.fullscreen = true;
            verify(activity.fullscreenActive); verify(activity.blocked);
            videoWindow.fullscreen = false; verify(!activity.blocked);
        }
        function test_combined_guards_stay_blocked_until_both_clear() {
            videoWindow.fullscreen = true; videoPlayer.isPlaying = true;
            videoPlayer.isPlaying = false; verify(activity.blocked);
            videoWindow.fullscreen = false; verify(!activity.blocked);
            videoPlayer.isPlaying = true; activity.players = []; verify(!activity.blocked);
        }
        function test_playback_start_dismisses_an_existing_saver() {
            saverState.blocked = Qt.binding(() => activity.blocked);
            saverState.idle = true; verify(saverState.start(false));
            videoPlayer.isPlaying = true; verify(!saverState.active);
            verify(!saverState.start(false));
            videoPlayer.isPlaying = false; saverState.idle = false; saverState.idle = true;
            verify(saverState.start(false));
            saverState.blocked = false;
        }
        function test_manual_dismiss_waits_for_new_idle_cycle() {
            saverState.idle = true; verify(saverState.start(false)); saverState.dismiss();
            verify(!saverState.start(false)); saverState.idle = false; saverState.idle = true;
            verify(saverState.start(false));
        }
        function test_recording_or_gaming_block_idle_start_and_dismiss_active_saver() {
            saverState.idle = true;
            verify(saverState.start(false));
            saverState.blocked = true;
            verify(!saverState.active);
            verify(!saverState.start(false));
            verify(!saverState.start(true));
            saverState.blocked = false;
            saverState.idle = false;
            saverState.idle = true;
            verify(saverState.start(false));
        }
        function test_lock_and_inhibition_hide_active_saver() {
            verify(saverState.start(true)); saverState.sessionAllowed = false; verify(!saverState.active);
            verify(!saverState.start(true)); saverState.sessionAllowed = true; verify(saverState.start(true));
            saverState.blocked = true; verify(!saverState.active); verify(!saverState.start(true));
        }
        function test_disabled_allows_preview_but_not_automatic_start() {
            saverState.enabled = false; saverState.idle = true;
            verify(!saverState.start(false)); verify(saverState.start(true));
        }
        function test_settings_controls_send_actions_and_wait_for_saved_state() {
            mouseClick(findChild(controls, "screensaver-enabled"));
            compare(theme.commands[0], ["enabled", "off"]);
            verify(findChild(controls, "screensaver-enabled").checked);
            mouseClick(findChild(controls, "screensaver-timeout-300"));
            compare(theme.commands[1], ["timeout", 300]);
            mouseClick(findChild(controls, "screensaver-timeout-600"));
            compare(theme.commands[2], ["timeout", 600]);
            mouseClick(findChild(controls, "screensaver-timeout-900"));
            compare(theme.commands[3], ["timeout", 900]);
            compare(findChild(controls, "screensaver-branding-logo"), null);
            compare(findChild(controls, "screensaver-effect-rain"), null);
            compare(findChild(controls, "screensaver-effect-terminal"), null);
            mouseClick(findChild(controls, "screensaver-preview"));
            compare(theme.commands[4], ["preview"]);
            mouseClick(findChild(controls, "screensaver-effect-igor"));
            compare(theme.commands[5], ["effect", "igor"]);
            mouseClick(findChild(controls, "screensaver-effect-questline"));
            compare(theme.commands[6], ["effect", "questline"]);
            mouseClick(findChild(controls, "screensaver-effect-blackhole"));
            compare(theme.commands[7], ["effect", "blackhole"]);
        }
        function test_ascii_scenes_animate_and_use_only_ascii() {
            ascii.effect = "igor";
            ascii.renderFrame(1.3);
            const scrambled = ascii.planes.join("");
            ascii.renderFrame(6);
            const portrait = ascii.planes.join("");
            verify(scrambled !== portrait);
            verify(portrait.includes("SUBJECT:"));
            compare(ascii.planes[3].split("*").length - 1, 2);
            ascii.renderFrame(8.6);
            verify(!ascii.planes[3].includes("*"));
            compare(ascii.planes[2].split("\\__/").length - 1, 2);
            ascii.effect = "questline";
            ascii.renderFrame(7);
            const map = ascii.planes.join("");
            verify(map.includes("ASTERFALL"));
            verify(map.includes("[*]"));
            ascii.renderFrame(Ascii.arrivals[7] + 1);
            verify(ascii.planes.join("").includes("The Backlog made every beginning heavy."));
            for (const effect of ["igor", "questline", "blackhole"]) {
                ascii.effect = effect;
                for (const time of [0, 4.2, 12, 21, 34, 58]) {
                    ascii.renderFrame(time);
                    for (const plane of ascii.planes) {
                        verify(/^[\x20-\x7e\n]*$/.test(plane));
                        compare(plane.split("\n").length, 30);
                    }
                }
            }
            ascii.visible = true;
            ascii.running = true;
            if (!igorLoader.gpu) tryVerify(() => ascii.elapsed > 0);
            ascii.visible = false;
            verify(!ascii.animating);
        }
        function test_igor_changes_outfit_only_while_hidden() {
            verify(igorScene.outfits.includes("none"));
            verify(igorScene.outfits.includes("pirate"));
            igorScene.firstOutfit = 0;
            igorScene.mode = "igor";
            igorScene.elapsed = igorScene.visitLength / 2;
            compare(igorScene.presence, 1);
            const seen = [];
            let previous = igorScene.outfit;
            for (let time = 0; time < igorScene.visitLength * igorScene.outfits.length; time += 0.05) {
                igorScene.elapsed = time;
                if (igorScene.outfit !== previous && time > 0) verify(igorScene.presence < 0.02);
                previous = igorScene.outfit;
                if (!seen.includes(previous)) seen.push(previous);
            }
            compare(seen.length, igorScene.outfits.length);
        }
        function test_igor_only_appears_in_his_own_saver() {
            verify(findChild(igorScene, "screensaver-igor"));
            for (const mode of ["matrix", "atlas"]) {
                igorScene.mode = mode;
                tryVerify(() => findChild(igorScene, "screensaver-igor") === null);
            }
            igorScene.mode = "igor";
            tryVerify(() => findChild(igorScene, "screensaver-igor") !== null);
        }
        function test_black_hole_swallows_planets_and_random_igors() {
            igorScene.mode = "blackhole";
            tryVerify(() => findChild(igorScene, "screensaver-igor") !== null);
            igorScene.chanceSeed = 0.37;
            const cats = {};
            const planets = {};
            for (let time = 0; time < 280; time += 0.1) {
                igorScene.elapsed = time;
                compare(igorScene.bodies.length, 6);
                igorScene.bodies.forEach((body, slot) => {
                    if (body.kind < 0) return;
                    compare(body.kind >= 10, slot > 2);
                    if (body.kind >= 10) compare(body.kind - 10, slot - 3);
                    const tracks = slot > 2 ? cats : planets;
                    if (!tracks[body.number]) tracks[body.number] = {first: body};
                    else verify(body.radius <= tracks[body.number].last.radius);
                    tracks[body.number].last = body;
                });
            }
            const arrivals = Object.values(cats).map(track => track.first);
            verify(arrivals.length >= 3 && arrivals.length < Object.keys(planets).length / 2);
            let visits = 0;
            for (let number = 1; number <= 1000; number++) {
                igorScene.elapsed = number * 7 + 10;
                if (igorScene.fallingBody(number, true).kind >= 10) visits++;
            }
            verify(visits > 170 && visits < 270);
            const sizes = [];
            for (let number = 0; number < 1000; number++) sizes.push(igorScene.fallingBody(number, true).size);
            const giants = sizes.filter(size => size > 3).length;
            verify(giants > 30 && giants < 120);
            verify(Math.min(...sizes) < 1.4 && Math.max(...sizes) > 4);
            // Nadie desaparece de golpe: el tamaño baja poco a poco hasta casi nada.
            for (let number = 0; number < 30; number++) {
                let previous = -1;
                for (let time = number * 7 + 12; time <= number * 7 + 21; time += 0.05) {
                    igorScene.elapsed = time;
                    const body = igorScene.fallingBody(number, true);
                    if (previous >= 0) verify(Math.abs(previous - body.place.w) < 0.15);
                    previous = body.place.w;
                }
                verify(previous < 0.05);
                igorScene.elapsed = number * 7 + 20.995;
                compare(igorScene.fallingBody(number, true).kind, -1);
            }
            igorScene.mode = "igor";
        }
        function test_interstellar_worlds_orbit_one_at_a_time() {
            igorScene.mode = "blackhole";
            const label = findChild(igorScene, "screensaver-world");
            const names = [];
            let empty = 0;
            for (let turn = 0; turn < 3; turn++) {
                let behind = 0, front = 0, last = null;
                for (let time = 0; time < 120; time += 0.25) {
                    igorScene.elapsed = turn * 120 + time;
                    const orb = igorScene.orbiter;
                    if (!orb) { empty++; last = null; continue; }
                    // Siempre afuera del disco: gira, pero nunca cae.
                    verify(orb.radius > 10.5);
                    if (last) verify(Qt.vector3d(orb.place.x - last.x, orb.place.y - last.y, orb.place.z - last.z).length() < 1.6);
                    else verify(orb.place.w < 0.1 && orb.x < -0.89);
                    if (Math.abs(orb.x) < 0.1 && orb.depth > 17 && (!last || last.away !== true)) behind++;
                    if (Math.abs(orb.x) < 0.1 && orb.depth < 17 && (!last || last.close !== true)) front++;
                    if (orb.depth < 17) verify(Math.abs(orb.y) + orb.reach < 0.5);
                    if (Math.abs(orb.x) < 0.1 && orb.depth > 17) compare(orb.clear, 0);
                    last = {x: orb.place.x, y: orb.place.y, z: orb.place.z,
                        away: Math.abs(orb.x) < 0.1 && orb.depth > 17, close: Math.abs(orb.x) < 0.1 && orb.depth < 17};
                    if (orb.clear > 0 && !names.includes(label.text)) names.push(label.text);
                }
                compare(behind, 2);
                compare(front, 1);
            }
            compare(names, ["MILLER'S PLANET", "MANN'S PLANET", "EDMUNDS' PLANET"]);
            verify(empty > 300);
            igorScene.mode = "igor";
            compare(igorScene.orbiter, null);
        }
        function test_matrix_spells_the_phrase_only_now_and_then() {
            igorScene.mode = "matrix";
            compare(igorScene.glyphs.slice(-10), "IGOR LINUX");
            const columns = new Set();
            let visible = 0;
            let falls = 0;
            let previous = -1;
            for (let time = 0; time < 450; time += 0.1) {
                igorScene.elapsed = time;
                const head = igorScene.phraseHead;
                if (head >= 0) {
                    visible++;
                    if (previous < 0) falls++;
                    else verify(head > previous);
                    verify(igorScene.phraseColumn > 0 && igorScene.phraseColumn < igorScene.columns);
                    columns.add(igorScene.phraseColumn);
                } else if (previous >= 0) {
                    verify(previous - igorScene.phrase.length >= igorScene.rows);
                }
                previous = head;
            }
            compare(falls, 10);
            verify(columns.size > 3);
            verify(visible < 4500 / 3);
            igorScene.mode = "igor";
            igorScene.elapsed = 8;
            compare(igorScene.phraseHead, -1);
        }
        function test_black_hole_wardrobe_is_shuffled_without_repeats() {
            const deck = igorScene.shuffled(igorScene.outfits);
            compare(deck.slice().sort(), igorScene.outfits.slice().sort());
            const firsts = new Set();
            for (let index = 0; index < 60; index++) firsts.add(igorScene.shuffled(igorScene.outfits)[0]);
            verify(firsts.size > 3);
            igorScene.wardrobe = deck;
            const worn = new Set();
            for (let number = -2; number < deck.length - 2; number++) worn.add(igorScene.floatingOutfit(number));
            compare(worn.size, deck.length);
        }
        function test_atlas_tells_the_book_in_order() {
            igorScene.mode = "atlas";
            const places = [], chapters = [], told = [];
            let previous = -1;
            for (let time = 0; time < Ascii.bookSeconds + 5; time += 0.5) {
                igorScene.elapsed = time;
                verify(igorScene.travelerX >= previous);
                previous = igorScene.travelerX;
                const entry = igorScene.chapter;
                if (places[places.length - 1] !== entry.place) places.push(entry.place);
                if (chapters[chapters.length - 1] !== entry.chapter) chapters.push(entry.chapter);
                if (told[told.length - 1] !== igorScene.pageText) told.push(igorScene.pageText);
                // El dibujo de la parada actual siempre está puesto y cabe en la pantalla.
                const slots = [];
                for (let slot = 0; slot < igorScene.stopsInView; slot++) slots.push(igorScene.stopFor(slot));
                compare(new Set(slots).size, slots.length);
                const landmark = findChild(igorScene, "screensaver-landmark-" + slots.indexOf(igorScene.currentStop));
                compare(landmark.kind, entry.art);
                verify(landmark.opacity > 0.9 && landmark.y > 0);
                verify(typeof landmark["draw_" + landmark.kind] === "function", landmark.kind);
            }
            compare(places.length, Ascii.story.length + 1);
            compare(chapters.length, 16);
            compare(chapters[0], chapters[15]);
            const pages = Ascii.story.reduce((all, entry) => all.concat(entry.pages), []);
            compare(told, pages.concat([pages[0]]));
            const growth = Ascii.story.filter(entry => entry.growth).map(entry => entry.growth);
            verify(growth.length === 3 && growth[0] < growth[1] && growth[1] < growth[2]);
            igorScene.mode = "igor";
        }
        function test_atlas_leaves_time_to_read_each_page() {
            for (const entry of Ascii.story)
                for (const text of entry.pages) {
                    const lines = Ascii.wrap(text, Ascii.storyColumns);
                    compare(lines.join(" "), text);
                    verify(lines.length <= Ascii.storyRows, text);
                    verify(lines.every(line => line.length <= Ascii.storyColumns));
                    // Aun a 200 palabras por minuto sobran un par de segundos.
                    verify(Ascii.pageSeconds(text) > text.length / Ascii.typingSpeed + 3);
                    verify(Ascii.pageSeconds(text) > text.split(" ").length / 200 * 60 + 2, text);
                }
            compare(Ascii.progress(0, 0), "[#.......]");
            compare(Ascii.progress(2, 2), "[########]");
        }
        function test_atlas_landmarks_act_out_the_story() {
            const stage = createTemporaryObject(Qt.createComponent("../../configs/spectrum-shell/ScreensaverLandmark.qml"), igorScene.parent,
                { width: 120, height: 120, kind: "void", active: true, clock: 3 });
            verify(stage);
            for (const entry of Ascii.story) {
                stage.kind = entry.art;
                stage.growth = entry.growth ?? 1;
                const seen = [];
                for (const part of [0, 0.4, 1]) {
                    stage.act = entry.pages.length * part;
                    stage.clock += 0.1;
                    waitForRendering(stage);
                    seen.push(grabImage(stage));
                }
                verify(!seen[0].equals(seen[1]) && !seen[1].equals(seen[2]), entry.art);
            }
            // Solo se repinta el lugar del que se está hablando.
            igorScene.mode = "atlas";
            igorScene.elapsed = Ascii.arrivals[3] + 5;
            let acting = 0;
            for (let slot = 0; slot < igorScene.stopsInView; slot++) {
                const landmark = findChild(igorScene, "screensaver-landmark-" + slot);
                const here = landmark.stop === igorScene.currentStop;
                compare(landmark.active, here);
                compare(landmark.frame >= 0, here);
                compare(landmark.finished, landmark.stop < igorScene.currentStop);
                acting += here ? 1 : 0;
            }
            compare(acting, 1);
            igorScene.mode = "igor";
        }
        function test_atlas_story_stays_inside_its_panel() {
            igorScene.mode = "atlas";
            const panel = findChild(igorScene, "screensaver-story");
            const text = findChild(igorScene, "screensaver-story-text");
            for (const size of [[600, 395], [1920, 1080], [1080, 1920]]) {
                igorScene.width = size[0]; igorScene.height = size[1];
                for (let stop = 0; stop < Ascii.story.length; stop++) {
                    igorScene.elapsed = Ascii.arrivals[stop] + Ascii.stays[stop] - 0.1;
                    verify(text.x + text.implicitWidth <= panel.width, size + " " + stop);
                    verify(text.y + text.implicitHeight <= panel.height && panel.x >= 0 && panel.y >= 0);
                }
            }
            igorScene.width = 600; igorScene.height = 395;
            igorScene.mode = "igor";
        }
        function test_atlas_resumes_the_interrupted_chapter() {
            igorScene.mode = "atlas";
            igorScene.visible = true;
            const reached = [];
            const listen = stop => reached.push(stop);
            igorScene.chapterReached.connect(listen);
            igorScene.bookmark = 5;
            igorScene.running = true;
            compare(igorScene.currentStop, 4);
            igorScene.elapsed = Ascii.arrivals[7] + 1;
            compare(reached[reached.length - 1], 7);
            igorScene.running = false;
            igorScene.bookmark = 999;
            igorScene.running = true;
            verify(igorScene.currentStop >= 0 && igorScene.currentStop < Ascii.story.length);
            igorScene.running = false;
            igorScene.visible = false;
            igorScene.bookmark = 0;
            igorScene.chapterReached.disconnect(listen);
            igorScene.mode = "igor";
        }
        function test_igor_scene_stops_when_hidden() {
            igorScene.visible = true; igorScene.running = true;
            tryVerify(() => igorScene.elapsed > 0);
            igorScene.visible = false;
            verify(!findChild(igorScene, "screensaver-igor-clock").running);
            const elapsed = igorScene.elapsed;
            igorScene.advance(0.1); compare(igorScene.elapsed, elapsed);
            igorScene.running = false;
        }
        function test_igor_scene_follows_palette() {
            const previous = theme.colors;
            theme.colors = Object.assign({}, previous, {accent: "#ff8866", background: "#101820"});
            tryVerify(() => Qt.colorEqual(igorScene.background, "#101820"), 4000);
            theme.colors = previous;
        }
        function test_igor_scene_falls_back_without_gpu() {
            compare(igorLoader.fallback, !igorLoader.gpu);
            if (!igorLoader.gpu) skip("GPU renderer required for shader assertion");
            igorLoader.visible = true; igorLoader.running = true;
            tryVerify(() => igorLoader.live, 3000);
            igorLoader.item.elapsed = 6; wait(150);
            const image = grabImage(igorLoader);
            let lit = 0;
            for (let y = 0; y < image.height; y += 3)
                for (let x = 0; x < image.width; x += 3) if (image.blue(x, y) > 90) lit++;
            verify(lit > 100);
            verify(!igorLoader.fallback);
            igorLoader.running = false; igorLoader.visible = false;
        }
        function test_busy_disables_actions() {
            theme.screensaverBusy = true;
            verify(!findChild(controls, "screensaver-enabled").enabled);
            verify(!findChild(controls, "screensaver-timeout-900").enabled);
        }
        function test_animation_stops_when_inactive() {
            scene.running = true; tryVerify(() => scene.frameCount > 0, 2000);
            scene.running = false; const frames = scene.frameCount; wait(90); compare(scene.frameCount, frames);
        }
        function test_matrix_distance_field_atlas_is_available() {
            const atlas = findChild(scene, "screensaver-matrix-glyphs");
            tryCompare(atlas, "status", Image.Ready, 2000);
            compare(atlas.sourceSize.width, 512);
            compare(atlas.sourceSize.height, 512);
        }
        function test_matrix_glyphs_are_cached_for_reuse() {
            const atlas = findChild(scene, "screensaver-glyph-atlas");
            tryCompare(atlas, "ready", true, 1000);
            compare(atlas.height, scene.glyphCell * 3);
            verify(atlas.width > 500);
        }
        function test_animation_reuses_alphabet_without_rasterizing_columns() {
            const atlas = findChild(scene, "screensaver-glyph-atlas");
            tryCompare(atlas, "ready", true, 1000);
            const builds = atlas.builds;
            scene.reset();
            for (let index = 0; index < 3; index++) {
                scene.elapsed = index + 1;
                findChild(scene, "screensaver-canvas").requestPaint();
                wait(40);
            }
            compare(atlas.builds, builds);
            compare(findChild(scene, "screensaver-stream-atlas"), null);
        }
        function test_palette_changes_rebuild_matrix_glyph_colors() {
            const previous = theme.colors;
            try {
                theme.colors = {foreground: "#ff6666", background: "#110000", surface_alt: "#330000", accent: "#ff2222", accent_alt: "#ff4444", muted: "#aa5555"};
                tryCompare(findChild(scene, "screensaver-glyph-atlas"), "ready", true, 1000);
                scene.reset(); scene.elapsed = 21;
                findChild(scene, "screensaver-canvas").requestPaint(); wait(50);
                const image = grabImage(scene);
                let red = 0;
                for (let y = 0; y < image.height; y += 2)
                    for (let x = 0; x < image.width; x += 2)
                        if (image.red(x, y) > 80 && image.blue(x, y) < 70) red++;
                verify(red > 10);
            } finally { theme.colors = previous; }
        }
        function test_sixty_frame_budget_continues_through_long_sessions() {
            for (const time of [0, 21]) {
                scene.running = true; scene.reset(); scene.elapsed = time;
                for (let index = 0; index < 120; index++) scene.advance(1 / 120);
                compare(scene.frameCount, 60);
                fuzzyCompare(scene.elapsed, time + 1, 0.00001);
                scene.running = false;
            }
        }
        function test_hidden_scene_stops_clock_and_time() {
            scene.running = true; scene.visible = false;
            verify(!findChild(scene, "screensaver-clock").running);
            const elapsed = scene.elapsed;
            scene.advance(0.1); wait(50);
            compare(scene.elapsed, elapsed);
        }
        function test_long_frame_drops_backlog_and_bounds_time_step() {
            scene.running = true; scene.reset();
            scene.advance(4);
            fuzzyCompare(scene.elapsed, 0.1, 0.00001);
            compare(scene.frameCount, 1);
            verify(scene.paintBudget < 1 / scene.targetFps);
            scene.running = false;
        }
        function test_rain_remains_animated_after_old_branding_times() {
            const canvas = findChild(scene, "screensaver-canvas");
            const atlas = findChild(scene, "screensaver-glyph-atlas");
            tryCompare(atlas, "ready", true);
            for (const time of [2, 21, 57, 150]) {
                scene.elapsed = time;
                let painted = scene.paintedFrames;
                canvas.requestPaint();
                tryVerify(() => scene.paintedFrames > painted);
                const first = grabImage(scene);
                scene.elapsed = time + 0.17;
                painted = scene.paintedFrames;
                canvas.requestPaint();
                tryVerify(() => scene.paintedFrames > painted);
                const second = grabImage(scene);
                let lit = 0;
                let changed = 0;
                for (let y = 0; y < first.height; y += 2)
                    for (let x = 0; x < first.width; x += 2) {
                        if (second.blue(x, y) > 60) lit++;
                        if (first.blue(x, y) !== second.blue(x, y)) changed++;
                    }
                verify(lit > 10, "Matrix rain must stay visible");
                verify(changed > 10, "Symbols and trails must keep changing");
            }
        }
    }
}

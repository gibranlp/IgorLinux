.pragma library

const columns = 92;
const rows = 30;
const glyphs = "0123456789ABCDEF+-:=";
const frameSize = columns * rows;
const basePortrait = [
    "       /\\                                     /\\",
    "      /::\\__                           ____/::\\",
    "     /:..::::\\___      /\\_ /\\_    ___/::::..:\\",
    "    /:..../\\:::::\\____/::::::::\\__/::::/\\....:\\",
    "   /:... /  \\::::::::::::::::::::::::::/  \\...:\\",
    "   |:.. /::::\\::::::::::::::::::::::::/::::\\..:|",
    "   |:../:::::::::::::::::::::::::::::::::::::\\.:|",
    "   \\::::::::::::::::::::::::::::::::::::::::::::/",
    "    >:::::::::::::::::::::::::::::::::::::::::::<",
    "   /::::::::::::::::::::::::::::::::::::::::::::\\",
    "  /:::::::::::::::::::::::::::::::::::::::::::::\\",
    "  |::::::::::::::::::::::::::::::::::::::::::::::|",
    "--+----::::::::::::::::::v::::::::::::::::::----+--",
    "  |::----::::::::::::::\\_/ \\_/::::::::::::::----::|",
    "  \\:::::::::::::::::::::::::::::::::::::::::::::/",
    "    /~~~~~~\\_____________________________/~~~~~~\\",
    "   /  / /   \\                           /   \\ \\  \\",
    "  (___|_|____)_________________________ (____|_|___)"
];
const openEye = [": .--. :", ":/  * \\:", ":\\    /:", ": '--' :"];
const closedEye = ["        ", "        ", "  \\__/  ", "        "];
const eyePatch = [": .--. :", "-/####\\-", ":\\####/:", ": '--' :"];
const eyeRow = 8;
const eyeColumns = [12, 31];
// Posiciones del mapa simple; cada vuelta muestra las siguientes seis paradas de la historia.
const route = [
    { x: 3, y: 18 }, { x: 17, y: 11 }, { x: 31, y: 15 }, { x: 44, y: 8 }, { x: 57, y: 12 }, { x: 66, y: 6 }
];
// Book I, The Chronicle of the Six Orders, en el orden del libro. Las citas vienen de sus capítulos.
const story = [
    { place: "THE VOID", art: "void", chapter: "PROLOGUE: BEFORE THE FIRST CURSOR",
        lines: ["The Void was not empty.", "It contained every thing that had almost happened."] },
    { place: "THE FIRST SPROUT", art: "sprout", chapter: "PROLOGUE: BEFORE THE FIRST CURSOR",
        lines: ["She went outside and pulled one weed.", "In the Void-born Realm, the gray soil split."] },
    { place: "THE CHRONICLE", art: "chronicle", chapter: "PROLOGUE: BEFORE THE FIRST CURSOR",
        lines: ["\"I brought this back,\" she said. The blinking line moved.", "It existed to remember return."] },
    { place: "ARCHIVE DISTRICT", art: "archive", chapter: "CHAPTER 1: THE AGE OF OPEN TABS",
        lines: ["Pell used seventy-three Reference Leaves. He was given a chair.", "The Realm has learned to preserve what it has not learned to finish."] },
    { place: "ASTERFALL", art: "broken", chapter: "CHAPTER 2: THE RISE OF THE GREAT BACKLOG",
        lines: ["The bridge entered its fourteenth year of preparatory excellence.", "The ravine remained open."] },
    { place: "BELLWETHER", art: "school", chapter: "CHAPTER 2: THE RISE OF THE GREAT BACKLOG",
        lines: ["The schoolhouse sank six inches into the ground.", "Not destroyed. Delayed."] },
    { place: "THE LANTERN LINE", art: "lanterns", chapter: "CHAPTER 2: THE RISE OF THE GREAT BACKLOG",
        lines: ["The fog thickened again. This time, it crossed the lantern line.", "A road worker gave it a name: the Great Backlog."] },
    { place: "ASTERION'S ROOM", art: "page", chapter: "CHAPTER 3: THE FIRST CURSOR",
        lines: ["At the center of the blank page, a single line blinked.", "Asterion wrote: Hello World. The page answered with light."] },
    { place: "THE EVERGROWTH", art: "tree", growth: 0.35, chapter: "CHAPTER 4: THE FOUNDING OF QUESTLINE",
        lines: ["\"Not one quest,\" said the child. \"A line of them.\"", "Words appeared beneath the drawing: Questline."] },
    { place: "THE SALT TOWNS", art: "scale", chapter: "CHAPTER 6: THE ARCH ACCOUNTANTS",
        lines: ["Ilyra of the Narrow Ink traced every sack of grain.", "Delivered is not the same as received."] },
    { place: "THE CLOCK MARKETS", art: "terminal", chapter: "CHAPTER 7: THE CODE WARLOCKS",
        lines: ["Beneath the oldest bell tower, Tamsin Vale found a terminal awake.", "The machine will obey the command. The command may not obey the intent."] },
    { place: "THE INFINITE LIBRARY", art: "library", chapter: "CHAPTER 8: THE MIND SAGES",
        lines: ["No one planned the Infinite Library.", "Remember so that you may return."] },
    { place: "SELLA'S WORKSHOP", art: "workshop", chapter: "CHAPTER 9: THE TASK PALADINS",
        lines: ["On the fourth morning, she nearly stopped. Then she repaired a shelf peg.", "Finish what you start."] },
    { place: "LORNBRIDGE", art: "town", chapter: "CHAPTER 10: THE SYSTEMS ARCHITECTS",
        lines: ["For six months, Lornbridge was a triumph of process. No one could find the bread.", "The map is not the city."] },
    { place: "BELLWETHER ABBEY", art: "timer", chapter: "CHAPTER 11: THE TIME CHRONOMANCERS",
        lines: ["Marello owned a small red kitchen timer shaped like a tomato.", "Begin before the mind negotiates."] },
    { place: "THE EVERGROWTH", art: "tree", growth: 0.7, chapter: "PART III: THE EVERGROWTH",
        lines: ["Ilen Marr fixed a latch. On a high branch, one small leaf opened.", "The tree isn't measuring strength. It's measuring consistency."] },
    { place: "THE SOUTH TERRACE", art: "coins", chapter: "PART IV: THE REALM REBUILDS",
        lines: ["King Hadrien laid a thousand gold tokens at the roots. Nothing happened.", "They were spent on roads. The Evergrowth put out leaves then."] },
    { place: "BREN GORGE", art: "gorge", chapter: "PART V: THE COUNCIL OF THE SIX ORDERS",
        lines: ["Six people under a canvas shelter changed the plan.", "Bren Gorge winter span completed."] },
    { place: "THE COUNCIL OF THE SIX", art: "council", growth: 1, chapter: "PART V: THE COUNCIL OF THE SIX ORDERS",
        lines: ["Six traditions recognized beneath The Evergrowth.", "The Realm entered the Age of the Six Orders."] },
    { place: "BEYOND THE LANTERNS", art: "backlog", chapter: "PART V: THE COUNCIL OF THE SIX ORDERS",
        lines: ["The Great Backlog was not defeated. It waited still.", "At dawn, the Chronicle opened again. There was work to record."] }
];
const cases = [
    {
        title: "IGOR_FIELD_NOTES // CASE 041",
        subject: "IGOR",
        detail: "CASE STATUS: PAW PRINTS CONFIRMED"
    },
    {
        title: "DETECTIVE IGOR // THE MISSING SCROLL",
        subject: "DETECTIVE IGOR",
        detail: "CASE STATUS: SCROLL RECOVERED",
        crown: [
            "______________",
            "__/              \\__",
            "/                     \\",
            "|.....................|",
            "_____/=======================\\________",
            "(______________________________________)"
        ],
        collar: [
            "\\======\\_________/======/",
            "\\      \\  /\\   /      /",
            "\\______\\/  \\_/______/"
        ]
    },
    {
        title: "STAR TROOPER // BEACON CHECK",
        subject: "STAR TROOPER",
        detail: "BEACON STATUS: SIGNAL ACQUIRED",
        crown: [
            "____________",
            "___/  _/\\_  _/\\_\\___",
            "/      [  ORBIT  ]     \\",
            "/______________________________\\",
            "/|                              |\\",
            "/ |__                          __| \\"
        ],
        collar: [
            "[=======]_________[=======]",
            "/ [::]       [++]       [::] \\",
            "/______________________________\\"
        ]
    },
    {
        title: "PIRATE IGOR // TREASURY MAP",
        subject: "PIRATE IGOR",
        detail: "TREASURY STATUS: MAP DECODED",
        eyePatch: true,
        crown: [
            "_________________",
            "/        _  _       \\",
            "/         (o)(o)        \\",
            "__   /           /__\\          \\   __",
            "\\ \\_/                           \\_/ /",
            "\\______=====================______/"
        ],
        collar: [
            "~~~~~~~~\\_________/~~~~~~~~",
            "\\       /==O",
            "\\_____/   O"
        ]
    },
    {
        title: "WIZARD IGOR // THE MIDNIGHT SPELL",
        subject: "WIZARD IGOR",
        detail: "GRIMOIRE STATUS: MOON RUNE FOUND",
        crown: [
            "/\\",
            "/++\\",
            "/  O   \\",
            "/  +     + \\",
            "___/______________\\___",
            "(____++++______++++____)"
        ],
        collar: [
            "\\........\\______/......../",
            "\\....    [<>]    ..../",
            "\\__________________/"
        ]
    },
    {
        title: "CHEF IGOR // THE MISSING BISCUIT",
        subject: "CHEF IGOR",
        detail: "KITCHEN STATUS: BISCUIT BATCH READY",
        crown: [
            "__---__",
            "__/        \\__",
            "/    (    )    \\",
            "\\__   |    |   __/",
            "|            |",
            "|============|"
        ],
        collar: [
            "\\___________/",
            "\\ [ MENU ] /",
            "|___[:::]___|"
        ]
    },
    {
        title: "AVIATOR IGOR // CLOUD WATCH",
        subject: "AVIATOR IGOR",
        detail: "FLIGHT STATUS: CLOUD BANK CLEARED",
        crown: [
            "___________",
            "___/           \\___",
            "/    __     __    \\",
            "/---( o )---( o )---\\",
            "|    '---'   '---'    |",
            "[__]                 [__]"
        ],
        collar: [
            "\\_________/=========",
            "\\=== FLIGHT ===\\\\",
            "\\_________/     \\\\"
        ]
    },
    {
        title: "JESTER IGOR // THE COURT JUBILEE",
        subject: "JESTER IGOR",
        detail: "COURT STATUS: ENCORE REQUESTED",
        crown: [
            "o               o",
            "/\\      o      /\\",
            "/  \\    /\\    /  \\",
            "/    \\__/  \\__/    \\",
            "\\       /\\       /",
            "\\=====\\/===== /"
        ],
        collar: [
            "\\__   __   __   __/",
            "\\_/  \\_/  \\_/  \\_/",
            "o    o    o    o"
        ]
    }
];
function hash(seed) {
    const value = Math.imul(seed ^ (seed >>> 16), 0x45d9f3b);
    return (value >>> 0) / 4294967296;
}

function put(frame, x, y, glyph, tone) {
    if (x >= 0 && y >= 0 && x < columns && y < rows)
        frame[y * columns + x] = glyph.charCodeAt(0) + tone * 128;
}

function write(frame, x, y, text, tone) {
    for (let index = 0; index < text.length; ++index)
        if (text[index] !== " ") put(frame, x + index, y, text[index], tone);
}

function center(frame, y, text, tone) {
    const x = Math.floor((columns - text.length) / 2);
    frame.fill(0, y * columns + Math.max(0, x - 1), y * columns + Math.min(columns, x + text.length + 1));
    write(frame, x, y, text, tone);
}

function segment(frame, x1, y1, x2, y2, glyph, tone) {
    const count = Math.max(Math.abs(x2 - x1), Math.abs(y2 - y1));
    for (let step = 0; step <= count; ++step) {
        const progress = count ? step / count : 0;
        put(frame, Math.round(x1 + (x2 - x1) * progress),
            Math.round(y1 + (y2 - y1) * progress), glyph, tone);
    }
}

function specks(frame, tick) {
    for (let index = 1; index <= 84; ++index) {
        const x = Math.floor(hash(index * 71) * columns);
        const y = 4 + Math.floor(hash(index * 137) * 22);
        const blink = (tick + index * 17) % 47;
        put(frame, x, y, blink < 3 ? "+" : ".", blink < 3 ? 1 : 0);
    }
}

function igor(frame, elapsed, cycle) {
    const time = elapsed % 22;
    const tick = Math.floor(time * 20);
    specks(frame, tick);
    center(frame, 2, "[ SPECTRUM / QUESTLINE ]", 1);
    const caseFile = cases[cycle % cases.length];
    center(frame, 4, caseFile.title, 2);

    const portraitWidth = 52;
    const originX = Math.floor((columns - portraitWidth) / 2);
    const originY = 7;
    const blink = (time > 8.5 && time < 8.72) || (time > 13 && time < 13.22) || (time > 18 && time < 18.22);
    const eyes = blink ? closedEye : openEye;
    const scanRow = Math.floor((time - 5) * 5) % (basePortrait.length + 4);
    for (let y = 0; y < basePortrait.length; ++y) {
        const costume = caseFile.crown?.[y] ?? caseFile.collar?.[y - 15];
        const line = costume === undefined ? basePortrait[y] : costume.padStart(
            costume.length + Math.floor((portraitWidth - costume.length) / 2));
        for (let x = 0; x < line.length; ++x) {
            let glyph = line[x];
            let tone = glyph === ":" || glyph === "." ? 0 : glyph === "v" ? 2 : 1;
            if (y >= eyeRow && y < eyeRow + eyes.length) {
                const eyeX = eyeColumns.find(left => x >= left && x < left + eyes[0].length);
                if (eyeX !== undefined) {
                    const eye = caseFile.eyePatch && eyeX === eyeColumns[1] ? eyePatch : eyes;
                    const eyeGlyph = eye[y - eyeRow][x - eyeX];
                    glyph = blink && eyeGlyph === " " ? glyph : eyeGlyph;
                    tone = glyph === "*" ? 3 : glyph === ":" ? 0 : 2;
                    if (glyph === " " && !blink)
                        put(frame, originX + x, originY + y, glyph, tone);
                }
            }
            if (glyph === " ") continue;
            const threshold = 0.32 + y * 0.13 + hash(x + y * 119) * 1.83;
            const fadeAt = 20.2 + hash(x * 17 + y * 61) * 1.5;
            if (time < threshold || time > fadeAt) {
                if (hash(x * 7 + y * 43 + tick * 193) < 0.72) continue;
                glyph = glyphs[Math.floor(hash(x + y * 119 + tick * 27) * glyphs.length)];
                tone = 2;
            } else if (time > 5 && time < 8.8 && y === scanRow) {
                tone = 3;
            }
            put(frame, originX + x, originY + y, glyph, tone);
        }
    }

    const filled = Math.min(24, Math.floor(time * 5));
    center(frame, 26, time < 5 ? "RECONSTRUCTING [" + "#".repeat(filled) + ".".repeat(24 - filled) + "]"
        : time < 20 ? "PORTRAIT VERIFIED  //  SUBJECT: " + caseFile.subject : "SIGNAL FADING ...", 2);
    center(frame, 28, time < 5 ? "RECEIVING PORTRAIT FRAGMENTS" : caseFile.detail, 0);
}

function atlas(frame, elapsed, cycle) {
    const time = elapsed % 25;
    const tick = Math.floor(time * 20);
    specks(frame, tick);
    center(frame, 2, "[ SPECTRUM / QUESTLINE ATLAS ]", 1);
    segment(frame, 0, 21, columns - 1, 21, "-", 0);
    for (let end = -34; end <= columns + 36; end += 13)
        segment(frame, 45 + Math.round((end - 45) / 7), 21, end, rows - 1, end < 45 ? "/" : "\\", 0);
    for (let band = 0; band < 5; ++band) {
        const progress = (time * 0.36 + band / 5) % 1;
        const y = 22 + Math.floor(progress * progress * 7);
        for (let x = 0; x < columns; ++x)
            if ((x + 1) % 6 === 0) put(frame, x, y, "-", 0);
    }
    const current = Math.min(route.length - 1, Math.floor(time / 3.4));
    const chapterAt = index => story[(cycle * route.length + index) % story.length];
    for (let index = 1; index < route.length; ++index) {
        const from = route[index - 1];
        const to = route[index];
        segment(frame, from.x + 2, from.y, to.x + 1, to.y, ".", index <= current ? 1 : 0);
    }
    if (current < route.length - 1) {
        const from = route[current];
        const to = route[current + 1];
        const progress = time / 3.4 - current;
        put(frame, Math.round(from.x + 2 + (to.x - from.x) * progress),
            Math.round(from.y + (to.y - from.y) * progress), "*", 3);
    }
    for (let index = 0; index < route.length; ++index) {
        const node = route[index];
        const name = (index === current ? "[*] " : "[O] ") + chapterAt(index).place;
        frame.fill(0, node.y * columns + node.x, node.y * columns + node.x + name.length);
        write(frame, node.x, node.y, name, index === current ? 3 : index < current ? 1 : 2);
    }
    const chapter = chapterAt(current);
    const typed = Math.floor((time - current * 3.4) * 48);
    frame.fill(0, 23 * columns, 28 * columns);
    center(frame, 23, "[ " + chapter.chapter + " ]", 1);
    center(frame, 25, chapter.lines[0].slice(0, typed), 2);
    center(frame, 26, chapter.lines[1].slice(0, Math.max(0, typed - chapter.lines[0].length)), 2);
}

function blackHole(frame, elapsed) {
    const tick = Math.floor(elapsed * 20);
    specks(frame, tick);
    // Los mundos de Interstellar dan vuelta y media, de uno en uno: atrás los tapa el hoyo y adelante no.
    const life = (elapsed % 120 - 1) / 84;
    const angle = Math.PI * (0.5 + 3 * life);
    const world = ["(~) MILLER'S PLANET", "(*) MANN'S PLANET", "(o) EDMUNDS' PLANET"][Math.floor(elapsed / 120) % 3];
    const far = 40 + 60 * Math.max(0, 0.1 - life, life - 0.9) * 10;
    const orbit = () => write(frame, Math.round(columns / 2 - Math.sin(angle) * far) - 1,
        Math.round(rows / 2 + Math.cos(angle) * 10), world, 2);
    const passing = life > 0 && life < 1;
    if (passing && Math.cos(angle) <= 0) orbit();
    for (let y = 0; y < rows; ++y)
        for (let x = 0; x < columns; ++x) {
            const dx = (x - columns / 2) / 2.1;
            const dy = y - rows / 2;
            const ring = Math.hypot(dx, dy);
            const band = Math.hypot(dx / 20, dy / 2.4);
            const swirl = Math.sin(Math.atan2(dy * 4, dx) * 5 - elapsed * 3.2 + ring);
            if (ring < 6.2 && !(dy > 0 && band > 0.45 && band < 1)) frame[y * columns + x] = 0;
            else if (ring < 8.4) put(frame, x, y, swirl > 0 ? "#" : "+", ring < 7.2 ? 3 : 1);
            else if (band < 1) put(frame, x, y, swirl > 0 ? "=" : "-", band < 0.6 ? 1 : 2);
        }
    // Los planetas se achican conforme caen en espiral.
    for (let index = 0; index < 3; ++index) {
        const left = 1 - (elapsed / 21 + index / 3) % 1;
        const angle = index * 2.4 + 7 * (1 - Math.pow(left, 0.33));
        const x = Math.round(columns / 2 + Math.cos(angle) * 42 * Math.pow(left, 0.45));
        const y = Math.round(rows / 2 + Math.sin(angle) * 12 * Math.pow(left, 0.45));
        write(frame, x - 1, y, left > 0.5 ? "(@)" : left > 0.15 ? "o" : ".", 3);
    }
    if (passing && Math.cos(angle) > 0) orbit();
}

function render(effect, elapsed) {
    const frame = new Uint16Array(frameSize);
    if (effect === "igor") igor(frame, elapsed, Math.floor(elapsed / 22));
    else if (effect === "blackhole") blackHole(frame, elapsed);
    else atlas(frame, elapsed, Math.floor(elapsed / 25));

    const planes = [[], [], [], []];
    for (let y = 0; y < rows; ++y) {
        const line = ["", "", "", ""];
        for (let x = 0; x < columns; ++x) {
            const cell = frame[y * columns + x];
            const tone = cell >> 7;
            for (let plane = 0; plane < planes.length; ++plane)
                line[plane] += plane === tone && cell ? String.fromCharCode(cell & 127) : " ";
        }
        for (let plane = 0; plane < planes.length; ++plane) planes[plane].push(line[plane]);
    }
    return planes.map(lines => lines.join("\n"));
}

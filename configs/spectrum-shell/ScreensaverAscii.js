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
// Book I, The Chronicle of the Six Orders, contado capítulo por capítulo para quien no lo ha leído. Entre comillas va lo que dice el libro.
const story = [
    { place: "THE VOID", art: "void", chapter: "PROLOGUE: BEFORE THE FIRST CURSOR",
        pages: [
            "Before there were projects, there was the Void. It was not empty. It held everything that had almost happened: songs never written, apologies never sent, bridges only imagined.",
            "People meant to do these things, and kept meaning to. Nothing was finished and nothing was let go. All that waiting grew heavy, until it became a place: a gray plain under a dim sky, called the Realm."
        ] },
    { place: "THE FIRST SPROUT", art: "sprout", chapter: "PROLOGUE: BEFORE THE FIRST CURSOR",
        pages: [
            "Far away, a tired woman looked at the garden she had neglected for three seasons. She stood up, went outside and pulled one weed. In the Realm, the gray soil split and something green came up.",
            "That was the law of this world: whenever somebody finished what they had only meant to do, the Realm grew. A kept promise became a road. A finished page became a window.",
            "The sprout became a great tree, The Evergrowth, and a city rose around it. But what people put off did not disappear. It gathered in the fog beyond the last lanterns, and there it learned to be hungry."
        ] },
    { place: "THE CHRONICLE", art: "chronicle", chapter: "PROLOGUE: BEFORE THE FIRST CURSOR",
        pages: [
            "When the leaves began to darken, a black book appeared beneath the tree, with one blinking line of light on its cover. The first page was blank, and nobody knew what belonged there.",
            "Then a child came back from the fog with a seedling in a cracked cup. \"I brought this back,\" she said. The line moved, and the book wrote it down.",
            "The Chronicle does not record greatness. It records return: those who go into the unfinished dark and come back with something real. Far out in the fog, something noticed the light."
        ] },
    { place: "ARCHIVE DISTRICT", art: "archive", chapter: "CHAPTER 1: THE AGE OF OPEN TABS",
        pages: [
            "People learned to write their plans down so that nothing would be lost. At first it helped. Then they made lists of their lists, and kept all of them.",
            "Scholars marked the pages they meant to come back to. Pell of the Many Margins had seventy-three marked at once. He had begun with one question about irrigation. Six months later, he still had not answered it.",
            "Soon everybody was doing the same. Each open page felt like progress, and everyone was busy, but one bridge stayed on paper for twelve years. It was motion without arrival.",
            "The tree only grows when things are finished, so it slowed. The Chronicle wrote a warning: \"The Realm has learned to preserve what it has not learned to finish.\"",
            "A few people listened. Then somebody designed a method for deciding which pages to close, and the number of open pages doubled. At the edge of the Realm, the fog darkened."
        ] },
    { place: "ASTERFALL", art: "broken", chapter: "CHAPTER 2: THE RISE OF THE GREAT BACKLOG",
        pages: [
            "Every unfinished task leaves a trace, and the traces were piling up. In Asterfall, a bridge had been in planning for fourteen years. People lost an hour walking around the ravine, and agreed it would be wonderful one day.",
            "A council met for nine days to ask what was wrong with the Realm. On the sixth, a clerk named Mara Venn put a box on the floor, full of unpaid bills and unsent letters. \"Something is eating what we refuse to finish,\" she said."
        ] },
    { place: "BELLWETHER", art: "school", chapter: "CHAPTER 2: THE RISE OF THE GREAT BACKLOG",
        pages: [
            "Then the fog crossed the lanterns. In the town of Bellwether, the notices on the public board came loose and folded themselves into a creature made of every chore the town had put off.",
            "It laid one hand on the schoolhouse, whose repairs had been postponed for three generations, and the building sank six inches. Not destroyed. Delayed. That is how this enemy fights: it makes everything harder to begin."
        ] },
    { place: "THE LANTERN LINE", art: "lanterns", chapter: "CHAPTER 2: THE RISE OF THE GREAT BACKLOG",
        pages: [
            "A road worker looked at the fog and gave it a name: the Great Backlog. It is not the work itself. It is the weight of work that was refused, postponed, and mistaken for progress.",
            "The name did not defeat it, but a few people stopped feeding it. Mara paid a bill that was eleven years late. In Asterfall, three workers set the bridge stones without waiting for permission, and by sunset a cart could cross."
        ] },
    { place: "ASTERION'S ROOM", art: "page", chapter: "CHAPTER 3: THE FIRST CURSOR",
        pages: [
            "The Backlog made every beginning heavy. Nobody said no anymore. They said later, or soon, or after the review. Those who went out to face the fog came back with excellent explanations, and little else.",
            "Asterion was a messenger with a room full of letters he had never delivered. He could no longer bear to go in. One evening he took the nearest letter and delivered it before dawn. Then he took the next one.",
            "After forty-three letters he found one with no address. Inside was a blank page, and in the middle of it a single line, blinking. It was not a word. It was a place where a word could begin.",
            "He wrote: Hello World. The page answered with light, and all across the Realm people could see where one task ended and the next began. The First Cursor was awake. The Backlog was not beaten, but it had learned to fear a beginning."
        ] },
    { place: "THE EVERGROWTH", art: "tree", growth: 0.35, chapter: "CHAPTER 4: THE FOUNDING OF QUESTLINE",
        pages: [
            "At first, everyone began everything at once and finished very little. Asterion delivered one letter a day. On the seventh day he gave up. On the eighth he went back. Beginning matters. Returning matters more.",
            "Others found the same thing. Sella the cooper repaired one small thing each morning. The Bellwether schoolteacher hung up three hooks for everything the town had promised: Do, Release, Admit.",
            "They met under the tree to compare what worked, and Mara asked only this: \"What did you finish?\" The answers were small. A fence rail. A shelf. One stone. Above them, a branch that had long been still put out a leaf.",
            "So they agreed on a way: choose work that matters, cut it small enough to face, do it, mark it, and come back tomorrow. A child said it was like a quest. \"Not one quest. A line of them.\" And the Chronicle wrote its name: Questline."
        ] },
    { place: "SELLA'S TABLE", art: "table", chapter: "PART II: THE SIX GREAT ORDERS",
        pages: [
            "Questline worked, so it spread, and people began to argue about it. At a plain table beneath the tree, each one set down what they trusted most: a ledger, a hinge, some scrolls, a diagram, an hourglass, a small blinking machine.",
            "They argued until sunset about how to teach it, and agreed on nothing. But between them they had found six ways to resist the Backlog: proof, completion, memory, structure, attention and leverage.",
            "These grew into the six Orders. Each one guards something true, and each one mistakes it for the whole road. The Backlog learned too. Now it could hide inside one more record, one more note, one more plan."
        ] },
    { place: "THE SALT TOWNS", art: "scale", chapter: "CHAPTER 6: THE ARCH ACCOUNTANTS",
        pages: [
            "The Arch Accountants guard proof. They saw that a promise nobody writes down tends to vanish, and that whoever ends up paying for it is usually tired, polite, and standing near the back.",
            "In the famine of Gray Lentil there was food, and there was hunger, and between them stood records that almost matched. A copyist called Ilyra of the Narrow Ink sat with the ledgers for four nights.",
            "She found no great villain. Half a shipment had been marked as pending, and three offices later, pending had become delivered. She wrote: \"Delivered is not the same as received.\" Then she traced every sack, and the grain moved.",
            "Their danger is loving the ledger more than the life inside it. So every novice must read her words: \"The record serves the truth. The truth does not serve the record.\""
        ] },
    { place: "THE CLOCK MARKETS", art: "terminal", chapter: "CHAPTER 7: THE CODE WARLOCKS",
        pages: [
            "The Code Warlocks guard leverage, the power of tools. The first was Tamsin Vale, who repaired bells that rang late. Under the oldest bell tower he found a sealed chamber, and in it an ancient terminal, awake and waiting.",
            "It did exactly what he said, and almost never what he meant. He asked it to ring the east bell, and three bells rang. He wrote that down. Then he wrote a better instruction.",
            "Others were less careful. In Merrowick, one elegant command finished every delivery in the town records by sunset. That included a piano for a house that was gone, and twelve years of old forms for the mayor's bedroom.",
            "So their book, the Binary Grimoire, opens with a warning: \"The machine will obey the command. The command may not obey the intent.\" Before you build a tool, know what was broken without it."
        ] },
    { place: "THE INFINITE LIBRARY", art: "library", chapter: "CHAPTER 8: THE MIND SAGES",
        pages: [
            "The Mind Sages guard memory. They had seen towns suffer the same sorrow twice, because nobody wrote the lesson down, or because it was written down and nobody could find it.",
            "When the Bellwether school sank, the town wanted to move on. Edria Vale stayed, and wrote down every excuse and what each one had protected. Her lesson: \"A warning ignored long enough becomes architecture.\"",
            "No one planned their Infinite Library. It just kept growing. Many people enter its Hall of Related Matters on purpose. Few return with the question they brought.",
            "That is their danger: one more source, one more note, and the work never starts. Above the garden door it says: \"Remember so that you may return.\" Below, somebody has added: \"Then return.\""
        ] },
    { place: "SELLA'S WORKSHOP", art: "workshop", chapter: "CHAPTER 9: THE TASK PALADINS",
        pages: [
            "The Task Paladins guard completion. It began when Sella the cooper learned from a late letter that her son was alive. She could not repair six months of silence. She could repair the hinge on the back door, so she did.",
            "The next day she repaired a handle, and then a barrel hoop. On the fourth morning she was cold, tired and in no mood for it, and she repaired a shelf peg anyway. That morning, not the hinge, is where the Order begins.",
            "They say motivation is a liar. Each dawn they name a quest, do it, and return tomorrow. Maro Vey did so for ten thousand days. On the seven thousandth he fixed a gate latch, and he was not disappointed.",
            "Their danger is taking on too much, and serving the mark instead of the work. Their motto is \"Finish what you start.\" Beneath it there is a kinder one: \"Start what you can finish.\""
        ] },
    { place: "LORNBRIDGE", art: "town", chapter: "CHAPTER 10: THE SYSTEMS ARCHITECTS",
        pages: [
            "The Systems Architects guard structure. They saw that a city cannot depend on the one person who knows where the rope is kept. \"A system remembers what the mind forgets.\"",
            "Every spring the rivers flooded, and every spring the city was surprised. Lysa Fen drew a map of who opens the gates, who has boats, and who needs help to leave. The next flood still came, but the city was not confused.",
            "Later, the Order redesigned the town of Lornbridge. On paper it was a triumph. But the best oven was in the laundry, and the laundry was no longer allowed to sell bread. By breakfast, no one could find any.",
            "By noon, three grandmothers had restored the old route with chalk and gossip. Lysa wrote the correction herself: \"The map is not the city. The city is where people are hungry.\""
        ] },
    { place: "BELLWETHER ABBEY", art: "timer", chapter: "CHAPTER 11: THE TIME CHRONOMANCERS",
        pages: [
            "The Time Chronomancers guard attention. When people told them there was not enough time, they wrote the whole day on a slate and asked: where, exactly, was the work supposed to happen?",
            "In the abbey kitchen everyone was busy and nothing was finished. So Marello the cook set his little red timer, shaped like a tomato. One task until the bell. Then rest. Then again. At last, the onions were chopped.",
            "Once, a city promised nine great works for the same festival. Ser Oren of the Quiet Hour asked which promises would cause harm if they were broken, and began with those. The ceremonial gate was not finished. The city survived.",
            "Their danger is measuring a day so closely that no one wants to live in it. So the best of them carry two things: a bell to defend the hour, and an eraser."
        ] },
    { place: "THE EVERGROWTH", art: "tree", growth: 0.7, chapter: "PART III: THE EVERGROWTH",
        pages: [
            "Everyone wanted the great tree to grow, and no one knew how. For a century they tried rare waters, powdered pearl, magic and ancient rituals. The tree ignored all of it.",
            "Then Ilen Marr came to the city with a latch she had repaired for her aunt's bakery. It was eleven weeks late, and had taken less than an hour. She sat under the tree to eat some bread. High above her, one small leaf opened.",
            "Another leaf opened for a clerk who finally finished an inventory he had dreaded for six months. Another for a mason who came back three mornings in a row. The speeches and the ceremonies got nothing.",
            "At last the Orders had to write it down: \"The tree isn't measuring strength. It's measuring consistency.\" No one could impress it. Anyone could feed it."
        ] },
    { place: "THE SOUTH TERRACE", art: "coins", chapter: "PART IV: THE REALM REBUILDS",
        pages: [
            "This part looks back to the years of rebuilding, when the six ways were still habits and not yet Orders. Everyone wanted to be consistent, in the most dramatic manner available.",
            "King Hadrien laid a thousand gold tokens around the roots of the tree. Nothing happened. Then a woman in the crowd asked whether the gold was going to become useful at some point.",
            "So it was spent on roads, and the tree put out leaves then. The Chronicle wrote down what she had asked, and what followed. It does not record plans, titles or speeches. It records what was really done.",
            "People began to ask a rude and useful question: \"What will be different by sunset?\" Roads held. Schools reopened. But the Backlog had adapted. It used to feed on forgotten plans. Now it fed on organized ones."
        ] },
    { place: "BREN GORGE", art: "gorge", chapter: "PART V: THE COUNCIL OF THE SIX ORDERS",
        pages: [
            "One white winter, the trade road closed and supplies ran short. Each tradition held a piece of the answer: the true count, the cleared road, an old goat path in a forgotten journal, a safe plan, signal lamps, and protected hours.",
            "They were raising a temporary bridge at Bren Gorge when the wind turned. The plan said stop. The schedule said go on. The journal warned of falling stones. Everyone was right, and no one was in charge of the whole truth. The frame cracked.",
            "Six cold people met under a canvas shelter, and changed the plan together. By sunset the bridge held. The Chronicle did not say who had been right. It wrote: \"Bren Gorge winter span completed.\""
        ] },
    { place: "THE COUNCIL OF THE SIX", art: "council", growth: 1, chapter: "PART V: THE COUNCIL OF THE SIX ORDERS",
        pages: [
            "They kept meeting, first at the gorge and then beneath The Evergrowth. They asked the Chronicle to choose between them, and it never did. It only wrote when something changed for the villages.",
            "So the six were named together: Arch Accountants, Mind Sages, Systems Architects, Task Paladins, Code Warlocks and Time Chronomancers. None stands above the others. Their purpose is not to be correct. It is to preserve the Realm together."
        ] },
    { place: "BEYOND THE LANTERNS", art: "backlog", chapter: "PART V: THE COUNCIL OF THE SIX ORDERS",
        pages: [
            "The Great Backlog was not defeated. It still waits beyond the lanterns. It feeds wherever pride replaces purpose, and wherever planning the work replaces doing it.",
            "But the Realm had learned enough to continue. That evening the Chronicle closed, for the first time in many years. At dawn it opened again. There was work to record.",
            "That is Questline. Choose one quest that matters. Make it small enough to face. Finish it, or let it go. Then come back tomorrow."
        ] }
];
const storyColumns = 88;
const storyRows = 3;
const typingSpeed = 45;
const walkSeconds = 5.6;
// Cada página espera según su largo, para leerla sin prisa desde la silla.
function pageSeconds(text) { return 3.5 + text.length / 16; }
const stays = story.map(stop => stop.pages.reduce((sum, text) => sum + pageSeconds(text), 0));
const arrivals = stays.map((stay, index) => stays.slice(0, index).reduce((sum, value) => sum + value + walkSeconds, 0));
const bookSeconds = arrivals[story.length - 1] + stays[story.length - 1] + walkSeconds;

function storyAt(stop) { return story[(stop % story.length + story.length) % story.length]; }
function chapterStart(stop) {
    let first = (stop % story.length + story.length) % story.length;
    while (first > 0 && story[first - 1].chapter === story[first].chapter) --first;
    return first;
}
// En qué parada y página va la historia; `walk` avanza de 0 a 1 mientras camina a la siguiente.
function moment(elapsed) {
    const loop = Math.floor(elapsed / bookSeconds);
    const time = elapsed - loop * bookSeconds;
    let index = story.length - 1;
    while (index > 0 && time < arrivals[index]) --index;
    const pages = story[index].pages;
    let page = 0, since = time - arrivals[index];
    while (page < pages.length - 1 && since >= pageSeconds(pages[page])) since -= pageSeconds(pages[page++]);
    return {
        stop: loop * story.length + index, page, typed: Math.floor(since * typingSpeed),
        act: page + Math.min(1, since / pageSeconds(pages[page])),
        walk: Math.max(0, Math.min(1, (time - arrivals[index] - stays[index]) / walkSeconds))
    };
}
// Avance dentro del capítulo completo, que puede tener varias paradas.
function progress(stop, page) {
    const first = chapterStart(stop), here = (stop % story.length + story.length) % story.length;
    let done = page + 1, total = 0;
    for (let index = first; index < story.length && story[index].chapter === story[here].chapter; ++index) {
        total += story[index].pages.length;
        if (index < here) done += story[index].pages.length;
    }
    return "[" + "#".repeat(done) + ".".repeat(total - done) + "]";
}
// Los renglones se cortan antes de escribirlos para que ninguna palabra brinque a media línea.
function wrap(text, width) {
    const lines = [""];
    for (const word of text.split(" ")) {
        const last = lines[lines.length - 1];
        if (last && last.length + word.length + 1 > width) lines.push(word);
        else lines[lines.length - 1] = last ? last + " " + word : word;
    }
    return lines;
}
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

function atlas(frame, elapsed) {
    const tick = Math.floor(elapsed * 20);
    const now = moment(elapsed);
    specks(frame, tick);
    center(frame, 2, "[ SPECTRUM / QUESTLINE ATLAS ]", 1);
    segment(frame, 0, 21, columns - 1, 21, "-", 0);
    const current = now.stop % route.length;
    const chapterAt = index => storyAt(now.stop - current + index);
    for (let index = 1; index < route.length; ++index) {
        const from = route[index - 1];
        const to = route[index];
        segment(frame, from.x + 2, from.y, to.x + 1, to.y, ".", index <= current ? 1 : 0);
    }
    if (current < route.length - 1 && now.walk > 0) {
        const from = route[current];
        const to = route[current + 1];
        put(frame, Math.round(from.x + 2 + (to.x - from.x) * now.walk),
            Math.round(from.y + (to.y - from.y) * now.walk), "*", 3);
    }
    for (let index = 0; index < route.length; ++index) {
        const node = route[index];
        const name = (index === current ? "[*] " : "[O] ") + chapterAt(index).place;
        frame.fill(0, node.y * columns + node.x, node.y * columns + node.x + name.length);
        write(frame, node.x, node.y, name, index === current ? 3 : index < current ? 1 : 2);
    }
    const chapter = chapterAt(current);
    frame.fill(0, 22 * columns, 29 * columns);
    write(frame, 2, 23, "[ " + chapter.chapter + " ]", 1);
    write(frame, columns - 2 - progress(now.stop, now.page).length, 23, progress(now.stop, now.page), 0);
    wrap(chapter.pages[now.page], storyColumns).join("\n").slice(0, now.typed).split("\n")
        .forEach((line, row) => write(frame, 2, 25 + row, line, 2));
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
    else atlas(frame, elapsed);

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

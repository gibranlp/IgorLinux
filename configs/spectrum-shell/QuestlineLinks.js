.pragma library

function escaped(text) {
    return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");
}

function hasLink(text) {
    return /https?:\/\/[^\s<>"]/i.test(text);
}

function linkify(text, color) {
    const pattern = /https?:\/\/[^\s<>"]+/gi;
    let result = "";
    let last = 0;
    let match;
    while ((match = pattern.exec(text)) !== null) {
        // La puntuación del final suele ser de la frase, no del enlace.
        let link = match[0].replace(/[.,;:!?'\]}]+$/, "");
        while (link.endsWith(")") && link.split(")").length > link.split("(").length)
            link = link.slice(0, -1).replace(/[.,;:!?'\]}]+$/, "");
        const url = escaped(link);
        result += escaped(text.slice(last, match.index))
            + "<a href=\"" + url + "\"><span style=\"text-decoration: underline; color:" + color + ";\">" + url + "</span></a>";
        last = match.index + link.length;
    }
    return "<div style=\"white-space: pre-wrap;\">" + (result + escaped(text.slice(last))).replace(/\r\n?|\n/g, "<br>") + "</div>";
}

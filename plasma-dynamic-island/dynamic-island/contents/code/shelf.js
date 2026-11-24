// Local file references only. No filesystem operations or shell commands.
function normalize(value) {
    if (typeof value !== "string" || /[\u0000-\u001f\u007f?#]/.test(value)) return ""
    var match = /^file:\/\/(localhost)?(\/.*)$/i.exec(value)
    if (!match) return ""
    var parts = match[2].split("/")
    var clean = []
    try {
        for (var i = 1; i < parts.length; ++i) {
            var part = decodeURIComponent(parts[i])
            if (/[\u0000-\u001f\u007f/\\]/.test(part)) return ""
            if (!part || part === ".") continue
            if (part === "..") clean.pop()
            else clean.push(encodeURIComponent(part))
        }
    } catch (error) {
        return ""
    }
    return "file:///" + clean.join("/")
}

function add(existing, incoming) {
    var result = []
    var lists = [existing, incoming]
    for (var n = 0; n < lists.length; ++n) {
        var list = lists[n]
        if (!list || typeof list === "string" || typeof list.length !== "number") continue
        for (var i = 0; i < list.length && result.length < 20; ++i) {
            var url = normalize(list[i])
            if (url && result.indexOf(url) < 0) result.push(url)
        }
    }
    return result
}

function remove(existing, value) {
    var url = normalize(value)
    return add([], existing).filter(function (item) { return item !== url })
}

function name(value) {
    var url = normalize(value)
    if (!url) return ""
    return decodeURIComponent(url.substring(url.lastIndexOf("/") + 1)) || "/"
}

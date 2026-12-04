.pragma library
// Lecture des flux RSS publics de Pinterest (25 dernières épingles par flux, pas besoin de compte/API).

function cleanUser(u) { return (u || "").trim().replace(/^@/, "").replace(/[^A-Za-z0-9_.-]/g, "") }

// "Mon Tableau Déco" -> "mon-tableau-deco" ; accepte aussi une URL de tableau collée
function cleanBoard(b) {
    b = (b || "").trim()
    const m = b.match(/pinterest\.[a-z.]+\/[^\/]+\/([^\/?#]+)/i)
    if (m) b = m[1]
    return b.toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "")
            .replace(/[^a-z0-9_-]+/g, "-").replace(/^-+|-+$/g, "")
}

function feedUrl(user, board) {
    const u = cleanUser(user), b = cleanBoard(board)
    if (!u) return ""
    return "https://www.pinterest.com/" + u + "/" + (b ? b + ".rss" : "feed.rss")
}

function decode(s) {
    return s.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"')
            .replace(/&#39;/g, "'").replace(/&amp;/g, "&")
}

// -> [{ link, image, title }]
function parseRss(xml) {
    const out = []
    const items = (xml || "").match(/<item>[\s\S]*?<\/item>/g) || []
    for (const it of items) {
        const link = ((it.match(/<link>([^<]+)<\/link>/) || [])[1] || "").trim()
        const desc = decode((it.match(/<description>([\s\S]*?)<\/description>/) || [])[1] || "")
        let image = (desc.match(/<img src="([^"]+)"/) || [])[1] || ""
        if (!image) continue
        image = image.replace(/\/(236x|170x|75x75_RS)\//, "/474x/") // meilleure qualité
        const title = decode(((it.match(/<title>([\s\S]*?)<\/title>/) || [])[1] || "").trim())
        out.push({ link: link, image: image, title: title })
    }
    return out
}

// Image en taille originale (et 736x en secours si l'original n'existe pas)
function fullSizeUrls(image) {
    return [image.replace(/\/\d+x(\d+)?(_RS)?\//, "/originals/"), image.replace(/\/\d+x(\d+)?(_RS)?\//, "/736x/")]
}

// "pinterest-<id de l'épingle>.<ext>"
function fileName(pin) {
    const id = (pin.link.match(/\/pin\/(\d+)/) || [])[1] || String(Date.now())
    const ext = (pin.image.match(/\.(jpe?g|png|gif|webp)(\?|$)/i) || [])[1] || "jpg"
    return "pinterest-" + id + "." + ext.toLowerCase()
}

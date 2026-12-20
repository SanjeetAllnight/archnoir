import QtQuick

// One texel per stitch of the silhouette. Scale the finished sprite as a unit.
Canvas {
    id: sprite
    width: 36
    height: 24
    smooth: false
    required property string pose
    required property bool facingRight
    required property bool lookingUp
    required property int beat
    required property int wiggle
    onPoseChanged: requestPaint()
    onFacingRightChanged: requestPaint()
    onLookingUpChanged: requestPaint()
    onBeatChanged: requestPaint()
    onWiggleChanged: requestPaint()

    required property string coat
    readonly property bool tuxedo: coat === "tuxedo"
    onInksChanged: requestPaint()
    readonly property var inks: tuxedo ? ({
        "#": "#65707c", o: "#252834", h: "#373c48", s: "#252834",
        c: "#fff8eb", p: "#dd94a1", e: "#171920", i: "#edc961"
    }) : coat === "silver" ? ({
        "#": "#38404c", o: "#a9b4c1", h: "#d3dce2", s: "#556173",
        c: "#eef1ed", p: "#dfabb1", e: "#293038", i: "#87c9b3"
    }) : ({
        "#": "#563324", o: "#e78936", h: "#ffb957", s: "#a34b25",
        c: "#ffe6b4", p: "#ed9380", e: "#332924", i: "#b6cb73"
    })
    function stamp(ctx, x, y, rows) {
        for (let j = 0; j < rows.length; ++j) {
            const row = rows[j]
            for (let k = 0; k < row.length; ++k) {
                const ink = inks[row[k]]
                if (ink) {
                    ctx.fillStyle = ink
                    ctx.fillRect(x + k, y + j, 1, 1)
                }
            }
        }
    }
    readonly property var face: [
        ".#......#.", ".#o#...#o#", ".#po###po#", ".#hhsshhh#",
        "#ohhossooh#", "#ooshohieh#", ".#shhhhccep", "..#oohcccc#", "...##ccc##"
    ]
    readonly property var sleepyFace: [
        ".##....##", ".#o####o#", "#hhsssooh#", "#sohhohoh#",
        "#hohhheehhp", ".#oohhcccc#", "..##cccc##"
    ]
    readonly property var flank: [
        "...##########", ".##ohsshhssho##", "#oohhsohhsoooo#",
        "#sooooooooooohh#", "#sssoooooooohhc#", ".#oooooohhhccc#", "..############"
    ]
    readonly property var haunch: [
        ".....#####", "....#ohsso#", "...#ohhssoo#", "..#ooooshhcc#",
        ".#ssoooohhcc#", "#ooossooohcc#", "#sooooooshcc#",
        "#sssooooohcc#", ".#oooooohhcc#", "..#ooohhccccc#", "...##########"
    ]
    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0, 0, width, height)
        if (!facingRight) { ctx.translate(width, 0); ctx.scale(-1, 1) }
        const asleep = pose === "sleep"
        const curled = asleep || pose === "groom"
        const seated = ["sit", "swat", "groom", "inspect"].includes(pose)
        const jumping = pose === "pounce"
        const low = pose === "crouch"
        const bodyX = seated ? 13 : 10
        const bodyY = seated ? 10 : (low || asleep ? 15 : 12)

        // A ringed tail curls around sleeping feet and lifts on alert.
        let tail
        if (curled) tail = [[12,18],[10,20],[12,21],[15,21],[18,21],[21,20]]
        else if (seated) tail = [[14,18],[11,18],[8,16],[7,13],[6,10],[4,9],[3,10]]
        else if (jumping || low) tail = [[12,17],[9,16],[6,15],[3,14],[1,13]]
        else tail = [[12,16],[9,15],[7,13],[5,11],[4,8],[3,7]]
        for (let n = 0; n < tail.length; ++n)
            stamp(ctx, tail[n][0], tail[n][1] + (low && n > 2 ? wiggle : 0),
                  [".##.", n % 2 ? "#ss#" : "#oh#", ".oo."])

        // Far feet in shadow; the visible feet alternate on distance travelled.
        const step = (pose === "wander" || pose === "stalk") ? (beat ? 2 : -1) : 0
        if (!curled) {
            stamp(ctx, bodyX + 4 - step, 18, ["#ss", ".#s", ".#sc"])
            stamp(ctx, 22 + step, 18, ["#ss", ".#s", ".#sc"])
        }
        stamp(ctx, bodyX, bodyY + (low ? wiggle : 0), seated ? haunch : flank)
        const backX = jumping ? 6 : bodyX + 1 + step
        stamp(ctx, backX, jumping ? 16 : 19, ["#oo#", "#oh#", ".ccc#", ".###"])
        let pawX = seated ? 23 : 23 - step
        let pawY = 19
        if (jumping) { pawX = 28; pawY = 14 }
        if (pose === "swat") { pawX = beat ? 26 : 29; pawY = beat ? 14 : 10 }
        if (pose === "groom") { pawX = 25; pawY = beat ? 12 : 14 }
        if (asleep) { pawX = 24; pawY = 20 }
        if (jumping || pose === "swat")
            stamp(ctx, 23, pawY + 1, ["..#######", "#ooohhcc#", ".######"])
        stamp(ctx, pawX, pawY, ["#oh#", "#hc#", ".ccc#", ".###"])

        const headX = asleep ? 18 : seated ? 20 : 22
        const watching = pose === "stalk" || pose === "swat"
        const headY = asleep ? 14 : low ? 12 : jumping ? 8 :
                      pose === "inspect" ? 10 : seated ? 4 : 8
        const faceY = headY - (watching && lookingUp ? 2 : 0)
        stamp(ctx, headX, faceY,
              curled || pose === "inspect" ? sleepyFace : face)
        if (tuxedo) {
            // White blaze widens into the muzzle and chest.
            stamp(ctx, headX + 5, faceY + 3, ["c", "cc", "cc", "ccc"])
            stamp(ctx, bodyX + (seated ? 8 : 10), bodyY + 3, ["ccc", "ccc", ".cc"])
        }
    }
}

import QtQuick

Item {
    id: cat
    required property rect clockRect

    property var companions: []
    property DesktopCat playmate: null
    property string coat: "ginger"
    property real catSize: 100
    property real awarenessRadius: 2.7 * catSize
    property real chaseSpeed: 1.35 * catSize // logical pixels per second
    property real cx: width * 0.65
    property real cy: height * 0.55
    readonly property real span: Math.min(catSize, width, height)
    readonly property real centerX: clamp(cx, span / 2, width - span / 2)
    readonly property real centerY: clamp(cy, span / 3, height - span / 3)
    property string pose: "sit"
    property bool facingRight: true
    property point prey
    property point start
    property point goal
    property double seen: 0
    property double since: Date.now()
    property real phase: 0
    property int stride: 0
    property real mileage: 0
    property bool goingToBed: false
    property CatActivity activity
    property Firefly firefly
    property double nextChase: 0
    property double alertUntil: 0
    property real paceOrigin: 0
    readonly property bool dancing: pose === "sway"

    function notify() {
        alertUntil = Date.now() + 2850
        playmate = null
        // Approach the left edge of Mako's top-right notification.
        goal = Qt.point(Math.max(span / 2, width - 274 - span * 0.33), span * 0.6)
        enter("alert")
    }

    function react(now) {
        if (!activity || !width || !height || now < alertUntil || now - seen < 2000) return
        if (["crouch", "pounce", "inspect", "swat", "stalk"].includes(pose)) return
        if (coat === "ginger" && activity.playing && clockRect.width > 0) {
            if (!["perch", "sway"].includes(pose)) {
                goal = Qt.point(clockRect.x + clockRect.width * 0.6, clockRect.y - span / 3)
                enter("perch")
            }
        } else if (coat === "silver" && activity.busy) {
            if (pose !== "pace") {
                paceOrigin = centerX
                enter("pace")
            }
        } else if (activity.idle) {
            goingToBed = false
            if (pose !== "sleep") enter("sleep")
        } else if (pose === "sleep" && !goingToBed) {
            nextChase = now + 2000 + Math.random() * 12000
            enter("sit")
        } else if (["pace", "perch", "sway", "alert", "paw"].includes(pose)) {
            enter("sit")
        } else if (firefly && now >= nextChase && availableForPlay(now)) {
            nextChase = now + 19000 + Math.random() * 18000
            enter("chase")
        }
    }
    Timer {
        interval: 650; repeat: true; running: cat.visible
        onTriggered: cat.react(Date.now())
    }

    function clamp(v, lo, hi) { return Math.max(lo, Math.min(v, hi)) }
    // Check the full sprite footprint, including the tail and raised paws.
    function roomAt(x, y) {
        return companions.every(other => {
            const gap = (span + other.span) / 2 + 2
            return Math.abs(x - other.centerX) >= gap || Math.abs(y - other.centerY) >= gap * 2 / 3
        })
    }
    function moveTo(x, y) {
        x = clamp(x, span / 2, width - span / 2)
        y = clamp(y, span / 3, height - span / 3)
        if (!roomAt(x, y)) {
            if (x !== centerX && roomAt(x, centerY)) y = centerY
            else if (y !== centerY && roomAt(centerX, y)) x = centerX
            else return false
        }
        cx = x
        cy = y
        return true
    }
    function availableForPlay(now) {
        return now - seen > 2200 && ["sit", "wander", "groom"].includes(pose)
    }
    function invite() {
        const now = Date.now()
        if (!availableForPlay(now)) return false
        const candidates = companions.filter(other => other.availableForPlay(now))
        if (!candidates.length) return false
        const other = candidates[Math.floor(Math.random() * candidates.length)]
        playmate = other
        other.playmate = cat
        enter("approach")
        other.enter("approach")
        return true
    }
    function approachFriend(dt, age) {
        const other = playmate
        if (!other || other.playmate !== cat || other.pose !== "approach" || age > 6500) {
            playmate = null
            enter("sit")
            return
        }
        const dx = other.centerX - centerX, dy = other.centerY - centerY
        facingRight = dx >= 0
        const reach = (span + other.span) / 2 + 8
        if (Math.abs(dx) <= reach && Math.abs(dy) <= reach * 2 / 3) {
            other.facingRight = !facingRight
            for (const friend of [cat, other]) {
                friend.playmate = null
                friend.enter("playSwat")
            }
            return
        }
        const step = Math.min(chaseSpeed * dt, Math.hypot(dx, dy))
        const angle = Math.atan2(dy, dx)
        if (moveTo(centerX + step * Math.cos(angle), centerY + step * Math.sin(angle))) {
            mileage += step
            stride = Math.floor(mileage / (span * 0.11)) % 2
        }
    }
    function enter(next) {
        pose = next
        since = Date.now()
        phase = 0
    }
    function observe(x, y) {
        if (["crouch", "pounce", "inspect"].includes(pose)) return
        const now = Date.now()
        const dt = now - seen
        const distance = Math.hypot(x - centerX, y - centerY)
        const previous = Math.hypot(prey.x - centerX, prey.y - centerY)
        const delta = Math.hypot(x - prey.x, y - prey.y)
        if (delta < 1 && seen) return
        const flick = dt < 180 && distance - previous > 1 && delta / Math.max(4, dt) > 0.48
        if (distance > awarenessRadius && !(flick && previous < awarenessRadius)) return
        playmate = null
        prey = Qt.point(x, y)
        seen = now
        facingRight = x >= centerX
        if (flick && distance > span * 0.85) {
            start = Qt.point(centerX, centerY)
            goal = Qt.point(clamp(x, span / 2, width - span / 2),
                            clamp(y, span / 3, height - span / 3))
            enter("crouch")
        } else if (distance < span * 0.78) {
            if (pose !== "swat") enter("swat")
        } else if (pose !== "stalk") enter("stalk")
    }

    Timer {
        interval: 32
        repeat: true
        running: cat.visible && ["alert", "paw", "chase", "pace", "perch", "sway", "approach", "playSwat", "stalk", "swat", "crouch", "pounce", "inspect", "wander", "groom"].includes(cat.pose)
        property double previous: 0
        onRunningChanged: previous = Date.now()
        onTriggered: {
            const now = Date.now()
            cat.advance(now, Math.min(0.08, (now - previous) / 1000))
            previous = now
        }
    }

    function advance(now, dt) {
        const age = now - since
        if (pose === "paw") {
            facingRight = true
            stride = Math.floor(age / 145) % 2
            if (now >= alertUntil) enter("sit")
        } else if (pose === "sway") {
            phase = Math.sin(age * Math.PI / 480)
        } else if (["alert", "chase", "pace", "perch"].includes(pose)) {
            if (pose === "chase") {
                if (!firefly || age > 9000) { enter("sit"); return }
                goal = Qt.point(firefly.px, firefly.py)
            } else if (pose === "pace") {
                goal = Qt.point(clamp(paceOrigin + (facingRight ? 1 : -1) * span * 1.6,
                                      span / 2, width - span / 2), centerY)
            }
            const dx = goal.x - centerX, dy = goal.y - centerY
            const distance = Math.hypot(dx, dy)
            const reach = pose === "chase" ? span * 0.42 : 2
            const speed = pose === "alert" ? Math.max(width, height) : chaseSpeed * (pose === "perch" ? 2 : 1.4)
            const step = Math.min(distance - reach, speed * dt)
            if (step > 0.2 && !moveTo(centerX + dx * step / distance, centerY + dy * step / distance)) {
                // Walk around a companion blocking the route to the clock or notification.
                if (pose === "pace") facingRight = !facingRight
                else if (age < (pose === "alert" ? 1900 : 10000)) {
                    if (!moveTo(centerX, centerY + step))
                        moveTo(centerX + (dx > 0 ? -step : step), centerY)
                } else enter(pose === "alert" ? "paw" : "sit")
                return
            }
            if (step <= 0.2) {
                if (pose === "pace") facingRight = !facingRight
                else if (pose === "alert") enter("paw")
                else if (pose === "perch") enter("sway")
                else enter(distance < span ? "playSwat" : "sit")
                return
            }
            facingRight = dx >= 0
            mileage += step
            stride = Math.floor(mileage / (span * 0.11)) % 2
        } else if (pose === "approach") {
            approachFriend(dt, age)
        } else if (pose === "playSwat") {
            stride = Math.floor(age / 140 + (facingRight ? 0 : 1)) % 2
            if (age > 950) enter("sit")
        } else if (pose === "crouch") {
            phase = Math.min(1, age / 190)
            if (phase === 1) enter("pounce")
        } else if (pose === "pounce") {
            phase = Math.min(1, age / 380)
            const clear = moveTo(start.x + (goal.x - start.x) * phase,
                                 start.y + (goal.y - start.y) * phase - span * 0.58 * Math.sin(Math.PI * phase))
            if (!clear || phase === 1) enter("inspect")
        } else if (pose === "inspect") {
            if (age > 470) enter("sit")
        } else if (pose === "swat" || pose === "groom") {
            stride = Math.floor(age / (pose === "swat" ? 100 : 240)) % 2
            if (pose === "swat" ? now - seen > 340 : age > 2300) enter("sit")
        } else {
            const hunting = pose === "stalk"
            if (hunting && now - seen > 1200) { enter("sit"); return }
            const dest = hunting ? prey : goal
            const dx = dest.x - centerX, dy = dest.y - centerY
            const distance = Math.hypot(dx, dy)
            const step = Math.min(distance - (hunting ? span * 0.53 : 0),
                                  chaseSpeed * dt * (hunting ? 1 : 0.65))
            if (step > 0.2) {
                if (!moveTo(centerX + dx * step / distance, centerY + dy * step / distance)) {
                    enter("sit")
                    return
                }
                facingRight = dx >= 0
                mileage += step
                stride = Math.floor(mileage / (span * 0.11)) % 2
            } else if (!hunting) enter(goingToBed ? "sleep" : "sit")
        }
    }
    Timer {
        interval: cat.pose === "sleep" ? 32000 : 8500
        running: cat.visible && (cat.pose === "sit" || cat.pose === "sleep")
        onTriggered: {
            if (cat.activity?.idle) return
            if (Math.random() < 0.55 && cat.invite()) return
            if (Math.random() < 0.3) { cat.enter("groom"); return }
            cat.goingToBed = Math.random() < 0.42
            const card = cat.clockRect.width > 0 ? cat.clockRect : null
            const x = card && cat.goingToBed ? card.x + card.width * (0.15 + Math.random() * 0.7) : Math.random() * cat.width
            const y = card && cat.goingToBed ? card.y - cat.span / 3 : Math.random() * cat.height
            cat.goal = Qt.point(cat.clamp(x, cat.span / 2, cat.width - cat.span / 2),
                                cat.clamp(y, cat.span / 3, cat.height - cat.span / 3))
            cat.enter("wander")
        }
    }
    CatSprite {
        x: Math.round(cat.centerX - width / 2)
        y: Math.round(cat.centerY - height / 2)
        scale: cat.span / width
        coat: cat.coat
        rotation: cat.dancing ? cat.phase * 9 : 0
        transformOrigin: Item.Center
        pose: {
            if (cat.dancing) return "sit"
            if (["alert", "chase", "perch", "pace", "approach"].includes(cat.pose)) return "stalk"
            if (["paw", "playSwat"].includes(cat.pose)) return "swat"
            return cat.pose
        }
        facingRight: cat.facingRight
        beat: cat.stride
        wiggle: cat.pose === "crouch" ? Math.round(2 * Math.sin(cat.phase * Math.PI * 2)) : 0
        lookingUp: cat.prey.y < cat.centerY - cat.span * 0.15
    }
}

// Small filled line graph over a rolling history.
import QtQuick

Canvas {
    id: c
    property var series: []          // array of arrays
    property var colors: []
    property real maxValue: 0        // 0 = auto
    property int points: 60
    property color accent: "#5fd3df"
    onAccentChanged: requestPaint()
    onColorsChanged: requestPaint()
    // Canvas wants CSS colour strings
    function css(col, a) {
        const q = Qt.color(col)
        return "rgba(" + Math.round(q.r * 255) + "," + Math.round(q.g * 255) + "," + Math.round(q.b * 255) + "," + a + ")"
    }
    renderStrategy: Canvas.Cooperative

    function push(values) {
        const s = series.length ? series : values.map(() => [])
        for (let i = 0; i < values.length; ++i) {
            s[i].push(values[i])
            while (s[i].length > points) s[i].shift()
        }
        series = s
        requestPaint()
    }

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        // grid
        ctx.strokeStyle = css(c.accent, 0.07)
        ctx.lineWidth = 1
        for (let gy = 1; gy < 4; ++gy) {
            const y = Math.round(height * gy / 4) + 0.5
            ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke()
        }
        if (!series.length) return
        let mx = maxValue
        if (mx <= 0) {
            mx = 1
            for (const s of series) for (const v of s) mx = Math.max(mx, v)
            mx *= 1.15
        }
        const step = width / (points - 1)
        for (let i = 0; i < series.length; ++i) {
            const s = series[i]
            if (s.length < 2) continue
            const col = colors[i] || c.accent
            const x0 = width - (s.length - 1) * step
            ctx.beginPath()
            ctx.moveTo(x0, height)
            for (let j = 0; j < s.length; ++j)
                ctx.lineTo(x0 + j * step, height - (s[j] / mx) * (height - 2))
            ctx.lineTo(width, height)
            ctx.closePath()
            const grad = ctx.createLinearGradient(0, 0, 0, height)
            grad.addColorStop(0, css(col, 0.28))
            grad.addColorStop(1, css(col, 0.0))
            ctx.fillStyle = grad
            ctx.fill()
            ctx.beginPath()
            for (let j = 0; j < s.length; ++j) {
                const x = x0 + j * step, y = height - (s[j] / mx) * (height - 2)
                if (j === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y)
            }
            ctx.strokeStyle = css(col, 1)
            ctx.lineWidth = 1.4
            ctx.stroke()
        }
    }
}

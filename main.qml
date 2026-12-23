/*
 * Last Beam screen saver.
 *
 * Deep, dark water with the last of the daylight reaching down into it. The
 * beam is a bundle of rays that gather, part and go out. It drifts from side to
 * side over minutes, and flakes sinking through the water light up inside it.
 * Now and then it fades out altogether, and comes back somewhere else.
 *
 * Two shaders do the drawing:
 *   1. The light, into a 960x540 texture that is scaled to the screen: it is
 *      soft, so the lower resolution does not show.
 *   2. The flakes, one mesh of 770 small quads placed by the vertex shader.
 * The only JavaScript is the clock and four slow sines, 30 times a second.
 *
 * Kind to the panel: mostly black, nothing stays where it is, and every start
 * is at another point in the cycle.
 */
import QtQuick 2.4
import Eos.Window 0.1

WebOSWindow {
    id: win

    // The compositor's layout size. Screen can report a smaller one.
    width: 1920
    height: 1080

    windowType: "_WEBOS_WINDOW_TYPE_SCREENSAVER"
    appId: "com.webos.app.screensaver"
    title: "Screen Saver"
    visible: true
    color: "black"

    // Bright (1) or dim (0), written in when the screen saver is staged.
    property int level: __TVWEB_LEVEL__
    property real gain: level > 0 ? 1.0 : 0.58

    // Seconds between one rest in the dark and the next.
    readonly property int cycle: 240

    property real t: 0          // the water's clock, in seconds
    property double last: 0     // when it was last moved on
    property real rise: 0       // 0 to 1 over the first seconds: fades in from black

    // The beam, worked out by move(). Across the screen, 0 is the middle and
    // 0.89 the edge; the screen is 1 high.
    property real at: 0         // where it comes in
    property real lean: 0       // how far it leans
    property real beam: 0       // how strong it is
    property real second: 0     // how strong the faint one opposite is
    property real wake: 0       // 0 while resting in the dark, else 1

    function ease(x) {
        x = Math.max(0, Math.min(1, x));
        return x * x * (3 - 2 * x);
    }

    function move() {
        var n = Math.floor(t / cycle), p = t - n * cycle;
        // Up over 14 seconds, down over 14, and 5 in the dark.
        wake = ease(p / 14) * ease((cycle - 5 - p) / 14) * ease(rise);
        // Each cycle takes up the drift at another point, so the beam comes
        // back somewhere else. It is dark when this changes.
        var turn = (n * 2.4) % 6.28318;
        at = 0.56 * Math.sin(t * 0.031 + turn) + 0.12 * Math.sin(t * 0.071);
        lean = 0.3 * Math.sin(t * 0.043 + 1.2);
        beam = wake * (0.86 + 0.2 * Math.sin(t * 0.09) + 0.08 * Math.sin(t * 0.23));
        second = wake * (0.35 + 0.35 * Math.sin(t * 0.05 + 4.0));
    }

    // ------------------------------------------------------------ 1. The light

    // Smooth, seamless noise: a different field in each of red, green and blue.
    Image {
        id: noiseImage
        source: "noise.png"
        width: 256
        height: 256
    }
    ShaderEffectSource {
        id: noiseField
        sourceItem: noiseImage
        hideSource: true
        smooth: true
        wrapMode: ShaderEffectSource.Repeat
        textureSize: Qt.size(256, 256)
    }

    ShaderEffect {
        id: light
        width: win.width
        height: win.height
        blending: false
        property variant noise: noiseField
        property real t: win.t
        property real at: win.at
        property real lean: win.lean
        property real beam: win.beam
        property real second: win.second
        property real wake: win.wake
        property real gain: win.gain
        fragmentShader: "
            #ifdef GL_ES
            precision highp float;
            #endif
            varying highp vec2 qt_TexCoord0;
            uniform lowp float qt_Opacity;
            uniform sampler2D noise;
            uniform highp float t;
            uniform highp float at;
            uniform highp float lean;
            uniform highp float beam;
            uniform highp float second;
            uniform highp float wake;
            uniform highp float gain;

            // Rays fan out from a point above the screen. Two fields slide over
            // each other, so the rays gather, part and go out.
            float rays(float a, float y, float s) {
                float r = texture2D(noise, vec2(a * 0.52 + t * 0.0045, t * 0.0061 + s)).r
                        * texture2D(noise, vec2(a * 0.93 - t * 0.0057, t * 0.0083 + s + 0.4)).g;
                float fine = texture2D(noise, vec2(a * 2.3 + t * 0.006, t * 0.0127 + s)).b;
                return smoothstep(0.06, 0.62, r) * (1.0 + (fine - 0.5) * 1.1 * exp(-y * 1.5));
            }
            // How bright one beam is here: x is how far it comes in from the
            // middle, y its lean, z its width.
            float shaft(vec2 p, vec3 b, float s, out float core) {
                float d = p.y + 0.42;
                float a = (p.x - b.x + b.y * p.y) / d;
                float e = a / b.z;
                core = exp(-e * e * 2.6);
                return core * (0.2 + 1.35 * rays(a, p.y, s)) * exp(-p.y * 1.7) * 0.74 / (0.35 + d);
            }
            void main() {
                vec2 p = vec2((qt_TexCoord0.x - 0.5) * 1.7778, qt_TexCoord0.y);
                float core, other;
                float b = shaft(p, vec3(at, lean, 0.62), 0.0, core) * beam;
                float b2 = shaft(p, vec3(0.1 - at * 0.8, lean * 0.6, 0.34), 0.3, other) * second;

                // Murk hanging in the light, sinking slowly.
                vec2 m = vec2(p.x * 0.42 + t * 0.004, p.y * 0.5 - t * 0.0065);
                vec2 bend = 0.05 * texture2D(noise, m * 1.7 + t * 0.003).gr;
                float murk = 0.65 * texture2D(noise, m + bend + vec2(0.5, 0.23)).r
                           + 0.35 * texture2D(noise, m * 2.6 - vec2(t * 0.006, 0.0)).b;
                b *= 0.5 + 0.95 * murk;

                // Where it comes in, the swell far above makes it flicker.
                float top = exp(-p.y * 9.0) * core * beam
                          * smoothstep(0.35, 0.8, texture2D(noise, vec2(p.x * 0.9 + t * 0.012, t * 0.02)).r);

                // Teal near the top, deep blue further down.
                vec3 col = mix(vec3(0.17, 0.50, 0.55), vec3(0.02, 0.17, 0.31), smoothstep(0.0, 0.85, p.y))
                         * (b + b2 * 0.55);
                col += vec3(0.05, 0.14, 0.15) * top;
                col += vec3(0.0, 0.014, 0.026) * exp(-p.y * 2.2) * wake;
                col *= gain;

                // A little grain, so that slow gradients do not band.
                float grain = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
                col += grain / 160.0 * smoothstep(0.0, 0.02, col.b);
                gl_FragColor = vec4(max(col, 0.0), 1.0) * qt_Opacity;
            }"
    }

    ShaderEffectSource {
        id: frame
        sourceItem: light
        hideSource: true
        live: false
        smooth: true
        textureSize: Qt.size(960, 540)
    }

    // The light, scaled to the screen.
    ShaderEffect {
        width: win.width
        height: win.height
        blending: false
        property variant source: frame
    }

    // ----------------------------------------------------------- 2. The flakes

    // One mesh for them all. A flake is four rows of it: the first and last are
    // drawn together to a point, so nothing shows between one and the next.
    ShaderEffect {
        width: win.width
        height: win.height
        mesh: GridMesh { resolution: Qt.size(1, 770 * 4 - 1) }
        property real t: win.t
        property real at: win.at
        property real lean: win.lean
        property real beam: win.beam
        property real wake: win.wake
        property real gain: win.gain
        vertexShader: "
            uniform highp mat4 qt_Matrix;
            attribute highp vec4 qt_Vertex;
            attribute highp vec2 qt_MultiTexCoord0;
            uniform highp float t;
            uniform highp float at;
            uniform highp float lean;
            uniform highp float beam;
            uniform highp float wake;
            uniform highp float gain;
            varying mediump vec2 spot;
            varying mediump vec3 shape;

            highp float hash(highp float n) {
                return fract(sin(n * 12.9898) * 43758.5453);
            }
            void main() {
                highp float row = floor(qt_MultiTexCoord0.y * 3079.0 + 0.5);
                highp float id = floor(row / 4.0);
                highp float part = row - id * 4.0;
                // Placed evenly rather than at random, so that they never bunch up.
                highp float r1 = fract(id * 0.7548777), r2 = fract(id * 0.5698403), r3 = hash(id + 2003.7);
                highp float r4 = hash(id + 3001.9) * 6.28318, r5 = hash(id + 4007.1);

                // Fine dust far off, then flakes, then a few larger ones near by.
                highp float near = 0.35, size = 5.0, strong = 0.75;
                if (id >= 420.0) { near = 0.6; size = 9.0; strong = 0.85; }
                if (id >= 680.0) { near = 1.1; size = 16.0; strong = 0.8; }

                // They sink slowly, and all ride the same swell.
                highp float scale = 0.5 + r3;
                highp vec2 swell = vec2(46.0 * sin(t * 0.21) + 24.0 * sin(t * 0.37 + 1.0), 13.0 * sin(t * 0.29 + 2.0));
                highp vec2 pos = vec2(r1 * 2000.0 + near * (swell.x + 12.0 * sin(t * 0.3 + r4)),
                                      r2 * 1160.0 + near * (swell.y + t * 9.0 * scale));
                pos = mod(pos, vec2(2000.0, 1160.0)) - 40.0;

                // How much of the beam falls on this one.
                highp float y = pos.y / 1080.0;
                highp float e = ((pos.x - 960.0) / 1080.0 - at + lean * y) / (y + 0.42) / 0.62;
                highp float lit = 0.05 * wake + 1.45 * beam * exp(-e * e * 2.6) * exp(-y);
                // It turns as it falls, catching the light on and off.
                highp float face = sin(t * (0.35 + r5 * 0.6) + r4 * 5.0);
                highp float glow = strong * (0.35 + 0.65 * r5) * (0.45 + 0.85 * face * face) * lit;

                highp vec2 corner = vec2(qt_MultiTexCoord0.x < 0.5 ? -1.0 : 1.0, part < 1.5 ? -1.0 : 1.0);
                spot = corner;
                shape = vec3(0.34 * cos(r4 * 3.0), 0.34 * sin(r4 * 3.0), min(glow, 1.0) * gain);
                if (part < 0.5 || part > 2.5) corner.x = 0.0;
                // Too dim to see: not drawn at all.
                if (glow < 0.012) corner = vec2(0.0);
                highp float turn = r4 + t * 0.12 * (r5 - 0.5);
                corner *= size * scale * 0.5 * vec2(1.0, 0.8);
                pos += vec2(corner.x * cos(turn) - corner.y * sin(turn), corner.x * sin(turn) + corner.y * cos(turn));
                gl_Position = qt_Matrix * vec4(pos, 0.0, 1.0);
            }"
        fragmentShader: "
            uniform lowp float qt_Opacity;
            varying mediump vec2 spot;
            varying mediump vec3 shape;
            void main() {
                // Two soft clumps run together: ragged, with no hard centre.
                mediump vec2 q = spot - shape.xy, w = spot + shape.xy * 0.9;
                mediump float a = exp(-dot(q, q) * 7.0) + 0.75 * exp(-dot(w, w) * 11.0);
                mediump float edge = max(0.0, 1.0 - dot(spot, spot) * 0.5);
                gl_FragColor = vec4(vec3(0.59, 0.75, 0.80) * min(a, 1.0) * edge * shape.z, 0.0) * qt_Opacity;
            }"
    }

    // ------------------------------------------------------------- The clock

    Timer {
        interval: 33
        running: true
        repeat: true
        onTriggered: {
            var now = Date.now();
            var dt = win.last ? Math.max(0, Math.min((now - win.last) / 1000, 0.1)) : 0.033;
            win.last = now;
            win.t += dt;
            if (win.rise < 1) win.rise = Math.min(1, win.rise + dt / 4);
            win.move();
            frame.scheduleUpdate();
        }
    }

    // Start in one of 200 cycles, somewhere in the first half of it, well
    // before its rest in the dark.
    Component.onCompleted: {
        t = cycle * Math.floor(Math.random() * 200) + 10 + Math.random() * cycle * 0.5;
        move();
    }
}

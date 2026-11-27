import Cocoa

// 사용법: ClaudeDance [메시지] [--style bounce|wiggle|spin|jump|windmill|drive|snowman] [--position top|top-left|top-right|bottom|bottom-left|bottom-right|center] [--duration 초]
let phrases = ["답변완료", "기쁨의 댄스", "집에 가고싶은 댄스"]
let message = CommandLine.arguments.count > 1 && !CommandLine.arguments[1].hasPrefix("--") ? CommandLine.arguments[1] : phrases.randomElement()!
// --duration 으로 지정하지 않으면 10초, 1초에서 60초 사이로 제한
let duration: Double = {
    if let i = CommandLine.arguments.firstIndex(of: "--duration"),
       i + 1 < CommandLine.arguments.count,
       let d = Double(CommandLine.arguments[i + 1]) { return min(max(d, 1), 60) }
    return 10
}()

enum DanceStyle: String, CaseIterable {
    case bounce, wiggle, spin, jump, windmill, drive, snowman
}
// --style 로 지정하지 않으면 매번 무작위
let style: DanceStyle = {
    if let i = CommandLine.arguments.firstIndex(of: "--style"),
       i + 1 < CommandLine.arguments.count,
       let s = DanceStyle(rawValue: CommandLine.arguments[i + 1]) { return s }
    return DanceStyle.allCases.randomElement()!
}()

enum DancePosition: String {
    case top, topLeft = "top-left", topRight = "top-right"
    case bottom, bottomLeft = "bottom-left", bottomRight = "bottom-right"
    case center
}
// --position 으로 지정하지 않으면 화면 위쪽 가운데
let position: DancePosition = {
    if let i = CommandLine.arguments.firstIndex(of: "--position"),
       i + 1 < CommandLine.arguments.count,
       let p = DancePosition(rawValue: CommandLine.arguments[i + 1]) { return p }
    return .top
}()

final class DanceView: NSView {
    var t: Double = 0
    let orange = NSColor(calibratedRed: 0.851, green: 0.467, blue: 0.341, alpha: 1)   // Claude 오렌지 #D97757

    override var isFlipped: Bool { false }

    override func draw(_ dirtyRect: NSRect) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let w = bounds.width
        let beat = t * 2 * .pi * 2.2                       // 초당 2.2번 들썩
        let step = floor(t * 2.2 * 4).truncatingRemainder(dividingBy: 4)  // 픽셀 느낌 4프레임
        let s: CGFloat = 3                                  // 픽셀 1칸 크기
        let cols = 42.0, top: CGFloat = 52 + 28 * s
        let left = (w - CGFloat(cols) * s) / 2

        // 춤 종류별 움직임
        var hop: CGFloat = 0, tilt: CGFloat = 0, flip: CGFloat = 1
        var armL = 0, armR = 0, legUp = false
        // 회전 중심과 크기, 좌우 이동량
        var pivotY: CGFloat = 52, scale: CGFloat = 1, dx: CGFloat = 0
        switch style {
        case .bounce:
            // 통통 튀며 팔 번갈아 흔들기
            hop = CGFloat(round(abs(sin(beat)) * 6)) * s
            tilt = sin(beat) * 0.12
            armL = step < 2 ? -2 : 0; armR = step < 2 ? 0 : -2
            legUp = Int(step) % 2 == 0
        case .wiggle:
            // 제자리에서 만세하고 좌우로 크게 흔들기
            tilt = sin(beat) * 0.28
            armL = -4; armR = -4
            legUp = tilt > 0
        case .spin:
            // 제자리에서 빙글빙글 돌기
            flip = CGFloat(cos(t * 2 * .pi * 0.9))
            hop = CGFloat(round(abs(sin(beat)) * 2)) * s
            armL = -1; armR = -1
            legUp = Int(step) % 2 == 0
        case .jump:
            // 크게 점프하며 공중에서 만세
            hop = CGFloat(round(max(sin(beat / 2), 0) * 7)) * s
            armL = hop > 0 ? -6 : 0; armR = armL
            legUp = hop > 0
        case .windmill:
            // 몸통 전체가 굴러가듯 360도 돌면서 오른쪽으로 사라졌다가 왼쪽에서 다시 나옴
            // 창 밖으로 완전히 나간 뒤에 반대편에서 들어오도록 이동 구간을 창 너비보다 넓게 잡음
            let span = w + 140
            let dist = CGFloat(t) * 180
            dx = (dist + span / 2).truncatingRemainder(dividingBy: span) - span / 2
            tilt = -dist / 40
            pivotY = top - 14 * s
            scale = 0.7
            armL = -2; armR = -2
            legUp = Int(step) % 2 == 0
        case .drive:
            // 회색 스파크를 타고 왼쪽에서 오른쪽으로 달리다가 창 밖으로 완전히 나가면 왼쪽에서 다시 들어옴
            let span: CGFloat = 450
            dx = (CGFloat(t) * 120 + span / 2).truncatingRemainder(dividingBy: span) - span / 2
            // 노면 따라 덜컹거림
            hop = step == 0 ? s : 0
            pivotY = 104
            scale = 0.5
            // 한 손은 핸들, 한 손은 흔들기
            armL = -1; armR = Int(step) % 2 == 0 ? -6 : -5
        case .snowman:
            // 산타모자를 쓰고 옆에서 눈사람을 만들다가, 다 만들면 만세하며 점프
            dx = -52
            scale = 0.6
            if snowmanBuild < 1 {
                // 눈을 굴리고 토닥토닥
                hop = CGFloat(round(abs(sin(beat)) * 2)) * s
                tilt = -0.08 + sin(beat) * 0.05
                armL = step < 2 ? -1 : 0; armR = step < 2 ? 0 : -3
                legUp = Int(step) % 2 == 0
            } else {
                hop = CGFloat(round(max(sin(beat / 2), 0) * 7)) * s
                armL = hop > 0 ? -6 : 0; armR = armL
                legUp = hop > 0
            }
        }

        if style == .snowman { drawSnowman(ctx, cx: w / 2 + 55, progress: snowmanBuild) }

        // 운전석에 앉은 Claw'd 가 차 중앙보다 조금 앞쪽에 오도록 차 위치를 잡음
        let carLeft = w / 2 + dx - 30.5 * s
        var glass: [CGRect] = []
        if style == .drive {
            glass = drawCar(ctx, left: carLeft, bump: hop, s: s)
        } else {
            // 그림자
            ctx.setFillColor(NSColor.black.withAlphaComponent(0.2 - hop / 150).cgColor)
            let shadowW = (32 * s - hop) * scale
            ctx.fill(CGRect(x: w / 2 + dx - shadowW / 2, y: 44, width: shadowW, height: s * 1.5))
        }

        ctx.saveGState()
        // 차에 탄 경우 유리창 안쪽만 보이게 함
        if style == .drive { ctx.clip(to: glass) }
        ctx.translateBy(x: w / 2 + dx, y: pivotY + hop)
        ctx.rotate(by: tilt)
        ctx.scaleBy(x: flip * scale, y: scale)
        ctx.translateBy(x: -w / 2, y: -pivotY)

        func px(_ c: Int, _ r: Int, _ cw: Int = 1, _ rh: Int = 1) {
            ctx.fill(CGRect(x: left + CGFloat(c) * s, y: top - CGFloat(r + rh) * s, width: CGFloat(cw) * s, height: CGFloat(rh) * s))
        }

        ctx.setFillColor(orange.cgColor)
        px(5, 0, 32, 23)                                    // 몸통
        // 팔
        px(0, 11 + armL, 5, 6)
        px(37, 11 + armR, 5, 6)
        // 다리
        for (c, lifted) in [(5, legUp), (10, !legUp), (30, legUp), (35, !legUp)] {
            px(c, 23, 2, lifted ? 3 : 5)
        }
        // 눈 (가끔 깜빡)
        ctx.setFillColor(NSColor.black.cgColor)
        let blink = t.truncatingRemainder(dividingBy: 1.6) < 0.12
        if blink { px(10, 9, 2, 1); px(30, 9, 2, 1) }
        else { px(10, 5, 2, 6); px(30, 5, 2, 6) }
        // 차를 탈 때는 아이코스를 물고 있음
        if style == .drive {
            // 히츠 필터, 홀더, 홀더 끝 캡, 가열 중 LED
            ctx.setFillColor(NSColor(calibratedRed: 0.93, green: 0.87, blue: 0.74, alpha: 1).cgColor)
            px(22, 12, 4, 2)
            ctx.setFillColor(NSColor(calibratedWhite: 0.93, alpha: 1).cgColor)
            px(26, 12, 13, 2)
            ctx.setFillColor(NSColor(calibratedWhite: 0.3, alpha: 1).cgColor)
            px(39, 12, 2, 2)
            ctx.setFillColor(NSColor(calibratedRed: 0.55, green: 0.85, blue: 1, alpha: 1).cgColor)
            px(33, 12, 2, 1)
            // 3초마다 한 번씩 증기를 내뿜음
            let puff = t.truncatingRemainder(dividingBy: 3)
            if puff > 2 {
                let p = puff - 2
                ctx.setFillColor(NSColor.white.withAlphaComponent(0.85 * (1 - p)).cgColor)
                for i in 0..<3 {
                    px(19 - i * 2, 10 - Int(p * 8) - i * 2, 2 + i, 1)
                }
            }
        }
        // 눈사람 만들 때는 산타모자를 씀
        if style == .snowman {
            let red = NSColor(calibratedRed: 0.84, green: 0.13, blue: 0.16, alpha: 1)
            ctx.setFillColor(red.cgColor)
            let line = NSColor(calibratedRed: 0.62, green: 0.68, blue: 0.76, alpha: 1)
            // 위로 갈수록 좁아지며 오른쪽으로 기울어지는 모자
            ctx.setFillColor(red.cgColor)
            for k in 0..<7 { px(6 + k * 3, -4 - k * 2, 30 - k * 4, 3) }
            // 끝이 오른쪽으로 축 늘어짐
            px(28, -17, 7, 3)
            px(33, -15, 3, 2)
            // 흰 털 테두리와 방울, 흰 화면에서도 보이도록 외곽선을 둠
            ctx.setFillColor(line.cgColor)
            px(2, -5, 38, 6)
            px(33, -14, 8, 8)
            ctx.setFillColor(NSColor.white.cgColor)
            px(3, -4, 36, 4)
            px(34, -13, 6, 6)
        }
        ctx.restoreGState()

        // 눈 내림
        if style == .snowman {
            for i in 0..<16 {
                let fi = Double(i)
                let fall = (t * (0.18 + 0.04 * Double(i % 3)) + fi * 0.137).truncatingRemainder(dividingBy: 1)
                let x = (fi * 0.618).truncatingRemainder(dividingBy: 1) * Double(w) + sin(t * 1.5 + fi) * 8
                let y = 160 - fall * 125
                let r: CGFloat = i % 3 == 0 ? 2.5 : 1.8
                let a = CGFloat(min(fall * 6, 1) * min((1 - fall) * 6, 1))
                ctx.setFillColor(NSColor.white.withAlphaComponent(0.95 * a).cgColor)
                ctx.setStrokeColor(NSColor(calibratedRed: 0.6, green: 0.7, blue: 0.82, alpha: 0.7 * a).cgColor)
                ctx.setLineWidth(0.8)
                let rect = CGRect(x: CGFloat(x) - r, y: CGFloat(y) - r, width: r * 2, height: r * 2)
                ctx.fillEllipse(in: rect)
                ctx.strokeEllipse(in: rect)
            }
        }

        // 차를 탄 경우 반짝이 대신 담배 연기와 배기 연기
        if style == .drive {
            // 입가에서 피어오른 담배 연기가 달리는 반대쪽 위로 흩날림, 내뿜는 순간에는 더 짙고 크게
            let mouthX = w / 2 + dx + 1.5
            let mouthY = pivotY + hop + (top - 13 * s - pivotY) * scale
            let exhale: CGFloat = t.truncatingRemainder(dividingBy: 3) > 2 ? 1.6 : 1
            for i in 0..<6 {
                let p = CGFloat((t * 0.8 + Double(i) / 6).truncatingRemainder(dividingBy: 1))
                let r = (2 + 7 * p) * exhale
                let fadeIn = min(p * 8, 1)
                ctx.setFillColor(NSColor(calibratedWhite: 0.88, alpha: min(0.5 * exhale * (1 - p) * fadeIn, 0.85)).cgColor)
                ctx.fillEllipse(in: CGRect(x: mouthX - p * 70 - r, y: mouthY + 2 + p * 32 + sin(p * 9 + CGFloat(i)) * 3 - r, width: r * 2, height: r * 2))
            }
            for i in 0..<3 {
                let p = CGFloat((t * 1.5 + Double(i) / 3).truncatingRemainder(dividingBy: 1))
                let r = 3 + 5 * p
                ctx.setFillColor(NSColor(calibratedWhite: 0.6, alpha: 0.5 * (1 - p)).cgColor)
                ctx.fillEllipse(in: CGRect(x: carLeft - 2 - p * 36 - r, y: 58 + p * 12 - r, width: r * 2, height: r * 2))
            }
        }
        // 반짝이
        for i in 0..<5 where style != .drive && style != .snowman {
            let ph = t * 3 + Double(i) * 1.3
            let a = (sin(ph) + 1) / 2
            let sx = w / 2 + cos(Double(i) * 1.26 + t) * 95
            let sy = 100 + sin(Double(i) * 1.26 + t) * 45
            NSAttributedString(string: "✦", attributes: [
                .font: NSFont.systemFont(ofSize: 10 + 6 * a),
                .foregroundColor: orange.withAlphaComponent(0.4 + 0.6 * a)
            ]).draw(at: CGPoint(x: sx - 6, y: sy - 8))
        }

        // 말풍선
        let font = NSFont.systemFont(ofSize: 15, weight: .bold)
        let str = NSAttributedString(string: message, attributes: [.font: font, .foregroundColor: NSColor.white])
        let sz = str.size()
        let bw = sz.width + 28, bh: CGFloat = 30
        let bubble = CGRect(x: (w - bw) / 2, y: 6, width: bw, height: bh)
        ctx.setFillColor(NSColor(calibratedWhite: 0.13, alpha: 0.92).cgColor)
        ctx.addPath(CGPath(roundedRect: bubble, cornerWidth: 15, cornerHeight: 15, transform: nil))
        ctx.fillPath()
        str.draw(at: CGPoint(x: bubble.midX - sz.width / 2, y: bubble.midY - sz.height / 2))
    }

    // 눈사람 완성도 (0~1), 전체 시간의 70% 동안 만들고 나머지는 축하
    var snowmanBuild: CGFloat { CGFloat(min(t / (duration * 0.7), 1)) }

    // 눈 더미 위에 완성도에 따라 아래 몸통 → 윗 몸통 → 머리 → 얼굴·팔·목도리 순으로 그림
    func drawSnowman(_ ctx: CGContext, cx: CGFloat, progress p: CGFloat) {
        let ground: CGFloat = 44
        let snow = NSColor(calibratedWhite: 0.99, alpha: 1)
        let edge = NSColor(calibratedRed: 0.62, green: 0.72, blue: 0.84, alpha: 1)
        func stage(_ a: CGFloat, _ b: CGFloat) -> CGFloat { min(max((p - a) / (b - a), 0), 1) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            guard r > 0.5 else { return }
            let rect = CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)
            ctx.setFillColor(snow.cgColor)
            ctx.fillEllipse(in: rect)
            ctx.setStrokeColor(edge.cgColor)
            ctx.setLineWidth(1.5)
            ctx.strokeEllipse(in: rect)
        }

        // 바닥에 쌓인 눈
        ctx.setFillColor(snow.cgColor)
        let drift = CGRect(x: cx - 42, y: ground - 4, width: 84, height: 8)
        ctx.fillEllipse(in: drift)
        ctx.setStrokeColor(edge.withAlphaComponent(0.6).cgColor)
        ctx.setLineWidth(1)
        ctx.strokeEllipse(in: drift)

        let r1 = 18 * stage(0, 0.4), r2 = 12 * stage(0.4, 0.65), r3 = 9 * stage(0.65, 0.85)
        let y1 = ground + r1, y2 = ground + 32 + 12, y3 = y2 + 12 + 6
        // 아래 몸통은 굴러오며 커지고, 위쪽은 위에서 살짝 떨어지며 얹힘
        ball(cx - (1 - stage(0, 0.4)) * 20, y1, r1)
        ball(cx, y2 + (1 - stage(0.4, 0.65)) * 10, r2)
        ball(cx, y3 + (1 - stage(0.65, 0.85)) * 10, r3)

        let f = stage(0.85, 1)
        guard f > 0 else { return }
        ctx.setAlpha(f)
        // 나뭇가지 팔
        ctx.setStrokeColor(NSColor(calibratedRed: 0.45, green: 0.3, blue: 0.18, alpha: 1).cgColor)
        ctx.setLineWidth(2)
        ctx.setLineCap(.round)
        ctx.strokeLineSegments(between: [
            CGPoint(x: cx - 11, y: y2 + 3), CGPoint(x: cx - 26, y: y2 + 13),
            CGPoint(x: cx - 21, y: y2 + 10), CGPoint(x: cx - 25, y: y2 + 17),
            CGPoint(x: cx + 11, y: y2 + 3), CGPoint(x: cx + 26, y: y2 + 13),
            CGPoint(x: cx + 21, y: y2 + 10), CGPoint(x: cx + 27, y: y2 + 8),
        ])
        // 단추와 눈
        ctx.setFillColor(NSColor(calibratedWhite: 0.15, alpha: 1).cgColor)
        for by in [y2 - 4, y2 + 3, y1 + 2] { ctx.fillEllipse(in: CGRect(x: cx - 1.5, y: by - 1.5, width: 3, height: 3)) }
        ctx.fill([CGRect(x: cx - 4.5, y: y3 + 1, width: 2.5, height: 2.5), CGRect(x: cx + 2, y: y3 + 1, width: 2.5, height: 2.5)])
        // 당근 코
        ctx.setFillColor(NSColor(calibratedRed: 0.97, green: 0.55, blue: 0.15, alpha: 1).cgColor)
        ctx.beginPath()
        ctx.move(to: CGPoint(x: cx, y: y3 - 0.5))
        ctx.addLine(to: CGPoint(x: cx + 9, y: y3 - 2))
        ctx.addLine(to: CGPoint(x: cx, y: y3 - 3.5))
        ctx.fillPath()
        // Claude 오렌지 목도리
        ctx.setFillColor(orange.cgColor)
        ctx.fill(CGRect(x: cx - 10, y: y3 - 11, width: 20, height: 4))
        ctx.fill(CGRect(x: cx + 4, y: y3 - 20, width: 4, height: 10))
        ctx.setAlpha(1)
    }

    // 회색 스파크 차량을 그리고 Claw'd 가 보일 유리창 영역을 돌려줌
    func drawCar(_ ctx: CGContext, left: CGFloat, bump: CGFloat, s: CGFloat) -> [CGRect] {
        let ground: CGFloat = 44
        let gray = NSColor(calibratedRed: 0.62, green: 0.64, blue: 0.67, alpha: 1)
        let dark = NSColor(calibratedRed: 0.33, green: 0.35, blue: 0.38, alpha: 1)
        let tire = NSColor(calibratedWhite: 0.13, alpha: 1)
        let hub = NSColor(calibratedWhite: 0.78, alpha: 1)
        let glassColor = NSColor(calibratedRed: 0.72, green: 0.84, blue: 0.9, alpha: 1)
        let lamp = NSColor(calibratedRed: 1, green: 0.95, blue: 0.7, alpha: 1)
        let tail = NSColor(calibratedRed: 0.85, green: 0.2, blue: 0.2, alpha: 1)

        // 차는 가로 48칸, 세로 26칸이고 r 은 맨 위에서부터 셈, 바퀴를 뺀 차체만 덜컹거림
        func rect(_ c: Int, _ r: Int, _ cw: Int, _ rh: Int, _ lift: CGFloat) -> CGRect {
            CGRect(x: left + CGFloat(c) * s, y: ground + lift + CGFloat(26 - r - rh) * s, width: CGFloat(cw) * s, height: CGFloat(rh) * s)
        }
        func fill(_ color: NSColor, _ c: Int, _ r: Int, _ cw: Int = 1, _ rh: Int = 1, body: Bool = true) {
            ctx.setFillColor(color.cgColor)
            ctx.fill(rect(c, r, cw, rh, body ? bump : 0))
        }

        // 그림자
        ctx.setFillColor(NSColor.black.withAlphaComponent(0.2).cgColor)
        ctx.fill(CGRect(x: left + 2 * s, y: ground - 3, width: 44 * s, height: s * 1.5))

        // 지붕
        fill(gray, 9, 0, 25)
        fill(gray, 8, 1, 28)
        // 실내, 뒤는 거의 수직이고 앞유리는 비스듬하게 누움
        var glass: [CGRect] = []
        for r in 2...9 {
            let lc = r < 6 ? 8 : 7, rc = 35 + (r - 2)
            fill(gray, lc, r, rc - lc + 1)
            // 뒷유리와 앞유리 사이는 B필러
            let back = rect(lc + 3, r, 17 - lc - 3, 1, bump)
            let front = rect(19, r, rc - 20, 1, bump)
            ctx.setFillColor(glassColor.cgColor)
            ctx.fill([back, front])
            glass += [back, front]
        }
        // 차체
        fill(gray, 3, 10, 42)
        fill(gray, 1, 11, 46, 9)
        // 문 경계선과 손잡이
        fill(dark, 18, 10, 1, 8)
        fill(dark, 32, 10, 1, 8)
        fill(dark, 14, 12, 2)
        fill(dark, 28, 12, 2)
        // 큰 헤드램프, 그릴, 후미등
        fill(lamp, 41, 11, 6, 2)
        fill(lamp, 44, 13, 3)
        fill(dark, 44, 15, 3, 2)
        fill(tail, 1, 11, 2, 4)
        // 하단 몰딩
        fill(dark, 1, 19, 46)
        // 바퀴, 휠 무늬를 번갈아 그려 굴러가는 느낌
        let spin = Int(t * 12) % 2 == 0
        for c in [6, 34] {
            fill(dark, c - 1, 17, 10, 3)
            fill(tire, c + 2, 18, 4, 1, body: false)
            fill(tire, c + 1, 19, 6, 1, body: false)
            fill(tire, c, 20, 8, 4, body: false)
            fill(tire, c + 1, 24, 6, 1, body: false)
            fill(tire, c + 2, 25, 4, 1, body: false)
            fill(hub, c + 2, 20, 4, 4, body: false)
            if spin { fill(tire, c + 3, 20, 2, 4, body: false) }
            else { fill(tire, c + 2, 21, 4, 2, body: false) }
        }
        return glass
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    var window: NSWindow!
    let view = DanceView(frame: NSRect(x: 0, y: 0, width: 260, height: 160))
    var start = Date()

    func applicationDidFinishLaunching(_ n: Notification) {
        let screen = NSScreen.main ?? NSScreen.screens[0]
        let vf = screen.visibleFrame
        let size = view.frame.size
        let margin: CGFloat = 6
        let left = vf.minX + margin, midX = vf.midX - size.width / 2, right = vf.maxX - size.width - margin
        let topY = vf.maxY - size.height - margin, bottomY = vf.minY + margin, midY = vf.midY - size.height / 2
        let finalX: CGFloat, finalY: CGFloat
        switch position {
        case .top: finalX = midX; finalY = topY
        case .topLeft: finalX = left; finalY = topY
        case .topRight: finalX = right; finalY = topY
        case .bottom: finalX = midX; finalY = bottomY
        case .bottomLeft: finalX = left; finalY = bottomY
        case .bottomRight: finalX = right; finalY = bottomY
        case .center: finalX = midX; finalY = midY
        }
        // 아래쪽 위치는 아래에서 올라오고, 나머지는 위에서 내려옴
        let slide: CGFloat
        switch position {
        case .bottom, .bottomLeft, .bottomRight: slide = -40
        default: slide = 40
        }
        window = NSWindow(contentRect: NSRect(x: finalX, y: finalY + slide, width: size.width, height: size.height),
                          styleMask: .borderless, backing: .buffered, defer: false)
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = false
        window.level = .statusBar
        window.ignoresMouseEvents = true
        window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        window.contentView = view
        window.alphaValue = 0
        window.orderFrontRegardless()   // 포커스 뺏지 않음

        Timer.scheduledTimer(withTimeInterval: 1 / 60, repeats: true) { [weak self] timer in
            guard let self = self else { return }
            let t = Date().timeIntervalSince(self.start)
            self.view.t = t
            // 화면 가장자리 쪽에서 쏙 들어왔다가 끝에 다시 빠져나감
            let inP = min(t / 0.35, 1), outP = max((t - (duration - 0.4)) / 0.4, 0)
            let ease = { (x: Double) in 1 - pow(1 - x, 3) }
            self.window.alphaValue = CGFloat(ease(inP) * (1 - outP))
            var f = self.window.frame
            f.origin.y = finalY + slide * CGFloat(1 - ease(inP)) + slide * CGFloat(outP)
            self.window.setFrame(f, display: false)
            self.view.needsDisplay = true
            if t >= duration { timer.invalidate(); NSApp.terminate(nil) }
        }
    }
}

if let i = CommandLine.arguments.firstIndex(of: "--snapshot") {
    let v = DanceView(frame: NSRect(x: 0, y: 0, width: 260, height: 160))
    let path = CommandLine.arguments[i + 1]
    for (n, tt) in [0.0, 0.12, 0.25, 3, 5, 6.5, 8].enumerated() {
        v.t = tt
        let rep = v.bitmapImageRepForCachingDisplay(in: v.bounds)!
        v.cacheDisplay(in: v.bounds, to: rep)
        try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "\(path)-\(n).png"))
    }
    exit(0)
}
let app = NSApplication.shared
app.setActivationPolicy(.accessory)   // Dock 아이콘 없음
let delegate = AppDelegate()
app.delegate = delegate
app.run()

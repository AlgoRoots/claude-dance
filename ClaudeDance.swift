import Cocoa

// 사용법: ClaudeDance [메시지] [--style bounce|wiggle|spin|jump|windmill|drive|snowman|dragon|dragon-roar|dragon-xmas] [--position top|top-left|top-right|bottom|bottom-left|bottom-right|center] [--duration 초]
// --duration 으로 지정하지 않으면 10초, 1초에서 60초 사이로 제한
let duration: Double = {
    if let i = CommandLine.arguments.firstIndex(of: "--duration"),
       i + 1 < CommandLine.arguments.count,
       let d = Double(CommandLine.arguments[i + 1]) { return min(max(d, 1), 60) }
    return 10
}()

enum DanceStyle: String, CaseIterable {
    case bounce, wiggle, spin, jump, windmill, drive, snowman, dragon
    case dragonRoar = "dragon-roar", dragonXmas = "dragon-xmas"

    // 드래곤 잠옷을 입는 춤, 캐릭터는 같고 모션만 다름
    var isDragon: Bool { [.dragon, .dragonRoar, .dragonXmas].contains(self) }
}
// --style 로 지정하지 않으면 매번 무작위
let style: DanceStyle = {
    if let i = CommandLine.arguments.firstIndex(of: "--style"),
       i + 1 < CommandLine.arguments.count,
       let s = DanceStyle(rawValue: CommandLine.arguments[i + 1]) { return s }
    return DanceStyle.allCases.randomElement()!
}()

// 메시지를 주지 않으면 무작위 문구, 전용 문구가 있는 춤은 그 문구를 씀
let phrases: [String] = {
    switch style {
    case .dragon:
        return ["오늘도 활활 불태웠용", "답변 배달 왔용", "분노의 불뿜기"]
    case .dragonRoar:
        return ["우와와왕", "불기둥 발사했용", "분노의 불뿜기"]
    case .dragonXmas:
        return ["메리 크리스마스용", "눈사람 배달 왔용", "호호 불어 만들었용"]
    default:
        return ["답변완료", "기쁨의 댄스", "집에 가고싶은 댄스"]
    }
}()
let message = CommandLine.arguments.count > 1 && !CommandLine.arguments[1].hasPrefix("--") ? CommandLine.arguments[1] : phrases.randomElement()!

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
        case .dragon:
            // 검은 드래곤 잠옷을 입고 날갯짓하며 8자를 그리듯 날아다님, 가는 쪽으로 살짝 기울임
            let fly = t * 0.9
            dx = CGFloat(sin(fly)) * 50
            hop = CGFloat(round((sin(fly * 2) + 1) * 3 + abs(sin(beat / 2)) * 2)) * s
            tilt = -CGFloat(cos(fly)) * 0.08 + sin(beat / 2) * 0.03
            scale = 0.7
            armL = -1; armR = -1
        case .dragonRoar:
            // 3초 주기: 볼을 부풀리며 숨 들이마시기 → 화난 얼굴로 앞으로 불기둥 → 뿌듯하게 폴짝
            dx = -45
            scale = 0.7
            let ph = roarPhase
            if ph < 0.9 {
                // 숨을 들이마시며 뒤로 젖히고 몸이 부풂
                let q = CGFloat(ph / 0.9)
                tilt = 0.14 * q
                scale = 0.7 + 0.06 * q
                dx -= 4 * q
            } else if ph < 2.2 {
                // 뿜는 순간 반동으로 뒤로 밀렸다가 버팀, 내내 부들부들 떪
                let q = CGFloat((ph - 0.9) / 1.3)
                tilt = -0.06 + CGFloat(sin(t * 60)) * 0.025
                dx += -8 * max(1 - q * 4, 0) + CGFloat(sin(t * 47)) * 1.5
                armL = -4; armR = -4
                legUp = Int(step) % 2 == 0
            } else {
                hop = CGFloat(round(sin((ph - 2.2) / 0.8 * .pi) * 6)) * s
                armL = -6; armR = -6
                legUp = hop > 0
            }
        case .dragonXmas:
            // 산타모자를 쓰고 내려앉아 입으로 눈을 뿜어 눈사람을 만들고, 다 만들면 만세하며 점프
            dx = -52
            scale = 0.6
            armL = -1; armR = -1
            if snowmanBuild < 1 {
                hop = CGFloat(round(abs(sin(beat / 2)) * 1)) * s
                tilt = -0.05 + sin(beat / 2) * 0.02
            } else {
                hop = CGFloat(round(max(sin(beat / 2), 0) * 7)) * s
                armL = hop > 0 ? -6 : 0; armR = armL
                legUp = hop > 0
            }
        }

        if style == .snowman || style == .dragonXmas { drawSnowman(ctx, cx: w / 2 + 55, progress: snowmanBuild) }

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

        func cell(_ c: Int, _ r: Int, _ cw: Int, _ rh: Int) -> CGRect {
            CGRect(x: left + CGFloat(c) * s, y: top - CGFloat(r + rh) * s, width: CGFloat(cw) * s, height: CGFloat(rh) * s)
        }
        func px(_ c: Int, _ r: Int, _ cw: Int = 1, _ rh: Int = 1) { ctx.fill(cell(c, r, cw, rh)) }

        // 드래곤 날개와 꼬리는 몸통 뒤에 그림
        if style.isDragon { drawDragonBack(cell, wingUp: step < 2, tailUp: Int(step) % 2 == 0) }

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
        // 드래곤은 후드를 쓰고 초록 눈을 뜸, 브레스를 쏠 때는 입을 벌림
        if style.isDragon { drawDragonHood(cell, px, face: dragonFace(blink: blink)) }
        // 눈사람 만들 때는 산타모자를 씀
        if style == .snowman || style == .dragonXmas {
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
        // 크리스마스 드래곤은 빨간 목도리를 두름
        if style == .dragonXmas {
            ctx.setFillColor(NSColor(calibratedRed: 0.84, green: 0.13, blue: 0.16, alpha: 1).cgColor)
            px(5, 15, 32, 3)
            px(28, 18, 4, 5)
            ctx.setFillColor(NSColor(calibratedRed: 0.2, green: 0.55, blue: 0.3, alpha: 1).cgColor)
            px(5, 16, 32, 1)
        }
        ctx.restoreGState()

        // 눈 내림
        if style == .snowman || style == .dragonXmas {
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
        // 드래곤 브레스, 모션마다 방향과 재료(불·눈)가 다름
        if let p = breath {
            // 입 가운데(21칸, 14.5줄)를 몸과 같은 변환으로 창 좌표로 옮김
            let vx = (left + 21 * s - w / 2) * flip * scale, vy = (top - 14.5 * s - pivotY) * scale
            let mouth = CGPoint(x: w / 2 + dx + vx * cos(tilt) - vy * sin(tilt),
                                y: pivotY + hop + vx * sin(tilt) + vy * cos(tilt))
            switch style {
            case .dragon:
                // 날아가는 쪽으로 뿜음
                drawBreath(ctx, from: mouth, angle: cos(t * 0.9) >= 0 ? 0 : .pi, p: p, length: 100, snow: false)
            case .dragonRoar:
                // 앞으로 쭉 뻗는 굵은 불기둥
                drawBreath(ctx, from: mouth, angle: 0.08, p: p, length: 150, snow: false, thickness: 1.6)
            case .dragonXmas:
                // 오른쪽 아래 눈사람 쪽으로 눈을 뿜음
                drawBreath(ctx, from: mouth, angle: -0.25, p: p, length: 95, snow: true)
            default: break
            }
        }
        // 포효 뒤에는 콧구멍에서 연기가 몽글몽글 올라와 양옆으로 퍼짐
        if style == .dragonRoar && roarPhase >= 2.2 {
            let q = CGFloat((roarPhase - 2.2) / 0.8)
            let nose = CGPoint(x: w / 2 + dx, y: pivotY + hop + (top - 12 * s - pivotY) * scale)
            for side: CGFloat in [-1, 1] {
                for k in 0..<3 {
                    let qk = min(max(q * 1.4 - CGFloat(k) * 0.2, 0), 1)
                    guard qk > 0 else { continue }
                    let r = 2.5 + qk * 4
                    let rect = CGRect(x: nose.x + side * (36 + qk * 16) - r, y: nose.y - 4 + qk * 12 - r, width: r * 2, height: r * 2)
                    ctx.setFillColor(NSColor(calibratedWhite: 0.92, alpha: 0.9 * (1 - qk)).cgColor)
                    ctx.fillEllipse(in: rect)
                    ctx.setStrokeColor(NSColor(calibratedWhite: 0.55, alpha: 0.7 * (1 - qk)).cgColor)
                    ctx.setLineWidth(1)
                    ctx.strokeEllipse(in: rect)
                }
            }
        }
        // 반짝이
        for i in 0..<5 where ![.drive, .snowman].contains(style) && !style.isDragon {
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

    // 드래곤 잠옷 색, 어두운 배경에서도 보이도록 밝은 외곽선을 둠
    let dragonSkin = NSColor(calibratedRed: 0.13, green: 0.14, blue: 0.19, alpha: 1)
    let dragonWing = NSColor(calibratedRed: 0.24, green: 0.26, blue: 0.34, alpha: 1)
    let dragonLine = NSColor(calibratedRed: 0.55, green: 0.6, blue: 0.72, alpha: 1)

    // 브레스를 뿜는 중이면 진행도(0~1), 아니면 nil
    var breath: CGFloat? {
        switch style {
        case .dragon:
            // 2.5초마다 1.2초 동안
            let c = t.truncatingRemainder(dividingBy: 2.5)
            return c > 1.3 ? CGFloat((c - 1.3) / 1.2) : nil
        case .dragonRoar:
            // 포효 주기의 0.8~2.2초
            let ph = roarPhase
            return ph >= 0.9 && ph < 2.2 ? CGFloat((ph - 0.9) / 1.3) : nil
        case .dragonXmas:
            // 눈사람 한 부분마다 한 번씩 뿜음
            return xmasPuff.flatMap { $0.p > 0 ? $0.p : nil }
        default:
            return nil
        }
    }

    // 포효 주기 안에서의 시간 (0~3초)
    var roarPhase: Double { t.truncatingRemainder(dividingBy: 3) }

    // 입에서 angle 방향으로 뿜는 픽셀 입자
    // 불은 하얗고 노란 불이 멀어질수록 주황·빨강으로 식으며 위로 피어오르고, 끝나면 검은 연기가 남음
    // 눈은 하얀 눈송이가 퍼지며 살짝 가라앉음, 흰 화면에서도 보이도록 하늘색 외곽선을 둠
    func drawBreath(_ ctx: CGContext, from mouth: CGPoint, angle: CGFloat, p: CGFloat, length: CGFloat, snow: Bool, thickness: CGFloat = 1) {
        let ux = cos(angle), uy = sin(angle)
        let start = CGPoint(x: mouth.x + ux * 4, y: mouth.y + uy * 4)
        let power = min(p * 6, 1) * min((1 - p) * 5, 1)
        let reach = min(p * 5, 1) * length
        let n = 70
        for i in (0..<n).reversed() {
            // 입자마다 한 번 날아갈 때 정해진 방향으로 퍼지고, 살짝 일렁임
            let life = t * 2.4 + Double(i) / Double(n)
            let k = CGFloat(life.truncatingRemainder(dividingBy: 1))
            let seed = Double(i) * 78.233 + floor(life) * 12.9898
            let jitter = CGFloat((sin(seed) * 43758.5453).truncatingRemainder(dividingBy: 1))
            let d = k * length + CGFloat(sin(seed * 3)) * 4
            guard d < reach else { continue }
            let side = jitter * (1.5 + k * 18) * thickness + CGFloat(sin(t * 20 + Double(i))) * 1.5
            let drift = snow ? -k * k * 8 : k * k * 12
            let x = start.x + ux * d - uy * side
            let y = start.y + uy * d + ux * side + drift
            let alpha = power * min((1 - k) * 2.2, 1)
            if snow {
                let size = (2 + round(k * 3)) * 1.5
                ctx.setFillColor(NSColor(calibratedRed: 0.6, green: 0.72, blue: 0.86, alpha: alpha).cgColor)
                ctx.fill(CGRect(x: x - size / 2 - 1, y: y - size / 2 - 1, width: size + 2, height: size + 2))
                ctx.setFillColor(NSColor.white.withAlphaComponent(alpha).cgColor)
                ctx.fill(CGRect(x: x - size / 2, y: y - size / 2, width: size, height: size))
                continue
            }
            let size = (2 + round(k * 5 * thickness)) * 1.5
            let color: NSColor
            switch k {
            case ..<0.15: color = NSColor(calibratedRed: 1, green: 0.97, blue: 0.8, alpha: 1)
            case ..<0.4: color = NSColor(calibratedRed: 1, green: 0.82, blue: 0.2, alpha: 1)
            case ..<0.7: color = NSColor(calibratedRed: 1, green: 0.47, blue: 0.1, alpha: 1)
            default: color = NSColor(calibratedRed: 0.82, green: 0.16, blue: 0.08, alpha: 1)
            }
            ctx.setFillColor(color.withAlphaComponent(alpha).cgColor)
            ctx.fill(CGRect(x: x - size / 2, y: y - size / 2, width: size, height: size))
        }
        // 불을 다 뿜고 나면 입가에 검은 연기가 조금 남음
        if !snow && p > 0.75 {
            let q = (p - 0.75) / 0.25
            ctx.setFillColor(NSColor(calibratedWhite: 0.35, alpha: 0.6 * (1 - q)).cgColor)
            for i in 0..<3 {
                let r = 2 + q * 4 + CGFloat(i)
                let d = 6 + CGFloat(i) * 6
                ctx.fillEllipse(in: CGRect(x: start.x + ux * d - r, y: start.y + uy * d + 4 + q * 14 + CGFloat(i) * 3 - r, width: r * 2, height: r * 2))
            }
        }
    }

    // 픽셀 행 목록을 외곽선 → 채움 순으로 그림, mirror 면 좌우 대칭으로 한 벌 더 그림
    // 축소하면 행 경계에 틈이 보이므로 행을 한 경로로 묶어 한 번에 칠함
    func dragonRows(_ cell: (Int, Int, Int, Int) -> CGRect, _ rows: [(Int, Int, Int)], fill: NSColor, mirror: Bool) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let all = mirror ? rows + rows.map { ($0.0, 41 - $0.1 - $0.2 + 1, $0.2) } : rows
        ctx.addRects(all.map { cell($0.1 - 1, $0.0 - 1, $0.2 + 2, 3) })
        ctx.setFillColor(dragonLine.cgColor)
        ctx.fillPath()
        ctx.addRects(all.map { cell($0.1, $0.0, $0.2, 1) })
        ctx.setFillColor(fill.cgColor)
        ctx.fillPath()
    }

    // 몸통 뒤에 가려지는 날개와 꼬리, 행은 (r, 시작 칸, 길이)
    func drawDragonBack(_ cell: (Int, Int, Int, Int) -> CGRect, wingUp: Bool, tailUp: Bool) {
        let up = [(-6, 44, 4), (-5, 41, 8), (-4, 39, 11), (-3, 34, 17), (-2, 34, 17), (-1, 34, 16),
                  (0, 34, 15), (1, 34, 13), (2, 34, 10), (3, 34, 7), (4, 34, 5)]
        let down = [(4, 34, 6), (5, 34, 9), (6, 34, 12), (7, 34, 15), (8, 34, 17), (9, 34, 18),
                    (10, 34, 16), (11, 34, 13), (12, 34, 11), (13, 34, 9)]
        dragonRows(cell, wingUp ? up : down, fill: dragonWing, mirror: true)
        // 왼쪽 아래로 뻗었다가 위로 말려 올라가는 꼬리, 끝에 지느러미
        let lift = tailUp ? -1 : 0
        dragonRows(cell, [(20, -4, 12), (19, -8, 6), (18 + lift, -11, 5), (17 + lift, -13, 4),
                        (14 + lift, -17, 5), (15 + lift, -17, 6), (16 + lift, -16, 5)],
                   fill: dragonSkin, mirror: false)
    }

    // 머리 후드와 귀, 뿔, 초록 눈
    // 드래곤 표정, 포효할 때는 단계마다 바뀜
    enum DragonFace { case normal, blink, open, puff, angry, happy }

    func dragonFace(blink: Bool) -> DragonFace {
        if style == .dragonRoar {
            let ph = roarPhase
            if ph < 0.9 { return .puff }
            if ph < 2.2 { return .angry }
            return .happy
        }
        if breath != nil { return .open }
        return blink ? .blink : .normal
    }

    // 머리 후드와 귀, 뿔, 초록 눈과 표정
    func drawDragonHood(_ cell: (Int, Int, Int, Int) -> CGRect, _ px: (Int, Int, Int, Int) -> Void, face: DragonFace) {
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        var hood = [(0, 5, 32), (1, 5, 32), (2, 5, 32), (3, 5, 32)]
        for r in 4...12 { hood.append((r, 5, 3)) }
        // 귀는 바깥 위로 비스듬히, 가운데는 작은 뿔 두 개
        hood += [(-1, 6, 6), (-2, 4, 5), (-3, 3, 3), (-4, 2, 2), (-1, 16, 2), (-2, 16, 1)]
        dragonRows(cell, hood, fill: dragonSkin, mirror: true)

        let green = NSColor(calibratedRed: 0.45, green: 0.9, blue: 0.35, alpha: 1)
        let red = NSColor(calibratedRed: 0.85, green: 0.22, blue: 0.25, alpha: 1)
        let pink = NSColor(calibratedRed: 1, green: 0.55, blue: 0.62, alpha: 1)
        func fill(_ c: NSColor, _ rects: [(Int, Int, Int, Int)]) {
            ctx.setFillColor(c.cgColor)
            for r in rects { px(r.0, r.1, r.2, r.3) }
        }
        // 몸통에 그린 기본 눈을 지우고 표정마다 새로 그림
        fill(orange, [(9, 5, 4, 6), (29, 5, 4, 6)])
        switch face {
        case .normal, .open:
            fill(green, [(9, 5, 4, 6), (29, 5, 4, 6)])
            fill(.black, [(10, 6, 2, 4), (30, 6, 2, 4)])
            if face == .open { fill(.black, [(18, 13, 6, 3)]) }
        case .blink:
            fill(.black, [(10, 9, 2, 1), (30, 9, 2, 1)])
        case .puff:
            // 동그랗게 뜬 눈, 꾹 다문 입, 빵빵한 볼
            fill(green, [(9, 5, 4, 6), (29, 5, 4, 6)])
            fill(.black, [(10, 7, 2, 2), (30, 7, 2, 2)])
            fill(.black, [(19, 14, 4, 1)])
            fill(pink, [(6, 12, 5, 3), (31, 12, 5, 3)])
        case .angry:
            // 안쪽으로 치켜올린 눈썹 아래 가늘게 뜬 눈, 송곳니가 보이게 크게 벌린 입
            fill(green, [(9, 7, 4, 3), (29, 7, 4, 3)])
            fill(.black, [(10, 8, 2, 2), (30, 8, 2, 2)])
            fill(dragonSkin, [(8, 4, 2, 1), (10, 5, 2, 1), (12, 6, 2, 1),
                              (32, 4, 2, 1), (30, 5, 2, 1), (28, 6, 2, 1)])
            fill(.black, [(16, 12, 10, 6)])
            fill(.white, [(17, 12, 2, 2), (23, 12, 2, 2)])
            fill(red, [(19, 15, 4, 2)])
            // 후드 위에 빨간 화남 표시
            fill(red, [(34, -6, 1, 3), (33, -5, 3, 1), (37, -4, 1, 3), (36, -3, 3, 1)])
        case .happy:
            // 웃는 ^ ^ 눈과 활짝 웃는 입, 발그레한 볼
            fill(.black, [(9, 8, 1, 2), (10, 7, 2, 1), (12, 8, 1, 2),
                          (29, 8, 1, 2), (30, 7, 2, 1), (32, 8, 1, 2)])
            fill(.black, [(18, 13, 1, 1), (19, 14, 4, 1), (23, 13, 1, 1)])
            fill(pink, [(7, 12, 3, 1), (32, 12, 3, 1)])
        }
    }

    // 눈사람 완성도 (0~1), 만드는 동안이 끝나면 나머지는 축하
    // 손으로 만들 때는 전체 시간의 70%, 드래곤이 눈을 뿜어 만들 때는 50%
    var snowmanBuild: CGFloat {
        guard style == .dragonXmas else { return CGFloat(min(t / (duration * 0.7), 1)) }
        // 눈이 눈사람에 닿아 있는 동안에만 그 부분이 자람
        guard let puff = xmasPuff else { return 1 }
        let bounds = snowmanStages
        let grow = min(max((puff.p - 0.2) / 0.7, 0), 1)
        return bounds[puff.index] + (bounds[puff.index + 1] - bounds[puff.index]) * grow
    }

    // drawSnowman 이 아래 몸통 → 윗 몸통 → 머리 → 얼굴 순으로 그리는 구간 경계
    let snowmanStages: [CGFloat] = [0, 0.4, 0.65, 0.85, 1]

    // 크리스마스 드래곤은 전체 시간의 절반 동안 눈사람 한 부분마다 한 번씩 눈을 뿜음
    // 각 회차의 앞 20% 는 숨 고르기, 나머지가 뿜는 시간, 다 만들면 nil
    var xmasPuff: (index: Int, p: CGFloat)? {
        let total = duration * 0.5
        guard t < total else { return nil }
        let round = total / Double(snowmanStages.count - 1)
        let index = Int(t / round)
        let c = t - Double(index) * round
        return (index, CGFloat(max((c - round * 0.2) / (round * 0.8), 0)))
    }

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

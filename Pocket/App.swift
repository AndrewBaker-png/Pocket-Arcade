import SwiftUI
import AVFoundation

@main struct PocketArcade: App {
    var body: some Scene { WindowGroup { Library().preferredColorScheme(.dark) } }
}

enum Game: String, Identifiable, CaseIterable {
    case snake = "Snake", prism = "Prism Drop", orbit = "Orbit Rush"
    var id: String { rawValue }
    var puzzle: Bool { self == .prism }
    var tint: Color { self == .snake ? Color(rgb:0xc1fc62) : gems[puzzle ? 0 : 2] }
}

struct Library: View {
    @State private var current: Game? = {
        #if DEBUG
        if let name = ProcessInfo.processInfo.environment["PREVIEW_GAME"] { return Game(rawValue:name) }
        #endif
        return nil
    }()
    @State private var settings: Game?
    @AppStorage("sound") var sound = true
    @AppStorage("Prism Drop") var prism = 0
    @AppStorage("Snake") var snake = 0
    @AppStorage("Orbit Rush") var orbit = 0
    var body: some View {
        ZStack {
            ink.ignoresSafeArea()
            if current == .snake {
                SnakeSession(sound:sound) { current = nil }
            } else if let current {
                Session(game:current,sound:sound) { self.current = nil }
            } else {
                VStack(spacing:18) {
                    HStack {
                        VStack(alignment:.leading,spacing:0) {
                            Text("P O C K E T").font(.system(size:16,weight:.black,design:.monospaced)).foregroundStyle(gems[0])
                            Text("ARCADE").font(.system(size:44,weight:.black,design:.rounded)).italic()
                        }
                        Spacer()
                        Button { sound.toggle() } label: {
                            Image(systemName:sound ? "speaker.wave.2.fill" : "speaker.slash.fill")
                                .frame(width:48,height:48).background(.white.opacity(0.09),in:Circle())
                        }.accessibilityLabel(sound ? "Mute" : "Enable sound")
                    }
                    ForEach(Game.allCases) { game in
                        Button { current = game } label: {
                            VStack(spacing:0) {
                                if game == .snake { SnakeBanner() }
                                else { Poster(puzzle:game.puzzle) }
                                HStack {
                                    VStack(alignment:.leading,spacing:4) {
                                        Text(game.rawValue).font(.system(size:26,weight:.black,design:.rounded))
                                            .lineLimit(1).minimumScaleFactor(0.7)
                                        Text(String(format:"BEST  %06d",game.puzzle ? prism : game == .snake ? snake : orbit))
                                            .font(.system(size:13,weight:.bold,design:.monospaced)).foregroundStyle(game.tint)
                                    }
                                    Spacer(minLength:0)
                                    Color.clear.frame(width:46,height:46)
                                    Image(systemName:"play.fill").foregroundStyle(ink).frame(width:46,height:46).background(game.tint,in:Circle())
                                }.padding(16).background(Color(rgb:0x23233b))
                            }.clipShape(RoundedRectangle(cornerRadius:23))
                        }
                        .accessibilityHint("Play \(game.rawValue)")
                        .overlay(alignment:.bottomTrailing) {
                            Button { settings = game } label: {
                                Image(systemName:"gearshape.fill")
                                    .font(.system(size:21,weight:.medium))
                                    .foregroundStyle(game.tint)
                                    .frame(width:46,height:46)
                                    .background(game.tint.opacity(0.12),in:Circle())
                                    .contentShape(Rectangle())
                            }
                            .accessibilityLabel("\(game.rawValue) settings")
                            .padding(.trailing,70).padding(.bottom,16)
                        }
                    }
                }.padding(21)
            }
        }.buttonStyle(.plain).foregroundStyle(paper)
        .sheet(item:$settings) { game in
            GameSettings(game:game)
                .presentationDetents([.height(450),.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(ink)
        }
    }
}

private struct GameSettings: View {
    let game: Game
    @Environment(\.dismiss) private var dismiss
    @AppStorage private var mode: GameMode
    @AppStorage private var haptics: Bool

    init(game: Game) {
        self.game = game
        let prefix = "settings.\(game.id)"
        _mode = AppStorage(wrappedValue:GameMode.normal, "\(prefix).mode")
        _haptics = AppStorage(wrappedValue:true, "\(prefix).haptics")
    }

    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:16) {
                HStack {
                    VStack(alignment:.leading,spacing:3) {
                        Text("GAME SETTINGS").font(.caption.bold()).tracking(1.5).foregroundStyle(game.tint)
                        Text(game.rawValue).font(.system(.title,design:.rounded,weight:.black))
                    }
                    Spacer()
                    Button("Done") { dismiss() }
                        .font(.headline).foregroundStyle(game.tint)
                        .frame(minHeight:44)
                }
                Group {
                    if game == .snake { SnakeBanner() }
                    else { Poster(puzzle:game.puzzle) }
                }
                .frame(height:98).clipShape(RoundedRectangle(cornerRadius:18))
                .accessibilityHidden(true)
                VStack(alignment:.leading,spacing:13) {
                    Label("Mode",systemImage:"speedometer")
                    Picker("Mode",selection:$mode) {
                        ForEach(GameMode.allCases,id:\.self) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }.pickerStyle(.segmented)
                    Divider()
                    Toggle(isOn:$haptics) {
                        Label("Haptics",systemImage:"iphone.radiowaves.left.and.right")
                    }
                }
                .font(.headline).tint(game.tint)
                .padding(18).background(Color(rgb:0x23233b),in:RoundedRectangle(cornerRadius:18))
                Text(game == .snake
                     ? "Choose your starting speed. Every five berries, the snake moves faster. Avoid the walls and your own tail."
                     : "Your choices are saved for this game. They’ll take effect in a future update.")
                    .font(.footnote).foregroundStyle(paper.opacity(0.75))
                    .fixedSize(horizontal:false,vertical:true)
            }.padding(21).padding(.top,6)
        }.foregroundStyle(paper)
    }
}

final class Chimes {
    private var sounds = [[Int]:AVAudioPlayer]()
    func play(_ notes: Int...) {
        guard !notes.isEmpty else { return }
        if sounds[notes] == nil {
            var data = Data()
            func word(_ v:Int,_ count:Int) {
                for i in 0..<count { data.append(UInt8(truncatingIfNeeded:v>>(8*i))) }
            }
            let length = notes.count == 1 ? 3500 : 2400
            let n = length * notes.count
            data.append(contentsOf:"RIFF".utf8); word(36+n*2,4)
            data.append(contentsOf:"WAVEfmt ".utf8); word(16,4); word(1,2); word(1,2)
            word(44100,4); word(88200,4); word(2,2); word(16,2)
            data.append(contentsOf:"data".utf8); word(n*2,4)
            for i in 0..<n {
                let t = i % length
                let phase = Double(t * notes[i / length])*2*Double.pi/44100
                word(Int((sin(phase)+0.3*sin(phase*3))*Double(length-t)*2),2)
            }
            sounds[notes] = try? AVAudioPlayer(data:data)
        }
        sounds[notes]?.currentTime = 0
        sounds[notes]?.play()
    }
}

private struct PrismSurface: UIViewRepresentable {
    let piece: Int
    var action: (PrismAction) -> Void

    final class Surface: UIView {
        var action: ((PrismAction) -> Void)?
        var input = PrismInput<ObjectIdentifier>()
        var piece: Int?

        override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
            for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
                input.begin(ObjectIdentifier(touch), at: touch.location(in:self), time: touch.timestamp, width: bounds.width)
            }
        }
        private func track(_ touches: Set<UITouch>, ending: Bool) {
            for touch in touches {
                if let command = input.update(ObjectIdentifier(touch), at: touch.location(in:self),
                                              time: touch.timestamp, ending: ending) {
                    action?(command)
                }
            }
        }
        override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
            track(touches, ending:false)
        }
        override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
            track(touches, ending:true)
        }
        override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
            for touch in touches { input.cancel(ObjectIdentifier(touch)) }
        }
    }
    func makeUIView(context: Context) -> Surface {
        let view = Surface()
        view.isMultipleTouchEnabled = true
        return view
    }
    func updateUIView(_ view: Surface, context: Context) {
        view.action = action
        if view.piece != piece {
            view.input.nextPiece()
            view.piece = piece
        }
    }
}

struct Session: View {
    let game: Game
    let sound: Bool
    let close: () -> Void
    @State private var p = Prism()
    @State private var g = Orbit()
    @State private var paused = false
    @State private var last: TimeInterval?
    @State private var origin: Double?
    @State private var audio = Chimes()
    @Environment(\.scenePhase) private var phase
    var score: Int { game.puzzle ? p.score : g.score }
    var over: Bool { game.puzzle ? p.over : g.over }
    func feedback(_ hz:Int) {
        if sound { audio.play(hz) }
        UIImpactFeedbackGenerator(style:.light).impactOccurred()
    }
    func tick(_ now:TimeInterval) {
        guard !paused && !over && phase == .active else { return }
        let dt = min(0.05,max(0,now - (last ?? now)))
        last = now
        if game.puzzle {
            p.step(dt)
        } else {
            let before = g.lives
            g.step(dt)
            if before != g.lives { feedback(110) }
        }
    }
    private func perform(_ action: PrismAction) {
        guard !paused, !over, phase == .active, p.phase == .playing else { return }
        switch action {
        case .shift(let steps):
            let previous = p.x
            for _ in 0..<abs(steps) {
                if !p.move(steps.signum()) { break }
            }
            if sound && previous != p.x { audio.play(420) }
        case .turn(let direction):
            guard p.move(rotation:direction), sound else { return }
            if direction > 0 { audio.play(660,990) }
            else { audio.play(990,660) }
        case .drop:
            p.drop()
        }
    }
    private var prismTitle: String {
        if p.phase == .playing { return "PRISM DROP · LV \(p.level)" }
        let wave = p.chain + (p.phase == .highlight ? 1 : 0)
        let count = p.rows.count
        let rowTitle = count == 1 ? "1 ROW" : "\(count) ROWS"
        let colorMatch = p.matches.count > count * Prism.width
        let title = count == 0 ? "COLOR MATCH" : rowTitle + (colorMatch ? " + COLOR" : "")
        return wave > 1 ? "\(title)  ×\(wave)" : title
    }
    private func prismFeedback() {
        UIImpactFeedbackGenerator(style:.light).impactOccurred()
        guard sound else { return }
        if over { audio.play(440,370,330,247,165,110) }
        else if p.chain > 1 { audio.play(523,659,784,1047,1319,1568,2093) }
        else if p.chain == 1 { audio.play(523,659,784,1047) }
        else { audio.play(196,98) }
    }
    var body: some View {
        VStack(spacing:12) {
            HStack {
                Button { paused = true } label: {
                    Image(systemName:"pause.fill").frame(width:46,height:46).background(.white.opacity(0.1),in:Circle())
                }.accessibilityLabel("Pause")
                Spacer()
                VStack {
                    if game.puzzle {
                        Text(prismTitle)
                            .font(.caption.bold())
                    } else {
                        Text(game.rawValue.uppercased()).font(.caption.bold())
                    }
                    Text(String(format:"%06d",score)).font(.system(size:22,weight:.black,design:.monospaced)).foregroundStyle(game.tint)
                }
                Spacer()
                if game.puzzle {
                    VStack(spacing:2) {
                        Text("NEXT").font(.caption2.bold())
                        Canvas { c,size in
                            let cells = p.next.shape.cells
                            let w = Double(cells.map(\.x).max()! + 1)
                            let h = Double(cells.map(\.y).max()! + 1)
                            let side = min(size.width/w,size.height/h,16)
                            for (cell,color) in zip(cells,p.next.colors) {
                                c.gem((size.width-w*side)/2+Double(cell.x)*side,
                                      (size.height-h*side)/2+Double(cell.y)*side,side,color)
                            }
                        }.frame(width:46,height:33)
                    }.frame(width:46)
                } else {
                    VStack {
                        Text("WAVE \(g.wave)").font(.caption2.bold())
                        Text(String(repeating:"♥",count:g.lives)).foregroundStyle(gems[1])
                    }.frame(minWidth:46)
                }
            }
            Group {
                if game.puzzle { Board(p:p) } else { Sky(g:g) }
            }.background(Color(rgb:0x181831))
                .clipShape(RoundedRectangle(cornerRadius:game.puzzle ? 21 : 0,style:.continuous))
                .overlay(RoundedRectangle(cornerRadius:game.puzzle ? 21 : 0,style:.continuous)
                    .strokeBorder(game.tint.opacity(0.32)))
                .frame(maxWidth:.infinity,maxHeight:.infinity)
                .overlay {
                    if game.puzzle && !paused && !over && phase == .active {
                        PrismSurface(piece:p.phase == .playing ? p.pieces : -1, action:perform)
                            .accessibilityElement()
                            .accessibilityLabel("Prism Drop board")
                            .accessibilityAction(named:"Move left") { perform(.shift(-1)) }
                            .accessibilityAction(named:"Move right") { perform(.shift(1)) }
                            .accessibilityAction(named:"Rotate left") { perform(.turn(-1)) }
                            .accessibilityAction(named:"Rotate right") { perform(.turn(1)) }
                            .accessibilityAction(named:"Drop") { perform(.drop) }
                    }
                }
            if !game.puzzle {
                Text(g.power > 0 ? "Triple shot • \(Int(ceil(g.power)))s" : "Auto-fire • Catch green stars for triple shot")
                    .font(.footnote.bold()).foregroundStyle(game.tint)
                Label("Drag to steer",systemImage:"arrow.left.and.right")
                    .frame(maxWidth:.infinity,minHeight:58).background(.white.opacity(0.1),in:RoundedRectangle(cornerRadius:16))
            }
        }
        .padding(16)
        .contentShape(Rectangle())
        .simultaneousGesture(DragGesture(minimumDistance:2).onChanged { v in
            guard !game.puzzle && !paused && !over else { return }
            if origin == nil { origin = g.ship }
            g.ship = min(189,max(11,(origin ?? g.ship)+v.translation.width*0.67))
        }.onEnded { _ in origin = nil }, including: game.puzzle ? .subviews : .all)
        .disabled(paused || over)
        .overlay {
            if paused || over {
                ZStack {
                    ink.opacity(0.94).ignoresSafeArea()
                    VStack(spacing:24) {
                        Text(over ? "Game over" : "Paused").font(.largeTitle.weight(.black))
                        Text("\(score) POINTS").font(.headline.monospaced())
                        if game.puzzle {
                            Text("Left thumb · Drag to move\nRight thumb · Swipe left or right to rotate\nEither thumb · Swipe down to drop\n\nFill a row or connect 5 of one color.\nChain clears for bonus points.")
                                .font(.subheadline).multilineTextAlignment(.center)
                        }
                        Button(over ? "Play again" : "Resume") {
                            if over { p = Prism(); g = Orbit() }
                            last = nil; paused = false
                        }.frame(width:210,height:56).background(game.tint,in:Capsule()).foregroundStyle(ink)
                        Button("Back to arcade",action:close).padding()
                    }.font(.headline)
                }
            }
        }
        .background {
            if !paused && !over && phase == .active {
                FrameClock(tick:tick).frame(width:0,height:0).allowsHitTesting(false)
            }
        }
        .onChange(of:phase) { _,v in if v != .active { paused = true; origin = nil } }
        .onChange(of:score) { _,v in
            if v > UserDefaults.standard.integer(forKey:game.id) { UserDefaults.standard.set(v,forKey:game.id) }
            if v > 0 {
                if game.puzzle { prismFeedback() }
                else { feedback(760) }
            }
        }
    }
}

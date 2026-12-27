import SwiftUI

struct SnakeBanner: View {
    var body: some View {
        SnakeField(cells: [Cell(11,2),Cell(10,2),Cell(9,2),Cell(8,2),Cell(8,3),Cell(8,4),
                           Cell(7,4),Cell(6,4),Cell(5,4),Cell(5,3),Cell(5,2),Cell(5,1),
                           Cell(4,1),Cell(3,1),Cell(2,1),Cell(2,2),Cell(2,3),Cell(1,3),Cell(0,3)],
                   berry:Cell(14,2), heading:.right, rows:6)
    }
}

private struct SnakeField: View {
    let cells: [Cell]
    let berry: Cell?
    let heading: Snake.Direction
    let rows: Int

    var body: some View {
        Canvas { c, size in
            let w = Double(Snake.width), h = Double(rows)
            let unit = min(size.width/w,size.height/h)
            c.translateBy(x:(size.width-unit*w)/2,y:(size.height-unit*h)/2)
            c.scaleBy(x:unit,y:unit)
            func disc(_ x:Double,_ y:Double,_ r:Double,_ color:Color) {
                c.fill(Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2)),with:.color(color))
            }
            for row in 0..<rows {
                for column in 0..<Snake.width {
                    disc(Double(column)+0.5,Double(row)+0.5,0.055,.white.opacity(0.18))
                }
            }
            if let berry {
                let x = Double(berry.x)+0.5, y = Double(berry.y)+0.54
                disc(x,y,0.61,gems[1].opacity(0.14))
                disc(x,y,0.39,Color(rgb:0xff4166))
                disc(x-0.13,y-0.11,0.095,paper)
                disc(x+0.14,y-0.40,0.12,Game.snake.tint)
            }
            for i in cells.indices.reversed() {
                let cell = cells[i]
                let x = Double(cell.x)+0.5, y = Double(cell.y)+0.5
                let t = Double(i)/Double(cells.count)
                let color = Color(red:0.76-0.65*t,green:0.99-0.22*t,blue:0.38+0.34*t)
                let r = 0.46-0.12*t
                if i > 0 {
                    var line = Path()
                    line.move(to:CGPoint(x:x,y:y))
                    line.addLine(to:CGPoint(x:Double(cells[i-1].x)+0.5,y:Double(cells[i-1].y)+0.5))
                    c.stroke(line,with:.color(color),lineWidth:r*1.6)
                }
                c.fill(Path(roundedRect:CGRect(x:x-r,y:y-r,width:r*2,height:r*2),cornerRadius:0.29),with:.color(color))
                if i == 0 {
                    let dx = Double(heading.delta.x), dy = Double(heading.delta.y)
                    for offset in [-0.21,0.21] {
                        disc(x+dx*0.16+dy*offset,y+dy*0.16+dx*offset,0.103,ink)
                    }
                } else if i % 3 == 0 {
                    disc(x,y,0.105,ink.opacity(0.2))
                }
            }
        }.background(LinearGradient(colors:[Color(rgb:0x16353e),Color(rgb:0x101729)],startPoint:.topLeading,endPoint:.bottomTrailing))
    }
}

struct SnakeSession: View {
    let sound: Bool
    let close: () -> Void
    @AppStorage("Snake") private var best = 0
    @AppStorage("settings.Snake.mode") private var mode = GameMode.normal
    @AppStorage("settings.Snake.haptics") private var haptics = true
    @Environment(\.scenePhase) private var phase
    @State private var game = Snake()
    @State private var paused = false
    @State private var audio = Chimes()
    @GestureState private var swiping = false
    private let lime = Game.snake.tint
    private var running: Bool { game.started && !game.over && !paused && phase == .active }

    private func advance() {
        let previous = game.score
        game.step()
        if game.score > best { best = game.score }
        if game.over || game.score != previous {
            if sound { audio.play(game.crashed ? 125 : game.won ? 1200 : 840) }
            if haptics { UIImpactFeedbackGenerator(style:game.over ? .heavy : .light).impactOccurred() }
        }
    }

    var body: some View {
        VStack(spacing:12) {
            HStack {
                Button { paused = true } label: {
                    Image(systemName:"pause.fill").frame(width:46,height:46).background(.white.opacity(0.1),in:Circle())
                }.accessibilityLabel("Pause")
                Spacer()
                VStack {
                    Text("SNAKE · LV \(game.level)")
                    Text(String(format:"%06d",game.score)).font(.title2.bold().monospaced()).foregroundStyle(lime)
                }
                Spacer()
                VStack {
                    Text("BEST")
                    Text(String(format:"%06d",best)).monospaced()
                }
            }.font(.caption.bold())
            SnakeField(cells:game.body,berry:game.berry,heading:game.heading,rows:Snake.height)
                .aspectRatio(CGFloat(Snake.width)/CGFloat(Snake.height),contentMode:.fit)
                .clipShape(RoundedRectangle(cornerRadius:10))
                .overlay(RoundedRectangle(cornerRadius:10).strokeBorder(lime.opacity(0.45)))
                .frame(maxWidth:.infinity,maxHeight:.infinity)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance:12).updating($swiping) { value, active, _ in
                    if !active {
                        game.steer(.init(swipe:value.translation))
                        active = true
                    }
                })
            Text(game.started ? "Eat berries · Avoid walls and your tail" : "Swipe or tap an arrow to start")
                .font(.footnote.bold()).foregroundStyle(lime)
            HStack(spacing:8) {
                ForEach(Snake.Direction.allCases,id:\.self) { direction in
                    Button { game.steer(direction) } label: {
                        Image(systemName:"arrow."+direction.rawValue).font(.title2.bold())
                            .frame(maxWidth:.infinity,minHeight:62)
                            .background(lime.opacity(0.14),in:RoundedRectangle(cornerRadius:16))
                    }.accessibilityLabel(direction.rawValue.capitalized)
                    if direction == .right { Spacer(minLength:12) }
                }
            }.foregroundStyle(lime)
        }
        .padding(16)
        .disabled(paused || game.over)
        .overlay {
            if paused || game.over {
                VStack(spacing:22) {
                    Text(game.won ? "Board cleared!" : game.crashed ? "Game over" : "Paused")
                        .font(.largeTitle.weight(.black))
                    Text("\(game.score) POINTS · BEST \(best)").monospaced()
                    Button(game.over ? "Play again" : "Resume") {
                        if game.over { game = Snake() }
                        paused = false
                    }.frame(width:210,height:56).background(lime,in:Capsule()).foregroundStyle(ink)
                    Button("Back to arcade",action:close).padding()
                }.font(.headline).frame(maxWidth:.infinity,maxHeight:.infinity)
                    .background(ink.opacity(0.95).ignoresSafeArea())
            }
        }
        .onChange(of:phase) { _, state in if state != .active { paused = true } }
        .task(id:running) {
            while running {
                do { try await Task.sleep(for:.seconds(game.interval(mode))) }
                catch { return }
                guard running, !Task.isCancelled else { return }
                advance()
            }
        }
    }
}

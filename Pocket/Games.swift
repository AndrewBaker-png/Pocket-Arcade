import Foundation
import CoreGraphics

struct Cell: Hashable {
    var x, y: Int
    init(_ x: Int, _ y: Int) { self.x = x; self.y = y }
}

enum PrismShape: CaseIterable {
    case corner, pair, bar, square, tee, hook, reverseHook, stair, reverseStair

    var cells: [Cell] {
        switch self {
        case .corner: return [Cell(0,0),Cell(1,0),Cell(1,1)]
        case .pair: return [Cell(0,0),Cell(1,0)]
        case .bar: return [Cell(0,0),Cell(1,0),Cell(2,0)]
        case .square: return [Cell(0,0),Cell(1,0),Cell(1,1),Cell(0,1)]
        case .tee: return [Cell(0,0),Cell(1,0),Cell(2,0),Cell(1,1)]
        case .hook: return [Cell(0,0),Cell(0,1),Cell(0,2),Cell(1,2)]
        case .reverseHook: return [Cell(1,0),Cell(1,1),Cell(1,2),Cell(0,2)]
        case .stair: return [Cell(1,0),Cell(2,0),Cell(0,1),Cell(1,1)]
        case .reverseStair: return [Cell(0,0),Cell(1,0),Cell(1,1),Cell(2,1)]
        }
    }

    // Keep gem order through rotation, including on symmetric pieces.
    func offsets(_ angle: Int) -> [Cell] {
        var result = cells
        for _ in 0..<angle {
            let bottom = result.map(\.y).max()!
            result = result.map { Cell(bottom-$0.y,$0.x) }
        }
        return result
    }
}

struct PrismPiece {
    let shape: PrismShape
    let colors: [Int]

    init(_ shape: PrismShape) {
        self.shape = shape
        colors = shape.cells.map { _ in Int.random(in:0..<4) }
    }
}

struct Prism {
    static let width = 8, height = 15
    var grid: [Cell:Int] = [:]
    var x = 3, y = 0, angle = 0
    private(set) var active: PrismPiece
    private(set) var next: PrismPiece
    private var bag: [PrismShape]
    private static let lockDelay = 0.30
    private(set) var contact = 0.0
    private var dropped = false

    init(first: PrismShape = .corner) {
        active = PrismPiece(first)
        var shapes = PrismShape.allCases.filter { $0 != first }.shuffled()
        next = PrismPiece(shapes.removeLast())
        bag = shapes
        centerPiece()
    }

    private mutating func centerPiece() {
        x = (Self.width - 1 - active.shape.cells.map(\.x).max()!) / 2
        y = 0
        angle = 0
        elapsed = 0
        contact = 0
        dropped = false
    }

    var score = 0, pieces = 0, chain = 0
    var over = false
    var elapsed = 0.0
    private var landed = Set<Cell>()
    private var impactAge = 0.0
    private var strength = 0.0

    func squash(at cell: Cell) -> Double {
        guard landed.contains(cell) else { return 0 }
        let t = max(0, impactAge - (landed.contains(Cell(cell.x,cell.y+1)) ? 0.018 : 0))
        return strength * sin(t * 36) * exp(-10 * t)
    }
    func restsOnImpact(_ cell: Cell) -> Bool {
        landed.contains(cell) && landed.contains(Cell(cell.x,cell.y+1))
    }
    var tile: [Cell] { active.shape.offsets(angle).map { Cell(x+$0.x,y+$0.y) } }
    var grounded: Bool { tile.contains { $0.y == Self.height-1 || grid[Cell($0.x,$0.y+1)] != nil } }

    mutating func move(_ dx: Int = 0, _ dy: Int = 0, rotation: Int = 0) -> Bool {
        let turn = (angle + rotation % 4 + 4) % 4
        let offsets = active.shape.offsets(turn)
        var left = x + dx, top = y + dy
        if rotation != 0 {
            // Shift only enough to keep a wider or taller turn inside the walls.
            left = min(left, Self.width-1-offsets.map(\.x).max()!)
            let floor = Self.height-1-offsets.map(\.y).max()!
            top = tile.contains { $0.y == Self.height-1 } ? floor : min(top, floor)
        }
        guard left >= 0, top >= 0, offsets.allSatisfy({
            let c = Cell(left+$0.x,top+$0.y)
            return c.x < Self.width && c.y < Self.height && grid[c] == nil
        }) else { return false }
        // Sliding and turning never buy extra time. Only falling to a lower row does.
        if dy > 0 { contact = 0 }
        x = left
        y = top
        angle = turn
        return true
    }

    var landing: Prism {
        var p = self
        while p.move(0,1) {}
        return p
    }

    mutating func drop() {
        guard !grounded else { return }
        self = landing
        dropped = true
        elapsed = 0
    }

    var level: Int { min(8, 1 + pieces / 10) }
    mutating func step(_ dt: Double) {
        guard !over else { return }
        impactAge += dt
        if impactAge >= 0.48 && !landed.isEmpty { landed.removeAll() }
        if phase != .playing {
            advanceClear(dt)
            return
        }
        if grounded {
            contact += dt
            elapsed = 0
            if contact + 1e-9 >= Self.lockDelay { lock(slam:dropped) }
        } else {
            elapsed += dt
            let interval = dropped ? 0.045 : max(0.17, 0.78-Double(level-1)*0.09)
            if elapsed >= interval {
                elapsed -= interval
                _ = move(0,1)
            }
        }
    }
    mutating func lock(slam: Bool = false) {
        landed = Set(tile)
        strength = slam ? 0.43 : 0.23
        impactAge = 0
        for (c,v) in zip(tile,active.colors) { grid[c] = v }
        pieces += 1
        score += 5
        resolve()
    }

    enum Phase { case playing, highlight, shatter, fall }
    private(set) var phase = Phase.playing
    private(set) var matches = Set<Cell>()
    private(set) var rows = Set<Int>()
    private(set) var distances = [Cell:Int]()
    private var phaseTime = 0.0
    private var duration = 1.0
    var progress: Double { min(1, phaseTime / duration) }

    private mutating func spawn() {
        phase = .playing
        active = next
        if bag.isEmpty { bag = PrismShape.allCases.shuffled() }
        next = PrismPiece(bag.removeLast())
        centerPiece()
        over = tile.contains { grid[$0] != nil }
    }

    // A full row or a connected group of five shatters. Unsupported gems then fall.
    mutating func resolve() {
        chain = 0
        findMatches()
    }

    private mutating func findMatches() {
        rows.removeAll()
        matches.removeAll()
        var visited = Set<Cell>()
        for row in 0..<Self.height {
            let cells = (0..<Self.width).map { Cell($0,row) }
            if cells.allSatisfy({ grid[$0] != nil }) { rows.insert(row); matches.formUnion(cells) }
        }
        for (start,color) in grid where visited.insert(start).inserted {
            var group = [start], index = 0
            while index < group.count {
                let c = group[index]
                index += 1
                for n in [Cell(c.x+1,c.y),Cell(c.x-1,c.y),Cell(c.x,c.y+1),Cell(c.x,c.y-1)]
                where grid[n] == color && visited.insert(n).inserted { group.append(n) }
            }
            if group.count >= 5 { matches.formUnion(group) }
        }
        guard !matches.isEmpty else { spawn(); return }
        phase = .highlight
        phaseTime = 0
        duration = 0.28
    }

    private mutating func advanceClear(_ dt: Double) {
        phaseTime += dt
        guard phaseTime + 1e-9 >= duration else { return }
        phaseTime = max(0,phaseTime-duration)
        switch phase {
        case .playing: break
        case .highlight:
            phase = .shatter
            duration = 0.18
            chain += 1
            score += matches.count * 10 * chain
        case .shatter:
            for cell in matches { grid[cell] = nil }
            landed.removeAll()
            // Store the final board once. Render each gem from its original height.
            for col in 0..<Self.width {
                var dest = Self.height-1
                for row in (0..<Self.height).reversed() {
                    let source = Cell(col,row)
                    guard let color = grid[source] else { continue }
                    if row != dest {
                        let target = Cell(col,dest)
                        grid[source] = nil
                        grid[target] = color
                        distances[target] = dest-row
                    }
                    dest -= 1
                }
            }
            guard let longest = distances.values.max() else { findMatches(); return }
            phase = .fall
            duration = 0.14 + 0.075 * sqrt(Double(longest))
        case .fall:
            landed = Set(distances.keys)
            distances.removeAll()
            impactAge = 0
            strength = 0.18
            findMatches()
        }
    }
}

struct Dot {
    var x, y: Double
    var vx = 0.0, vy = 0.0
    var life = 1.0
}

struct Orbit {
    struct Drone {
        var x, y: Double
        var homeX, homeY: Double
        var dive = -1.0
        var target = 0.0
        var kind: Int
        var armor = 1
    }
    var fleet: [Drone] = []
    var shots = [Dot](), bolts = [Dot](), sparks = [Dot](), boosts = [Dot]()
    var ship = 100.0, time = 0.0, fire = 0.0, attack = 1.2, volley = 1.5
    var shield = 1.5, power = 0.0
    var lives = 3, wave = 0, score = 0, kills = 0
    var over: Bool { lives == 0 }
    init() { spawn() }
    mutating func spawn() {
        wave += 1
        attack = 1.4; volley = 1.2
        bolts.removeAll()
        for r in 0..<min(6,wave+2) {
            for i in 0..<6 {
                let x = Double(30+i*28), y = Double(34+r*22) + abs(x-100)*0.16
                fleet.append(Drone(x:x,y:y,homeX:x,homeY:y,kind:r%3))
            }
        }
    }
    mutating func burst(_ x: Double,_ y: Double) {
        for i in 0..<12 {
            let a = Double(i)*Double.pi/6
            sparks.append(Dot(x:x,y:y,vx:cos(a)*55,vy:sin(a)*55,life:0.36))
        }
    }
    mutating func strike(_ s: Dot, damage: Int) -> Bool {
        guard let j = fleet.firstIndex(where: { abs($0.x-s.x)<9 && abs($0.y-s.y)<8 }) else { return false }
        fleet[j].armor -= damage
        if fleet[j].armor <= 0 {
            let d = fleet.remove(at:j)
            score += d.dive >= 0 ? 200 : 75
            burst(d.x,d.y)
            kills += 1
            if kills%7 == 0 { boosts.append(Dot(x:d.x,y:d.y)) }
        }
        return true
    }
    mutating func hit() {
        guard shield <= 0 else { return }
        lives -= 1
        power = 0; shield = 2
        burst(ship,303)
    }
    mutating func step(_ dt: Double) {
        let difficulty = Double(min(wave,12))
        time += dt; fire -= dt; attack -= dt; volley -= dt; power -= dt; shield -= dt
        if fire <= 0 {
            fire = 0.19
            shots.append(Dot(x:ship,y:292,vy:-245))
            if power > 0 {
                for v in [-36.0,36] { shots.append(Dot(x:ship,y:292,vx:v,vy:-245)) }
            }
        }
        if attack <= 0, let i = fleet.indices.filter({ fleet[$0].dive < 0 }).randomElement() {
            fleet[i].dive = 0
            fleet[i].target = ship
            attack = max(0.65,2.1-difficulty*0.15)
        }
        if volley <= 0, let d = fleet.filter({ $0.y < 210 }).randomElement() {
            bolts.append(Dot(x:d.x,y:d.y,vx:(ship-d.x)*0.24,vy:85+difficulty*8))
            volley = max(0.36,1.25-difficulty*0.09)
        }
        for i in fleet.indices {
            var d = fleet[i]
            let hx = d.homeX + 15*sin(time*1.6)
            let hy = d.homeY + 5*sin(time*2+d.homeX/38)
            if d.dive >= 0 {
                d.dive += dt*(0.39+difficulty*0.025)
                let t = d.dive
                d.x = hx + (d.target-hx)*t + 22*sin(t*2*Double.pi)
                d.y = hy + (332-hy)*t
                if t >= 1 { d.dive = -1; d.y = -10 }
            } else {
                d.x = hx; d.y = min(hy,d.y+dt*90)
            }
            fleet[i] = d
            if abs(d.y-303)<11 && abs(d.x-ship)<12 { hit() }
        }
        for i in shots.indices.reversed() {
            shots[i].y -= dt*245; shots[i].x += shots[i].vx*dt
            let s = shots[i]
            if strike(s,damage:1) {
                shots.remove(at:i)
            } else if s.y < -5 { shots.remove(at:i) }
        }
        for i in bolts.indices {
            bolts[i].x += bolts[i].vx*dt; bolts[i].y += bolts[i].vy*dt
            if abs(bolts[i].x-ship)<8 && abs(bolts[i].y-303)<8 { hit() }
        }
        bolts.removeAll { $0.y > 330 }
        for i in boosts.indices {
            boosts[i].y += dt*60
            if abs(boosts[i].x-ship)<14 && abs(boosts[i].y-303)<10 {
                power = 7; boosts[i].y = 350
            }
        }
        boosts.removeAll { $0.y > 330 }
        for i in sparks.indices {
            sparks[i].life -= dt
            sparks[i].x += sparks[i].vx*dt; sparks[i].y += sparks[i].vy*dt
        }
        sparks.removeAll { $0.life <= 0 }
        if fleet.isEmpty && !over { spawn() }
    }
}

enum PrismAction: Equatable {
    case shift(Int), turn(Int), drop
}

struct PrismInput<ID: Hashable> {
    private struct Thumb {
        let steers: Bool
        var anchor, latest: CGPoint
        var horizontal = false
        var canDrop = true
        var sliding = false
    }
    private var thumbs: [ID:Thumb] = [:]

    // Bind the role at touch-down, even when a thumb crosses the middle.
    mutating func begin(_ id: ID, at point: CGPoint, time: Double, width: CGFloat) {
        let left = point.x < width / 2
        guard !thumbs.values.contains(where: { $0.steers == left }) else { return }
        thumbs[id] = Thumb(steers:left, anchor:point, latest:point)
    }

    // Preserve each thumb's original side, but discard partial steps and old swipes.
    mutating func nextPiece() {
        thumbs = thumbs.mapValues { Thumb(steers:$0.steers, anchor:$0.latest, latest:$0.latest) }
    }

    mutating func cancel(_ id: ID) { thumbs[id] = nil }

    mutating func update(_ id: ID, at point: CGPoint, time: Double, ending: Bool = false) -> PrismAction? {
        guard var thumb = thumbs[id] else { return nil }
        defer { thumbs[id] = ending ? nil : thumb }
        thumb.latest = point
        let dx = point.x - thumb.anchor.x
        let dy = point.y - thumb.anchor.y
        if !thumb.horizontal && abs(dy) > abs(dx) {
            guard thumb.canDrop, dy > 46, dy > abs(dx)*1.5 else { return nil }
            // Keep tracking this finger after touchdown so it can tuck the piece.
            for key in thumbs.keys { thumbs[key]?.canDrop = false }
            thumb.canDrop = false
            thumb.sliding = true
            thumb.horizontal = true
            thumb.anchor = point
            return .drop
        }
        let steer = thumb.steers || thumb.sliding
        if !steer && thumb.horizontal { return nil }
        let stride: CGFloat = steer ? 19 : 24
        let steps = Int(dx / stride)
        guard steps != 0 else { return nil }
        thumb.horizontal = true
        thumb.anchor.x += CGFloat(steps) * stride
        return steer ? .shift(steps) : .turn(steps.signum())
    }
}

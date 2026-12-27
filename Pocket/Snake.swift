import Foundation

enum GameMode: String, CaseIterable {
    case easy = "Easy", normal = "Normal", hard = "Hard"

    var interval: Double {
        switch self {
        case .easy: return 0.24
        case .normal: return 0.18
        case .hard: return 0.13
        }
    }
}

struct Snake {
    enum Direction: String, CaseIterable {
        case left, right, up, down

        var delta: Cell {
            switch self {
            case .left: return Cell(-1,0)
            case .right: return Cell(1,0)
            case .up: return Cell(0,-1)
            case .down: return Cell(0,1)
            }
        }

        init(swipe: CGSize) {
            if abs(swipe.width) > abs(swipe.height) {
                self = swipe.width > 0 ? .right : .left
            } else {
                self = swipe.height > 0 ? .down : .up
            }
        }
    }

    static let width = 17, height = 23
    static let cells = (0..<width*height).map { Cell($0 % width, $0 / width) }
    var body = [Cell(7,11),Cell(6,11),Cell(5,11),Cell(4,11)]
    var berry: Cell? = Cell(12,11)
    private(set) var heading = Direction.right
    private(set) var started = false
    private(set) var crashed = false
    private var turns = [Direction]()
    var won: Bool { berry == nil }
    var over: Bool { crashed || won }
    var score: Int { (body.count - 4) * 10 }
    var level: Int { 1 + score / 50 }

    func interval(_ mode: GameMode) -> Double {
        max(0.075, mode.interval * pow(0.92, Double(level - 1)))
    }

    mutating func steer(_ next: Direction) {
        guard !over, turns.count < 2 else { return }
        if !started && next == .left {
            body.reverse()
            heading = .left
        }
        let last = turns.last ?? heading
        guard next == last || next.delta.x != last.delta.x && next.delta.y != last.delta.y else { return }
        started = true
        if next != last { turns.append(next) }
    }

    mutating func step() {
        guard started, !over else { return }
        if !turns.isEmpty { heading = turns.removeFirst() }
        let next = Cell(body[0].x + heading.delta.x, body[0].y + heading.delta.y)
        // The tail vacates its square on every non-feeding move.
        guard (0..<Self.width).contains(next.x), (0..<Self.height).contains(next.y),
              !body.dropLast().contains(next) else {
            crashed = true
            return
        }
        body.insert(next, at:0)
        if next == berry {
            let occupied = Set(body)
            berry = Self.cells.filter { !occupied.contains($0) }.randomElement()
        } else {
            body.removeLast()
        }
    }
}

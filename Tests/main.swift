import Foundation
import CoreGraphics
func finishClear(_ game: inout Prism) {
    for _ in 0..<600 where game.phase != .playing { game.step(1/60) }
    precondition(game.phase == .playing)
}
var p = Prism()
for x in 0..<8 { p.grid[Cell(x,14)] = x%4 }
p.resolve()
finishClear(&p)
precondition(p.grid.isEmpty && p.score == 80)
for x in 0..<5 { p.grid[Cell(x,14)] = 1 }
for x in 0..<5 { p.grid[Cell(x,12+x%2)] = 2 }
p.resolve()
finishClear(&p)
precondition(p.chain == 2 && p.grid.isEmpty)
p = Prism()
while p.move(-1) {}
precondition(p.x == 0)
let initial = p.tile
for _ in 0..<4 { precondition(p.move(rotation:1)) }
precondition(initial == p.tile)
p = p.landing
p.lock()
precondition(p.grid.count == 3)
var g = Orbit()
g.ship = 101
for _ in 0..<90 { g.step(1/60) }
precondition(g.score > 0)
g.shield = 0
g.hit(); g.hit()
precondition(g.lives == 2)
g.fleet = []
g.step(0.01)
precondition(g.wave == 2 && g.fleet.count == 24)
g.boosts = [Dot(x:g.ship,y:302)]
g.step(0.01)
precondition(g.power > 0)
print("Game checks passed")

var input = PrismInput<Int>()
input.begin(2, at:CGPoint(x:230,y:0), time:0, width:400)
input.begin(1, at:CGPoint(x:170,y:0), time:0.01, width:400)
precondition(input.update(1, at:CGPoint(x:182,y:0), time:0.02) == nil)
precondition(input.update(1, at:CGPoint(x:210,y:0), time:0.05) == .shift(2))
precondition(input.update(2, at:CGPoint(x:190,y:3), time:0.08) == .turn(-1))
precondition(input.update(2, at:CGPoint(x:140,y:3), time:0.09, ending:true) == nil)
precondition(input.update(1, at:CGPoint(x:185,y:0), time:0.10) == .shift(-1))
input.begin(3, at:CGPoint(x:300,y:0), time:0.11, width:400)
precondition(input.update(3, at:CGPoint(x:332,y:0), time:0.15, ending:true) == .turn(1))
precondition(input.update(1, at:CGPoint(x:185,y:100), time:0.2, ending:true) == nil)
input.begin(4, at:.zero, time:1, width:400)
input.begin(5, at:CGPoint(x:300,y:0), time:1, width:400)
precondition(input.update(5, at:CGPoint(x:310,y:90), time:1.2, ending:true) == .drop)
precondition(input.update(4, at:CGPoint(x:10,y:90), time:1.21, ending:true) == nil)
input.begin(6, at:.zero, time:2, width:400)
precondition(input.update(6, at:CGPoint(x:10,y:90), time:2.2, ending:true) == .drop)
var slam = Prism().landing
let bottom = slam.tile[2]
var gentle = slam
slam.lock(slam:true)
gentle.lock()
let settled = slam.grid
slam.step(0.04)
gentle.step(0.04)
precondition(slam.squash(at:bottom) > gentle.squash(at:bottom) && gentle.squash(at:bottom) > 0)
slam.step(0.09)
precondition(slam.squash(at:bottom) < 0)
slam.step(0.4)
precondition(slam.squash(at:bottom) == 0 && slam.grid == settled)
var piece = Prism()
precondition(piece.move(rotation:-1) && piece.angle == 3)
precondition(piece.move(rotation:1) && piece.angle == 0)
piece.grid[Cell(piece.x,1)] = 0
precondition(!piece.move(rotation:-1) && piece.angle == 0)
print("Prism steering, swipe rotation, hard drop and collision checks passed")

// A hook's foot fits under the shelf only after touching the floor.
for fps in [30,60,120] {
    var tuck = Prism(first:.hook)
    tuck.grid[Cell(5,13)] = 1
    var thumb = PrismInput<Int>()
    thumb.begin(1,at:CGPoint(x:300,y:10),time:0,width:400)
    precondition(thumb.update(1,at:CGPoint(x:300,y:70),time:0.1) == .drop)
    tuck.drop()
    precondition(tuck.grounded && tuck.pieces == 0 && tuck.tile.contains(Cell(4,14)))
    let dt = 1/Double(fps)
    for _ in 0..<(fps/5) { tuck.step(dt) }
    tuck.drop()
    precondition(thumb.update(1,at:CGPoint(x:321,y:74),time:0.3,ending:true) == .shift(1))
    precondition(tuck.move(1) && tuck.tile.contains(Cell(5,14)))
    precondition(!tuck.move(1))
    for _ in 0..<(fps/10) { tuck.step(dt) }
    precondition(tuck.pieces == 1 && tuck.grid[Cell(5,14)] != nil)

    // Coming in too early hits the shelf. Waiting too long misses the slot.
    var late = Prism(first:.hook)
    late.grid[Cell(5,13)] = 1
    late.y = 11
    precondition(!late.move(1))
    for _ in 0..<fps { late.step(dt) }
    precondition(late.grounded && late.pieces == 0)
    for _ in 0..<(fps/5) { late.step(dt) }
    precondition(late.pieces == 1 && late.grid[Cell(5,14)] == nil)
}
var bagGame = Prism()
for _ in 0..<5 {
    var seen = Set<PrismShape>()
    for _ in PrismShape.allCases {
        seen.insert(bagGame.active.shape)
        let preview = bagGame.next
        bagGame.drop()
        bagGame.lock()
        precondition(bagGame.active.shape == preview.shape && bagGame.active.colors == preview.colors)
        bagGame.grid.removeAll()
    }
    precondition(seen.count == PrismShape.allCases.count)
}
for shape in PrismShape.allCases {
    var test = Prism(first:shape)
    let start = test.tile
    for _ in 0..<4 { precondition(test.move(rotation:1)) }
    precondition(test.tile == start)
    while test.move(1) {}
    test.drop()
    for _ in 0..<4 {
        precondition(test.move(rotation:-1))
        precondition(test.grounded)
        precondition(Set(test.tile).count == test.active.colors.count)
        precondition(test.tile.allSatisfy { (0..<8).contains($0.x) && (0..<15).contains($0.y) })
        test.drop()
    }
}
var stall = Prism().landing
for i in 0..<3 {
    precondition(stall.move(i%2 == 0 ? 1 : -1))
    stall.step(0.1)

}
precondition(stall.pieces == 1)
print("Prism floor tucks, lock timing, shape bags, previews and edge turns passed")

// Keep both thumbs down across spawns, even after crossing sides.
var held = PrismInput<Int>()
held.begin(1,at:CGPoint(x:180,y:20),time:0,width:400)
held.begin(2,at:CGPoint(x:240,y:20),time:0,width:400)
precondition(held.update(1,at:CGPoint(x:215,y:20),time:0.1) == .shift(1))
precondition(held.update(2,at:CGPoint(x:190,y:20),time:0.1) == .turn(-1))
held.nextPiece()
precondition(held.update(1,at:CGPoint(x:220,y:20),time:0.4) == nil)
precondition(held.update(1,at:CGPoint(x:196,y:20),time:0.5) == .shift(-1))
precondition(held.update(2,at:CGPoint(x:215,y:20),time:0.6) == .turn(1))
held.nextPiece()
precondition(held.update(2,at:CGPoint(x:215,y:80),time:1) == .drop)
precondition(held.update(2,at:CGPoint(x:235,y:80),time:1.1) == .shift(1))
held.nextPiece()
precondition(held.update(2,at:CGPoint(x:235,y:80),time:1.4) == nil)
precondition(held.update(2,at:CGPoint(x:260,y:80),time:1.5) == .turn(1))
precondition(held.update(1,at:CGPoint(x:196,y:75),time:1.6) == .drop)
held.cancel(1)
held.nextPiece()
precondition(held.update(1,at:.zero,time:2) == nil)
print("Continuous steering, rotation and drops across piece changes passed")

for fps in [30,60,120] {
    var cascade = Prism()
    for x in 0..<8 {
        cascade.grid[Cell(x,14)] = x%4
        cascade.grid[Cell(x,11+x%2)] = (x+1)%4
    }
    let preview = cascade.next
    cascade.resolve()
    precondition(cascade.phase == .highlight && cascade.rows == [14])
    precondition(cascade.matches.count == 8 && cascade.score == 0)
    var phases = [cascade.phase]
    for _ in 0..<(fps*2) {
        cascade.step(1/Double(fps))
        if cascade.phase != phases.last { phases.append(cascade.phase) }
        if cascade.phase == .fall {
            precondition(cascade.grid.count == 8 && cascade.score == 80)
            precondition(cascade.distances[Cell(0,14)] == 3 && cascade.distances[Cell(1,14)] == 2)
        }
        if cascade.phase == .highlight && cascade.chain == 1 {
            precondition(cascade.rows == [14] && cascade.score == 80)
        }
        if cascade.phase == .playing { break }
    }
    precondition(phases == [.highlight,.shatter,.fall,.highlight,.shatter,.playing])
    precondition(cascade.score == 240 && cascade.grid.isEmpty && cascade.chain == 2)
    precondition(cascade.active.shape == preview.shape && cascade.active.colors == preview.colors)
}
var mixed = Prism()
for x in 0..<8 { mixed.grid[Cell(x,14)] = x < 3 ? 0 : x%3+1 }
mixed.grid[Cell(1,13)] = 0
mixed.grid[Cell(2,13)] = 0
mixed.resolve()
precondition(mixed.rows == [14] && mixed.matches.count == 10)
finishClear(&mixed)
precondition(mixed.score == 100 && mixed.grid.isEmpty)
print("Animated row, color overlap and two-wave cascade checks passed")

var snake = Snake()
snake.step()
precondition(snake.body[0] == Cell(7,11))
snake.steer(.right)
snake.steer(.left)
for _ in 0..<5 { snake.step() }
precondition(snake.score == 10 && snake.body.count == 5)
precondition(!snake.body.contains(snake.berry!))
snake.steer(.up)
snake.steer(.down)
snake.steer(.left)
snake.step()
snake.step()
precondition(snake.body[0] == Cell(11,10))
snake.steer(.down)
snake.step()
precondition(snake.crashed)
var wall = Snake()
wall.steer(.up)
for _ in 0..<12 { wall.step() }
precondition(wall.crashed && wall.body[0].y == 0)
var tail = Snake()
tail.steer(.up)
tail.step()
tail.steer(.left)
tail.step()
tail.steer(.down)
tail.step()
precondition(!tail.over && tail.body[0] == Cell(6,11))
var full = Snake()
full.body = Snake.cells.filter { $0 != Cell(1,0) }
full.berry = Cell(1,0)
full.steer(.right)
full.step()
precondition(full.won && full.over && !full.crashed)
precondition(full.interval(.normal) < Snake().interval(.normal))
precondition(Snake().interval(.easy) > Snake().interval(.normal))
precondition(Snake().interval(.hard) < Snake().interval(.normal))
precondition(Snake.Direction(swipe:CGSize(width:-14,height:4)) == .left)
precondition(Snake.Direction(swipe:CGSize(width:4,height:20)) == .down)
print("Snake feeding, turns, collisions, speed, swipes and board completion passed")
var leftStart = Snake()
leftStart.steer(.left)
leftStart.step()
precondition(leftStart.body[0] == Cell(3,11) && !leftStart.over)

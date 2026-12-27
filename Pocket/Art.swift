import SwiftUI

extension Color {
    init(rgb: Int) {
        self.init(red:Double(rgb>>16)/255,green:Double(rgb>>8&255)/255,blue:Double(rgb&255)/255)
    }
}
let ink = Color(rgb:0x101020), paper = Color(rgb:0xfff6df)
let gems = [0x55f5cd,0xff697e,0xffcf58,0xae88ff].map(Color.init(rgb:))
let rocket = ["     1     ","    111    ","    131    ","   13331   "," 1 12221 1 "," 111111111 ","11112221111","11  333  11","1   2 2   1","    2 2    "]
let drones = [
    ["   111   ","  12221  "," 1223221 ","122333221"," 1223221 ","  12221  ","   111   "],
    ["1       1","11  2  11"," 1122211 "," 1233321 "," 1122211 ","11  2  11","1       1"],
    ["  11111  "," 1333331 ","112222211","122333221"," 1111111 "," 1 1 1 1 "]
]

extension GraphicsContext {
    func box(_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ color:Color) {
        fill(Path(CGRect(x:x,y:y,width:w,height:h)),with:.color(color))
    }
    func pixel(_ lines:[String],_ x:Double,_ y:Double,_ s:Double,_ color:Color,_ accent:Color) {
        for (r,line) in lines.enumerated() {
            for (i,v) in line.enumerated() where v != " " {
                box(x+(Double(i)-Double(line.count)/2)*s,y+(Double(r)-Double(lines.count)/2)*s,s+0.1,s+0.1,v=="1" ? color : v=="2" ? accent : ink)
            }
        }
    }
    func gem(_ x:Double,_ y:Double,_ s:Double,_ n:Int) {
        let c = gems[n]
        let outer = CGRect(x:x+1,y:y+1,width:s-2,height:s-2)
        let body = Path(roundedRect:outer,cornerRadius:s*0.23,style:.continuous)
        fill(body,with:.linearGradient(Gradient(colors:[c,c.opacity(0.76)]),
            startPoint:CGPoint(x:x,y:y),endPoint:CGPoint(x:x,y:y+s)))
        fill(Path(roundedRect:outer.insetBy(dx:s*0.13,dy:s*0.13),cornerRadius:s*0.15),with:.color(.black.opacity(0.1)))
        fill(Path(roundedRect:CGRect(x:x+s*0.17,y:y+s*0.14,width:s*0.4,height:s*0.1),
                  cornerRadius:s*0.05),with:.color(.white.opacity(0.72)))
    }
    func stars(_ t:Double = 0) {
        var stars = Path()
        for i in 1...80 {
            let y = (Double(i*i*47%331)+t*Double(i%3+1)*10).truncatingRemainder(dividingBy:330)
            let s = i%5 == 0 ? 1.2 : 0.6
            stars.addRect(CGRect(x:Double(i*71%201),y:y,width:s,height:s))
        }
        fill(stars,with:.color(paper.opacity(0.6)))
    }
}

struct Poster: View {
    let puzzle: Bool
    var body: some View {
        Canvas { c,size in
            c.scaleBy(x:size.width/200,y:size.height/100)
            c.stars()
            if puzzle {
                for i in 0..<17 {
                    let h = [4,3,2,2,1,0,0,1,0,0,1,2,1,2,3,5,4][i]
                    for j in 0..<h { c.gem(Double(i*12),Double(89-j*12),12,(i*3+j*7+i*j)%4) }
                }
                for (x,y,n) in [(5,2,3),(6,2,0),(6,3,1),(9,0,2),(9,1,0),(10,0,0),(11,4,3),(11,5,3),(12,5,2)] {
                    c.gem(Double(x*12),Double(y*12),12,n)
                }
            } else {
                for i in 0..<14 {
                    let y = Double(i*4)-26
                    let w = sqrt(900-y*y)
                    c.box(100-w,y+50,2*w,3.2,i<6 ? gems[2] : gems[1])
                }
                for i in 0..<50 {
                    let h = Double(abs(i-25))+Double((i*17)%11)
                    c.box(Double(i*4),98-h,4,h+4,Color(rgb:0x543889))
                }
                for i in 0..<5 {
                    c.pixel(drones[i%3],Double(30+35*i),Double(14+abs(2-i)*8),1.7,gems[3],paper)
                }
                c.pixel(rocket,100,73,3.3,paper,gems[0])
                for x in [88.0,112] { c.box(x,40,1.8,10,gems[0]) }
            }
        }
        .background(LinearGradient(colors:[Color(rgb:puzzle ? 0x182653 : 0x211540),Color(rgb:puzzle ? 0x305476 : 0xb04371)],startPoint:.top,endPoint:.bottom))
    }
}

private extension GraphicsContext {
    mutating func fragments(_ cell:Cell, _ color:Int, _ side:Double, _ t:Double) {
        let cx = (Double(cell.x)+0.5)*side, cy = (Double(cell.y)+0.5)*side
        for i in 0..<6 {
            let a = Double(i)*Double.pi/3 + Double(cell.x*3+cell.y)
            let radius = side*(0.26 + (0.48 + 0.15*Double(i%3))*t)
            var shard = self
            shard.translateBy(x:cx+cos(a)*radius,y:cy+sin(a)*radius+side*0.55*t*t)
            shard.rotate(by:.radians(a+t*2))
            shard.opacity = 1-t*t
            let r = side*0.29*(1-t)
            var triangle = Path()
            triangle.move(to:CGPoint(x:-r,y:0))
            triangle.addLine(to:CGPoint(x:r,y:-r))
            triangle.addLine(to:CGPoint(x:r,y:r))
            triangle.closeSubpath()
            shard.fill(triangle,with:.color(i == 0 ? paper : gems[color]))
        }
    }
}

struct Board: View {
    let p: Prism
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        Canvas { c,size in
            let s = size.width/8
            for x in 0..<8 {
                for y in 0..<15 { c.box(Double(x)*s+1,Double(y)*s+1,s-2,s-2,.white.opacity(0.045)) }
            }
            // Stack each compressed gem on the changing top edge of the one below.
            for x in 0..<Prism.width {
                var offset = 0.0
                for y in (0..<Prism.height).reversed() {
                    let cell = Cell(x,y)
                    guard let v = p.grid[cell] else { offset = 0; continue }
                    if p.phase == .fall, let distance = p.distances[cell] {
                        let t = reduceMotion ? 1 : p.progress
                        let row = Double(y)-Double(distance)*(1-t*t)
                        c.gem(Double(x)*s,row*s,s,v)
                        continue
                    }
                    if p.matches.contains(cell) && p.phase != .fall {
                        let left = Double(x)*s, top = Double(y)*s
                        if p.phase == .shatter && !reduceMotion {
                            c.fragments(cell,v,s,p.progress)
                        } else {
                            var lit = c
                            if p.phase == .shatter { lit.opacity = 1-p.progress }
                            lit.gem(left,top,s,v)
                            let rect = CGRect(x:left+1,y:top+1,width:s-2,height:s-2)
                            let path = Path(roundedRect:rect,cornerRadius:s*0.23)
                            let light = reduceMotion ? 0.28 : 0.15+0.55*p.progress
                            lit.fill(path,with:.color(.white.opacity(light)))
                            lit.stroke(path,with:.color(.white),lineWidth:s*0.07)
                        }
                        continue
                    }
                    let compression = reduceMotion ? 0 : p.squash(at:cell)
                    if !p.restsOnImpact(cell) { offset = 0 }
                    var jelly = c
                    jelly.translateBy(x:(Double(x)+0.5)*s,y:(Double(y)+1+offset)*s)
                    jelly.scaleBy(x:1+compression*0.35,y:1-compression)
                    jelly.gem(-s/2,-s,s,v)
                    offset += compression
                }
            }
            guard p.phase == .playing else { return }
            for cell in p.landing.tile {
                let rect = CGRect(x:Double(cell.x)*s+1,y:Double(cell.y)*s+1,width:s-2,height:s-2)
                c.fill(Path(roundedRect:rect,cornerRadius:s*0.22),with:.color(.white.opacity(0.17)))
            }
            for (cell,v) in zip(p.tile,p.active.colors) {
                let x = Double(cell.x)*s, y = Double(cell.y)*s
                c.gem(x,y,s,v)
            }
        }.aspectRatio(8/15.0,contentMode:.fit)
    }
}

struct Sky: View {
    let g: Orbit
    var body: some View {
        Canvas { c,size in
            c.scaleBy(x:size.width/200,y:size.height/330)
            c.stars(g.time)
            for d in g.fleet { c.pixel(drones[d.kind],d.x,d.y,1.85,gems[[1,3,2][d.kind]],paper) }
            for s in g.shots { c.box(s.x-1,s.y-3,2,6,gems[0]) }
            for b in g.bolts { c.box(b.x-1.5,b.y-2,3,5,gems[1]) }
            for b in g.boosts { c.pixel(["  1  "," 111 ","11111"," 111 ","  1  "],b.x,b.y,2,gems[0],paper) }
            for s in g.sparks { c.box(s.x,s.y,2,2,gems[2].opacity(s.life*2.7)) }
            if g.shield > 0 {
                c.stroke(Path(ellipseIn:CGRect(x:g.ship-14,y:289,width:28,height:28)),with:.color(gems[0]))
            }
            c.pixel(rocket,g.ship,303,1.9,paper,g.power > 0 ? gems[2] : gems[0])
        }.aspectRatio(200/330.0,contentMode:.fit).clipped()
    }
}

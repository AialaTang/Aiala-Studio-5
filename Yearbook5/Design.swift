import AppKit
import CoreText
import Vision
let names = ["January","February","March","April","May","June","July","August","September","October","November","December"]
let labels = ["奶油手账","杂志剪报","光影月历","天空圆点","街头方格","墙上暗号","六帧夜记","同色画刊","括号日记","蓝调插字","彩色回声","白墙展览","服装细节页","一日三幕","折页明信片","底片接触印样","轮廓拼贴","半透明扉页","手绘月份","数字藏进照片","同一件小事","彩色封签","手账年鉴","幻灯圆盘","折叠时间轴","四季四页","双联年刊","年份字窗","摄影书书脊","年度主视觉"]
let families = ["全部","拼贴","日历","摄影","图文","极简","时间线"]
let category = [1,1,2,2,2,5,3,3,4,4,4,5,3,3,5,3,1,5,4,4,3,4,1,1,6,3,6,4,5,3]
let ratios = ["3:4","4:5","9:16","1:1"]
let heights = [3200,3000,4267,2400]
let styleFonts = ["自动","杂志衬线","黑体","签字笔","细花体","窄体","极细"]
let fontIDs = ["","Baskerville-Italic","Arial-Black","SignPainter-HouseScript","SnellRoundhand","DINCondensed-Bold","HelveticaNeue-UltraLight"]
let colors = [0,0xA41A32,0x1D4EFF,0xFFEB83,0xFFBACD,0xFDFBF4,0x171717,0x52693B,0xC1E1FA]
let colorNames = ["自动取色","酒红","钴蓝","奶油黄","粉晶","骨白","墨黑","苔绿","雾蓝"]
let ivory = 0xFFF9E8, black = 0x191817
let hand = "SignPainter-HouseScript", script = "SnellRoundhand", heavy = "Arial-Black", serif = "Baskerville-Italic", sans = "HelveticaNeue", narrow = "DINCondensed-Bold", thin = "HelveticaNeue-Light", mono = "Menlo", italic = "HelveticaNeue-BoldItalic"
func clamp(_ v:Double,_ lo:Double,_ hi:Double)->Double {min(max(lo,v),max(lo,hi))}
func rect(_ x:Double,_ y:Double,_ w:Double,_ h:Double)->R {R(x:x,y:y,width:w,height:h)}
func rgb(_ v:Int,_ a:Double=1)->NSColor {NSColor(srgbRed:Double(v>>16&255)/255,green:Double(v>>8&255)/255,blue:Double(v&255)/255,alpha:a)}
func mix(_ a:Int,_ b:Int,_ t:Double)->Int {
    [0,8,16].reduce(0){s,k in s | (Int(Double(a>>k&255)*(1-t)+Double(b>>k&255)*t)<<k)}
}
func lum(_ a:Int)->Double {let r=(a>>16)&255,g=(a>>8)&255,b=a&255;return Double(r*21+g*72+b*7)/25500}
func inkOn(_ v:Int)->Int {lum(v)>0.59 ? black : ivory}
struct Change:Hashable,Codable {
    var x=0.0,y=0.0,zoom=1.0,panX=0.0,panY=0.0,scale=1.0
    var content:String?,color:Int?,font:Int?
    var gone=false
}
struct Look:Hashable,Codable {
    var font=0, palette=0, background=0, textColor=0, language=0, strategy=0
    var size=1.0,space=0.0
    var calendarOffset:Double?
    var hideMonth=false,hideText=false,decor=true
    var elements=[String:Change]()
}
struct Layout:Hashable,Codable {
    var style:Int
    var seed=36,ratio=0,theme=0
    var blanks=false
    var look=Look()
    var local=[String:Look]()
    var order=[String:[String]]()
    var reps=[String:String]()
    var locked=Set<String>()
    var monthly:Bool {style<18}
    var title:String {labels[style]}
    var code:String {String(format:monthly ? "M%02d":"Y%02d",monthly ? style+1 : style-17)}
    var ideal:String {monthly ? ["4–9","4–8","2–9","2–9","2–9","2–4","6","6–9","4","6","6","5","3–6","3–4","2–4","5–9","2–5","2–4"][style]+" 张" : (style==29 ? "1–12 个月":"4–12 个月")}
    // Nested month pages are composed at their final cell geometry.
    var tileAspect:Double?
    var aspect:Double {tileAspect ?? 2400/Double(heights[ratio])}
    func settings(_ key:String)->Look {local[key] ?? look}
    func variants(_ key:String,localOnly:Bool)->[Layout] {
        var result=[self]
        for j in 0..<3 {
            var v=self;v.seed = (seed &* 31 &+ j &+ 1) % 99991
            func tune(_ a:Look)->Look {
                var b=a
                switch j {
                case 0:
                    b.space = a.space>0.12 ? a.space-0.11 : a.space+0.078
                    b.size=max(0.5,a.size*0.91)
                    if (2...4).contains(style) {b.calendarOffset = (a.calendarOffset ?? 0)>0 ? -64:68}
                case 1:b.font = a.font==0 ? ([0,1,6,11,14,18,23].contains(style) ? 1:3) : a.font%6+1;b.size=a.size>0.65 ? a.size*0.85:1.05
                default:b.palette=a.palette==0 ? ([0,9,18].contains(style) ? 8:(style%2==0 ? 3:4)) : a.palette%8+1
                    b.textColor=b.palette
                    // Keep the original background photo when varying the accent.
                    if style==0 && a.background != 0 {b.background=b.palette==8 ? 1:7}
                    if [2,3,4].contains(style) {b.decor.toggle()}
                    if [11,12,14,15,16,20,21,24,26,27,28].contains(style) {b.background=b.palette==3 ? 7:1}
                    if [0,1,9,10,15,23].contains(style){b.decor.toggle()}
                }
                return b
            }
            if localOnly {v.local[key]=tune(settings(key))} else {v.look=tune(look);v.local=local.mapValues(tune)}
            result.append(v)
        }
        return result
    }
}
struct Book {
    let groups:[String:[Shot]]
    var keys:[String] {groups.keys.filter{groups[$0]?.isEmpty == false}.sorted()}
    var years:[String] {Set(keys.filter{$0.contains(".")}.map{String($0.prefix(4))}).sorted()}
    func months(_ year:String)->[String] {keys.filter{$0.hasPrefix(year+".")}}
    func pages(_ l:Layout)->[String] {l.monthly ? keys:years}
    func theme(_ year:String,_ desired:Int)->Int {
        if desired != 0 {return desired}
        let hits=(1...4).map{n in months(year).filter{groups[$0]!.contains{matches($0,n)}}.count}
        let best=hits.indices.max{hits[$0] < hits[$1]}!
        return hits[best] >= 2 ? best+1 : 0
    }
    func matches(_ s:Shot,_ t:Int)->Bool {
        switch t {case 1:return s.tea;case 2:return s.kind == .pet;case 3:return s.kind == .people;case 4:return s.kind == .view;default:return false}
    }
    func journal(_ annual:Layout,_ month:String) -> Layout {
        var v=Layout(style:0,seed:annual.seed,ratio:annual.ratio)
        v.look=annual.settings(String(month.prefix(4)))
        v.look.elements=[:];v.look.background=0
        var a=photos(v,month)
        if a.count>1,let index=a.firstIndex(where:{$0.id==annual.reps[month]}) {
            a.swapAt(1,index)
            v.order[month]=a.map{$0.id}
        }
        return v
    }
    func photos(_ l:Layout,_ key:String)->[Shot] {
        var a=groups[key] ?? []
        let look=l.settings(key)
        if key.count==4 {
            let t=theme(key,l.theme)
            return months(key).compactMap { k in
                let g=groups[k]!
                if let r=g.first(where:{$0.id==l.reps[k]}){return r}
                if l.style==20 {return g.first{matches($0,t)}}
                if l.style==22 {
                    let list=photos(Layout(style:0),k)
                    return list[min(1,list.count-1)]
                }
                let goal:[Kind]=[.people,.item,.pet,.view,.people,.item]
                let kind=goal[(g[0].index-1)%6]
                func score(_ s:Shot)->Double {(s.kind==kind ? 2:0)+s.detail-abs(0.46-s.brightness)+Double(s.faces.count)*0.06}
                return g.max{score($0)<score($1)}
            }
        }
        guard !a.isEmpty else{return []}
        func first(_ target:Int,_ rank:(Shot)->Double) {
            guard target<a.count,let best=(target..<a.count).max(by:{rank(a[$0])<rank(a[$1])}) else{return}
            a.swapAt(best,target)
        }
        func portrait(_ s:Shot)->Double {(s.kind == .people ? 5:0)+Double(s.faces.count)*0.4+s.detail-abs(s.aspect-0.72)}
        func quiet(_ s:Shot)->Double { (s.kind == .view ? 0.38:0)-s.detail-Double(s.faces.count)*0.5 }
        switch l.style {
        case 0,1,5,8,9,16,17:
            first(0){s in quiet(s)+(l.style==8 && s.kind == .item ? 1:0)+(l.style==1 && s.brightness<0.45 ? 0.42:0)}
            first(1,portrait)
            if l.style==0 {first(2){$0.kind == .pet ? 5 : $0.detail}}
            if l.style==16 && a.count>1 && a[1].kind != .people {first(1){$0.kind == .pet ? 5 : $0.detail}}
        case 2...4:first(0){s in quiet(s)+(l.style==2 ? -2*s.brightness : l.style==3 ? s.brightness : -s.brightness*0.4)}
        case 6,7:
            let brown=look.strategy==2 || (look.strategy==0 && l.style==7 && a.map{$0.brightness}.reduce(0,+)/Double(a.count)>0.34)
            func grade(_ s:Shot)->Double {brown ? Double((s.tone>>16&255)-(s.tone&255))/170 : -s.brightness}
            a.sort{grade($0)>grade($1)}
            first(0,portrait)
            for i in 1..<a.count {
                let prev=a[i-1].kind
                first(i){s in grade(s)+(s.kind != prev ? 0.6:0)}
            }
            if l.style==7 {a.swapAt(0,a.count/2)}
        case 10:first(0){Double($0.faces.count)*3+portrait($0)}
        case 11,12,15:first(0,portrait)
        case 13:a.sort{($0.time ?? 0)<($1.time ?? 0)}
        case 14:first(0){quiet($0)+$0.aspect}
        default:break
        }
        if let ids=l.order[key] {
            let fixed=ids.compactMap{id in a.first{$0.id==id}}
            a=fixed+a.filter{!ids.contains($0.id)}
        }
        return a
    }
}
enum Shape:Equatable {case box,ellipse,heart,tear,round,cut,letter(String),mono,veil,film}
enum ElementKind {case photo,text,decor,paint}
struct Element:Identifiable {
    var id:String
    var kind:ElementKind
    var r:R
    var angle=0.0
    var shape:Shape = .box
    var shot:Shot?
    var caption="",font=sans,ink=black
    var opacity=1.0,stroke=0.0,border=0.0
    var change=Change()
    var page:String?
    var monthText=false
    var anchor:CGPoint?
    var automatic=false
    var label:String {
        if let s=shot {return s.month+"  ·  "+s.label}
        if kind == .text {return caption.isEmpty ? "文字" : caption}
        return ["tape":"胶带","paw":"爪印","spark":"星光","clip":"回形针","dash":"虚线","stroke":"手绘圈","star":"五角星","tick":"刻度","wave":"弧线"][caption] ?? "装饰"
    }
}
struct Plan {
    let book:Book,l:Layout,key:String
    let look:Look
    var shots:[Shot]
    var layers=[Element]()
    var bg=0xFFFEFB, paper=ivory, ink=black, pop=0xFFEC91
    var h:Double {900/l.aspect}
    var factor:Double {h/1200}
    var n:Int {shots.count}
    var year:String {key==undated ? "":String(key.prefix(4))}
    var title:String {monthName(key)}
    var used:[Shot] {
        var seen=Set<String>()
        return layers.compactMap{$0.shot}.flatMap{s in
            l.style==22 ? (book.groups[s.month] ?? [s]):[s]
        }.filter{seen.insert($0.id).inserted}
    }
    var editable:[Element] {layers.filter{$0.kind != .paint}}
    var canCalendar:Bool {key != undated && shots.contains{$0.day>0}}
    var warning=""
    init(_ book:Book,_ l:Layout,_ key:String) {
        self.book=book;self.l=l;self.key=key;look=l.settings(key);shots=book.photos(l,key)
        guard let f=shots.first else {warning="没有符合主题的月份，请换一个主题";return}
        paper=mix(f.tone,0xFFFCF5,0.905)
        ink=mix(f.accent,0x0F0D0A,0.78)
        pop=look.palette>0 ? colors[look.palette] : (f.accent&255>f.accent>>16 ? 0xFFF187:mix(f.accent,0xFFCDD2,0.76))
        bg=paper
        if l.monthly {monthly()} else {annual()}
        if look.background>0 {bg=colors[look.background]}
        finish()
    }
    func monthName(_ k:String,_ abbr:Bool=false)->String {
        guard k != undated,let m=Int(k.suffix(2)),(1...12).contains(m) else{return ""}
        if look.language==1 {return ["一","二","三","四","五","六","七","八","九","十","十一","十二"][m-1]+"月"}
        if look.language==2 {return String(format:"%02d",m)}
        return abbr ? String(names[m-1].prefix(3)):names[m-1]
    }
    mutating func pic(_ i:Int,_ r:R,_ shape:Shape = .box,_ angle:Double=0,_ border:Double=0,_ edge:Int=ivory,_ anchor:CGPoint?=nil) {
        guard shots.indices.contains(i) else{return}
        let id=l.monthly ? "p\(i)" : "p"+shots[i].month
        var e=Element(id:id,kind:.photo,r:r,angle:angle,shape:shape,shot:shots[i],ink:edge,border:border,anchor:anchor)
        if l.style==22 {e.page=shots[i].month}
        layers.append(e)
    }
    mutating func txt(_ s:String,_ x:Double,_ y:Double,_ w:Double,_ height:Double,_ font:String,_ col:Int,_ angle:Double=0,_ month:Bool=false,_ avoid:Bool=false) {
        guard !s.isEmpty else{return}
        let id="t\(layers.filter{$0.kind == .text}.count)"
        layers.append(Element(id:id,kind:.text,r:rect(x-w/2,y-height/2,w,height),angle:angle,caption:s,font:font,ink:col,monthText:month,automatic:avoid))
    }
    mutating func mark(_ name:String,_ x:Double,_ y:Double,_ w:Double,_ height:Double,_ color:Int,_ angle:Double=0) {
        layers.append(Element(id:"d\(layers.filter{$0.kind == .decor}.count)",kind:.decor,r:rect(x-w/2,y-height/2,w,height),angle:angle,caption:name,ink:color))
    }
    mutating func fill(_ r:R,_ col:Int,_ alpha:Double=1,_ width:Double=0,_ shape:Shape = .box,_ angle:Double=0) {
        layers.append(Element(id:"b\(layers.count)",kind:.paint,r:r,angle:angle,shape:shape,ink:col,opacity:alpha,stroke:width))
    }
    mutating func finish() {
        var output=[Element](),safe=[R]()
        for var e in layers {
            let c=look.elements[e.id] ?? Change()
            if c.gone || (e.kind == .decor && !look.decor) || (e.kind == .text && (look.hideText || (e.monthText && look.hideMonth))){continue}
            e.change=c
            var r=e.r
            if e.kind == .photo && r.width>=899 && r.height>=1199 && look.background>0 && layers.contains(where:{other in
                other.kind == .photo && other.id != e.id && look.elements[other.id]?.gone != true
            }) {continue}
            let vertical=abs(e.angle)>1.45
            var ww=r.width,hh=r.height*factor
            if e.kind == .text {
                if vertical {ww*=factor;hh=r.height}
                else {hh=r.height*min(1.16,factor)}
                if let v=c.content {e.caption=v}
                let f=c.font ?? (r.height>=36 ? look.font:0)
                if f>0 {e.font=fontIDs[f]}
                if let v=c.color {e.ink=v} else if look.textColor>0 {e.ink=colors[look.textColor]}
                ww*=look.size;hh*=look.size
            } else if e.kind == .photo && r.width<895 && ![2,3,4].contains(l.style) {
                ww*=1-look.space;hh*=1-look.space
            }
            if e.shape == .ellipse && abs(r.height-r.width)<1 {ww=min(ww,hh);hh=ww}
            var mx=r.midX+c.x, my=(r.midY+c.y)*factor
            if l.style==0 && look.space>0.025 && shots.count>2 && (e.kind == .decor || (e.kind == .photo && e.id != "p0")) {
                let drift=look.space*225
                mx+=r.midX<450 ? -drift:drift
                my+=(r.midY>730 ? drift:-drift)*factor
            }
            ww*=c.scale;hh*=c.scale
            r=rect(mx-ww/2,my-hh/2,ww,hh)
            if e.kind == .text {
                let cosA=abs(cos(e.angle)),sinA=abs(sin(e.angle))
                let bw=ww*cosA+hh*sinA,bh=hh*cosA+ww*sinA
                let shrink=min(1,898/max(1,bw),(h-2)/max(1,bh))
                let edgeX=bw*shrink/2,edgeY=bh*shrink/2
                let x=clamp(mx,edgeX,900-edgeX)
                var y=clamp(my,edgeY,h-edgeY)
                if e.automatic && c.y==0 && c.x==0 {
                    let opts=[0.0,1,-1,2,-2,3,-3].map{y+$0*hh*0.7}
                    if let v=opts.first(where:{yy in yy>edgeY && yy<h-edgeY && !safe.contains{rect(x-edgeX,yy-edgeY,edgeX*2,edgeY*2).intersects($0)}}){y=v}
                }
                r=rect(x-ww*shrink/2,y-hh*shrink/2,ww*shrink,hh*shrink)
            }
            if let s=e.shot {
                let z=crop(s,r,e)
                for face in s.faces {
                    let a=rect(z.minX+z.width*face.minX,z.minY+z.height*face.minY,z.width*face.width,z.height*face.height)
                    if a.intersects(r) {safe.append(a.intersection(r))}
                }
            }
            e.r=r;output.append(e)
        }
        if !output.contains(where:{$0.kind == .photo}) && !shots.isEmpty {
            warning="这页的照片已移除，请在单独调整中恢复图层"
        }
        layers=output
    }
}
func crop(_ s:Shot,_ r:R,_ e:Element)->R {
    let p=e.anchor ?? s.focus,c=e.change
    let w=max(r.width,r.height*s.aspect)*c.zoom,h=w/s.aspect
    let yTarget=s.kind == .people && p.y<0.48 ? 0.33:0.5
    let x=clamp(r.minX+r.width*0.5-w*p.x+c.panX*r.width,r.maxX-w,r.minX)
    let y=clamp(r.minY+r.height*yTarget-h*p.y+c.panY*r.height,r.maxY-h,r.minY)
    return rect(x,y,w,h)
}

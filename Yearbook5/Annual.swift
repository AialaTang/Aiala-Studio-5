import AppKit
let themes=["自动","咖啡与饮品","宠物","人物与穿搭","风景"]
extension Plan {
    mutating func annual() {
        let slots=l.blanks ? 12:n
        func slot(_ i:Int,_ s:[Shot])->Int {l.blanks ? s[i].index-1:i}
        let popset=[0xFFEF68,0xF9A5C4,0xFF522E,0xA3DCF7,0xFBFBED,0xD2F559,0xE99BD9,0xFFCB65,0x87C7EB,0xED2A47,0xAFE7B7,0xFFABC9]
        let creamy=0xFFFAE9
        switch l.style {
        case 18,19,21,22:
            let number=l.style==19,stamp=l.style==21,mini=l.style==22
            if stamp && n==1 && !l.blanks {
                pic(0,rect(0,0,900,1200))
                let c=look.palette>0 ? pop:popset[shots[0].index-1]
                txt(monthName(shots[0].month),450,600,817,224,heavy,c,0,true,true)
                return
            }
            let cols:Int
            if mini {
                let options=Array(1...min(4,slots))
                func loss(_ c:Int)->Double {
                    let rows=(slots+c-1)/c
                    let aspect=l.aspect*Double(rows)/Double(c)
                    return abs(log(aspect/0.80))+Double(rows*c-slots)*0.075
                }
                cols=options.min{loss($0)<loss($1)}!
            } else {cols=slots==1 ? 1:slots<=4 ? 2:(l.ratio==3 && slots>9 ? 4:((l.ratio==2 && slots<9) ? 2:3))}
            let rows=(slots+cols-1)/cols
            let inset=stamp ? 37.0:0.0
            let step=(900-2*inset)/Double(cols),hh=(1200-inset*2)/Double(rows)
            bg=stamp ? 0xEDEAE3:mini ? 0xF8F2E9:0xFCF9F4
            for i in 0..<n {
                let j=slot(i,shots),k=j/cols
                let last=slots-k*cols
                let offset=last<cols ? Double(cols-last)*step/2:0
                var x=inset+Double(j%cols)*step+offset
                var y=inset+Double(k)*hh
                if stamp {x+=k%2==0 ? -16:16;y+=j%2==0 ? 6:-6}
                let gap=stamp ? 10.0:mini ? 3.0:0.0
                let r=rect(x+gap,y+gap,step-2*gap+0.2,hh-2*gap+0.2)
                let s=shots[i]
                if stamp && key.count==4 {
                    pic(i,r,.box,k%2==0 ? -0.023:0.019,6,0xFFFFFF)
                } else {pic(i,r)}
                if mini {continue}
                let protected = !s.faces.isEmpty
                let low = protected && s.focus.y<0.54
                let pos=low ? 0.786:(protected ? 0.21:(s.focus.y<0.47 ? 0.705:s.focus.y>0.65 ? 0.36:0.54))
                let pale=localInk(i,0.5,pos)
                let bright=look.palette>0 ? pop : mix(popset[s.index-1],s.accent,0.09)
                let color=abs(lum(bright)-s.light(0.5,pos))<0.21 ? (s.brightness>0.53 ? 0xA50D26:0xFFF28B):bright
                if number {
                    let dx=(s.focus.x>0.49 ? -1.0:1)*step*(protected ? 0.258:0.137)
                    let v=look.language==1 ? monthName(s.month):String(s.index)
                    txt(v,r.midX+dx,protected ? (y+hh*(low ? 0.701:0.299)):r.midY,step*(protected ? 0.432:0.73),hh*(protected ? 0.51:0.68),"BodoniSvtyTwoITCTT-BookIta",color,(j%2==0 ? -0.105:0.082),true)
                    if s.kind == .people || s.kind == .pet || s.kind == .item {
                        layers.append(Element(id:"mask\(i)",kind:.paint,r:r,caption:"foreground",page:s.id))
                    }
                } else if stamp {
                    txt(monthName(s.month),r.midX,protected ? y+hh*pos:r.midY,r.width*0.915,hh*0.195,heavy,color,k%2==0 ? -0.023:0.019,true,false)
                } else {
                    txt(monthName(s.month,true),r.midX,y+hh*pos,step*0.61,hh*0.32,hand,pale,[-0.093,0.04,-0.03][s.index%3],true,false)
                }
            }
        case 20:
            let t=book.theme(year,l.theme)
            warning=themes[t]+" · 仅展示符合主题和手动指定的月份"
            let rows=l.blanks ? 4:(n+2)/3
            let rowH=1056.0/Double(rows)
            bg=0xF9F5EC
            txt(year,450,61,249,62,serif,ink)
            for i in 0..<n {
                let j=slot(i,shots),row=j/3
                let cols=l.blanks ? 3:min(3,n-row*3)
                let w=816.0/Double(cols)
                let x=42+Double(j%3)*w,y=119+Double(row)*rowH
                pic(i,rect(x,y,w-2,rowH-43),.box,0,0,ivory,shots[i].focus)
                txt(monthName(shots[i].month,true),x+w/2,y+rowH-24,w*0.75,21,mono,ink,0,true)
            }
        case 23:
            bg=mix(shots[0].tone,0x1D110B,0.6)
            let ids=Set(shots.map{$0.id})
            if let extra=book.months(year).flatMap({book.groups[$0]!}).filter({!ids.contains($0.id)}).min(by:{$0.detail<$1.detail}) {
                layers.append(Element(id:"back",kind:.photo,r:rect(0,0,900,1200),shape:.veil,shot:extra))
            }
            let diameter=min(827,886*factor),mid=600.0
            let disc=rect(450-diameter/2,mid-diameter/(2*factor),diameter,diameter/factor)
            fill(disc,0xFFF8E7,1,0,.ellipse)
            fill(disc.insetBy(dx:15,dy:15/factor),0x957F61,0.6,1,.ellipse)
            let radius=diameter*0.374
            for i in 0..<48 {
                let a=Double(i)*Double.pi/24, r=diameter*0.466
                let x=450+sin(a)*r, y=mid-cos(a)*r/factor
                fill(rect(x-1.25,y-4/factor,2.5,8/factor),0x846B45,0.69,0,.box,a)
            }
            for i in 0..<n {
                let j=slot(i,shots)
                let a=Double(j)*2*Double.pi/Double(slots)
                let x=450+sin(a)*radius, y=mid-cos(a)*radius/factor
                let w=diameter*(slots<9 ? 0.183:0.15)
                let h=w*0.932/factor
                let turn=sin(a*2)*0.32
                pic(i,rect(x-w/2,y-h/2,w,h),.round,turn,4,0xD6C5AB)
                let r=diameter*0.254
                txt(String(format:"%02d",shots[i].index),450+sin(a)*r,mid-cos(a)*r/factor,34,15,mono,black,0,true)
            }
            fill(rect(438,mid-12/factor,24,24/factor),0x39291B,1,0,.ellipse)
            txt(year,450,mid-67/factor,251,58,"HelveticaNeue-Medium",black)
            mark("wave",450,mid+65/factor,121,21,black)
            let free=600-diameter/(2*factor)
            let first=monthName(shots[0].month)
            txt(first,434,free*0.54,736,min(137,free*0.71),script,creamy,-0.084,true)
            if n>1 {txt(monthName(shots[n-1].month),453,1200-free*0.51,713,min(138,free*0.72),script,creamy,-0.06,true)}
        case 24:
            bg=0xF9F7F2
            let rows=(slots+2)/3,dy=1030.0/Double(rows)
            txt(year,447,65,300,76,"Didot",ink)
            let red=look.palette==0 ? 0x992A20:pop
            for j in 0..<rows {
                let y=145+Double(j)*dy+dy*0.46
                fill(rect(57,y,786,2),red)
                if j<rows-1 {fill(rect(j%2==0 ? 842:57,y,2,dy),red)}
            }
            for i in 0..<n {
                let j=slot(i,shots),row=j/3,col=row%2==0 ? j%3:2-j%3
                let x=179+Double(col)*268,y=145+Double(row)*dy+dy*0.46
                let v=j%2==0 ? -1.0:1.0
                let height=min(dy*0.68,257)
                pic(i,rect(x-89,y+v*dy*0.086-height/2,178,height),.box,0,5,0xFFFFFF)
                txt(monthName(shots[i].month,true),x,y-v*(height/2+5),170,26,serif,ink,0,true)
                fill(rect(x-109,y-5,10,10),red,1,0,.ellipse)
            }
        case 25:
            let seasons=Dictionary(grouping:shots.indices,by:{(shots[$0].index-1)/3})
            let quarters=l.blanks ? [0,1,2,3]:seasons.keys.sorted()
            let cols=quarters.count==1 ? 1:2,rows=(quarters.count+cols-1)/cols
            for (k,q) in quarters.enumerated() {
                guard let ids=seasons[q] else{continue}
                let row=k/cols,only=row*cols+1==quarters.count
                let w=only ? 900.0:900/Double(cols),h=1200.0/Double(rows)
                let x=Double(k%cols)*w,y=Double(row)*h
                let main=ids.min(by:{shots[$0].detail<shots[$1].detail})!
                pic(main,rect(x,y,w,h))
                for (z,i) in ids.filter({$0 != main}).enumerated() {
                    let ww=w*0.313
                    pic(i,rect(x+w*0.065+Double(z)*(ww+9),y+h*0.651,ww,h*0.291),.box,0,3)
                }
                let dates=ids.map{String(format:"%02d",shots[$0].index)}.joined(separator:" · ")
                txt(dates,x+w*0.33,y+43,w*0.59,24,mono,localInk(main,0.3,0.1),0,true)
            }
        case 26:
            let a=shots.indices.filter{shots[$0].index<=6},b=shots.indices.filter{shots[$0].index>6}
            let split=l.blanks || (!a.isEmpty && !b.isEmpty)
            bg=0xFFFDF4
            let left=split ? 416.0:900
            if split {fill(rect(left,0,900-left,1200),mix(shots.last!.tone,0xCFD1BD,0.48))}
            let c=a.count>1 || l.blanks ? 2:1
            let rows=l.blanks ? 3:max(1,(a.count+c-1)/c)
            for (k,i) in a.enumerated() {
                let j=l.blanks ? shots[i].index-1:k
                let w=(left-62)/Double(c), h=904.0/Double(rows)
                let x=30+Double(j%c)*w,y=201+Double(j/c)*h
                pic(i,rect(x,y,w-12,h-52))
                txt(monthName(shots[i].month,true),x+w*0.45,y+h-33,w-14,19,mono,ink,0,true)
            }
            let places=[(51.0,183.0,244.0,282.0),(280,398,166,174),(114,522,145,201),(251,678,202,252),(33,828,171,237),(220,973,145,169)]
            let scale=split ? 1.0:1.85
            for (k,i) in b.enumerated() {
                let j=l.blanks ? shots[i].index-7:k
                let (x,y,w,h)=places[j]
                pic(i,rect((split ? left:0)+x*scale,y,w*scale,h))
            }
            txt(year,439,99,410,149,serif,ink)
        case 27:
            bg=0xF8F5EE
            if look.hideText {
                let w=900.0/Double(min(n,3)),h=1200/ceil(Double(n)/3)
                for i in 0..<n {pic(i,rect(Double(i%3)*w,Double(i/3)*h,w,h))}
                return
            }
            let digits=Array(year)
            let count=min(4,n)
            for i in 0..<4 {
                let x=99.0+Double(i%2)*364,y=85+Double(i/2)*525.0
                if i<count {pic(i,rect(x,y,339,490),.letter(String(digits[i])))}
                else {txt(String(digits[i]),x+169,y+245,339,490,heavy,ink)}
            }
            if n>4 {
                let d=1040.0/ceil(Double(n-4)/2)
                for i in 4..<n {
                    let j=i-4,x=j%2==0 ? 28.0:754.0,y=94+Double(j/2)*d
                    pic(i,rect(x,y,117,min(148,d*0.61)),.box,0,5,bg)
                    txt(monthName(shots[i].month,true),x+59,y+min(148,d*0.61)+24,104,23,mono,ink,0,true)
                }
            }
        case 28:
            bg=0xF7F4EF
            let rows=(slots+1)/2,step=1122/Double(rows)
            fill(rect(449,0,2,1200),ink,0.22)
            for i in 0..<n {
                let j=slot(i,shots),left=j<rows
                let w=[304.0,222,340,250][j%4], y=38+Double(j%rows)*step
                let x=left ? 370-w:530
                pic(i,rect(x,y,w,step-12))
                txt(monthName(shots[i].month,true),left ? 394:505,y+step/2,min(step-19,104),18,mono,ink,left ? -.pi/2:.pi/2,true)
            }
            txt(year,450,600,968,63,narrow,ink,-.pi/2)
        default:
            let main=shots.indices.max{a,b in
                func score(_ s:Shot)->Double {(s.kind == .people ? 1.3:0)+abs(s.focus.x-0.5)-s.detail}
                return score(shots[a])<score(shots[b])
            }!
            let s=shots[main]
            pic(main,rect(0,0,900,1200))
            let x=s.focus.x>0.5 ? 50.0:700.0
            let ids=shots.indices.filter{$0 != main}
            let rows=min(6,max(1,l.blanks ? 6:ids.count)),hh=893.0/Double(rows)
            for (j,i) in ids.enumerated() {
                let z=l.blanks ? shots[i].index-1:j
                let xx=z>=rows ? (x<400 ? 700.0:50):x,y=240+Double(z%rows)*hh
                pic(i,rect(xx,y,150,min(181,hh-8)),.box,0,2)
            }
            let ty=s.focus.y<0.4 ? 1104.0:115.0
            txt(year,450,ty,454,143,serif,localInk(main,0.5,ty/1200),0,false,false)
        }
    }
}

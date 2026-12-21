import AppKit
extension Plan {
    var leadIndex:Int {
        guard n>1 else {return 0}
        switch l.style {
        case 0,1,16:return 1
        case 7:return min(n,9)/2
        default:return 0
        }
    }
    func localInk(_ i:Int,_ x:Double=0.5,_ y:Double=0.5)->Int {
        guard i<n else {return ink}
        let p=shots[i]
        let v=(p.light(x,y)+p.light(x-0.15,y)+p.light(x+0.15,y))/3
        return v>0.63 ? 0x221C1C:ivory
    }
    mutating func monthly() {
        let f=shots[0], light=localInk(0,0.5,0.12)
        let tint=look.palette>0 ? pop:0xFFEEB6
        let all=rect(0,0,900,1200)
        if n==1 && ![2,3,4,11,14,15,16].contains(l.style) {
            if [0,1,6,7,8,9,10,13].contains(l.style) {pic(0,all)}
            else {pic(0,rect(84,75,720,923))}
            let low=[5,12,17].contains(l.style)
            txt(title,450,low ? 1090:100,760,low ? 102:131,[0,1,6].contains(l.style) ? hand : l.style==9 ? italic:serif,low ? ink:light,0,true,true)
            return
        }
        switch l.style {
        case 0:
            pic(0,all,.veil)
            let many=n>4
            let right=f.focus.x<0.45
            let twoFaces=n==2 && !f.faces.isEmpty
            let x=n==2 ? (twoFaces ? (right ? 471.0:70):(right ? 355.0:78.0)):61.0
            let y=many ? 235.0:(n==2 ? (twoFaces ? 651:(f.focus.y<0.45 ? 463:272)):315)
            let angle=n==2 && right ? 0.064:-0.075
            let heartY=y+(many ? 52:(f.focus.y>0.54 ? -35:264))
            let heroWidth=twoFaces ? 354.0:(n==2 ? 461:444)
            let heroHeight=twoFaces ? 451.0:(many ? 510:(n==2 ? 578:616))
            pic(1,rect(x,y,heroWidth,heroHeight),.box,angle,10)
            pic(2,rect(477,heartY,379,356),.heart,0.105,8)
            if n>3 {pic(3,rect(434,y+348,219,219),.ellipse,0,6)}
            if many {
                let a=min(n-4,4), dx=808.0/Double(a)
                for j in 0..<a {
                    let w=min(288,dx+16),h=min(323,w*1.29)
                    let mid=450+(Double(j)-Double(a-1)/2)*min(dx,295)
                    let off=[-18.0,28,-34,12][j]
                    pic(j+4,rect(mid-w/2,963+off-h/2,w,h),j==1 ? .ellipse:.box,[-0.06,0.06,-0.025,0.06][j],6)
                }
                pic(8,rect(664,645,188,198),.cut,0.04,6)
            }
            if n>2 {mark("dash",665,heartY+176,405,378,ivory,0.105)}
            mark("tape",x+(n==2 && right ? heroWidth-105:104),y+4,154,47,look.palette>0 ? pop:0xF3AEBD,angle*2.8)
            if shots.contains(where:{$0.kind == .pet}) {mark("paw",771,190,77,68,tint,0.27)}
            mark("spark",81,145,45,66,ivory)
            let titleY=(n==2 && y<350 && f.focus.y<0.58) ? 1060.0:125.0
            let labelColor=look.palette==0 && localInk(0,0.5,titleY/1200) != ivory ? 0x472628:tint
            txt(title,440,titleY,712,167,hand,labelColor,-0.06,true,true)
        case 1:
            let wine=look.palette>0 ? pop : mix(shots[min(1,n-1)].accent,0x8D0B24,0.78)
            pic(0,all,.mono)
            pic(1,rect(48,196,n==2 ? 790:496,665),.tear,-0.046,14)
            pic(2,rect(557,218,294,302),.box,0.073,7)
            pic(3,rect(544,565,296,363),.ellipse,0.04,12,wine)
            pic(4,rect(101,824,330,261),.box,0.09,12)
            pic(5,rect(405,912,207,210),.heart,-0.08,6)
            pic(6,rect(655,936,206,177),.box,0.07,9,wine)
            pic(7,rect(411,600,164,209),.box,-0.13,6)
            mark("clip",144,198,64,113,wine,-0.14)
            if n>2 {mark("tape",710,216,126,39,0xF8DFC3,0.12)}
            if n>4 {mark("star",63,991,90,90,wine,-0.15)}
            txt(title,450,99,770,138,"BradleyHandITCTT-Bold",light,-0.028,true,true)
        case 2...4:calendarPage()
        case 5:
            pic(0,all)
            let left=f.focus.x>0.49
            let x=left ? 174.0:605
            let y=f.focus.y>0.6 ? 255.0:470
            pic(1,rect(x,y,171,124))
            pic(2,rect(x+85,y+180,126,159))
            pic(3,rect(x-95,y+253,117,86))
            txt(title,x+69,y-38,185,27,thin,localInk(0,x/900,y/1200),0,true,true)
            txt(year,x+248,y+345,92,18,mono,localInk(0,x/900,(y+345)/1200))
        case 6,7:
            let six=l.style==6
            let count=min(n,six ? 6:9)
            let rows=count<3 ? 1:count<5 ? 2:3
            var id=0
            for j in 0..<rows {
                let cols=count/rows+(j<count%rows ? 1:0)
                let w=900.0/Double(cols),h=1200.0/Double(rows)
                for i in 0..<cols {
                    pic(id,rect(Double(i)*w,Double(j)*h,w+0.28,h+0.28))
                    id+=1
                }
            }
            if six {
                let y=rows==1 ? 619.0:1200.0/Double(rows)
                txt(year,382,y-69,322,100,"Didot",ivory,0,false,true)
                txt(title,464,y+20,780,178,script,ivory,-0.09,true,true)
            } else {
                let i=count/2
                txt(title,450,682,267,54,"ArialRoundedMTBold",localInk(i,0.5,0.72),0,true,true)
            }
        case 8:
            pic(0,all)
            let lines=["a little","bit of",title]
            let count=min(3,n-1)
            for j in 0..<count {
                let y=600+(Double(j)-Double(count-1)/2)*215
                let x=[79.0,236,56][j], w=[337.0,249,457][j]
                let color=localInk(0,0.4,y/1200)
                let t=j==count-1 ? (title.isEmpty ? "this":title) : (count==2 ? "a little of":lines[j])
                let span=(j==count-1 && count<3) ? 348:w
                txt(t,x+span/2,y,span,121,narrow,color,0,j==count-1)
                txt("(",x+span+36,y,42,129,thin,color)
                pic(j+1,rect(x+span+72,y-54,176,108))
                txt(")",x+span+281,y,42,129,thin,color)
            }
        case 9,10:
            let bw=l.style==10
            pic(0,all,bw ? .mono:.box)
            let col=bw ? ivory:(look.palette==0 ? 0xFFF389:pop)
            let font=bw ? "HelveticaNeue-Medium":italic
            let top=bw ? 230.0 : (f.focus.y<0.34 ? 521.0:226)
            let word=(title.isEmpty ? "lately":title).uppercased()
            let a=max(1,word.count/3),b=max(a+1,(word.count*2+1)/3)
            let parts=[String(word.prefix(a)),String(word.dropFirst(a).prefix(b-a)),String(word.dropFirst(b))]
            let shift=bw ? 0.0:-37.0
            let rows=min(n-1,3)
            let xs=[62.0,123,88]
            for j in 0..<rows {
                let y=top+(Double(j)*247)+shift
                let x=xs[j]
                let two=n>=5 && (j==0 || (j==1 && n>=6))
                let t=j==rows-1 ? parts[j...].joined():parts[j]
                let id=1+j+(j>0 && n>=5 ? 1:0)+(j>1 && n>=6 ? 1:0)
                if j==0 {
                    txt(t,x+158,y,312,166,font,col,0,true)
                    pic(id,rect(x+334,y-85,two ? 172:286,170))
                    if two {pic(id+1,rect(x+520,y-85,174,170))}
                } else if j==1 {
                    pic(id,rect(x-25,y-87,171,174))
                    txt(t,x+321,y,315,166,font,col,0,true)
                    if two {pic(id+1,rect(x+505,y-87,171,174))}
                } else {
                    pic(id,rect(x+3,y-86,298,172))
                    txt(t,x+508,y,384,166,font,col,0,true)
                }
            }
            if bw {
                mark("star",74,451,100,105,0x183AFF,0.37)
                mark("star",837,174,170,170,0x183AFF,-0.24)
                mark("star",739,935,74,74,0x183AFF,-0.2)
                if !year.isEmpty {txt("( \(year) )",450,1061,410,74,sans,ivory)}
            } else if top<400 {txt(year,629,937,409,135,italic,col,0,false,true)}
        case 11:
            bg=0xFFFEFC
            let places=[(190.0,234.0,257.0,340.0),(705,189,188,235),(180,874,201,245),(718,804,230,292),(484,1051,288,171)]
            for i in 0..<min(5,n) {
                let (x,y,w,h)=places[i]
                let a=shots[i].aspect, width=min(w,h*a*factor),height=width/a/factor
                pic(i,rect(x-width/2,y-height/2,width,height))
            }
            txt(year,314,508,186,52,thin,black)
            txt(title,498,593,465,124,script,black,-0.064,true)
            mark("plus",558,301,24,24,ink);mark("plus",257,664,22,22,ink)
        case 12:
            bg=0xFCFBF7
            pic(0,rect(0,0,580,1200))
            let c=min(5,n-1),h=1120.0/Double(c)
            for i in 0..<c {pic(i+1,rect(654,40+Double(i)*h,222,h-12))}
            txt(title.uppercased(),616,600,1050,45,narrow,ink,-.pi/2,true)
        case 13:
            let c=min(3,n)
            let heights=c==3 ? [470.0,277,453]:[755.0,445]
            var y=0.0
            for i in 0..<c {pic(i,rect(0,y,900,heights[i]+0.3));y+=heights[i]}
            pic(3,rect(f.focus.x>0.52 ? 67:597,367,234,443),.box,0,5)
            txt(title,449,1094,713,108,serif,localInk(c-1,0.5,0.8),0,true,true)
        case 14:
            let fold=f.aspect>1 ? 451.0:535
            bg=paper
            pic(0,rect(0,0,fold,1200))
            fill(rect(fold,0,4,1200),ink,0.16)
            fill(rect(fold+6,0,1,1200),ivory)
            let w=900-fold
            pic(1,rect(fold+w*0.29,62,w*0.61,232),.box,0.035,7,0xFFFFFC)
            pic(2,rect(fold+36,765,w*0.65,236))
            pic(3,rect(700,937,147,161),.box,-0.06,6)
            for y in [521.0,579,637] {fill(rect(fold+43,y,w-86,1),ink,0.37)}
            txt(title,fold+w/2,454,w-45,85,hand,ink,-0.067,true)
            txt(year,fold+w/2,561,w-120,23,mono,ink)
        case 15:
            bg=0x181715
            pic(0,n==1 ? rect(51,53,798,1094):rect(49,54,802,n<5 ? 796:633))
            let rows=n<5 ? 1:2
            for j in 0..<rows {
                let c=(n-1)/rows+(j<(n-1)%rows ? 1:0)
                let y=rows==1 ? 895.0:733+Double(j)*213
                for i in 0..<c {
                    let w=820.0/Double(c)
                    pic(1+i+j*(n/2),rect(43+Double(i)*w,y,w-9,172))
                }
            }
            for x in [12.0,871] {for j in 0..<33 {fill(rect(x,45+Double(j)*34,17,11),0xE9DCC8,0.93)}}
            if n>1 {mark("stroke",193,rows==1 ? 985:824,294,202,0xFF553B,-0.096)}
            txt(title,621,rows==1 ? 827:678,439,103,hand,0xFFE5B4,-0.12,true)
        case 16:
            bg=look.palette==0 ? mix(f.tone,ivory,0.78):pop
            if n>1 {pic(0,rect(0,0,900,777))}
            
            pic(2,rect(61,107,255,301),.box,-0.075,6)
            pic(3,rect(601,215,235,184),.ellipse,0,7)
            pic(4,rect(604,966,192,179),.box,0.05,5)
            pic(n==1 ? 0:1,rect(151,201,619,767),.cut,0,11)
            txt(title,318,1069,526,102,heavy,ink,0,true)
        default:
            pic(0,all)
            let x=f.focus.x>0.48 ? 57.0:516
            fill(rect(x,0,325,1200),paper,0.74)
            let c=min(n-1,3),h=802.0/Double(c)
            for j in 0..<c {pic(1+j,rect(x+36,242+h*Double(j),253,h-23))}
            txt(title,x+163,164,400,104,serif,ink,0,true)
            txt(year,x+162,1111,195,38,thin,ink)
        }
    }
    mutating func calendarPage() {
        let dot=l.style==3, box=l.style==4
        pic(0,rect(0,0,900,1200))
        let col=look.palette>0 ? pop:localInk(0,0.5,0.35)
        guard canCalendar,let y=Int(year),let m=Int(key.suffix(2)) else {
            warning="日期不完整，已改用无日期排版"
            for i in 1..<n {
                pic(i,rect(85+Double((i-1)%4)*190,405+Double((i-1)/4)*205,165,165),dot ? .ellipse:.box)
            }
            txt(title,450,303,610,91,thin,col,0,true)
            return
        }
        let cal=Calendar(identifier:.gregorian),start=cal.date(from:DateComponents(year:y,month:m,day:1))!
        let first=cal.component(.weekday,from:start)-1,days=cal.range(of:.day,in:.month,for:start)!.count
        let rows=(first+days+6)/7
        let step=box ? 85.0:108.0
        let h=dot ? min(107,691/Double(rows)):box ? 85:116
        let origin=450-step*3.5
        let preferred=dot ? (shots[0].focus.y<0.32 ? 451.0:266):box ? 389:331
        let off=clamp(preferred+(look.calendarOffset ?? 0),210,1168-h*Double(rows))
        txt(title,450,off-(box ? 104:142),700,box ? 54:96,dot ? "ArialRoundedMTBold":thin,col,0,true)
        let week=["SUN","MON","TUE","WED","THU","FRI","SAT"]
        for j in 0..<7 {txt(week[j],origin+step*(Double(j)+0.5),off-34,step*0.78,box ? 15:19,"HelveticaNeue-Medium",col)}
        if !dot && !box {
            for j in 0...7 {fill(rect(origin+Double(j)*step,off,1.35,h*Double(rows)),col,0.8)}
            for j in 0...rows {fill(rect(origin,off+Double(j)*h,step*7,1.35),col,0.8)}
            mark("spark",origin+step*5,off+h*2,27,32,col)
        }
        for d in 1...days {
            let q=d+first-1,x=origin+Double(q%7)*step,y=off+h*Double(q/7)
            let ids=shots.indices.filter{$0>0 && shots[$0].day==d}
            if ids.isEmpty && box && (d%4 != 2) {fill(rect(x+4,y+4,step-8,h-8),col,0.84,1.9)}
            let cols=max(1,Int(ceil(sqrt(Double(ids.count)))))
            let size=min(step,h)/Double(cols)
            for (k,i) in ids.enumerated() {
                let gap=dot ? 7.0:box ? 3:2
                let side=max(10,size-gap*2)
                let top=dot || box ? 0.0:7
                pic(i,rect(x+Double(k%cols)*size+gap,y+Double(k/cols)*size+gap+top,side,side),dot ? .ellipse:.box,0,dot ? 2:0,col)
            }
            if !box && !dot {txt(String(d),x+14,y+14,24,14,mono,ids.isEmpty ? col:ivory)}
            if d==shots[0].day {mark("stroke",x+step/2,y+h/2,step-5,h-6,col,-0.1)}
        }
        if shots.contains(where:{$0.day==0}) {warning="仅有月份的照片不填入日期格"}
    }
}

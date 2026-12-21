import AppKit
func sheet(_ tiles:[(CGImage,String,String)],_ cols:Int,_ w:Int,_ title:String,_ subtitle:String,_ url:URL)throws {
    let margin=Int(Double(w)*0.25),gap=w/10, tag=w/4, header=Int(Double(w)*0.60)
    let rows=(tiles.count+cols-1)/cols
    let width=2*margin+cols*w+(cols-1)*gap,height=header+rows*(w*4/3+tag)+margin
    let c=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:0,space:srgb,bitmapInfo:5)!
    c.translateBy(x:0,y:Double(height));c.scaleBy(x:1,y:-1)
    c.setFillColor(rgb(0xF3F1EA).cgColor);c.fill(rect(0,0,Double(width),Double(height)))
    let ww=Double(width),hh=Double(header),m=Double(margin),sz=Double(w)
    drawText(c,title,serif,black,rect(m,hh*0.24,ww*0.385,hh*0.44))
    drawText(c,subtitle,"PingFangSC-Regular",0x514F48,rect(ww*0.50,hh*0.425,ww*0.46,hh*0.127))
    for (i,t) in tiles.enumerated() {
        let x=Double(margin+(i%cols)*(w+gap)),y=Double(header+(i/cols)*(w*4/3+tag))
        let r=rect(x,y,sz,sz*4/3)
        paintImage(c,t.0,r)
        drawText(c,t.1,mono,0x9A3323,rect(x,r.maxY+sz*0.05,sz*0.172,sz*0.06))
        drawText(c,t.2,"PingFangSC-Medium",black,rect(x+sz*0.185,r.maxY+sz*0.04,sz*0.6,sz*0.075))
    }
    try encoded(c.makeImage()!,quality:0.94).write(to:url,options:.atomic)
}
@main struct Showcase {
    static func main()throws {
        let book=try fixtureBook()
        defer {try? FileManager.default.removeItem(at:base)}
        for name in ["Monthly","Variations"] {
            try FileManager.default.createDirectory(at:out.appendingPathComponent("Examples/"+name),withIntermediateDirectories:true)
        }
        let k="2026.09"
        var tiles=[(CGImage,String,String)]()
        for i in 0..<30 {
            let l=Layout(style:i)
            let p=Plan(book,l,i<18 ? k:"2026")
            let img=try render(p,540)
            tiles.append((img,l.code,l.title))
            print(l.code,p.used.count);fflush(stdout)
            try encoded(img).write(to:base.appendingPathComponent("boards/"+l.code+".jpg"))
        }
        try sheet(tiles,5,510,"The Yearbook Edit","18 款月图     /     12 款年图                        AIALA   STUDIO    05       ·       合成样片",out.appendingPathComponent("Aiala-30.jpg"))
        if CommandLine.arguments.contains("--quick"){return}
        var examples=[(CGImage,String,String)]()
        for (i,l) in Layout(style:0).variants(k,localOnly:false).enumerated() {
            let p=Plan(book,l,k)
            try export(p,to:out.appendingPathComponent("Examples/Variations/0\(i).jpg"))
            examples.append((try render(p,600),"0\(i)",["原稿","松开构图","更换字形","配色与装饰"][i]))
        }
        try sheet(examples,4,540,"September","原稿与三版微调       /       同一组选片       ·       合成样片",out.appendingPathComponent("Aiala-Variations.jpg"))
        var months=[(CGImage,String,String)]()
        for k in book.keys {
            let p=Plan(book,Layout(style:0),k)
            try export(p,to:out.appendingPathComponent("Examples/Monthly/"+k+".jpg"))
            months.append((try render(p,405),String(k.suffix(2)),p.title))
        }
        try sheet(months,4,390,"Twelve months","逐月单图      /      合成样片与模拟日期",out.appendingPathComponent("Examples/Monthly-Preview.jpg"))
        for i in [18,22,23] {
            let l=Layout(style:i)
            try export(Plan(book,l,"2026"),to:out.appendingPathComponent("Examples/2026-"+l.code+".jpg"))
        }
        try export(Plan(book,Layout(style:11),k),to:out.appendingPathComponent("Examples/2026.09.png"),png:true)
    }
}

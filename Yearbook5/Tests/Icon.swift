import AppKit
import CoreText
@main struct Icon {
    static func main()throws {
        let dir=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString+".iconset")
        defer {try? FileManager.default.removeItem(at:dir)}
        try FileManager.default.createDirectory(at:dir,withIntermediateDirectories:true)
        for side in [16,32,128,256,512] {
            for mult in 1...2 {
                let n=side*mult
                let c=CGContext(data:nil,width:n,height:n,bitsPerComponent:8,bytesPerRow:0,space:srgb,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
                c.translateBy(x:0,y:Double(n));let z=Double(n)/1024
                c.scaleBy(x:z,y:-z)
                let p=CGPath(roundedRect:rect(76,76,872,872),cornerWidth:198,cornerHeight:198,transform:nil)
                paperShadow(c,p,0x263725,z*3)
                c.addPath(p);c.clip()
                c.setFillColor(rgb(0x233526).cgColor);c.fill(rect(76,76,872,872))
                c.setStrokeColor(rgb(0xD6E7B6,0.55).cgColor);c.setLineWidth(5)
                c.addPath(CGPath(roundedRect:rect(99,99,826,826),cornerWidth:175,cornerHeight:175,transform:nil));c.strokePath()
                drawText(c,"A","Baskerville-Italic",0xFFF5D6,rect(123,177,653,658))
                c.setFillColor(rgb(0xF9AF85).cgColor)
                ornament(c,Element(id:"s",kind:.decor,r:.zero,caption:"spark"),rect(700,183,152,198))
                let file="icon_\(side)x\(side)"+(mult==2 ? "@2x":"")+".png"
                try encoded(c.makeImage()!,png:true).write(to:dir.appendingPathComponent(file))
            }
        }
        // Standard macOS PNG chunks. No dependency on iconutil or a GUI session.
        func word(_ x:Int)->Data {var v=UInt32(x).bigEndian;return withUnsafeBytes(of:&v){Data($0)}}
        var body=Data()
        for (name,n,retina) in [("icp4",16,false),("icp5",32,false),("ic07",128,false),("ic08",256,false),("ic09",512,false),
                              ("ic11",16,true),("ic12",32,true),("ic13",128,true),("ic14",256,true),("ic10",512,true)] {
            let png=try Data(contentsOf:dir.appendingPathComponent("icon_\(n)x\(n)"+(retina ? "@2x":"")+".png"))
            body+=Data(name.utf8)+word(png.count+8)+png
        }
        let data=Data("icns".utf8)+word(body.count+8)+body
        try data.write(to:URL(fileURLWithPath:CommandLine.arguments.dropFirst().first ?? "Studio.icns"),options:.atomic)
    }
}

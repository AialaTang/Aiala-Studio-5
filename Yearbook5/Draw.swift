import AppKit
import CoreText
import Vision
import CoreImage

func drawText(_ c:CGContext,_ text:String,_ face:String,_ color:Int,_ box:R,_ shadow:Bool=false) {
    guard !text.isEmpty else{return}
    let f=NSFont(name:face,size:128) ?? NSFont.systemFont(ofSize:128)
    let ct=CTLineCreateWithAttributedString(NSAttributedString(string:text,attributes:[.font:f,.foregroundColor:rgb(color),.kern:face==heavy ? -5:0]))
    let b=CTLineGetBoundsWithOptions(ct,.useGlyphPathBounds)
    guard b.width>0 && b.height>0 else{return}
    let v=min(box.width/b.width,box.height/b.height)
    let sy=[heavy,italic,narrow].contains(face) ? min(box.height/b.height,v*1.25):v
    c.saveGState()
    if shadow {let scale=abs(c.ctm.a);c.setShadow(offset:CGSize(width:0,height:-1*scale),blur:4*scale,color:rgb(0,0.36).cgColor)}
    c.translateBy(x:box.midX,y:box.midY)
    c.scaleBy(x:v,y:-sy)
    c.textMatrix = .identity;c.textPosition=CGPoint(x:-b.midX,y:-b.midY)
    CTLineDraw(ct,c);c.restoreGState()
}
func path(_ shape:Shape,_ r:R)->CGPath {
    let p=CGMutablePath(),w=r.width,h=r.height,x=r.minX,y=r.minY
    func pt(_ a:Double,_ b:Double)->CGPoint {CGPoint(x:x+w*a,y:y+h*b)}
    switch shape {
    case .ellipse:p.addEllipse(in:r)
    case .round:p.addRoundedRect(in:r,cornerWidth:11,cornerHeight:11)
    case .heart:
        p.move(to:pt(0.5,0.99))
        p.addCurve(to:pt(0.013,0.292),control1:pt(0.38,0.85),control2:pt(-0.03,0.60))
        p.addCurve(to:pt(0.5,0.163),control1:pt(0.024,-0.015),control2:pt(0.325,-0.088))
        p.addCurve(to:pt(0.987,0.292),control1:pt(0.675,-0.088),control2:pt(0.976,-0.015))
        p.addCurve(to:pt(0.5,0.99),control1:pt(1.03,0.60),control2:pt(0.62,0.85));p.closeSubpath()
    case .tear:
        p.move(to:pt(0,0))
        for i in 0..<220 {
            let t=Double(i%55)/55, v=sin(Double(i)*13.13)*0.008+sin(Double(i)*2.29)*0.005
            p.addLine(to:[pt(t,v),pt(1-v,t),pt(1-t,1-v),pt(v,1-t)][i/55])
        };p.closeSubpath()
    case .letter(let digit):
        let font=CTFontCreateWithName(heavy as CFString,170,nil)
        var g:CGGlyph=0,letter=Array(digit.utf16)[0]
        if CTFontGetGlyphsForCharacters(font,&letter,&g,1),let glyph=CTFontCreatePathForGlyph(font,g,nil) {
            let b=glyph.boundingBoxOfPath
            let t=CGAffineTransform(translationX:x,y:r.maxY).scaledBy(x:w/b.width,y:-h/b.height).translatedBy(x:-b.minX,y:-b.minY)
            p.addPath(glyph,transform:t)
        }
    default:p.addRect(r)
    }
    return p
}
func ornament(_ c:CGContext,_ e:Element,_ r:R) {
    let w=r.width,h=r.height
    c.saveGState();c.translateBy(x:r.minX,y:r.minY)
    c.setLineCap(.round);c.setLineJoin(.round);c.setLineWidth(3)
    switch e.caption {
    case "paw":
        c.fillEllipse(in:rect(w*0.18,h*0.44,w*0.66,h*0.5))
        for i in 0..<4 {c.fillEllipse(in:rect(w*Double(i)*0.259,h*(i==1 || i==2 ? 0:0.13),w*0.21,h*0.30))}
    case "clip":
        c.setLineWidth(8)
        c.addPath(CGPath(roundedRect:rect(w*0.23,0,w*0.6,h),cornerWidth:18,cornerHeight:18,transform:nil));c.strokePath()
        c.move(to:CGPoint(x:w*0.53,y:h*0.21));c.addLine(to:CGPoint(x:w*0.53,y:h*0.77));c.strokePath()
    case "stroke":
        c.setLineWidth(4);c.strokeEllipse(in:rect(0,0,w,h));c.setLineWidth(1.5)
        c.strokeEllipse(in:rect(6,-2,w-8,h+7))
    case "dash":
        c.setLineDash(phase:0,lengths:[4,11]);c.addPath(path(.heart,rect(0,0,w,h)));c.strokePath()
    case "wave":
        c.move(to:CGPoint(x:0,y:h/2));c.addCurve(to:CGPoint(x:w,y:h/2),control1:CGPoint(x:w/3,y:-h),control2:CGPoint(x:w*2/3,y:h*2));c.strokePath()
    case "tape":
        c.setAlpha(0.83);c.addPath(path(.tear,rect(0,0,w,h)));c.fillPath()
        c.setStrokeColor(rgb(0xFFFFFF,0.48).cgColor);c.setLineWidth(2)
        for i in 1..<9 {c.move(to:CGPoint(x:w*Double(i)/9,y:0));c.addLine(to:CGPoint(x:w*Double(i)/9,y:h));c.strokePath()}
    case "plus":
        c.fill(rect(w/2-1,0,2,h));c.fill(rect(0,h/2-1,w,2))
    default:
        let count=e.caption=="star" ? 10:8
        for i in 0..<count {
            let a=Double(i)*2*Double.pi/Double(count),radius=i%2==0 ? 0.5:(count==10 ? 0.214:0.092)
            let pos=CGPoint(x:w*(0.5+sin(a)*radius),y:h*(0.5-cos(a)*radius))
            if i==0 {c.move(to:pos)} else {c.addLine(to:pos)}
        };c.closePath();c.fillPath()
    }
    c.restoreGState()
}
final class Masks {
    static let shared=Masks()
    let cache=NSCache<NSString,CGImage>()
    let failed=NSCache<NSString,NSNumber>()
    let ci=CIContext(options:[.cacheIntermediates:false])
    func get(_ img:CGImage,_ s:Shot,_ crop:Bool)->CGImage? {
        let id=(s.id+"-\(crop)-\(img.width)") as NSString
        if let g=cache.object(forKey:id){return g}
        if failed.object(forKey:id) != nil {return nil}
        let req=VNGenerateForegroundInstanceMaskRequest()
        let h=VNImageRequestHandler(cgImage:img)
        do {
            try h.perform([req])
            guard let mask=req.results?.first,!mask.allInstances.isEmpty else{return nil}
            let buffer=try mask.generateMaskedImage(ofInstances:mask.allInstances,from:h,croppedToInstancesExtent:crop)
            let i=CIImage(cvPixelBuffer:buffer)
            guard min(i.extent.width,i.extent.height)>45,let out=ci.createCGImage(i,from:i.extent) else{return nil}
            cache.totalCostLimit=90_000_000;cache.setObject(out,forKey:id,cost:out.bytesPerRow*out.height)
            return out
        } catch {failed.setObject(1,forKey:id);return nil}
    }
}
func photograph(_ s:Shot,_ large:Bool,_ pixels:Int)throws->CGImage {
    if !large {return s.image}
    guard let src=CGImageSourceCreateWithURL(s.source as CFURL,nil),let img=decode(src,pixels) else {throw PhotoIssue.missing(s.month)}
    return img
}
func paintImage(_ c:CGContext,_ img:CGImage,_ r:R) {
    c.saveGState();c.translateBy(x:0,y:r.minY+r.maxY);c.scaleBy(x:1,y:-1)
    c.draw(img,in:r);c.restoreGState()
}
func paperShadow(_ c:CGContext,_ p:CGPath,_ color:Int,_ scale:Double) {
    c.saveGState()
    c.setShadow(offset:CGSize(width:1.6*scale,height:-4*scale),blur:9*scale,color:rgb(0,0.33).cgColor)
    c.addPath(p);c.setFillColor(rgb(color).cgColor);c.fillPath()
    c.restoreGState()
}
func render(_ plan:Plan,_ width:Int,large:Bool=false)throws->CGImage {
    guard !plan.used.isEmpty else {throw PhotoIssue.invalid}
    let height=Int((Double(width)/plan.l.aspect).rounded()),scale=Double(width)/900
    guard let c=CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:0,space:srgb,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue) else{throw CocoaError(.fileWriteUnknown)}
    c.translateBy(x:0,y:Double(height));c.scaleBy(x:scale,y:-scale);c.interpolationQuality = .high
    c.setFillColor(rgb(plan.bg).cgColor);c.fill(rect(0,0,900,plan.h))
    for e in plan.layers {
        try autoreleasepool {
            let r=e.r
            c.saveGState();defer{c.restoreGState()}
            c.translateBy(x:r.midX,y:r.midY);c.rotate(by:e.angle);c.translateBy(x:-r.midX,y:-r.midY)
            c.setFillColor(rgb(e.ink,e.opacity).cgColor);c.setStrokeColor(rgb(e.ink,e.opacity).cgColor)
            switch e.kind {
            case .text:drawText(c,e.caption,e.font,e.ink,r,plan.l.style != 11 && e.ink != black && r.height>20 && ![12,14,18+2,23,24,28].contains(plan.l.style))
            case .decor:ornament(c,e,r)
            case .paint:
                if e.caption=="foreground" {
                    if let slot=plan.layers.first(where:{$0.shot?.id==e.page}),let s=slot.shot, !plan.look.hideText && !plan.look.hideMonth {
                        let dst=crop(s,slot.r,slot)
                        let base=try photograph(s,large,Int(max(dst.width,dst.height)*scale+2))
                        if let mask=Masks.shared.get(base,s,false) {
                            c.clip(to:slot.r)
                            let band=slot.r.insetBy(dx:0,dy:r.height*0.29)
                            c.clip(to:band)
                            paintImage(c,mask,dst)
                        }
                    }
                    return
                }
                let p=path(e.shape,r)
                if plan.l.style==23 && e.shape == .ellipse && r.width>600 && e.stroke==0 {paperShadow(c,p,e.ink,scale)}
                c.addPath(p)
                if e.stroke>0 {c.setLineWidth(e.stroke);c.strokePath()} else {c.fillPath()}
            case .photo:
                guard let s=e.shot else{return}
                if let m=e.page {
                    var sub=plan.book.journal(plan.l,m)
                    sub.tileAspect=r.width/r.height
                    let small=Plan(plan.book,sub,m)
                    let img=try render(small,max(190,Int(ceil(r.width*scale))),large:large)
                    paintImage(c,img,r);return
                }
                var box=crop(s,r,e)
                let maxSide=Int(ceil(max(box.width,box.height)*scale))
                let img=try photograph(s,large,min(10500,max(200,maxSide)))
                var shape=e.shape
                if shape == .cut {
                    if let cut=Masks.shared.get(img,s,true) {
                        let t=min(r.width/Double(cut.width),r.height/Double(cut.height))*e.change.zoom
                        let w=Double(cut.width)*t,h=Double(cut.height)*t
                        box=rect(r.midX-w/2+e.change.panX*r.width,r.midY-h/2+e.change.panY*r.height,w,h)
                        c.saveGState();c.translateBy(x:0,y:box.minY+box.maxY);c.scaleBy(x:1,y:-1)
                        for i in 0..<24 {
                            let a=Double(i)*Double.pi/12
                            c.saveGState();c.clip(to:box.offsetBy(dx:cos(a)*e.border,dy:sin(a)*e.border),mask:cut)
                            c.fill(box.insetBy(dx:-14,dy:-14));c.restoreGState()
                        }
                        c.restoreGState();paintImage(c,cut,box);return
                    } else {shape = .ellipse}
                }
                if e.border>0 {paperShadow(c,path(shape,r.insetBy(dx:-e.border,dy:-e.border)),e.ink,scale)}
                c.addPath(path(shape,r));c.clip()
                paintImage(c,img,box)
                if shape == .mono {
                    c.setBlendMode(.saturation);c.setFillColor(rgb(0x777777).cgColor);c.fill(r)
                    c.setBlendMode(.normal)
                    c.setFillColor(rgb(0x100E0E,0.21).cgColor);c.fill(r)
                }
                if shape == .veil {
                    let tint=plan.look.palette==0 ? 0x322A24:mix(plan.pop,0x181326,0.67)
                    c.setFillColor(rgb(tint,plan.look.palette==0 ? 0.25:0.44).cgColor);c.fill(r)
                }
                if plan.l.style==2 && s.brightness>0.42 {c.setFillColor(rgb(0x101519,0.26).cgColor);c.fill(r)}
            }
        }
    }
    guard let out=c.makeImage() else {throw CocoaError(.fileWriteUnknown)}
    return out
}
func export(_ plan:Plan,to url:URL,png:Bool=false)throws {
    let full=try render(plan,2400,large:true)
    try encoded(full,png:png).write(to:url,options:.atomic)
}

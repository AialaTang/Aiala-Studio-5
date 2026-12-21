import AppKit
import Vision
import ImageIO
import CryptoKit
import UniformTypeIdentifiers

typealias R = CGRect
let srgb = CGColorSpace(name:CGColorSpace.sRGB)!
let undated = "日期未知"
enum Kind:String,CaseIterable,Codable {case people="人物", pet="宠物", view="风景", item="物品与日常"}
func decode(_ src:CGImageSource?,_ side:Int)->CGImage? {
    guard let src else {return nil}
    return CGImageSourceCreateThumbnailAtIndex(src,0,[
      kCGImageSourceCreateThumbnailFromImageAlways:true,kCGImageSourceCreateThumbnailWithTransform:true,
      kCGImageSourceShouldCacheImmediately:true,kCGImageSourceThumbnailMaxPixelSize:side] as CFDictionary)
}
func encoded(_ img:CGImage,png:Bool=false,quality:Double=0.96)throws->Data {
    let data = NSMutableData()
    let type = png ? UTType.png.identifier : UTType.jpeg.identifier
    guard let d = CGImageDestinationCreateWithData(data,type as CFString,1,nil) else {throw CocoaError(.fileWriteUnknown)}
    CGImageDestinationAddImage(d,img,[kCGImageDestinationLossyCompressionQuality:quality] as CFDictionary)
    guard CGImageDestinationFinalize(d) else {throw CocoaError(.fileWriteUnknown)}
    return data as Data
}
struct Shot:Identifiable,Codable {
    let id:String
    var month:String
    var day:Int
    let time:Double?
    var kind:Kind
    let jpg:Data
    var source:URL
    var keep = false
    var aspect:Double
    var tags:[String]
    var focus:CGPoint
    var faces:[R]
    var patch:[Int]
    var signature:UInt64
    var tone:Int
    var accent:Int
    var brightness:Double
    var detail:Double
    var vision:Bool
    var label:String { (day == 0 ? "" : "\(day) 日 · ") + kind.rawValue }
    var image:CGImage { thumbCache.get(self) }
    var index:Int {Int(month.suffix(2)) ?? 0}
    var tea:Bool {tags.contains{t in ["coffee","drink","cup","cafe","cappuccino","tea","mug","espresso","latte"].contains(where:t.contains)}}
    func light(_ x:Double,_ y:Double)->Double {Double(patch[min(7,max(0,Int(y*8)))*8+min(7,max(0,Int(x*8)))])/255}
}
final class ThumbCache {
    let memory = NSCache<NSString,CGImage>()
    init(){memory.totalCostLimit = 145_000_000}
    func get(_ s:Shot)->CGImage {
        if let v = memory.object(forKey:s.id as NSString){return v}
        guard let v = decode(CGImageSourceCreateWithData(s.jpg as CFData,nil),820) else {
            return CGContext(data:nil,width:4,height:4,bitsPerComponent:8,bytesPerRow:0,space:srgb,bitmapInfo:5)!.makeImage()!
        }
        memory.setObject(v,forKey:s.id as NSString,cost:v.bytesPerRow*v.height)
        return v
    }
}
let thumbCache = ThumbCache()
func shortlist(_ input:[Shot],existing:[Shot]=[])->[Shot] {
    var seen = Set(existing.map{$0.id})
    var pool = input.filter{seen.insert($0.id).inserted}
    var result:[Shot] = []
    var kinds:[Kind:Int] = [:], periods:[Int:Int] = [:], days:[Int:Int] = [:]
    func count(_ s:Shot) {
        kinds[s.kind,default:0]+=1
        periods[min(2,(s.day-1)/10),default:0]+=1
        days[s.day,default:0]+=1
    }
    for s in existing where s.keep {count(s)}
    let free=max(0,9-existing.filter{$0.keep}.count)
    func score(_ s:Shot) -> Int {
        let k = kinds[s.kind,default:0], p = periods[min(2,(s.day-1)/10),default:0]
        let distance = days.keys.map{abs($0-s.day)}.min() ?? 0
        return (k == 0 ? 5000 : 0) + (p == 0 ? 2400 : 0) - 205*k - 70*p - 140*days[s.day,default:0] + distance*4 + Int(s.detail*85)
    }
    while !pool.isEmpty && result.count+existing.count<20 {
        let i = pool.indices.max{score(pool[$0]) < score(pool[$1])}!
        var s = pool.remove(at:i)
        if (existing+result).contains(where:{ a in
            let diff = (s.signature ^ a.signature).nonzeroBitCount
            let close = abs((s.time ?? -1000)-(a.time ?? -10000))<25 && a.kind==s.kind
            let delta = zip(s.patch,a.patch).reduce(0){$0+abs($1.0-$1.1)}/64
            return (diff<5 && delta<13) || (close && (diff<15 || delta<27))
        }) {continue}
        s.keep = result.count<free
        result.append(s)
        count(s)
    }
    return result.sorted{($0.time ?? 0)<($1.time ?? 0)}
}
func swatches(_ img:CGImage)->([Int],UInt64,Int,Int,Double,Double) {
    var p = [UInt8](repeating:0,count:16*16*4)
    p.withUnsafeMutableBytes { b in
        let c = CGContext(data:b.baseAddress,width:16,height:16,bitsPerComponent:8,bytesPerRow:64,space:srgb,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.interpolationQuality = .high;c.draw(img,in:R(x:0,y:0,width:16,height:16))
    }
    var lum = [Int](repeating:0,count:64), hash:UInt64 = 0
    var totals = [0,0,0], accent = 0, best = -100.0
    for i in 0..<256 {
        let rgb = (0...2).map{Int(p[4*i+$0])}
        for j in 0...2 {totals[j]+=rgb[j]}
        let l = (rgb[0]*21+rgb[1]*72+rgb[2]*7)/100
        let sat = Double(rgb.max()!-rgb.min()!) - abs(141-Double(l))*0.42
        if sat>best {best=sat;accent=rgb[0]*65536+rgb[1]*256+rgb[2]}
        lum[i/32*8+(i%16)/2]+=l
    }
    lum = lum.map{$0/4}
    var detail = 0
    for i in 0..<64 {
        let delta = lum[i]-lum[i%8==7 ? i-1 : i+1]
        if delta>0 {hash |= 1<<i}
        detail+=abs(delta)
    }
    let tone = totals[0]/256*65536+totals[1]/256*256+totals[2]/256
    return (lum,hash,tone,accent,Double(lum.reduce(0,+))/16320,Double(detail)/4096)
}
enum PhotoIssue:LocalizedError {
    case invalid, excluded, missing(String)
    var errorDescription:String? {switch self {
    case .invalid:return "无法解码原片，请重新下载或换图。"
    case .excluded:return "已排除截图或无内容的照片。"
    case .missing(let m):return "\(m) 有原片无法读取。请返回选片，替换该照片后导出。"
    }}
}
func process(_ data:Data,date:Date?,folder:URL)throws->Shot {
    guard let src = CGImageSourceCreateWithData(data as CFData,nil) else {throw PhotoIssue.invalid}
    let meta = CGImageSourceCopyPropertiesAtIndex(src,0,nil) as NSDictionary?
    let exif = meta?[kCGImagePropertyExifDictionary] as? NSDictionary
    let tiff = meta?[kCGImagePropertyTIFFDictionary] as? NSDictionary
    let info = String(describing:meta).lowercased()
    if ["screenshot","screen capture","屏幕截图","截屏"].contains(where:info.contains) {throw PhotoIssue.excluded}
    let raw = exif?[kCGImagePropertyExifDateTimeOriginal] as? String
    let f = DateFormatter(); f.locale = Locale(identifier:"en_US_POSIX");f.dateFormat = "yyyy:MM:dd HH:mm:ss"
    let when = raw.flatMap{f.date(from:$0)} ?? date
    let cal = Calendar(identifier:.gregorian)
    let month = when.map{String(format:"%04d.%02d",cal.component(.year,from:$0),cal.component(.month,from:$0))} ?? undated
    guard let img = decode(src,820) else {throw PhotoIssue.invalid}
    let (patch,hash,tone,accent,bright,detail) = swatches(img)
    guard patch.max()!>3 else {throw PhotoIssue.excluded}
    let face = VNDetectFaceRectanglesRequest(), animal = VNRecognizeAnimalsRequest()
    let tags = VNClassifyImageRequest(), focus = VNGenerateAttentionBasedSaliencyImageRequest()
    let handler = VNImageRequestHandler(cgImage:img)
    do {try handler.perform([face,animal,tags,focus])} catch {
        for r:VNRequest in [face,animal,tags,focus] {try? handler.perform([r])}
    }
    let labels = (tags.results ?? []).prefix(25).filter{$0.confidence > 0.12}.map{$0.identifier.lowercased()}
    func has(_ words:String) -> Bool {words.split(separator:" ").contains{labels.contains(String($0))}}
    if has("screenshot screen_capture") {throw PhotoIssue.excluded}
    let aspect = Double(img.width)/Double(img.height)
    let ratio = max(aspect,1/aspect)
    if raw == nil && tiff?[kCGImagePropertyTIFFModel] == nil && (ratio>1.95 || CGImageSourceGetType(src) as String? == "public.png" || has("text website document")) {
        let ocr = VNRecognizeTextRequest();ocr.recognitionLevel = .fast;ocr.usesLanguageCorrection = false
        try? handler.perform([ocr])
        let lines = ocr.results ?? []
        let ui = lines.compactMap{$0.topCandidates(1).first?.string.lowercased()}.joined(separator:" ")
        if (lines.count>6 && ["follow","share","like","subscribe","comment","关注","收藏","评论","reels","instagram"].contains(where:ui.contains)) || (ratio>1.95 && lines.count>10) || (ratio>2.14 && ratio<2.19 && CGImageSourceGetType(src) as String? == "public.png") {throw PhotoIssue.excluded}
    }
    func top(_ b:R)->R {R(x:b.minX,y:1-b.maxY,width:b.width,height:b.height)}
    let people = (face.results ?? []).filter{$0.boundingBox.width>0.035}.map{top($0.boundingBox)}
    let pets = (animal.results ?? []).filter{$0.confidence>0.42}.map{top($0.boundingBox)}
    var kind:Kind = .item
    if !pets.isEmpty || has("dog cat pet puppy kitten hamster rabbit") {kind = .pet}
    else if !people.isEmpty || has("portrait person selfie people human clothing fashion") {kind = .people}
    else if has("landscape mountain sky ocean lake forest sunset river beach sea nature scenery waterfall cityscape skyline valley horizon coast mountains snow desert scenery_outdoors architecture") {kind = .view}
    let sensitive = people + pets.map{R(x:$0.midX-$0.width*0.22,y:$0.minY+$0.height*0.12,width:$0.width*0.44,height:$0.height*0.44)}
    let area = sensitive.reduce(R.null){$0.union($1)}
    let region = focus.results?.first?.salientObjects?.first?.boundingBox
    var point = area.isNull ? CGPoint(x:region?.midX ?? 0.5,y:1-(region?.midY ?? 0.5)) : CGPoint(x:area.midX,y:area.midY)
    if area.isNull && region==nil {
        var x=0.0,y=0.0,total=0.0
        for i in 0..<64 {
            let d=1+Double(abs(patch[i]-patch[i%8==0 ? i+1:i-1])+abs(patch[i]-patch[i<8 ? i+8:i-8]))
            x+=d*(Double(i%8)+0.5);y+=d*(Double(i/8)+0.5);total+=d
        }
        point=CGPoint(x:x/total/8,y:y/total/8)
    }
    let jpg = try encoded(img,quality:0.89)
    let id = SHA256.hash(data:data).map{String(format:"%02x",$0)}.joined()
    let url = folder.appendingPathComponent(id)
    if !FileManager.default.fileExists(atPath:url.path){try data.write(to:url,options:.atomic)}
    return Shot(id:id,month:month,day:when.map{cal.component(.day,from:$0)} ?? 0,time:when?.timeIntervalSince1970,kind:kind,jpg:jpg,source:url,aspect:aspect,tags:labels,focus:point,faces:sensitive,patch:patch,signature:hash,tone:tone,accent:accent,brightness:bright,detail:detail,vision:tags.results != nil)
}

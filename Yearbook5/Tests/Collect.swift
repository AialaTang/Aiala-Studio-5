import AppKit
@main struct Collect {
static func main() throws {
let root=URL(fileURLWithPath:"/tmp/AialaCheck5/fixtures")
var samples = [Shot]()
for (i,path) in CommandLine.arguments.dropFirst().enumerated() {
let im=CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath:path) as CFURL,nil)!,0,nil)!
print(path,im.width,im.height)
for j in 0..<12 {
let w=Double(im.width)/4,h=Double(im.height)/3
let part=im.cropping(to:CGRect(x:Double(j%4)*w+4,y:Double(j/4)*h+4,width:w-8,height:h-8))!
let data=try encoded(part)
let s=try process(data,date:nil,folder:root)
print(i*12+j,s.kind,s.vision,s.faces.count,Int(s.brightness*100),Int(s.detail*100),s.tags.prefix(6));fflush(stdout)
samples.append(s)
}
}
try JSONEncoder().encode(samples).write(to:root.appendingPathComponent("index.json"))
}
}

import AppKit
let base=FileManager.default.temporaryDirectory.appendingPathComponent("Aiala-QA-"+UUID().uuidString)
let out=URL(fileURLWithPath:FileManager.default.currentDirectoryPath).appendingPathComponent("Aiala-v5")
func fixtureBook()throws->Book {
    let fm=FileManager.default
    try fm.createDirectory(at:base.appendingPathComponent("boards"),withIntermediateDirectories:true)
    let file=URL(fileURLWithPath:"Yearbook5/Sample.json")
    var samples=try JSONDecoder().decode([Shot].self,from:Data(contentsOf:file))
    for i in samples.indices {
        samples[i].source=base.appendingPathComponent(samples[i].id)
        try samples[i].jpg.write(to:samples[i].source)
    }
    return Book(groups:Dictionary(grouping:samples,by:{$0.month}))
}

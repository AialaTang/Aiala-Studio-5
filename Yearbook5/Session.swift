import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import CryptoKit

struct Project:Codable {
    var shots=[Shot]()
    var current=Layout(style:0)
    var favorites=[Layout]()
    var variations=[[Layout]]()
    var month="", year=""
    var working=[Int:Layout]()
    var book:Book {Book(groups:Dictionary(grouping:shots.filter{$0.keep},by:{$0.month}))}
    func page(_ l:Layout)->String {
        let b=book
        if !l.monthly {return b.years.contains(year) ? year:b.years.first ?? ""}
        if b.keys.contains(month) && (month.hasPrefix(year) || month==undated) {return month}
        return b.months(year).first ?? b.keys.first ?? ""
    }
    mutating func align(){
        let b=book
        year=page(Layout(style:18));month=page(Layout(style:0))
        if b.years.isEmpty && !current.monthly {current=working[0] ?? Layout(style:0)}
    }
    func write(to url:URL)throws {
        let fm=FileManager.default
        let tmp=url.deletingLastPathComponent().appendingPathComponent(".aiala-\(UUID().uuidString)")
        try fm.createDirectory(at:tmp,withIntermediateDirectories:false)
        do {
            var save=self
            for (i,s) in shots.enumerated(){
                guard fm.fileExists(atPath:s.source.path) else {throw PhotoIssue.missing(s.month)}
                let file=tmp.appendingPathComponent(s.id)
                if !fm.fileExists(atPath:file.path){try fm.copyItem(at:s.source,to:file)}
                save.shots[i].source=URL(fileURLWithPath:"/"+s.id)
            }
            try JSONEncoder().encode(save).write(to:tmp.appendingPathComponent("Project.json"),options:.atomic)
            try fm.moveItem(at:tmp,to:url)
        } catch {try? fm.removeItem(at:tmp);throw error}
    }
    static func read(_ url:URL)throws->Project {
        var p=try JSONDecoder().decode(Self.self,from:Data(contentsOf:url.appendingPathComponent("Project.json")))
        let all=[p.current]+p.favorites+p.variations.flatMap{$0}+Array(p.working.values)
        for l in all {
            for a in [l.look]+Array(l.local.values) {
                guard [a.textColor,a.palette,a.background].allSatisfy(colors.indices.contains),
                      fontIDs.indices.contains(a.font),a.elements.values.allSatisfy({fontIDs.indices.contains($0.font ?? 0) && $0.scale>0 && $0.zoom>=1})
                      else {throw PhotoIssue.invalid}
            }
        }
        guard all.allSatisfy({(0..<30).contains($0.style) && (0...3).contains($0.ratio) && (0...4).contains($0.theme)}),!p.shots.isEmpty else{throw PhotoIssue.invalid}
        var ids=Set<String>()
        for (i,s) in p.shots.enumerated() {
            guard s.id.count==64,s.id.allSatisfy({$0.isHexDigit}),ids.insert(s.id).inserted,
            s.patch.count==64,s.aspect>0,s.month==undated || (s.month.count==7 && s.month.dropFirst(4).first=="." && (1...12).contains(s.index) && (1...9999).contains(Int(s.month.prefix(4)) ?? 0)),
            decode(CGImageSourceCreateWithData(s.jpg as CFData,nil),16) != nil else {throw PhotoIssue.invalid}
            p.shots[i].source=url.appendingPathComponent(s.id)
        }
        p.align();return p
    }
}
let sessionFolder=FileManager.default.temporaryDirectory.appendingPathComponent("Aiala-\(UUID().uuidString)")
let olive=Color(red:0.20,green:0.26,blue:0.195)
let linen=Color(red:0.97,green:0.965,blue:0.95)
func accessMessage(_ status:PHAuthorizationStatus)->String? {
    status == .authorized || status == .limited ? nil:"未获得相册访问权限。仍可使用「选择照片」或从文件夹导入。"
}
func isScreen(_ s:String)->Bool {["screenshot","screen shot","screen capture","屏幕截图","截屏","屏幕快照"].contains(where:s.lowercased().contains)}
func original(_ source:PHAsset)->Data? {
    let opt=PHImageRequestOptions();opt.isSynchronous=true;opt.deliveryMode = .highQualityFormat
    opt.isNetworkAccessAllowed=true;opt.version = .current
    var data:Data?
    PHImageManager.default().requestImageDataAndOrientation(for:source,options:opt){bytes,_,_,info in
        if info?[PHImageErrorKey]==nil && (info?[PHImageCancelledKey] as? Bool) != true {data=bytes}
    }
    return data
}
@MainActor final class Album:ObservableObject {
    @Published var doc=Project()
    @Published var busy=false
    @Published var message=""
    @Published var year=Calendar(identifier:.gregorian).component(.year,from:Date())
    @Published var mode=0
    @Published var undoStack=[Layout]()
    @Published var progress=0.0
    var job:Task<Void,Never>?
    var shots:[Shot] {get{doc.shots}set{doc.shots=newValue}}
    var hasEdits=false
    var book:Book {doc.book}
    func set(_ l:Layout,record:Bool=true) {
        if record && l != doc.current {
            undoStack.append(doc.current)
            if undoStack.count>90 {undoStack.removeFirst()}
        }
        doc.current=l;doc.working[l.style]=l;hasEdits=true
    }
    func undo(){if let previous=undoStack.popLast(){set(previous,record:false)}}
    func like(_ v:Layout){
        if let i=doc.favorites.firstIndex(of:v){doc.favorites.remove(at:i)}else{doc.favorites.append(v)}
    }
    func begin(){
        doc.align()
        if !hasEdits {
            let a=book.groups[doc.month] ?? []
            let i=a.count<=1 ? 0:a.count<=3 ? 14:a.contains(where:{$0.kind == .pet}) ? 0:a.filter{$0.brightness<0.37}.count>=4 ? 6:1
            doc.current=Layout(style:i)
        }
        mode=hasEdits ? 3:2
    }
    func reset(){
        doc=Project();undoStack=[];message="";mode=0;hasEdits=false
        try? FileManager.default.removeItem(at:sessionFolder)
    }
    func draft(_ save:Bool){
        let p=NSOpenPanel()
        p.canChooseDirectories=true;p.canChooseFiles=false;p.canCreateDirectories=save
        p.treatsFilePackagesAsDirectories=true
        p.prompt=save ? "把草稿存到这里":"打开此草稿文件夹"
        p.message=save ? "创建独立文件夹，包含候选原片与编辑记录。":"选择之前保存的 Aiala 草稿文件夹。"
        guard p.runModal() == .OK,let dir=p.url else{return}
        let url=save ? dir.appendingPathComponent("Aiala-草稿-"+String(UUID().uuidString.prefix(6))):dir
        var snapshot=doc
        if save {
            // Never let a deselected, unavailable backup prevent saving the recovered project.
            snapshot.shots.removeAll{!$0.keep && !FileManager.default.fileExists(atPath:$0.source.path)}
            guard !snapshot.shots.isEmpty else{message="没有可保存的原片，请补选后再试";return}
        }
        let copy=snapshot
        busy=true;message=save ? "正在复制原片与排版…":"正在打开草稿…"
        job=Task {
            defer{busy=false}
            do {
                if save {
                    try await Task.detached{try copy.write(to:url)}.value
                    message="已保存草稿  ·  "+url.lastPathComponent
                    NSWorkspace.shared.activateFileViewerSelecting([url])
                } else {
                    doc=try await Task.detached{try Project.read(url)}.value
                    undoStack=[];hasEdits=true
                    let missing=shots.filter{!FileManager.default.fileExists(atPath:$0.source.path)}.count
                    message=missing>0 ? "\(missing) 张原片缺失，请替换后导出":"草稿已打开"
                    mode=missing>0 || doc.book.keys.isEmpty ? 1:3
                }
            } catch {message=(save ? "未保存草稿，":"未打开草稿，请选择包含 Project.json 的文件夹。")+error.localizedDescription}
        }
    }
    func sample(){
        guard let url=Bundle.main.url(forResource:"Sample",withExtension:"json") else{return}
        do {
            let fm=FileManager.default
            try fm.createDirectory(at:sessionFolder,withIntermediateDirectories:true)
            var rows=try JSONDecoder().decode([Shot].self,from:Data(contentsOf:url))
            for i in rows.indices {
                let u=sessionFolder.appendingPathComponent(rows[i].id)
                try rows[i].jpg.write(to:u,options:.atomic)
                rows[i].source=u
            }
            doc=Project(shots:rows,month:"2026.09",year:"2026")
            message="试排模式  ·  合成样片，模拟日期与人工分类  ·  返回选片后点「首页」可开始自己的项目"
            begin()
        } catch {message=error.localizedDescription}
    }
    func files(){
        let p=NSOpenPanel();p.allowedContentTypes=[.image];p.allowsMultipleSelection=true;p.prompt="导入照片"
        if p.runModal() == .OK {start(nil,urls:p.urls)}
    }
    func start(_ items:[PhotosPickerItem]?=nil,urls:[URL]?=nil) {
        busy=true;message="准备读取照片…";progress=0
        let previous=shots
        job=Task {
            defer{busy=false}
            do {try FileManager.default.createDirectory(at:sessionFolder,withIntermediateDirectories:true)}
            catch {message=error.localizedDescription;return}
            var assets:PHFetchResult<PHAsset>?
            if items==nil && urls==nil {
                let status=await PHPhotoLibrary.requestAuthorization(for:.readWrite)
                if let error=accessMessage(status){message=error;return}
                let cal=Calendar(identifier:.gregorian)
                let a=cal.date(from:DateComponents(year:year,month:1,day:1))!,b=cal.date(byAdding:.year,value:1,to:a)!
                let op=PHFetchOptions()
                op.predicate=NSPredicate(format:"favorite == YES AND creationDate >= %@ AND creationDate < %@",a as NSDate,b as NSDate)
                op.sortDescriptors=[NSSortDescriptor(key:"creationDate",ascending:true)]
                assets=PHAsset.fetchAssets(with:.image,options:op)
            }
            let n=items?.count ?? urls?.count ?? assets?.count ?? 0
            guard n>0 else{message="没有可用的 \(year) 年收藏，可手动选择照片。";return}
            var batch=[Shot](),unavailable=0,filtered=0
            let fm=FileManager.default
            let missing=Set(previous.filter{!fm.fileExists(atPath:$0.source.path)}.map{$0.id})
            var seen=Set(previous.map{$0.id})
            var recovered=[String:URL]()
            for i in 0..<n {
                if Task.isCancelled {break}
                progress=Double(i)/Double(n);message="正在按拍摄时间和画面选片   \(i+1) / \(n)"
                var asset=assets?.object(at:i)
                if let id=items?[i].itemIdentifier,[.authorized,.limited].contains(PHPhotoLibrary.authorizationStatus(for:.readWrite)) {
                    asset=PHAsset.fetchAssets(withLocalIdentifiers:[id],options:nil).firstObject
                }
                let url=urls?[i]
                if let a=asset,a.mediaSubtypes.contains(.photoScreenshot) || isScreen(PHAssetResource.assetResources(for:a).first?.originalFilename ?? "") {filtered+=1;continue}
                if let u=url,isScreen(u.lastPathComponent){filtered+=1;continue}
                let picked=try? await items?[i].loadTransferable(type:Data.self)
                let source=asset
                do {
                    let s=try await Task.detached {
                        try autoreleasepool {
                            let file=url.flatMap{try? Data(contentsOf:$0,options:.mappedIfSafe)}
                            guard let data=picked ?? file ?? source.flatMap(original) else{throw PhotoIssue.invalid}
                            return try process(data,date:source?.creationDate,folder:sessionFolder)
                        }
                    }.value
                    if missing.contains(s.id) {recovered[s.id]=s.source}
                    else if seen.insert(s.id).inserted {batch.append(s)} else {filtered+=1}
                } catch PhotoIssue.excluded {filtered+=1}
                catch {unavailable+=1}
            }
            if Task.isCancelled {message="已取消，原有选片已保留";cleanup(previous);return}
            let groups=Dictionary(grouping:batch,by:{$0.month})
            var result=previous
            for i in result.indices {
                if let url=recovered[result[i].id] {result[i].source=url}
            }
            for k in groups.keys.sorted() {
                let existing=previous.filter{$0.month==k}
                result.append(contentsOf:shortlist(groups[k]!,existing:existing))
            }
            let added=result.count-previous.count
            filtered+=batch.count-added;shots=result
            cleanup(result)
            var parts=["新增 \(added) 张候选"]
            if !recovered.isEmpty {parts.append("已找回 \(recovered.count) 张原片")}
            if filtered>0 {parts.append("筛除 \(filtered) 张截图、相似或超额照片")}
            if unavailable>0 {parts.append("\(unavailable) 张原片不可用，请从 iCloud 下载后补选或换图")}
            if batch.contains(where:{!$0.vision}) {parts.append("部分照片未能识别，可手动改类别")}
            message=parts.joined(separator:"  ·  ")
            if !shots.isEmpty {mode=1}
        }
    }
    func cleanup(_ keep:[Shot]) {
        let ids=Set(keep.map{$0.id})
        for u in (try? FileManager.default.contentsOfDirectory(at:sessionFolder,includingPropertiesForKeys:nil)) ?? [] where !ids.contains(u.lastPathComponent){try? FileManager.default.removeItem(at:u)}
    }
    func changeMonth(_ id:String,_ m:String,_ cat:Kind) {
        guard let i=shots.firstIndex(where:{$0.id==id}) else{return}
        if shots[i].month != m {
            let group=shots.filter{$0.month==m}
            guard group.count<20 else {message="目标月份已有 20 张候选";return}
            let good=shots[i].keep && group.filter{$0.keep}.count<9
            shots[i].month=m;shots[i].day=0;shots[i].keep=good
            message="已改为 \(m)，不推测具体日期。"
        }
        shots[i].kind=cat
    }
}

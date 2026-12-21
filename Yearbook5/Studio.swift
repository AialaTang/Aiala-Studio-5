import SwiftUI
import UniformTypeIdentifiers

actor Renderer {
    let cache=NSCache<NSString,CGImage>()
    func run(_ plan:Plan,_ size:Int,_ key:NSString)->CGImage? {
        if Task.isCancelled{return nil}
        if let img=cache.object(forKey:key){return img}
        let img=autoreleasepool{try? render(plan,size)}
        if let img {cache.totalCostLimit=160_000_000;cache.setObject(img,forKey:key,cost:img.height*img.bytesPerRow)}
        return img
    }
}
let queue=Renderer()
struct Proof:View {
    let plan:Plan
    let size:Int
    @State var image:CGImage?
    @State var failed=false
    var signature:String {
        var h=Hasher()
        h.combine(plan.l);h.combine(plan.key);h.combine(size)
        for k in plan.book.keys where k==plan.key || k.hasPrefix(plan.key+"."){
            for s in plan.book.groups[k]! {h.combine(s.id);h.combine(s.kind);h.combine(s.day)}
        }
        return String(h.finalize())
    }
    var body:some View {
        ZStack {
            Color.black.opacity(0.035)
            if plan.used.isEmpty {Text(plan.warning.isEmpty ? "没有可显示的照片":plan.warning).font(.caption).multilineTextAlignment(.center).padding(6)}
            else if let image {Image(decorative:image,scale:1).resizable().scaledToFit()}
            else if failed {Text("无法预览").font(.caption)}
            else {ProgressView().controlSize(.small)}
        }.aspectRatio(plan.l.aspect,contentMode:.fit)
        .task(id:signature){
            let id=signature
            failed=false
            if size<400 {image=nil}
            guard !plan.used.isEmpty else {image=nil;return}
            if size<400 {try? await Task.sleep(nanoseconds:70_000_000)}
            if Task.isCancelled{return}
            let img=await queue.run(plan,size,id as NSString)
            if !Task.isCancelled {image=img;failed=img==nil}
        }
    }
}
struct Studio:View {
    @ObservedObject var album:Album
    @State var filter=0
    @State var group=0
    @State var localOnly=false
    @State var expand=false
    @State var move=false
    @State var png=false
    @State var selected=""
    @State var replacement=""
    @State var monthTarget=""
    @State var compare=[Layout]()
    @State var dragStart:Layout?
    @State var saveNote=""
    @State var panel=0
    var book:Book {album.book}
    var l:Layout {album.doc.current}
    var key:String {album.doc.page(l)}
    var plan:Plan {Plan(book,l,key)}
    var look:Look {l.settings(key)}
    var active:Element? {plan.editable.first{$0.id==selected}}
    var scope:Bool {localOnly && l.monthly}
    var currentMonth:String {album.doc.page(Layout(style:0))}
    var currentYear:String {album.doc.page(Layout(style:18))}
    func design(_ i:Int)->Layout {
        var v=album.doc.working[i] ?? Layout(style:i)
        if album.doc.working[i]==nil {v.ratio=l.ratio}
        // A locked month follows the active design even when returning to an
        // already edited style. Saved favorites and comparison snapshots stay intact.
        for k in v.locked.subtracting(l.locked) {v.locked.remove(k)}
        for k in l.locked {v.reps[k]=l.reps[k];v.locked.insert(k)}
        return v
    }
    var recommended:[Layout] {
        let m=book.groups[currentMonth] ?? []
        let first=m.count<=1 ? 0:m.count<=3 ? 14:m.contains(where:{$0.kind == .pet}) ? 0:m.filter{$0.brightness<0.37}.count>=4 ? 6:1
        if book.years.isEmpty {return [first,11,m.count<=1 ? 15:9].map(design)}
        let count=book.months(currentYear).count
        let third=count>=5 ? 23:m.count>=4 ? 10:(count==1 ? 11:29)
        return [first,18,third].map(design)
    }
    var galleryList:[Layout] {
        let base=filter==3 ? album.doc.favorites:(0..<30).map(design)
        return base.filter{v in
            (v.monthly || !book.years.isEmpty) && (filter != 1 || v.monthly) && (filter != 2 || !v.monthly) && (group==0 || category[v.style]==group)
        }
    }
    func choose(_ v:Layout) {
        album.set(v);album.mode=3;selected="";replacement="";compare=[];saveNote="";panel=0
    }
    func field<T>(_ path:WritableKeyPath<Layout,T>)->Binding<T> {
        Binding(get:{l[keyPath:path]},set:{value in var v=l;v[keyPath:path]=value;album.set(v)})
    }
    func update(_ v:inout Layout,_ edit:(inout Look)->Void) {
        if scope {var a=v.settings(key);edit(&a);v.local[key]=a}
        else {edit(&v.look);for k in Array(v.local.keys){edit(&v.local[k]!)}}
    }
    func setting<T>(_ path:WritableKeyPath<Look,T>)->Binding<T> {
        Binding(get:{look[keyPath:path]},set:{value in var v=l;update(&v){$0[keyPath:path]=value};album.set(v)})
    }
    func change<T>(_ path:WritableKeyPath<Change,T>)->Binding<T> {
        let id=selected
        return Binding(get:{(look.elements[id] ?? Change())[keyPath:path]},set:{value in
            var v=l;update(&v){$0.elements[id,default:Change()][keyPath:path]=value};album.set(v)
        })
    }
    func option<T>(_ binding:Binding<T?>,_ fallback:T)->Binding<T>{
        Binding(get:{binding.wrappedValue ?? fallback},set:{binding.wrappedValue=$0})
    }
    func menu(_ label:String,_ values:[String],_ binding:Binding<Int>)->some View {
        Picker(label,selection:binding){ForEach(values.indices,id:\.self){i in Text(values[i]).tag(i)}}
    }
    func slider(_ name:String,_ binding:Binding<Double>,_ limits:ClosedRange<Double>)->some View {
        HStack {
            Text(name).font(.caption).frame(width:38,alignment:.leading)
            Slider(value:binding,in:limits,step:limits.upperBound>5 ? 1:0.01)
            Text(String(format:limits.upperBound>5 ? "%.0f":"%.2f",binding.wrappedValue)).font(.caption.monospacedDigit()).frame(width:37)
        }
    }
    func heart(_ v:Layout)->some View {
        Button{album.like(v)}label:{Image(systemName:album.doc.favorites.contains(v) ? "heart.fill":"heart").foregroundStyle(Color(red:0.68,green:0.18,blue:0.2))}.buttonStyle(.plain).help("收藏或取消收藏这个版本")
    }
    var bar:some View {
        HStack(spacing:13){
            Button("返回选片"){album.mode=1}
            if album.mode==3 {Button("三款推荐"){album.mode=2;compare=[]}}
            else {Button(book.years.isEmpty ? "全部 18 款":"全部 30 款"){album.mode=3}}
            Spacer()
            if !book.years.isEmpty {
                Picker("年份",selection:Binding(get:{currentYear},set:{v in album.doc.year=v;album.doc.month=book.months(v).first ?? "";selected=""})){
                    ForEach(book.years,id:\.self){Text($0).tag($0)}
                }.frame(width:124)
            }
            Picker("月图",selection:Binding(get:{currentMonth},set:{v in
                album.doc.month=v;if v != undated {album.doc.year=String(v.prefix(4))};selected=""
            })){
                ForEach(book.keys,id:\.self){Text($0).tag($0)}
            }.frame(width:155)
            Spacer()
            Button("撤销"){album.undo();selected=""}.keyboardShortcut("z").disabled(album.undoStack.isEmpty)
            Button("保存草稿"){album.draft(true)}.keyboardShortcut("s")
        }.controlSize(.regular)
    }
    func card(_ v:Layout,_ idx:Int,_ isCompare:Bool)->some View {
        let p=Plan(book,v,album.doc.page(v))
        return VStack(spacing:12) {
            Button{choose(v)}label:{Proof(plan:p,size:840).shadow(color:.black.opacity(0.12),radius:8,y:5)}.buttonStyle(.plain)
            HStack{
                Text(isCompare && compare.count==4 ? ["原稿","构图","字形","配色与装饰"][idx]:v.title).font(.headline)
                heart(v)
            }
            Text("\(v.monthly ? "月图":"年图")   ·   \(p.key)   ·   使用 \(p.used.count) 张").font(.caption)
            Text("适合 "+v.ideal).foregroundStyle(.secondary).font(.caption)
            HStack{
                Button("放大编辑"){choose(v)}
                Button("导出"){save(v,.one)}.disabled(p.used.isEmpty)
            }
        }.frame(maxWidth:.infinity)
    }
    var picks:some View {
        let comparing = !compare.isEmpty
        let list=comparing ? compare:recommended
        return VStack(spacing:20) {
            Text(comparing ? "Compare":"The first edit").font(.custom("Baskerville-Italic",size:48))
            if !comparing && book.years.isEmpty {Text("这组选片没有拍摄月份，先看三种单页。返回选片设置月份后，即可制作年图。").foregroundStyle(.secondary)}
            HStack(alignment:.center,spacing:19) {
                ForEach(Array(list.enumerated()),id:\.offset){idx,v in card(v,idx,comparing)}
            }.padding(.horizontal,14)
            HStack{
                if comparing {
                    Button("返回编辑"){compare=[]}
                    if album.doc.variations.count>1 {
                        Button("上一组"){previousGroup()}
                    }
                } else {
                    Button(book.years.isEmpty ? "打开风格库   ·   18 款月图":"打开风格库   ·   18 款月图  /  12 款年图"){album.mode=3}.buttonStyle(.borderedProminent).controlSize(.large)
                }
            }
        }.padding(.vertical,10).frame(maxHeight:.infinity)
    }
    func previousGroup() {
        let versions=album.doc.variations
        if let j=versions.lastIndex(of:compare),j>0 {compare=versions[j-1]} else if let v=versions.last {compare=v}
    }
    var library:some View {
        VStack(spacing:11) {
            Picker("",selection:$filter){
                Text("全部").tag(0);Text("月图").tag(1);Text("年图").tag(2);Text("收藏 \(album.doc.favorites.count)").tag(3)
            }.labelsHidden().pickerStyle(.segmented)
            menu("分类",families,$group)
            ScrollView {
                if galleryList.isEmpty {
                    Text(filter==2 && book.years.isEmpty ? "请先在选片页指定月份":"当前没有匹配的设计").foregroundStyle(.secondary).padding()
                }
                LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:17) {
                    ForEach(Array(galleryList.enumerated()),id:\.offset){_,v in
                        VStack(spacing:5) {
                            Button{choose(v)}label:{
                                Proof(plan:Plan(book,v,album.doc.page(v)),size:250)
                                    .overlay(Rectangle().stroke(v==l ? olive:.clear,lineWidth:2.5))
                            }.buttonStyle(.plain)
                            HStack(spacing:2) {Text(v.title).lineLimit(1).minimumScaleFactor(0.68);Spacer();heart(v)}.font(.caption)
                            Text("适合 "+v.ideal).font(.system(size:10)).foregroundStyle(.secondary).frame(maxWidth:.infinity,alignment:.leading)
                        }.padding(2)
                    }
                }.padding(3)
            }.id("\(filter)-\(group)")
            Button("对比最近收藏的三版"){compare=Array(album.doc.favorites.filter{$0.monthly || !book.years.isEmpty}.suffix(3))}.disabled(album.doc.favorites.count<2)
            if !album.doc.variations.isEmpty {Button("回看微调版本"){compare=album.doc.variations.last!}}
        }.frame(width:242)
    }
    func hit(_ point:CGPoint,_ p:Plan)->Element? {
        let all=p.editable.reversed().filter{e in
            let x=point.x-e.r.midX,y=point.y-e.r.midY
            let dx=x*cos(e.angle)+y*sin(e.angle),dy=y*cos(e.angle)-x*sin(e.angle)
            if e.shape == .ellipse {return pow(dx/(e.r.width/2),2)+pow(dy/(e.r.height/2),2)<=1}
            return abs(dx)<e.r.width/2 && abs(dy)<e.r.height/2
        }
        return all.first{$0.caption != "dash" && $0.caption != "stroke"} ?? all.first
    }
    func drag(_ p:Plan,_ size:CGSize)->some Gesture {
        DragGesture(minimumDistance:0).onChanged{g in
            let sx=900/size.width,sy=1200/size.height
            if dragStart==nil {
                let point=CGPoint(x:g.startLocation.x*sx,y:g.startLocation.y*p.h/size.height)
                guard let e=hit(point,p) else {selected="";return}
                selected=e.id;dragStart=l;panel=1;replacement=""
                if !l.monthly,let s=e.shot {monthTarget=s.month}
            }
            guard var v=dragStart,let e=p.layers.first(where:{$0.id==selected}) else{return}
            let dx=g.translation.width*sx,dy=g.translation.height*sy
            guard abs(dx)+abs(dy)>2 else{return}
            update(&v){a in
                var c=a.elements[e.id] ?? Change()
                if e.kind == .photo && !move {
                    c.panX=clamp(c.panX+dx/e.r.width,-2,2);c.panY=clamp(c.panY+dy*p.factor/e.r.height,-2,2)
                } else {c.x=clamp(c.x+dx,-900,900);c.y=clamp(c.y+dy,-1200,1200)}
                a.elements[e.id]=c
            }
            album.set(v,record:false)
        }.onEnded{_ in
            if let old=dragStart,old != l {album.undoStack.append(old)}
            dragStart=nil
        }
    }
    var canvas:some View {
        let p=plan
        return VStack(spacing:10) {
            HStack {
                Text(l.title).font(.system(size:18,weight:.medium));heart(l);Spacer()
                Button{expand=true}label:{Label("放大",systemImage:"arrow.up.left.and.arrow.down.right")}
            }
            Proof(plan:p,size:1050)
                .shadow(color:.black.opacity(0.13),radius:9,y:5)
                .overlay{
                    GeometryReader{geo in
                        let s=geo.size
                        ZStack(alignment:.topLeading){
                            Color.clear
                            if let e=p.editable.first(where:{$0.id==selected}) {
                                Rectangle().stroke(.white,lineWidth:1.3).overlay(Rectangle().stroke(olive,style:StrokeStyle(lineWidth:1,dash:[5,4])))
                                    .frame(width:e.r.width*s.width/900,height:e.r.height*s.height/p.h)
                                    .rotationEffect(.radians(e.angle)).position(x:e.r.midX*s.width/900,y:e.r.midY*s.height/p.h)
                            }
                        }.contentShape(Rectangle()).gesture(drag(p,s))
                    }
                }.clipped()
            Text("\(key)    /    使用 \(p.used.count) 张    ·    适合 "+l.ideal).font(.caption)
            if !p.warning.isEmpty {Text(p.warning).font(.caption).foregroundStyle(.secondary)}
            Text(l.monthly ? "点选照片或文字，拖动即可微调":"点击月份照片，在右侧换图或锁定").font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth:.infinity,maxHeight:.infinity)
    }
    var general:some View {
        VStack(alignment:.leading,spacing:11){
            if !l.monthly {
                Toggle("保留缺月的位置",isOn:field(\.blanks))
                if l.style==20 {menu("主题",themes,field(\.theme))}
                annualChooser
            }
            if l.style==7 {menu("选片",["自动","暗场派对","自然棕调"],setting(\.strategy))}
            menu("月份",["英文","中文","数字"],setting(\.language))
            menu("字体",styleFonts,setting(\.font))
            menu("字色",colorNames,setting(\.textColor))
            slider("字号",setting(\.size),0.5...1.4)
            slider("留白",setting(\.space),0...0.24)
            menu("配色",colorNames,setting(\.palette))
            menu("底色",colorNames,setting(\.background))
            Toggle("显示装饰",isOn:setting(\.decor))
            Toggle("隐藏月份",isOn:setting(\.hideMonth))
            Toggle("隐藏所有文字",isOn:setting(\.hideText))
            Button("重置这款设计"){
                var v=Layout(style:l.style);v.ratio=l.ratio;v.locked=l.locked;v.reps=l.reps.filter{l.locked.contains($0.key)}
                album.set(v);selected=""
            }
        }
    }
    var target:String {
        let months=book.months(currentYear)
        if let s=active?.shot,!l.monthly {return s.month}
        return months.contains(monthTarget) ? monthTarget:months.first ?? ""
    }
    func replaceAnnual(_ k:String,_ id:String){
        guard !l.locked.contains(k) else{return}
        var v=l;v.reps[k]=id;album.set(v)
    }
    var annualChooser:some View {
        let k=target
        let isLocked=l.locked.contains(k)
        let selectedID=plan.shots.first(where:{$0.month==k})?.id
        return VStack(alignment:.leading,spacing:8) {
            HStack {
                Picker("代表照",selection:Binding(get:{target},set:{m in monthTarget=m;selected=""})){
                    ForEach(book.months(currentYear),id:\.self){Text($0).tag($0)}
                }
                Button{
                    var v=l
                    if isLocked {v.locked.remove(k)} else if let id=selectedID {v.reps[k]=id;v.locked.insert(k)}
                    album.set(v)
                }label:{Image(systemName:isLocked ? "lock.fill":"lock.open")}.disabled(selectedID==nil)
            }
            ScrollView(.horizontal){
                HStack{
                    ForEach(book.groups[k] ?? []){s in
                        Button{replaceAnnual(k,s.id)}label:{Image(decorative:s.image,scale:1).resizable().scaledToFill().frame(width:50,height:62).clipped().overlay(Rectangle().stroke(selectedID==s.id ? olive:.clear,lineWidth:3))}.buttonStyle(.plain)
                    }
                }
            }.disabled(isLocked)
        }
    }
    func swap(_ a:Int,_ b:Int) {
        var ids=plan.shots.map{$0.id}
        guard ids.indices.contains(a),ids.indices.contains(b) else{return}
        ids.swapAt(a,b);var v=l;v.order[key]=ids;album.set(v)
    }
    func photoEdit(_ e:Element)->some View {
        VStack(alignment:.leading,spacing:9){
            if !l.monthly {annualChooser}
            if e.page == nil {
            Picker("拖动",selection:$move){Text("裁切").tag(false);Text("移画框").tag(true)}.pickerStyle(.segmented)
            slider("缩放",change(\.zoom),1...3)
            slider("水平",change(\.panX),-1...1)
            slider("垂直",change(\.panY),-1...1)
            }
            if l.monthly,let i=plan.shots.firstIndex(where:{$0.id==e.shot?.id}) {
                if !(2...4).contains(l.style) {
                    let main=plan.leadIndex
                    Button("换为主图"){swap(i,main);selected="p\(main)"}.disabled(i==main)
                    if main != 0 {Button("设为背景"){swap(i,0);selected="p0"}.disabled(i==0)}
                }
                Text("点选下图交换位置").font(.caption)
                LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:4),spacing:5){
                    ForEach(Array(plan.shots.enumerated()),id:\.offset){j,s in
                        Button{swap(i,j)}label:{
                            Image(decorative:s.image,scale:1).resizable().scaledToFill().frame(width:47,height:57).clipped()
                            .overlay(Rectangle().stroke(i==j ? olive:.clear,lineWidth:3))
                        }.buttonStyle(.plain)
                    }
                }
            }
        }
    }
    var layerPanel:some View {
        VStack(alignment:.leading,spacing:10) {
            Picker("图层",selection:$selected){
                Text("点击画面选择").tag("")
                ForEach(plan.editable){e in Text(e.label).tag(e.id)}
            }
            if let e=active {
                if e.kind == .photo {photoEdit(e)}
                if e.kind == .text {
                    TextField("编辑文字",text:option(change(\.content),e.caption))
                    menu("字体",styleFonts,option(change(\.font),0))
                    menu("字色",colorNames,Binding(get:{colors.firstIndex(of:e.change.color ?? 0) ?? 0},set:{change(\.color).wrappedValue=$0==0 ? nil:colors[$0]}))
                }
                slider("大小",change(\.scale),0.35...1.8)
                slider("左右",change(\.x),-900...900)
                slider("上下",change(\.y),-1200...1200)
                HStack{
                    Button("复位"){var v=l;update(&v){$0.elements.removeValue(forKey:e.id)};album.set(v)}
                    Button("移除图层"){change(\.gone).wrappedValue=true;selected=""}.disabled(e.kind == .photo && plan.used.count<2)
                }
            } else if !l.monthly {annualChooser}
            else {Text("选中文字可改字，选中照片可调整裁切和位置。").foregroundStyle(.secondary).font(.caption)}
            if look.elements.values.contains(where:{$0.gone}) {
                Button("恢复已移除的图层"){
                    var v=l;update(&v){a in for id in Array(a.elements.keys){a.elements[id]?.gone=false}};album.set(v)
                }
            }
        }
    }
    var inspector:some View {
        VStack(spacing:11) {
            Button("喜欢这款，再生成三版"){
                let v=l.variants(key,localOnly:scope);album.doc.variations.append(v);compare=v
            }.controlSize(.large).buttonStyle(.borderedProminent).disabled(plan.used.isEmpty)
            if l.monthly {
                Picker("范围",selection:$localOnly){Text("整套").tag(false);Text("当前月").tag(true)}.pickerStyle(.segmented)
            }
            Picker("",selection:$panel){Text("整体设计").tag(0);Text("单独调整").tag(1)}.labelsHidden().pickerStyle(.segmented)
            ScrollView {
                Group{if panel==0 {general} else {layerPanel}}.padding(.trailing,5).padding(.vertical,3)
            }
            Divider()
            menu("比例",ratios,field(\.ratio))
            HStack{
                Picker("",selection:$png){Text("JPG").tag(false);Text("PNG").tag(true)}.pickerStyle(.segmented).labelsHidden()
                Text("2400 × \(String(heights[l.ratio]))").font(.caption.monospacedDigit())
            }
            HStack{
                Button("保存此图"){save(l,.one)}.buttonStyle(.borderedProminent).disabled(plan.used.isEmpty)
                if l.monthly {Button("逐月导出"){save(l,.series)}}
                if [21,22].contains(l.style) {Button(l.style==21 ? "另存方形封面":"逐月手账"){save(l,.separate)}}
            }.controlSize(.large)
        }.frame(width:237)
    }
    var body:some View {
        VStack(spacing:11){
            bar;Divider()
            if album.mode==2 || !compare.isEmpty {picks}
            else {HStack(spacing:14){library;Divider();canvas;Divider();inspector}}
            if !saveNote.isEmpty {Text(saveNote).font(.caption)}
        }
        .sheet(isPresented:$expand){
            VStack {
                HStack {Text(l.title);Spacer();Button("关闭"){expand=false}.keyboardShortcut(.cancelAction)}
                Proof(plan:plan,size:1740)
            }.padding(16).frame(width: min(960,(NSScreen.main?.visibleFrame.width ?? 1100)*0.86),height:min(1100,(NSScreen.main?.visibleFrame.height ?? 850)*0.84))
        }
    }
}

enum SaveMode {case one,series,separate}
extension Studio {
    func save(_ style:Layout,_ mode:SaveMode) {
        let b=book,pg=album.doc.page(style),isPNG=png
        let keys=mode == .one ? [pg] : mode == .separate ? b.months(pg):b.keys.filter{pg==undated ? $0==pg:$0.hasPrefix(String(pg.prefix(4))+".")}
        guard !keys.isEmpty else{return}
        let suffix=isPNG ? "png":"jpg"
        let url:URL
        if mode == .one {
            let p=NSSavePanel();p.allowedContentTypes=isPNG ? [.png]:[.jpeg]
            p.nameFieldStringValue=pg+"."+suffix
            guard p.runModal() == .OK,let u=p.url else{return}
            url=u
        } else {
            let p=NSOpenPanel();p.canChooseFiles=false;p.canChooseDirectories=true;p.canCreateDirectories=true;p.prompt="保存到新文件夹"
            guard p.runModal() == .OK,let u=p.url else{return}
            url=u.appendingPathComponent(String(pg.prefix(4))+"-"+style.title+"-"+String(UUID().uuidString.prefix(5)))
        }
        album.busy=true;album.progress=0;album.message=""
        Task { @MainActor in
            defer{album.busy=false}
            var success=0
            do {
                if mode != .one {try FileManager.default.createDirectory(at:url,withIntermediateDirectories:false)}
                for (i,k) in keys.enumerated() {
                    album.progress=Double(i)/Double(keys.count);saveNote="从原片绘制  \(i+1) / \(keys.count)"
                    let file=mode == .one ? url:url.appendingPathComponent(k+"."+suffix)
                    try await Task.detached {
                        try autoreleasepool {
                            var v=style
                            var source=b
                            var page=k
                            if mode == .separate {
                                if style.style==21 {
                                    let reps=b.photos(style,pg).filter{$0.month==k}
                                    source=Book(groups:[k:reps]);page=pg;v.ratio=3;v.blanks=false
                                } else {
                                    v=b.journal(style,k)
                                }
                            }
                            try export(Plan(source,v,page),to:file,png:isPNG)
                        }
                    }.value
                    success+=1
                }
                saveNote="已保存 \(success) 张 "+suffix.uppercased()
                NSWorkspace.shared.activateFileViewerSelecting([url])
            } catch {saveNote="已保存 \(success) 张。"+error.localizedDescription}
        }
    }
}

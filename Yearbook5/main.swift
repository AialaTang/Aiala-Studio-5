import SwiftUI
import PhotosUI
struct Review:View {
    @ObservedObject var album:Album
    @State var month = ""
    @State var swap:String?
    @State var fixing:Shot?
    @State var year=2026
    @State var  number=1
    @State var category=Kind.item
    func edit(_ s:Shot) {
        year=Int(s.month.prefix(4)) ?? album.year;number=max(1,s.index)
        category=s.kind;fixing=s
    }
    var months:[String] {Set(album.shots.map{$0.month}).sorted()}
    var current:String {
        if months.contains(month) {return month}
        if months.contains(album.doc.month) {return album.doc.month}
        return months.first ?? ""
    }
    var list:[Shot] {album.shots.filter{$0.month == current}}
    var selected:[Shot] {list.filter{$0.keep}}
    func tap(_ s:Shot) {
        guard let i = album.shots.firstIndex(where:{$0.id == s.id}) else {return}
        if s.keep {
            if let swap, let j = album.shots.firstIndex(where:{$0.id == swap}) {album.shots[j].keep = true}
            album.shots[i].keep = false
            swap = nil
        } else if selected.count < 9 {
            album.shots[i].keep = true
            swap = nil
        } else {swap = swap == s.id ? nil : s.id}
    }
    func grid(_ rows:[Shot]) -> some View {
        LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:5),spacing:10) {
            ForEach(rows) { s in
                ZStack(alignment:.topTrailing){Button {tap(s)} label:{
                    VStack(spacing:4) {
                        Image(decorative:s.image,scale:1).resizable().scaledToFit().frame(maxWidth:.infinity).frame(height:122)
                        Label(s.label,systemImage:s.keep ? "checkmark.circle.fill" : swap == s.id ? "arrow.triangle.2.circlepath" : "plus.circle").font(.caption)
                    }.padding(5).background(.white.opacity(0.7),in:RoundedRectangle(cornerRadius:8))
                    .overlay(RoundedRectangle(cornerRadius:8).stroke(swap == s.id ? Color.orange : .clear,lineWidth:3))
                }.buttonStyle(.plain)
                Button{edit(s)}label:{Image(systemName:"calendar.badge.clock").padding(6).background(Color.white,in:Circle())}.buttonStyle(.plain).help("修改月份与类别").padding(4)
                }
            }
        }
    }
    var body:some View {
        VStack {
            HStack {
                Picker("月份",selection:Binding(get:{current},set:{month = $0;album.doc.month=$0;if $0 != undated {album.doc.year=String($0.prefix(4))};swap = nil})) {
                    ForEach(months,id: \.self){Text($0).tag($0)}
                }.frame(width:175)
                Text("已选 \(selected.count) / 9").bold()
                Spacer()
                Text(swap != nil ? "点一张已选照片换掉它" : selected.count == 9 ? "点备选可替换，点已选可取消" : "点击备选加入本月拼图")
                if swap != nil {Button("取消替换"){swap = nil}}
            }
            ScrollView {
                grid(selected)
                let rest = list.filter{!$0.keep}
                if !rest.isEmpty {
                    Text("备选  ·  \(rest.count)").bold().frame(maxWidth:.infinity,alignment:.leading).padding(.top,12)
                    grid(rest)
                }
            }.id(current)
        }.disabled(album.busy)
        .sheet(item:$fixing){s in
           VStack(spacing:18){
              Text("修改月份与类别").font(.title2)
              Image(decorative:s.image,scale:1).resizable().scaledToFit().frame(height:180)
              Stepper(String(year)+" 年",value:$year,in:1900...2200)
              Picker("月份",selection:$number){ForEach(1...12,id:\.self){Text(String($0)+" 月").tag($0)}}
              Picker("分类",selection:$category){ForEach(Kind.allCases,id:\.self){Text($0.rawValue).tag($0)}}
              Text("更改月份后保留月份，不填写具体日期。").font(.caption)
              HStack{
                 Button("取消"){fixing=nil}
                 if s.month==undated {Button("只改分类"){album.changeMonth(s.id,undated,category);fixing=nil}}
                 Button("应用"){album.changeMonth(s.id,String(format:"%04d.%02d",year,number),category);fixing=nil;swap=nil}.buttonStyle(.borderedProminent)
              }
           }.padding(30).frame(width:365)
        }
    }
}


struct Home:View {
    @StateObject var album=Album()
    @State var items:[PhotosPickerItem]=[]
    @State var confirm=false
    @State var reset=false
    var picker:some View {
        let caption=album.mode==0 ? "选择照片":"补选照片"
        return PhotosPicker(selection:$items,selectionBehavior:.ordered,matching:.all(of:[.images,.not(.screenshots)]),preferredItemEncoding:.current) {
            Label(caption,systemImage:"photo.on.rectangle")
        }
    }
    var landing:some View {
        VStack(spacing:22){
            HStack {
                Text("A I A L A    /    S T U D I O").font(.system(size:12,weight:.medium))
                Spacer()
                Button("打开草稿"){album.draft(false)}.buttonStyle(.plain)
            }
            Divider()
            Spacer()
            VStack(spacing:-5){
                Text("THE  PERSONAL  EDIT     /     \(String(album.year))").tracking(3).font(.system(size:10))
                Text("Yearbook").font(.custom("Baskerville-Italic",size:108)).foregroundStyle(olive)
            }
            Text("从一个月的日常，挑出一整年的记忆。").font(.system(size:15,weight:.light))
            HStack(spacing:14){
                picker.buttonStyle(.borderedProminent).tint(olive)
                Button("从文件夹选图"){album.files()}
                Button("读取 \(String(album.year)) 年收藏"){confirm=true}
            }.controlSize(.large).padding(.top,15)
            HStack{Stepper("收藏年份   "+String(album.year),value:$album.year,in:1900...2200).fixedSize()}
            if Bundle.main.url(forResource:"Sample",withExtension:"json") != nil {
                Button("用 36 张合成样片试排  ↗"){album.sample()}.buttonStyle(.plain).foregroundStyle(olive)
            }
            Spacer()
            Text("仅处理你选中的照片   ·   在 Mac 上完成分析与排版   ·   原片保持不变").font(.caption).foregroundStyle(.secondary)
        }.padding(24)
    }
    var review:some View {
        VStack(spacing:17){
            HStack {
                Button("首页"){reset=true}
                picker
                Button("从文件夹补选"){album.files()}
                Spacer()
                Button("保存草稿"){album.draft(true)}
                Button("确认选片   ·   \(album.shots.filter{$0.keep}.count) 张"){album.begin()}.disabled(album.book.keys.isEmpty).buttonStyle(.borderedProminent).tint(olive)
            }.controlSize(.large)
            Divider()
            Review(album:album)
            Text("点照片右上角可改月份和分类。无日期照片只参与单页设计，设定月份后可加入年图。").font(.caption)
        }.padding(12)
    }
    var body:some View {
        VStack(spacing:6){
            Group {
                if album.mode==0 {landing}
                else if album.mode==1 {review}
                else {Studio(album:album)}
            }.disabled(album.busy)
            if album.busy {
                HStack {
                    ProgressView(value:album.progress).frame(width:220)
                    if album.message.contains("选片") || album.message.contains("读取") {Button("取消"){album.job?.cancel()}}
                }
            }
            if !album.message.isEmpty {
                Text(album.message).font(.caption).lineLimit(3).foregroundStyle(.secondary).textSelection(.enabled)
            }
        }.padding(16).frame(minWidth:975,minHeight:648)
        .background(linen).tint(olive).preferredColorScheme(.light)
        .onChange(of:items){_,list in if !list.isEmpty {items=[];album.start(list)}}
        .alert("读取 \(String(album.year)) 年收藏？",isPresented:$confirm){
            Button("取消",role:.cancel){};Button("继续"){album.start()}
        }message:{Text("继续后将请求系统相册权限，仅读取所选年份的收藏，可能需要从 iCloud 下载。")}
        .alert("退出当前选片？",isPresented:$reset){
            Button("取消",role:.cancel){}
            Button("保存草稿"){album.draft(true)}
            Button("放弃未保存修改",role:.destructive){album.reset()}
        }message:{Text("原片和已经保存的草稿不受影响。")}
        .onReceive(NotificationCenter.default.publisher(for:NSApplication.willTerminateNotification)){_ in try? FileManager.default.removeItem(at:sessionFolder)}
    }
}
@main struct Edition:App {
    var body:some Scene {
        Window("Aiala Studio 5",id:"home"){Home()}.defaultSize(width:1220,height:820)
    }
}

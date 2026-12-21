import Photos
import AppKit
import UniformTypeIdentifiers
import CryptoKit
@main struct Check {
    @MainActor static func main()throws {
        let b=try fixtureBook()
        defer {try? FileManager.default.removeItem(at:base)}
        let month="2026.09",year="2026"
        var a=b.groups[month]!
        var tests=0
        let folder=base.appendingPathComponent("QA-"+UUID().uuidString)
        try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
        defer {try? FileManager.default.removeItem(at:folder)}
        let rows=b.keys.flatMap{b.groups[$0]!}
        assert(rows.count==36)
        print("Synthetic samples",rows.count);fflush(stdout)
        func verify(_ p:Plan)throws {
            try autoreleasepool {
                if p.used.isEmpty {assert(!p.warning.isEmpty);return}
                let img=try render(p,135)
                assert(img.width==135 && img.height==Int((135/p.l.aspect).rounded()))
                assert(Set(p.used.map{$0.id}).count==p.used.count)
                for e in p.layers {
                    assert(e.r.width>0 && e.r.height>0)
                    if e.kind == .text && e.angle==0 {
                        assert(e.r.minY >= -0.1 && e.r.maxY<=p.h+0.1 && e.r.minX >= -0.1 && e.r.maxX<=900.1)
                    }
                }
                tests+=1
            }
        }
        for ratio in 0...3 {
            for count in [1,3,6,9] {
                for style in 0..<18 {
                    let sub=Book(groups:[month:Array(a.prefix(count))])
                    let l=Layout(style:style,ratio:ratio)
                    let p=Plan(sub,l,month)
                    try verify(p)
                    if ratio==0 {assert(p.used.count<=count)}
                }
            }
            for portion in [[1,3,7,11],Array(1...12),[5],[7,8,9,10,11,12]] {
                let book=Book(groups:b.groups.filter{portion.contains(Int($0.key.suffix(2))!)})
                for style in 18..<30 {
                    for holes in [false,true] {
                        let l=Layout(style:style,ratio:ratio,blanks:holes)
                        let p=Plan(book,l,year)
                        try verify(p)
                        assert(p.used.allSatisfy{portion.contains($0.index)})
                    }
                }
            }
        }
        print("Monthly and yearly plans verified",tests);fflush(stdout)
        let scenes=[[2,10,11],[6,7],[5,12],[3,8],[9]]
        for ids in scenes {
            let list=rows.filter{ids.contains($0.index)}.map{shot -> Shot in var s=shot;s.month=month;return s}
            for i in 0..<18 {try verify(Plan(Book(groups:[month:list]),Layout(style:i),month))}
        }
        var unknown=a
        for i in a.indices {a[i].day=4;unknown[i].month=undated;unknown[i].day=0}
        let same=Book(groups:[month:a])
        for style in 0..<18 {
            let p=Plan(Book(groups:[undated:unknown]),Layout(style:style),undated)
            assert(p.year.isEmpty && p.title.isEmpty);try verify(p)
            if (2...4).contains(style) {
                let sameDay=Plan(same,Layout(style:style),month)
                assert(sameDay.used.count==9);try verify(sameDay)
                assert(!p.canCalendar)
            }
        }
        var cross=b.groups
        var old=a[1];old.month="2025.12";cross[old.month]=[old]
        let both=Book(groups:cross)
        assert(both.years==["2025","2026"])
        assert(both.photos(Layout(style:18),year).allSatisfy{$0.month.hasPrefix(year)})
        let selected=shortlist(rows+rows)
        assert(selected.count<=20 && selected.filter{$0.keep}.count<=9)
        assert(Set(selected.map{$0.id}).count==selected.count)
        let more=shortlist(rows,existing:Array(selected.prefix(10)))
        assert(more.count<=10 && Set(more.map{$0.id}).isDisjoint(with:selected.prefix(10).map{$0.id}))
        for i in 0..<30 {
            let original=Layout(style:i)
            let k=original.monthly ? month:year
            let photos=Plan(b,original,k).used.map{$0.id}
            for variation in original.variants(k,localOnly:false) {
                let p=Plan(b,variation,k)
                assert(p.used.map{$0.id}==photos,"variation changed photos in "+original.code)
                try verify(p)
            }
        }
        for ratio in 0...3 {
            let annual=Plan(b,Layout(style:22,ratio:ratio),year)
            for tile in annual.layers where tile.page != nil {
                let k=tile.page!
                var l=b.journal(annual.l,k)
                l.tileAspect=tile.r.width/tile.r.height
                let nested=Plan(b,l,k)
                let captions=nested.layers.filter{$0.kind == .text && $0.monthText}
                assert(!captions.isEmpty && captions.allSatisfy{$0.r.minY>=0 && $0.r.maxY<=nested.h})
            }
        }
        print("All 48 journal tile captions fit")
        let local=Layout(style:0).variants(month,localOnly:true)
        for item in local {assert(item.settings("2026.04")==Look())}
        print("30 styles x 4 versions retain photo IDs; local edits isolated")
        let album=Album()
        album.shots=b.keys.flatMap{b.groups[$0]!}
        album.doc.month=month;album.doc.year=year
        album.begin();assert(album.mode==2)
        var v=Layout(style:18);v.locked=[month];v.reps[month]=a[6].id
        v.look.elements["t1"]=Change(x:17,y:33,scale:0.7,content:"Avril")
        let versions=v.variants(year,localOnly:false)
        assert(Set(versions).count==4)
        let ids=b.photos(v,year).map{$0.id}
        for q in versions {assert(b.photos(q,year).map{$0.id}==ids && q.locked==v.locked)}
        album.set(v);album.like(v);album.doc.variations.append(versions);album.set(versions[1]);album.undo()
        assert(album.doc.current==v && album.doc.favorites==[v])
        album.mode=1;album.begin()
        assert(album.mode==3 && album.doc.current==v)
        let draft=folder.appendingPathComponent("draft")
        try album.doc.write(to:draft)
        let restored=try Project.read(draft)
        assert(restored.current==v && restored.favorites==[v] && restored.variations==[versions])
        let before=try encoded(render(Plan(b,v,year),450,large:true))
        let after=try encoded(render(Plan(restored.book,restored.current,year),450,large:true))
        assert(before==after)
        var bad=a[0];bad.source=folder.appendingPathComponent("missing")
        do {
            _=try render(Plan(Book(groups:[month:[bad]]),Layout(style:0),month),230,large:true)
            fatalError("Missing source should fail")
        } catch PhotoIssue.missing {print("Missing original rejected")}
        assert(accessMessage(.denied) != nil && accessMessage(.restricted) != nil && accessMessage(.limited)==nil)
        print("Review, undo, locked choices, favorites, variants, draft round trip, permissions logic OK");fflush(stdout)
        let original=a[0].image
        let strip=original.cropping(to:rect(0,55,Double(original.width),161))!
        var mixed=b.groups[month]!
        mixed[0]=try process(encoded(strip),date:Date(),folder:folder)
        assert(mixed[0].aspect>1 && mixed[1].aspect<1)
        for style in 0..<18 {try verify(Plan(Book(groups:[month:mixed]),Layout(style:style),month))}
        print("JPEG + landscape/portrait OK")
        for t in [UTType.jpeg,UTType.heic] {
            let bytes=NSMutableData()
            if let dest=CGImageDestinationCreateWithData(bytes,t.identifier as CFString,1,nil) {
                let date="2026:09:10 16:07:03"
                CGImageDestinationAddImage(dest,original,[kCGImagePropertyExifDictionary:[kCGImagePropertyExifDateTimeOriginal:date]] as CFDictionary)
                if CGImageDestinationFinalize(dest) {
                    let sample=try process(bytes as Data,date:nil,folder:folder)
                    assert(sample.month==month && sample.day==10)
                    print("decode",t.identifier,"EXIF",sample.month,sample.day,"Vision",sample.vision)
                } else{print("encoding not available",t.identifier)}
            }
        }
        for r in 0...3 {
            let img=try render(Plan(b,Layout(style:11,ratio:r),month),2400,large:true)
            assert(img.width==2400 && img.height==heights[r])
            print("sRGB",img.width,img.height,img.colorSpace?.name as Any)
        }
        for i in 0..<30 {
            try autoreleasepool {
                let l=Layout(style:i)
                let p=Plan(b,l,i<18 ? month:year)
                let img=try render(p,2400,large:true)
                assert(img.width==2400 && img.height==3200 && img.colorSpace?.name==CGColorSpace.sRGB)
                let data=try encoded(img)
                assert(data.count>15000)
            }
        }
        print("PASS",tests,"previews. 30 full-resolution JPG encodes. 4 canvas ratios.")
    }
}

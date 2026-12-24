//  카드 사진 읽기 채점표. 배치가 다른 가짜 카드를 그려 실제 읽기 코드(`PhotoReader`)에 넣고 맞힌 수를 센다.
//  돌리는 법: sh scripts/photo-bench.sh
//  ⚠️ 번호는 모두 공개된 시험용 번호다. 진짜 카드의 값은 여기에 절대 적지 않는다.
//  못 읽는 카드가 나오면 그 배치를 가짜 값으로 한 줄 더하고, 다른 배치가 깨지지 않는지 함께 본다.
import AppKit
import CoreImage
import CoreImage.CIFilterBuiltins
// 가짜 카드 채점표. 번호는 모두 공개된 시험용 번호다.
typealias T=(String,CGFloat,CGFloat,CGFloat)   // 글, x, 위에서 y, 글자 크기
struct Card{ let name:String; let w:Int; let h:Int; let items:[T]; let num:String; let exp:String; let cvc:String }
let V="4111111111111111",M="5555555555554444",A="378282246310005",M2="5105105105105100",D="6011111111111117"
let cards:[Card]=[
 .init(name:"가로 한 줄 + VALID THRU",w:1000,h:630,items:[("하나 체크카드",60,50,44),("4111 1111 1111 1111",80,320,66),("VALID THRU",80,430,22),("12/28",240,420,42),("HONG GILDONG",80,530,38)],num:V,exp:"12/28",cvc:""),
 .init(name:"가로 뒷면 작은 글씨 전부",w:1000,h:630,items:[("신한카드 Deep Dream",560,60,30),("5555 5555 5555 4444",480,300,40),("VALID THRU 09/29",480,370,26),("CVC 123",760,370,26),("고객센터 1544-7000",60,580,22),("HONG GILDONG",480,430,28)],num:M,exp:"09/29",cvc:"123"),
 .init(name:"세로 네 줄",w:630,h:1000,items:[("KB국민 노리카드",60,80,36),("4111",60,400,60),("1111",60,470,60),("1111",60,540,60),("1111",60,610,60),("DATE",300,400,20),("12/28",300,430,36),("CVC",440,400,20),("123",440,430,36),("HONG GILDONG",60,800,34)],num:V,exp:"12/28",cvc:"123"),
 .init(name:"두 줄 8+8",w:630,h:1000,items:[("현대카드 ZERO",60,80,36),("5105 1051",60,440,64),("0510 5100",60,520,64),("EXP 07/30",60,640,34),("CVC 456",330,640,34)],num:M2,exp:"07/30",cvc:"456"),
 .init(name:"아멕스",w:1000,h:630,items:[("AMERICAN EXPRESS CARD",80,50,40),("3782 822463 10005",80,320,64),("Member Since",80,430,20),("15",110,455,34),("Valid Thru",400,430,20),("08/27",400,455,38),("1234",850,250,34)],num:A,exp:"08/27",cvc:"1234"),
 .init(name:"VALID FROM 과 THRU",w:1000,h:630,items:[("CITI CARD",60,50,44),("6011 1111 1111 1117",80,320,66),("VALID FROM",80,425,20),("01/24",80,450,36),("VALID THRU",330,425,20),("01/29",330,450,36),("321",860,330,34)],num:D,exp:"01/29",cvc:"321"),
 .init(name:"유효기간에 빈칸",w:1000,h:630,items:[("우리카드 the 1",60,50,44),("4111 1111 1111 1111",80,320,60),("유효기간",80,430,26),("11 / 27",220,425,36),("보안코드 987",480,430,30)],num:V,exp:"11/27",cvc:"987"),
 .init(name:"네 자리 연도",w:1000,h:630,items:[("삼성카드 taptap",60,50,44),("5555-5555-5555-4444",80,320,60),("MONTH/YEAR 10/2031",80,430,32),("CVV2 246",600,430,32)],num:M,exp:"10/31",cvc:"246"),
 .init(name:"MM-YY 줄표",w:1000,h:630,items:[("롯데카드 LOCA",60,50,44),("4111 1111 1111 1111",80,320,60),("GOOD THRU 06-29",80,430,34),("CVC 135",600,430,34)],num:V,exp:"06/29",cvc:"135"),
 .init(name:"연/월 순서",w:1000,h:630,items:[("해외 카드",60,50,44),("4111 1111 1111 1111",80,320,60),("유효기간(월/년) 03/30",80,430,34),("회원번호 112233445566",80,500,30),("CVC 864",700,430,34)],num:V,exp:"03/30",cvc:"864"),
 .init(name:"세로 네 줄 + 회원번호",w:630,h:1000,items:[("항공카드 the First",240,240,36),("5555",240,400,54),("5555",240,455,54),("5555",240,510,54),("4444",240,565,54),("112233445566",370,572,34),("DATE",370,395,20),("05/29",370,418,36),("CVC",500,395,20),("753",500,418,36)],num:M,exp:"05/29",cvc:"753"),
 .init(name:"번호가 붙어 있음",w:1000,h:630,items:[("체크카드",60,50,44),("5105105105105100",80,320,60),("12/28",80,430,40),("111",300,430,40)],num:M2,exp:"12/28",cvc:"111"),
]
let unseen:[Card]=[
 .init(name:"새: 오른쪽 아래 세로 네 줄",w:630,h:1000,items:[("BC 바로카드",300,60,34),("6011",430,560,50),("1111",430,625,50),("1111",430,690,50),("1117",430,755,50),("07/29",60,760,36),("CVC 918",60,700,30),("LEE GAON",60,900,34)],num:D,exp:"07/29",cvc:"918"),
 .init(name:"새: 뒷면 한 줄에 다",w:1000,h:630,items:[("농협카드 올바른",60,50,40),("4111 1111 1111 1111  04/28  CVC 602",60,330,42),("분실신고 1644-4000",60,560,24)],num:V,exp:"04/28",cvc:"602"),
 .init(name:"새: EXPIRES END",w:1000,h:630,items:[("TRAVEL WALLET",60,50,44),("5105 1051 0510 5100",80,300,58),("EXPIRES END 11/31",80,420,30),("SECURITY CODE 407",560,420,30),("KIM NARAE",80,520,36)],num:M2,exp:"11/31",cvc:"407"),
 .init(name:"새: 번호 밑 이름표",w:1000,h:630,items:[("카카오뱅크 프렌즈 체크카드",60,50,40),("5555 5555 5555 4444",80,280,56),("02/30",80,400,38),("유효기간",80,450,22),("719",400,400,38),("CVC",400,450,22)],num:M,exp:"02/30",cvc:"719"),
 .init(name:"새: 네 토막 넓게",w:1000,h:630,items:[("토스뱅크 카드",60,50,40),("4111",60,300,52),("1111",290,300,52),("1111",520,300,52),("1111",750,300,52),("EXP. 08/32",60,420,32),("CVV 550",520,420,32)],num:V,exp:"08/32",cvc:"550"),
 .init(name:"새: 아멕스 세 줄",w:630,h:1000,items:[("AMEX GOLD CARD",60,60,40),("3782 822463 10005",60,420,48),("EXP 05/28",60,560,32),("CID 7310",360,560,32)],num:A,exp:"05/28",cvc:"7310"),
]
let third:[Card]=[
 .init(name:"셋: 가운데 정렬 뒷면",w:1000,h:630,items:[("IBK기업은행 카드",340,60,36),("5105 1051 0510 5100",240,250,50),("유효기간 01/31",240,340,30),("보안코드(CVC) 285",560,340,30),("PARK SORI",400,420,32),("www.example.com 1566-2566",300,560,22)],num:M2,exp:"01/31",cvc:"285"),
 .init(name:"셋: 세로 네 줄 왼쪽 위",w:630,h:1000,items:[("4111",50,60,70),("1111",50,150,70),("1111",50,240,70),("1111",50,330,70),("VALID THRU 09/30",50,450,30),("CVC 640",50,500,30),("하이카드",50,880,40)],num:V,exp:"09/30",cvc:"640"),
 .init(name:"셋: 번호 앞면 날짜 옆",w:1000,h:630,items:[("새마을금고 체크카드",60,50,40),("6011-1111-1111-1117",80,300,56),("12/30",80,390,40),("CHOI DAON",300,395,36),("393",860,300,36)],num:D,exp:"12/30",cvc:"393"),
 .init(name:"셋: MONTH YEAR 위 이름표",w:1000,h:630,items:[("GLOBAL CARD",60,50,44),("5555 5555 5555 4444",80,280,60),("MONTH / YEAR",80,380,20),("03/29",80,410,40),("CVV2",400,380,20),("812",400,410,40)],num:M,exp:"03/29",cvc:"812"),
 .init(name:"셋: CVC 없는 앞면",w:1000,h:630,items:[("현대카드 M",60,50,44),("4111 1111 1111 1111",80,320,60),("08/31",80,420,40),("SINCE 2019",400,420,30)],num:V,exp:"08/31",cvc:""),
]
let pool = cards + unseen + third
let looks:[(String,NSColor,NSColor)]=[("흰 카드",.white,.black),("검은 카드",NSColor(white:0.12,alpha:1),NSColor(white:0.85,alpha:1)),("은색 흐린 글씨",NSColor(white:0.72,alpha:1),NSColor(white:0.45,alpha:1))]
let ci=CIContext()
func draw(_ c:Card,_ bg:NSColor,_ fg:NSColor)->CGImage{
 let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:c.w+300,pixelsHigh:c.h+300,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
 NSGraphicsContext.current=NSGraphicsContext(bitmapImageRep:rep); let H=CGFloat(c.h+300)
 NSColor(red:0.35,green:0.27,blue:0.2,alpha:1).setFill(); NSRect(x:0,y:0,width:CGFloat(c.w+300),height:H).fill()
 bg.setFill(); NSBezierPath(roundedRect:NSRect(x:150,y:150,width:c.w,height:c.h),xRadius:30,yRadius:30).fill()
 for (s,x,y,f) in c.items{ (s as NSString).draw(at:NSPoint(x:150+x,y:H-150-y-f*1.2),withAttributes:[.font:NSFont.systemFont(ofSize:f,weight:.medium),.foregroundColor:fg]) }
 return rep.cgImage! }
func warp(_ g:CGImage,_ deg:Double,_ blur:Double,_ quarter:Bool)->CGImage{ var i=CIImage(cgImage:g).applyingGaussianBlur(sigma:blur).cropped(to:CGRect(x:0,y:0,width:g.width,height:g.height)); i=i.transformed(by:CGAffineTransform(rotationAngle:(deg + (quarter ? 90:0)) * .pi/180)); return ci.createCGImage(i,from:i.extent)! }
let conds:[(String,Double,Double,Bool)]=[("똑바로",0,0,false),("기울임",4,0.8,false),("흐림",-2,1.8,false),("옆으로 누움",0,0.5,true),("거꾸로",180,0.5,false),("반대로 누움",180,0.5,true)]
var miss:[String:[String]]=[:],good=[0,0,0],need=[0,0,0],wrong=0,total=0,all=0,worst=0.0; var byCond:[String:(Int,Int)]=[:]
for c in pool{ for l in looks{ let g=draw(c,l.1,l.2); for k in conds{
 let t=Date(); let s=PhotoReader.read(warp(g,k.1,k.2,k.3),orientation:.up).card; worst=max(worst,-t.timeIntervalSinceNow)
 let got=[(s?.number ?? "").filter(\.isNumber),s?.expiry ?? "",s?.cvc ?? ""],want=[c.num,c.exp,c.cvc]; total+=1; var ok=true
 for j in 0..<3{ if want[j].isEmpty{ if !got[j].isEmpty{ wrong+=1; ok=false; miss[c.name,default:[]].append("없는 \(["번호","기간","CVC"][j]) 지어냄 \(got[j]) [\(l.0)/\(k.0)]") }; continue }
  need[j]+=1; if got[j]==want[j]{good[j]+=1}else{ ok=false; if !got[j].isEmpty{wrong+=1}; miss[c.name,default:[]].append("\(["번호","기간","CVC"][j]) \(got[j].isEmpty ? "없음":"틀림 "+got[j]) [\(l.0)/\(k.0)]") } }
 if ok{all+=1}; let b=byCond[k.0] ?? (0,0); byCond[k.0]=(b.0+(ok ? 1:0),b.1+1) } } }
print("전부 맞음 \(all)/\(total)  번호 \(good[0])/\(need[0])  기간 \(good[1])/\(need[1])  CVC \(good[2])/\(need[2])  틀린 값 \(wrong)  가장 오래",String(format:"%.1fs",worst))
print(byCond.map{"\($0.key) \($0.value.0)/\($0.value.1)"}.sorted())
for (k,v) in miss.sorted(by:{$0.value.count>$1.value.count}){ print("-",k,v.count); v.prefix(4).forEach{print("    ",$0)} }
if wrong > 0 || all * 100 < total * 95 { print("❌ 틀린 값이 있거나 95% 에 못 미친다"); exit(1) }
print("✅ 통과")

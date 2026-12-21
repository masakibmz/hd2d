// Usage: node tools/verify/sky_album.cjs <HDSHOTS> [reference-dir] [before-dir]
// Native game readbacks remain in 原图. The gallery uses full-size WebP copies.
// Neither the source reference material nor an image editor is needed to view it.
const fs = require('node:fs')
const {join, resolve} = require('node:path')
const sharp = require('sharp')
const {createCanvas, loadImage, GlobalFonts} = require('@napi-rs/canvas')
const [input, reference, before] = process.argv.slice(2)
if (!input) throw Error('Pass HDSHOTS as the first argument')
const root = resolve(__dirname, '../..')
const out = join(root, '实机照片/R12_御剑/剑阵')
const originals = join(out, '原图')
const small = join(out, '图')
for (const dir of [originals, small]) fs.mkdirSync(dir, {recursive:true})
GlobalFonts.registerFromPath(join(root,'assets/fonts/LXGWWenKaiTC-Regular.ttf'), 'Kai')
GlobalFonts.registerFromPath(join(root,'assets/fonts/MaShanZheng-Regular.ttf'), 'Brush')
const ink = '#172f30', ember = '#9d392a', paper = '#f3efe3'
const wing = ['N','NE','E','SE','S','SW','W','NW']
const heading = ['北','东北','东','东南','南','西南','西','西北']
const game = id => join(input, id+'.png')
const phase = [
  ['起势 · 细剑成笼','fall0_480'], ['落剑 · 直坠入阵','fall0_682'],
  ['停顿 · 破石绕锋','fall0_868'], ['收势 · 碎晶散开','break0']
]
function page(w,h,title,subtitle) {
  const canvas = createCanvas(w,h)
  const c = canvas.getContext('2d')
  c.fillStyle = paper
  c.fillRect(0,0,w,h)
  c.fillStyle = ember
  c.fillRect(44,41,66,66)
  label(c,77,90,'剑',45,paper,'center','Brush')
  label(c,137,92,title,54,ink,'left','Brush')
  label(c,w-45,87,subtitle,25,ink,'right')
  c.fillStyle = '#adab92'
  c.fillRect(44,131,w-88,2)
  return {canvas,c}
}
function label(c,x,y,text,size=24,color=ink,align='left',family='Kai') {
  c.font = size+'px '+family
  c.textAlign = align
  c.fillStyle = color
  c.fillText(text,x,y)
}
async function picture(c,source,x,y,w,h) {
  const img = await loadImage(source)
  const scale = Math.min(w/img.width,h/img.height)
  const cw=img.width*scale, ch=img.height*scale
  c.imageSmoothingEnabled = true
  c.imageSmoothingQuality = 'high'
  c.drawImage(img,x+(w-cw)/2,y+(h-ch)/2,cw,ch)
}
async function save(canvas,name) {
  fs.writeFileSync(join(out,name+'.jpg'),await canvas.encode('jpeg',95))
}
async function grid(name,title,subtitle,rows) {
  const {canvas,c} = page(2192,168+rows.length/2*518,title,subtitle)
  for (let i=0;i<rows.length;i++) {
    const x=44+(i%2)*1064,y=145+Math.floor(i/2)*518
    label(c,x,y+41,rows[i][0],31,ember)
    await picture(c,game(rows[i][1]),x,y+57,1040,439)
  }
  await save(canvas,name)
}
async function compare(name,title,items,old=false) {
  const {canvas,c}=page(2072,225+items.length*456,title,old?'同一练习场 · 同一输入与时点':'左侧选帧取自《鸣潮》清宵战斗演示')
  label(c,44,181,old?'改前  /  破风两响':'参考  /  清宵',28,ink)
  label(c,1001,181,'实机  /  槐渡问剑 · 听潮坪',28,ink)
  for (let i=0;i<items.length;i++) {
    const [a,b,note]=items[i]
    const y=199+i*456
    const x=old?44:101, width=old?925:812
    const left=old?join(before,a+'.png'):a==='实机'?game('fall0_1045'):join(reference,fs.readdirSync(reference).find(f=>f.startsWith(a+'_')))
    await picture(c,left,x,y,width,388)
    await picture(c,game(b),1001,y,1027,388)
    label(c,47,y+429,(old?'':a+'    ')+note,29,ember)
    c.fillStyle='#c9c4af'
    c.fillRect(44,y+448,1984,1)
  }
  await save(canvas,name)
}
async function overview() {
  const ids=fs.readdirSync(reference).filter(f=>f.startsWith('总览_') && f.endsWith('.jpg')).sort()
  if (ids.length!==3) throw Error('Expected three overview sheets')
  const pair=[['trail0','fall0_480'],['fall0_682','fall0_868'],['wing_SE','wing_N']]
  const {canvas,c}=page(2592,2980,'三张总览   运镜与排布','左侧为《鸣潮》清宵战斗演示总览    /    右侧为听潮坪实机')
  for (let i=0;i<ids.length;i++) {
    const y=153+940*i
    label(c,44,y+31,ids[i].slice(0,-4).replace('_','  '),28,ember)
    await picture(c,join(reference,ids[i]),44,y+46,1520,874)
    label(c,1592,y+31,['化线出手与成阵','落剑与停顿','肩背扇形'][i],28,ember)
    for (let j=0;j<2;j++) await picture(c,game(pair[i][j]),1592,y+46+443*j,956,429)
  }
  await save(canvas,'03_三张总览对照')
}
async function main() {
  for (const file of fs.readdirSync(input).filter(f=>f.endsWith('.png'))) {
    const image=sharp(join(input,file))
    const {width,height}=await image.metadata()
    if (width!==1920 || height!==810) throw Error('Bad readback '+file)
    fs.copyFileSync(join(input,file),join(originals,file))
    if (!['chase0.png','chase1.png','chase2.png','clear.png'].includes(file))
      await image.webp({quality:95,effort:4}).toFile(join(small,file.replace('.png','.webp')))
  }
  await grid('05_八向悬剑','听鸣   八向悬剑','青萍  /  三刃已亮  /  原生画面近景',wing.map((d,i)=>[heading[i]+'  ·  '+d,'wing_'+d]))
  await grid('06_一剑开天','一剑开天   四段','青萍  /  按 3 收势  /  实战镜头',phase)
  if (reference) {
    await compare('01_悬剑对照','从肩背到剑尖',[
      ['05','wing_E','剑柄靠肩，剑尖从衣袖后探出。'],
      ['08','wing_SE','此帧是人物近景，扇形另见总览。实机朝斜下，三锋仍向外上方。'],
      ['06','edge2','第二刃亮起，两道细弦连到握剑手。'],
      ['01','trail0','离肩后，光尾沿飞剑经过的位置弯曲。']
    ])
    await compare('02_开天对照','从结阵到碎剑',[
      ['03','fall0_480','以落点为圆心，石面先见阵纹。'],
      ['02','fall0_550','细剑依次插地，剑笼在人物身前与身后合拢。'],
      ['04','fall0_682','长线先入画，巨剑随后触地。'],
      ['07','fall0_868','剑尖入石，裂纹与石刺从接触处向外展开。'],
      ['06','fall0_932','两道光带错开上升，依次绕过剑脊。'],
      ['实机','break0','左侧为碎剑白闪，右侧为晶片散开。剑阵与压暗一起淡出。']
    ])
    await overview()
  }
  if (before) await compare('04_改前改后','改前与改后',[
    ['wing_S','wing_S','正前方蓄力'],['wing_SE','wing_SE','斜下蓄力'],
    ['fall0_480','fall0_480','起势中的落点'],['fall0_868','fall0_868','顿帧后的剑身']
  ],true)
}
main().catch(err=>{console.error(err); process.exitCode=1})

/**
 * Run with node tools/sprites/bake.mjs from the Godot project root.
 * The PNG and standard SpriteFrames resource are the only runtime assets.
 * Replacing a PNG of the same layout never requires running this program.
 */
import {Sheet} from "./raster.mjs";
import {draw,SIZE,SOLE} from "./paint.mjs";
import {clips,faces} from "./poses.mjs";
import {mkdirSync,writeFileSync} from "node:fs";
import {join} from "node:path";

const columns=8;
const speed={idle:10,ready:10,walk:12,close:12,run:13,full:10,dodge:14,guard:10,kneel:10,sit:10,release:13};
for(const role of ["hero","rival"]){
  const root="assets/sprites/"+role;
  mkdirSync(root,{recursive:true});
  const name=role+"_wuxia.png";
  const sheet=new Sheet(SIZE*columns*faces.length,clips.length*SIZE);
  const resources=[],animations=[],anchors=[],index=[];
  for(let row=0;row<clips.length;row++){
    const [key,n,loop=false]=clips[row],fps=speed[key.replace("_armed","")]??12;
    index.push([row,key,n,fps,loop]);
    for(let f=0;f<faces.length;f++){
      const id=key+"_"+faces[f],frames=[],marks=[];
      for(let j=0;j<n;j++){
        const {pic,marks:m}=draw(key,j,f,role==="rival");
        if(pic.outside||pic.data.slice(SIZE*SOLE[1]).some(Number)||!pic.data.slice(SIZE*(SOLE[1]-1),SIZE*SOLE[1]).some(Number))
          throw Error([role,id,j,"outside cell or incorrect sole"].join(" "));
        const x=(f*columns+j)*SIZE,y=row*SIZE;
        sheet.blit(pic,x,y);
        const label=id+"_"+j;
        resources.push(['[sub_resource type="AtlasTexture" id="'+label+'"]',
          'atlas = ExtResource("1_art")','region = Rect2('+[x,y,SIZE,SIZE].join(", ")+')','filter_clip = true'].join("\n"));
        frames.push('{"duration": 1.0, "texture": SubResource("'+label+'")}');
        marks.push(...m.hand,...m.tip,...m.off,...m.feet.flat(),...m.hip);
      }
      animations.push('{\n"frames": ['+frames.join(",\n")+'],\n"loop": '+loop+',\n"name": &"'+id+'",\n"speed": '+fps+'.0\n}');
      anchors.push('&"'+id+'": PackedInt32Array('+marks.join(", ")+')');
    }
  }
  sheet.save(join(root,name));
  writeFileSync(join(root,"frames.tres"),[
    '[gd_resource type="SpriteFrames" load_steps='+(resources.length+2)+' format=3]',
    '[ext_resource type="Texture2D" path="res://'+root+'/'+name+'" id="1_art"]',
    ...resources,'[resource]','animations = ['+animations.join(", ")+']',
    'metadata/sole = Vector2i('+SOLE.join(", ")+')',
    'metadata/marks = {\n'+anchors.join(",\n")+'\n}\n'
  ].join("\n\n"));
  console.log(role,resources.length,"cels",animations.length,"animations at",sheet.w,"x",sheet.h);
  const manifest={image:name,size:[SIZE,SIZE],pivot:SOLE,columns:{front:0,side:8,back:16},left:"flip_h(side)",
    fields:["row","clip","cells","fps","loop"],clips:index};
  writeFileSync(join(root,"layout.json"),JSON.stringify(manifest,null,2)+"\n");
}

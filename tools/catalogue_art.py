"""Export owned masters into native inventory sizes and measured armament frames."""
from pathlib import Path
import argparse,hashlib,io,json,os,subprocess,xml.etree.ElementTree as E
from PIL import Image,ImageOps
ROOT=Path(__file__).resolve().parents[1]
SOURCE=ROOT/'assets-source/0.5'
def digest(data):return hashlib.sha256(data).hexdigest()
def affine(image,size,source,target,breadth=1.0):
    (x0,y0),(x1,y1)=source;(u0,v0),(u1,v1)=target
    x,y=x1-x0,y1-y0;u,v=u1-u0,v1-v0;den=x*x+y*y
    a,b=(u*x+v*y)/den,(v*x-u*y)/den
    # Widen across the weapon's axis, keeping both grip/tip anchors fixed.
    # A uniform canvas resize misses thin shafts, heads and curved limbs.
    norm=u*u+v*v
    xx,xy,yy=(u*u+breadth*v*v)/norm,(1-breadth)*u*v/norm,(v*v+breadth*u*u)/norm
    aa,ab,ba,bb=xx*a+xy*b,-xx*b+xy*a,xy*a+yy*b,-xy*b+yy*a
    tx,ty=u0-aa*x0-ab*y0,v0-ba*x0-bb*y0
    det=aa*bb-ab*ba;scale=8
    sampled=image.transform((size[0]*scale,size[1]*scale),Image.Transform.AFFINE,
        (bb/det/scale,-ab/det/scale,(ab*ty-bb*tx)/det,-ba/det/scale,aa/det/scale,(ba*tx-aa*ty)/det),Image.Resampling.BICUBIC)
    return sampled.resize(size,Image.Resampling.LANCZOS)

def armament(image,config):
    attributes=dict(config['metadata']);size=tuple(config['size'])
    if 'source' not in config:return fitted(image,size),attributes
    source=config['source'];target=[list(p) for p in config['target']]
    calibration=config.get('calibration',{})
    length=calibration.get('length',1.0);breadth=calibration.get('breadth',1.0)
    if not .5<=length<=2.0 or not .5<=breadth<=3.0:raise ValueError('Invalid armament calibration')
    anchor=target[1]
    target[0]=[anchor[i]+(target[0][i]-anchor[i])*length for i in range(2)]
    # Overscan, then trim to the native frame or the complete new silhouette.
    # Frame bounds move with the crop, preserving the actual hand position.
    margin=128
    shifted=[[x+margin,y+margin] for x,y in target]
    expanded=affine(image,(size[0]+margin*2,size[1]+margin*2),source,shifted,breadth)
    bounds=expanded.getchannel('A').point(lambda a:255 if a>=8 else 0).getbbox()
    if bounds is None:raise ValueError('Empty armament export')
    left=min(margin,max(0,bounds[0]-2));top=min(margin,max(0,bounds[1]-2))
    right=max(margin+size[0],min(expanded.width,bounds[2]+2));bottom=max(margin+size[1],min(expanded.height,bounds[3]+2))
    if bounds[0]<2 or bounds[1]<2 or bounds[2]>expanded.width-2 or bounds[3]>expanded.height-2:raise ValueError('Armament exceeds overscan')
    attributes['left']=str(int(attributes['left'])+left-margin)
    attributes['top']=str(int(attributes['top'])+top-margin)
    attributes['right']=str(int(attributes['left'])+right-left)
    attributes['bottom']=str(int(attributes['top'])+bottom-top)
    return expanded.crop((left,top,right,bottom)),attributes
def fitted(image,size,angle=0):
    bounds=image.getchannel('A').point(lambda a:255 if a>=16 else 0).getbbox()
    picture=image.crop(bounds)
    if angle:picture=picture.rotate(angle,resample=Image.Resampling.BICUBIC,expand=True)
    picture.thumbnail((size[0]-4,size[1]-4),Image.Resampling.LANCZOS)
    result=Image.new('RGBA',size);result.alpha_composite(picture,((size[0]-picture.width)//2,(size[1]-picture.height)//2));return result
def main():
    p=argparse.ArgumentParser();p.add_argument('command',choices=['export','check']);p.add_argument('--brusher',type=Path);args=p.parse_args()
    config=json.loads((SOURCE/'exports.json').read_text(encoding='utf-8'));records=[];sprites=[]
    metadata=E.Element('brush',{'name':'gfx/oe_050.png','version':'17'})
    def emit(path,image,master):
        dest=ROOT/path;buffer=io.BytesIO();image.save(buffer,format='PNG');data=buffer.getvalue()
        if not dest.resolve().is_relative_to(ROOT/'mod') and not dest.resolve().is_relative_to(SOURCE/'sprites'):raise ValueError('Export leaves owned asset folders')
        if args.command=='export':dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)
        elif dest.read_bytes()!=data:raise ValueError('Art export drift: '+str(path))
        records.append(dict(file=path,sha256=digest(data),size=list(image.size),master=master,master_sha256=digest((ROOT/master).read_bytes())))
    for row in config['assets']:
        master='assets-source/0.5/'+row.get('master','masters/'+row['id']+'.png');image=Image.open(ROOT/master).convert('RGBA')
        if image.getchannel('A').getextrema()[0]!=0:raise ValueError('Master lacks actual transparency')
        stem='mod/gfx/ui/items/old_exchange/'+row['id']
        emit(stem+'_70x70.png',fitted(image,(70,70),143 if row['category']=='weapon' else 0),master)
        if 'armament' in row:
            emit(stem+'.png',fitted(image,(70,140),159 if row['category']=='weapon' else 0),master)
            a=row['armament'];armament_master='assets-source/0.5/'+a['master'] if 'master' in a else master
            armament_image=Image.open(ROOT/armament_master).convert('RGBA') if armament_master!=master else image
            result,attributes=armament(armament_image,a)
            name='icon_oe_'+row['id'];path='assets-source/0.5/sprites/'+name+'.png';emit(path,result,armament_master);sprites.append(ROOT/path)
            attributes.update(id=name,img=name+'.png',ic='FFFFFFFF');E.SubElement(metadata,'sprite',attributes)
    xml=E.tostring(metadata,encoding='unicode')+'\n';target=SOURCE/'sprites/metadata.xml'
    if args.command=='export':target.parent.mkdir(parents=True,exist_ok=True);target.write_text(xml,encoding='utf-8',newline='\n')
    elif target.read_text(encoding='utf-8')!=xml:raise ValueError('Brush metadata drift')
    if args.command=='export':
        if args.brusher is None:p.error('--brusher required for atlas packing')
        (ROOT/'mod/brushes').mkdir(exist_ok=True)
        run=subprocess.run([str(args.brusher.resolve()),'pack','--gfxPath',str(ROOT/'mod'),str(ROOT/'mod/brushes/oe_050.brush'),str(SOURCE/'sprites')],capture_output=True,text=True,env={**os.environ,'COMPLUS_OnlyUseLatestCLR':'1'},timeout=120)
        if run.returncode:raise ValueError(run.stdout+run.stderr)
    manifest=dict(schema=1,human_approval=False,tool='built-in image_gen',config_sha256=digest((SOURCE/'exports.json').read_bytes()),assets=records,
        packed={str(p.relative_to(ROOT)).replace('\\','/'):digest(p.read_bytes()) for p in [target,*sprites,ROOT/'mod/brushes/oe_050.brush',ROOT/'mod/gfx/oe_050.png']})
    path=SOURCE/'production-manifest.json'
    if args.command=='export':path.write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf-8')
    else:
        saved=json.loads(path.read_text(encoding='utf-8'));saved.pop('prompts_sha256',None)
        if saved!=manifest:raise ValueError('Art provenance drift')
    print('CATALOGUE ART PASS',len(config['assets']),'masters,',len(records),'exports,',len(sprites),'measured native armaments; human acceptance pending')
if __name__=='__main__':main()

"""Compare shipped tactical silhouettes to measured parent geometry, no game files."""
from pathlib import Path
import json, math, xml.etree.ElementTree as E
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]

def silhouette(image):
    points=[(x,y) for y in range(image.height) for x in range(image.width) if image.getpixel((x,y))[3]>=64]
    count=len(points)
    if not count:raise ValueError('Empty silhouette')
    mx=sum(x for x,y in points)/count;my=sum(y for x,y in points)/count
    xx=sum((x-mx)**2 for x,y in points)/count;yy=sum((y-my)**2 for x,y in points)/count
    xy=sum((x-mx)*(y-my) for x,y in points)/count
    angle=.5*math.atan2(2*xy,xx-yy)
    projected=[x*math.cos(angle)+y*math.sin(angle) for x,y in points]
    return max(projected)-min(projected),count

def main():
    source=ROOT/'assets-source/0.5'
    requirements=json.loads((source/'geometry-reference.json').read_text(encoding='utf-8'))
    metadata={s.get('id'):s.attrib for s in E.parse(source/'sprites/metadata.xml').getroot()}
    for row in requirements['weapons']:
        key='icon_oe_'+row['id'];image=Image.open(source/'sprites'/(key+'.png')).convert('RGBA')
        info=metadata[key]
        assert image.size==(int(info['right'])-int(info['left']),int(info['bottom'])-int(info['top'])),key
        length,area=silhouette(image)
        assert row['length_ratio'][0]<=length/row['native_length']<=row['length_ratio'][1],(key,'length',length/row['native_length'])
        assert row['area_ratio'][0]<=area/row['native_area']<=row['area_ratio'][1],(key,'area',area/row['native_area'])
    print('ART GEOMETRY PASS',len(requirements['weapons']),'normal-scale silhouettes; native visual review remains separate')

if __name__=='__main__':main()

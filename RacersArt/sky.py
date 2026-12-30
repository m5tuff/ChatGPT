"""Upper hemisphere panorama plus a small skirt below the ocean horizon."""
from pathlib import Path
import numpy as np
from PIL import Image

root=Path(__file__).resolve().parents[1]/'GodotRacers'
w,h=8192,2048
angle=np.arange(w)*2*np.pi/w
alt=np.linspace(np.pi/2,-.08,h)[:,None]

def sat(x):return np.clip(x,0,1)
def mix(a,b,t):return np.array(a)+(np.array(b)-a)*t[:,:,None]

# Only synthesise billows and coastlines in the visible lower sky.
rgb=np.broadcast_to(mix([188,230,255],[17,93,207],sat(alt*1.65)**.48),(h,w,3)).copy()
sky=rgb[-850:]
y=alt[-850:]
clouds=np.random.default_rng(42)
def texture(n):
    field=clouds.normal(size=(n//8,n)).astype('f')
    padded=np.pad(field,((0,0),(2,2)),mode='wrap')
    pad=2*w//n
    return np.asarray(Image.fromarray(padded).resize((w+2*pad,len(y)),Image.Resampling.BICUBIC))[:,pad:-pad]
noise=sum(texture(128<<i)*.59**i for i in range(6))
# Layer warm scalloped tops over cool, flatter rain shadows.
banks=[(4.641,.192,.119),(4.795,.183,.048),(4.971,.202,.11)]
# Sunberry faces west. Add the high clouds here without reseeding other horizons.
banks.extend([(2.593,.177,.125),(2.77,.16,.086),(2.99,.224,.098),(3.25,.182,.128)])
# High banks bracket the open channel and the campus construction skyline.
banks.extend([(.094,.043,.194),(.264,.028,.075),(.862,.039,.127),
              (3.53,.14,.123),(3.86,.19,.185),(4.36,.108,.14),
              (3.17,.302,.13),(3.51,.345,.098),(3.87,.246,.13),(.008,.181,.17)])
west=sat((.87-abs(angle-2.88))*5)[None,:]*sat(y*5)
sky[:]=mix(sky,sky*[.56,.86,1.075],west)
# A little more blue overhead and a sunlit eastern horizon.
sky[:]=mix(sky,sky*[.73,.956,1.055],(1-west)*sat(y*5.2))
for count,base,size,local in [(42,.028,.058,False),(19,.071,.105,False),
                             (10,.144,.158,False),(len(banks),.19,.107,True)]:
    distance=np.full(noise.shape,-1.,dtype='f')
    shade=np.zeros_like(distance)
    # Local high cumulus over the north pass. Keep the coastal sky seed intact.
    for j in range(count):
        if local and j==3:
            ridge_state=clouds.bit_generator.state
        center=(j+.37)*2*np.pi/count
        scale=clouds.uniform(.52,1.3)*size
        floor=base*clouds.uniform(.42,1.12)
        if local:
            center,floor,scale=banks[j]
        for k in range(19):
            u=clouds.uniform(-1.35,1.35)
            x=center+scale*u
            radius=scale*clouds.uniform(.15,.55)*(1-.29*abs(u))
            z=floor+scale*clouds.uniform(.06,.68)*max(.12,1-abs(u))
            cols=np.arange(int((x-radius*1.8)*w/(2*np.pi)),int((x+radius*1.8)*w/(2*np.pi)))
            rows=slice(np.searchsorted(-y[:,0],-z-radius*1.3),np.searchsorted(-y[:,0],-z+radius*1.3))
            dx=(cols*2*np.pi/w-x)/(radius*1.34)
            dy=(y[rows]-z)/radius
            idx=(rows,cols%w)
            d=(1-np.sqrt(dx*dx+dy*dy))*radius
            if not local or j < 3:
                d=np.minimum(d,(y[rows]-floor)*1.5+.08*d)
            tone=.34+.59*dy-.28*dx+.22*sat((y[rows]-floor)/scale)
            blend=sat(.5+(d-distance[idx])/(size*.11))
            shade[idx]+=blend*(tone-shade[idx])
            distance[idx]=np.maximum(distance[idx],d)
    # Fluff up the rim, breaking up the flat cloud bases.
    d=distance+noise*size*.051
    rim=sat(1-d/.006)*sat(shade*2)
    # Blue occlusion between lobes, warm sunlit edges and blown vapour.
    under=sat((base-y+.03)*6)*.035
    color=mix([123,165,227],[255,252,242],sat(shade+.055+rim*.52+noise*.109-under))
    color+=sat(.4+noise*.43)[:,:,None]*[6,6,9]
    sky[:]=mix(sky,color,sat(d*490+.5)*sat((y-.002)*52))

# High streaks, with room for clear blue negative space.
# Stretch a coarse noise field horizontally into wind-swept ribbons.
cirrus=texture(128)
for span in (12,24,48,96):
    cirrus=.5*(cirrus+np.roll(cirrus,(3,span),axis=(0,1)))
sky[:]=mix(sky,[240,250,255],sat((cirrus-.28)*.21)*sat((y-.09)*5))
clouds.bit_generator.state=ridge_state
# Asymmetric ridges with overlapping flanks and broken sunlit rock strata.
for center,span,height,base in [
    (.975,.145,.081,[82,142,201]),(.941,.155,.037,[54,110,158]),
    (.119,.21,.061,[100,166,218]),(-.008,.284,.112,[67,132,174]),
    (.088,.228,.029,[53,119,150]),
    (2.12,.24,.086,[111,167,210])]:
    u=((angle-center+np.pi)%(2*np.pi)-np.pi)/span
    crest=np.interp(u,[-1,-.82,-.49,-.37,-.16,.09,.19,.5,.69,.83,1],
                    [-.2,.09,.34,.58,.49,1,.91,.35,.45,.12,-.2])
    for freq in [22,49,93,187,361]:
        crest+=np.sin(u*freq+clouds.uniform(0,6))*1.62/freq
    profile=height*crest-.064*sat((abs(u)-.69)/.36)**2
    columns=np.flatnonzero((profile>-.06)&(abs(u)<1))
    depth=profile[columns]-y
    rock=noise[:,columns]
    # Folded spurs below each summit break up the vertical rock faces.
    along=u[columns]
    folds=along+depth*(.83+np.sin(16*along)*.72)+rock*.004
    facets=np.sin(26*folds+y*95+rock*.56)+np.sin(95*folds-y*124)
    facets+=np.sin(178*u[columns]+y*240+rock*.31)
    light=facets*4+rock*3+sat(1-depth*220)*10
    shelf=depth-.012*np.sin(10*along)+.002*rock
    grass=sat(np.sin(145*shelf)+.4+rock*.23)
    sunward=sat(np.cos(22*folds)+.28)
    light+=sunward*grass*20
    land=np.array(base)+light[:,:,None]*[1.2,1,.55]
    land+=grass[:,:,None]*[2,14,-7]
    haze=.56*sat(1-y/.048)
    sky[:,columns]=mix(sky[:,columns],mix(land,[152,203,240],haze),sat(depth*900))
Image.fromarray(rgb.clip(0,255).astype('uint8')).save(root/'summer.jpg',quality=96)

# Preserve the original water seed independently of the sky generator.
rng=np.random.default_rng(413)
for i in range(7):
    rng.standard_normal((16<<i,32<<i))
rng.uniform(0,6,25)
def field(n):
    a=rng.standard_normal((n//2,n)).astype('f')
    a=np.pad(a,((0,0),(2,2)),mode='wrap')
    return np.asarray(Image.fromarray(a).resize((w+4*w//n,h),Image.Resampling.BICUBIC))[:,2*w//n:-2*w//n]
# Tileable water microstructure, shared across both scrolling wave layers.
w,h=256,256
waves=sum(field(16<<i)*.76**i for i in range(4))
Image.fromarray(np.clip(128+waves*36,0,255).astype('uint8')).save(Path(__file__).resolve().parents[1]/'GodotRacers'/'ripples.png')

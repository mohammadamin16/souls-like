#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <random>
#include <vector>
constexpr int W=4096,H=288,D=72;
constexpr float S=.25f, SY=.275f, SZ=.9f, Y0=-15;
template<class T> T sat(T x){return std::clamp(x,T(0),T(1));}
float hash(int x,int y,int z){uint32_t h=uint32_t(x)*3271558573u^uint32_t(y)*590626039u^uint32_t(z)*1589425403u;h^=h>>15;h*=2246822519u;return (h^(h>>13))*(1.f/4294967296.f);}
float lerp(float a,float b,float t){return a+(b-a)*t;}
float noise(float x,float y,float z){
 int i=floorf(x),j=floorf(y),k=floorf(z);x-=i;y-=j;z-=k;
 x=x*x*(3-2*x);y=y*y*(3-2*y);z=z*z*(3-2*z);
 float row[2];
 for(int a=0;a<2;a++)row[a]=lerp(lerp(hash(i,j,k+a),hash(i+1,j,k+a),x),lerp(hash(i,j+1,k+a),hash(i+1,j+1,k+a),x),y);
 return lerp(row[0],row[1],z);
}
size_t idx(int x,int y,int z){return (size_t(y)*W+(x+W)%W)*D+z;}
int main(int argc,char**argv){
 if(argc!=2){std::fprintf(stderr,"Usage: bake_cloud_volume OUTPUT.ppm\n");return 2;}
 std::vector<float> volume(W*H*D,-99);
 std::mt19937 gen(883121);auto rnd=[&](float a,float b){return std::uniform_real_distribution<float>(a,b)(gen);};
 auto sphere=[&](float cx,float cy,float cz,float rx,float ry,float rz){
  for(int y=std::max(0,(int)((cy-ry-6-Y0)/SY));y<std::min(H,(int)((cy+ry+6-Y0)/SY)+1);y++){
   float dy=(y*SY+Y0-cy)/ry;
   for(int x=(int)((cx-rx-11)/S);x<=(int)((cx+rx+11)/S);x++){
    float dx=(x*S-cx)/rx,dd=dx*dx+dy*dy;
    if(dd>2.8)continue;
    for(int z=std::max(0,(int)((cz-rz-9)/SZ));z<std::min(D,(int)((cz+rz+9)/SZ)+1);z++){
      float dz=(z*SZ-cz)/rz;float dist=(1-sqrtf(dd+dz*dz))*std::min(ry,rz);
      auto& v=volume[idx(x,y,z)];v=std::max(dist,v);
    }
   }
  }
 };
 for(int group=0;group<45;group++){
  float cx=(group+.4f)*1024/45+rnd(-6,6),cz=rnd(18,43);
  float right=expf(-powf((cx-946)/44,2)),center_gap=expf(-powf(std::min(cx,1024-cx)/27,2));
  float tall=rnd(7,14)+right*10-center_gap*6 +4*sinf(cx*.037);
  for(int i=0;i<10;i++){
   float x=cx+rnd(-19,19),z=cz+rnd(-12,10),r=rnd(.43,1)*tall;
   float y=-2 + (1-std::min(1.f,fabsf(x-cx)/25))*tall*.42 + rnd(-4.8,5);
   sphere(x,y,z,r*rnd(.9,1.7),r,r*rnd(.75,1.08));
   for(int j=0;j<3;j++){float rr=r*rnd(.35,.59);sphere(x+rnd(-.89,.89)*r,y+rnd(.05,.9)*r,z+rnd(-.83,.60)*r,rr*1.07,rr,rr);}
  }
 }
 for(int y=0;y<H;y++)for(int x=0;x<W;x++)for(int z=0;z<D;z++){
  float &v=volume[idx(x,y,z)];if(v<-5.7){v=0;continue;}
  float xx=x*S,yy=y*SY+Y0,zz=z*SZ;
  // Sample with a slight curl to break up spherical profiles at several scales.
  auto erosion=[&](float ax){float bend=noise(ax*.037,yy*.042,zz*.044)*5.2;
   return 9*(noise((ax+bend)*.115,yy*.11,zz*.108)-.5)
          +4*(noise(ax*.234,yy*.223,zz*.233)-.5)
          +1.8*(noise(ax*.51,yy*.58,zz*.56)-.5)+.75*(noise(ax*1.15,yy*1.15,zz*1.2)-.5);};
  float n=erosion(xx);
  if(xx<45.f){float blend=xx/45.f;blend=blend*blend*(3-2*blend);n=lerp(erosion(xx+1024.f),n,blend);}
  v=sat((v+n)*.27f)*.39f;
 }
 FILE*f=fopen(argv[1],"wb");if(!f){std::perror(argv[1]);return 1;}fprintf(f,"P6\n%d %d\n255\n",W,H);
 std::vector<unsigned char> row(W*3);
 for(int y=H-1;y>=0;y--){
  for(int x=0;x<W;x++){
   float trans=1,light=0;
   for(int z=0;z<D&&trans>.006;z++){
    float d=volume[idx(x,y,z)];if(d==0)continue;
    float optical=0,prev=0;
    for(int ds:{2,4,7,10,15,21,29,41}){
     int xx=x-int(ds*.58/S),yy=y+int(ds*.62/SY),zz=z-int(ds*.49/SZ);
     if(yy>=H||zz<0)break;
     optical+=volume[idx(xx,yy,zz)]*(ds-prev);prev=ds;
    }
    float lighting=.13+.58*expf(-optical*.39)+.14*expf(-optical*.075)+.13*sat((y*SY+Y0)/38);
    float absorb=1-expf(-d*SZ*.65);
    light+=lighting*absorb*trans;trans*=1-absorb;
   }
   row[x*3]=roundf(sat(light/std::max(.001f,1-trans))*255);
   row[x*3+1]=roundf((1-trans)*255);row[x*3+2]=0;
  }fwrite(row.data(),1,row.size(),f);
 }fclose(f);
}

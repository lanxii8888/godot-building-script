#include "ancient_native_generator.hpp"
#include <algorithm>
#include <cmath>
#include <cstdint>
namespace aa {
namespace {
using std::min;
using std::max;
using std::clamp;
struct V {
    float x,y,z;
    V operator+(V b) const {return {x+b.x,y+b.y,z+b.z};}
    V operator-(V b) const {return {x-b.x,y-b.y,z-b.z};}
    V operator*(float k) const {return {x*k,y*k,z*k};}
    V cross(V b) const {return {y*b.z-z*b.y,z*b.x-x*b.z,x*b.y-y*b.x};}
    float len() const {return std::sqrt(x*x+y*y+z*z);}
    V unit() const {return *this*(1.f/max(.000001f,len()));}
};
enum Part {Base,Wall,Post,Window,Door,Bracket,Deck,Rail,Roof,Tile,Edge,Ridge,Gable,Sign,Lantern,Awning,Pot,Beam,Finial,Arch,Cornice,Column,Dome,Spire,Dormer,Chimney,Baluster,Pediment,Trim,Glass};
enum Paint {Stone=0x888985, Pale=0xb4ac98, Wood=0x78402b, Dark=0x452725, Red=0x993724,
    White=0xf0dec2, Paper=0xffcf80, Gold=0xe7ae56, Jade=0x397c71, Slate=0x263944,
    Lead=0x405867, Black=0x172532, Flame=0xff6529, Leaf=0x56784d};
struct Builder {
    std::vector<float> stream,pos,norm,uv,color;
    int kind=0, level=0, serial=0, counters[5][32]{};
    uint32_t rng=1;
    float jitter() {rng=rng*1664525u+1013904223u;return .84f+.16f*float(rng>>24)/255;}
    void flush(){
        if(pos.empty())return;
        stream.insert(stream.end(),{float(kind),float(level),float(serial),float(pos.size()/3)});
        for(auto *v:{&pos,&norm,&uv,&color}){
            stream.insert(stream.end(),v->begin(),v->end());
            v->clear();
        }
    }
    void begin(Part part,int floor=0){
        flush();
        kind=part; level=floor; serial=++counters[level][kind];
    }
    void vert(V p,V n,float u,float v,int c,float k){
        pos.insert(pos.end(),{p.x,p.y,p.z});
        norm.insert(norm.end(),{n.x,n.y,n.z});
        uv.insert(uv.end(),{u,v});
        color.insert(color.end(),{((c>>16)&255)*k,((c>>8)&255)*k,(c&255)*k,1.f});
    }
    // Points in outward right-hand order. Godot uses clockwise winding.
    void quad(V a,V b,V c,V d,int paint){
        V n=(b-a).cross(d-a).unit();
        float u=(b-a).len(),v=(d-a).len(),k=jitter()/255;
        vert(a,n,0,0,paint,k);vert(c,n,u,v,paint,k);vert(b,n,u,0,paint,k);
        vert(a,n,0,0,paint,k);vert(d,n,0,v,paint,k);vert(c,n,u,v,paint,k);
    }
    void block(V o,V x,V y,V z,int c){
        for(float s:{-1.f,1.f}){
            V f=o+z*s,r=x*s;
            quad(f-r-y,f+r-y,f+r+y,f-r+y,c);
            f=o+x*s;r=z*(-s);
            quad(f-r-y,f+r-y,f+r+y,f-r+y,c);
            f=o+y*s;r=z*(-s);
            quad(f-x-r,f+x-r,f+x+r,f-x+r,c);
        }
    }
    void box(V p,float w,float h,float d,int c){block(p,{w/2,0,0},{0,h/2,0},{0,0,d/2},c);}
    void bar(V a,V b,float w,float h,int c){
        V t=(b-a).unit(),r=t.cross(std::abs(t.y)>.95f?V{1,0,0}:V{0,1,0}).unit();
        block((a+b)*.5f,r*(w/2),t.cross(r)*(h/2),(b-a)*.5f,c);
    }
    void ring(V p,float lo,float hi,float h,int c){
        for(int i=0;i<12;i++){
            float a=i*.523598776f,b=(i+1)*.523598776f;
            V r{std::cos(a),0,std::sin(a)},s{std::cos(b),0,std::sin(b)},q=p+V{0,h,0};
            quad(p+s*lo,p+r*lo,q+r*hi,q+s*hi,c);
        }
    }
};

// The same sampled curve drives the tile bed, fascia, hip trim and gable.
void roof(Builder &b,int floor,float w,float d,float y,float rise,float lift,float ext,
          float pitch,float curvature,bool top,int style){
    float half=w/2+ext,reach=d/2+ext+.32f;
    int count=int(std::ceil(half*2/pitch));
    int steps=top?10:4;
    float start=top?0.f:max(0.f,1.f-(ext+.58f)/reach);
    auto point=[&](float u,float t,float s){
        float v=start+(1-start)*t;
        return V{(top?half:half-(ext+.55f)*(1-t))*u,y+rise*std::pow(1-t,curvature)+lift*std::pow(std::abs(u),6.f)*(.23f+.77f*t),s*reach*v};
    };
    for(float s:{1.f,-1.f}){
        b.begin(Roof,floor);
        for(int i=0;i<count;i++){
            float u=2.f*i/count-1,U=2.f*(i+1)/count-1;
            for(int j=0;j<steps;j++){
                float t=float(j)/steps,T=float(j+1)/steps;
                V a=point(u,t,s),c=point(U,T,s),r=point(U,t,s),l=point(u,T,s),down{0,.105f,0};
                if(s>0){b.quad(a,l,c,r,Slate);b.quad(a-down,r-down,c-down,l-down,Wood);}
                else {b.quad(a,r,c,l,Slate);b.quad(a-down,l-down,c-down,r-down,Wood);}
                b.bar(l,c,.024f,.026f,Black);
            }
        }
        for(int i=0;i<=count;i++){
            b.begin(Tile,floor);
            float u=2.f*i/count-1;
            for(int j=0;j<steps;j++){
                V a=point(u,float(j)/steps,s),c=point(u,float(j+1)/steps,s);
                b.bar(a,c,.064f,.074f,i%4?Lead:Slate);
            }
            b.bar(point(u,.965f,s),point(u,1,s)+V{0,0,s*.045f},.088f,.082f,Lead);
        }
        b.begin(Edge,floor);
        for(int i=0;i<count;i++){
            V a=point(2.f*i/count-1,1,s),c=point(2.f*(i+1)/count-1,1,s);
            b.bar(a-V{0,.09f,0},c-V{0,.09f,0},.13f,.145f,Wood);
            b.bar(a-V{0,.145f,0},c-V{0,.145f,0},.143f,.026f,Gold);
        }
        for(float side:{1.f,-1.f}){
            b.begin(Edge,floor);
            for(int j=0;j<steps;j++){
                V a=point(side,float(j)/steps,s),c=point(side,float(j+1)/steps,s);
                b.bar(a,c,.16f,.215f,Black);
                b.bar(a+V{0,.10f,0},c+V{0,.10f,0},.115f,.064f,Lead);
            }
            // Cap the eave-to-hip-rail joint so the two trim runs do not end
            // as separate exposed bars at the four roof corners.
            V corner=point(side,1.f,s);
            b.begin(Edge,floor);
            b.box(corner+V{0,-.065f,0},.14f,.13f,.14f,Wood);
            V p=point(side,1,s),q=p+V{side*.12f,.21f,s*.13f};
            b.begin(Finial,floor);
            b.bar(p,q,.15f,.14f,Slate);
            b.ring(q,.085f,.002f,.145f,Gold);
            if(!top)continue;
            b.begin(Gable,floor);
            float x=w/2-.04f;
            for(int j=0;j<steps;j++){
                V a=point(side*x/half,float(j)/steps,s),c=point(side*x/half,float(j+1)/steps,s);
                V low{a.x,y-.19f,a.z},end{c.x,y-.19f,c.z};
                if(side*s>0)b.quad(low,a,c,end,White);
                else b.quad(end,c,a,low,White);
                b.bar(a-V{0,.11f,0},c-V{0,.11f,0},.13f,.14f,Wood);
                if(!(j%2))b.bar(low,a,.11f,.11f,Dark);
            }
            b.bar({x*side,y-.12f,0},{x*side,y-.12f,s*reach},.14f,.17f,Dark);
        }
    }
    if(top){
        b.begin(Ridge,floor);
        for(int i=0;i<count;i++){
            V a=point(2.f*i/count-1,0,1),c=point(2.f*(i+1)/count-1,0,1);
            b.bar(a,c,.27f,.26f,Black);
            b.bar(a+V{0,.12f,0},c+V{0,.12f,0},.20f,.09f,Lead);
        }
        for(float side:{-1.f,1.f}){
            b.begin(Finial,floor);
            V p=point(side,0,1);
            b.bar(p,p+V{side*.17f,.245f,0},.2f,.2f,Slate);
            b.ring(p+V{side*.17f,.24f,0},.104f,.002f,.16f,Gold);
        }
        if(style==2 || style==4){
            b.begin(Finial,floor);
            b.ring({0,y+rise+.14f,0},.16f,.025f,.29f,Gold);
        }
    } else {
        for(float side:{-1.f,1.f}){
            b.begin(Roof,floor);
            int courses=int(std::ceil(reach*2/pitch));
            for(int i=0;i<courses;i++){
                float z=2.f*i/courses-1,Z=2.f*(i+1)/courses-1;
                for(int j=0;j<steps;j++){
                    V a=point(side,float(j)/steps,z),c=point(side,float(j+1)/steps,Z);
                    V r=point(side,float(j+1)/steps,z),l=point(side,float(j)/steps,Z);
                    if(side>0)b.quad(a,l,c,r,Slate);else b.quad(a,r,c,l,Slate);
                    b.bar(a,r,.06f,.07f,Lead);
                    if(j==steps-1)b.bar(r-V{0,.07f,0},c-V{0,.07f,0},.135f,.16f,Wood);
                }
            }
        }
    }
}

void lantern(Builder &b,V p,int level){
    b.begin(Lantern,level);
    b.box(p+V{0,.36f,0},.035f,.28f,.035f,Dark);
    b.ring(p-V{0,.23f,0},.115f,.202f,.12f,Red);
    b.ring(p-V{0,.11f,0},.202f,.202f,.22f,Flame);
    b.ring(p+V{0,.11f,0},.202f,.115f,.12f,Flame);
    for(float s:{-1.f,1.f}){
        b.box(p+V{0,s*.23f,0},.235f,.05f,.235f,Gold);
        b.ring(p+V{0,s*.103f,0},.208f,.208f,.017f,Gold);
    }
    b.ring(p-V{0,.48f,0},.042f,.026f,.23f,Red);
}
void facade(Builder &b,int level,float w,float d,int bays,float base,float h,int face,
            float post,int style){
    float span=w/bays;
    auto pt=[&](float x,float y,float z){
        float t=d/2+z;
        if(face==0)return V{x,base+y,t};
        if(face==1)return V{-x,base+y,-t};
        if(face==2)return V{t,base+y,-x};
        return V{-t,base+y,x};
    };
    auto rect=[&](float x,float y,float z,float width,float height,float depth,int paint){
        b.box(pt(x,y,z),face<2?width:depth,height,face<2?depth:width,paint);
    };
    b.begin(Wall,level);
    rect(0,h/2,-.08f,w,h,.16f,White);
    for(float y:{.17f,h-.17f,h-.36f})rect(0,y,.025f,w+.10f,.115f,.095f,Dark);
    for(int j=0;j<=bays;j++){
        float x=span*j-w/2;
        if(face>=2&&(j==0||j==bays))continue;
        b.begin(Post,level);
        rect(x,h/2,.036f,post,h,post,style==4?Red:Wood);
        rect(x,.16f,.045f,post+.068f,.32f,post+.068f,level?Dark:Stone);
        rect(x,.335f,.043f,post+.04f,.05f,post+.04f,Gold);
        b.begin(Bracket,level);
        rect(x,h-.27f,.126f,post+.08f,.14f,.35f,Dark);
        rect(x,h-.17f,.19f,min(.64f,span*.77f),.105f,.22f,Wood);
        rect(x,h-.08f,.22f,post+.14f,.12f,.46f,style==4?Jade:Dark);
        rect(x,h-.17f,.306f,.085f,.091f,.03f,Gold);
    }
    for(int j=0;j<bays;j++){
        float x=(j+.5f)*span-w/2;
        if(!level&&!face&&j==bays/2){
            float dw=min(span*.87f,2.45f),dh=min(2.28f,h-.72f);
            for(float s:{-1.f,1.f}){
                b.begin(Door);
                float dx=x+s*dw*.25f;
                rect(dx,dh/2,.046f,dw*.5f-.012f,dh,.095f,Wood);
                for(int k=-2;k<=2;k++)rect(dx+k*dw*.083f,dh*.26f,.103f,.019f,dh*.46f,.02f,Dark);
                rect(dx,dh*.746f,.106f,dw*.385f,dh*.337f,.03f,Paper);
                for(int k=-2;k<=2;k++)rect(dx+k*dw*.094f,dh*.746f,.138f,.038f,dh*.36f,.055f,Dark);
                for(float y:{.05f,.48f,.57f,.74f,.92f})rect(dx,dh*y,.15f,dw*.5f,.07f,.07f,Dark);
                rect(x+s*.071f,dh*.456f,.195f,.065f,.12f,.065f,Gold);
                rect(x+s*dw*.5f,dh/2,.094f,.115f,dh,.22f,Dark);
            }
            continue;
        }
        float ww=min(span*.79f,2.66f),wh=min(1.84f,h*.60f),mid=h*.51f;
        b.begin(Window,level);
        rect(x,mid,.034f,ww,wh,.06f,(j+face+level)%3?Paper:0xffe6ad);
        for(float s:{-1.f,1.f}){
            rect(x+s*ww*.5f,mid,.085f,.082f,wh+.14f,.115f,Dark);
            rect(x,mid+s*wh*.5f,.085f,ww+.14f,.087f,.116f,Dark);
            rect(x,mid+s*wh*.325f,.082f,ww,.048f,.069f,Wood);
            for(int k=-1;k<=1;k++)
                rect(x+k*ww*.28f,mid+wh*.413f*s,.08f,.032f,wh*.17f,.068f,Wood);
        }
        int n=ww>1.35f?4:2;
        for(int k=1;k<n;k++)rect(x+ww*(float(k)/n-.5f),mid,.10f,.053f,wh,.084f,Dark);
        // A central cross-rail gives the wide paper panes the horizontal
        // divisions and compact middle lattice seen in the reference style.
        rect(x,mid,.085f,ww,.061f,.115f,Dark);
        rect(x,mid-wh*.5f-.11f,.105f,ww+.18f,.088f,.21f,Wood);
        if(style==4||style==2)rect(x,mid+wh*.5f+.09f,.067f,ww,.057f,.089f,Jade);
    }
}
#include "european_generator.inc"
} // namespace

std::vector<float> generate(const float *p){
    if (p[8]>=5.f) return european(p);
    float width=clamp(p[0],5.f,24.f),depth=clamp(p[1],5.f,22.f);
    int floors=int(clamp(p[3],1.f,5.f)),bays=int(clamp(p[4],3.f,9.f))|1;
    int style=int(clamp(p[8],0.f,4.f));
    float lift=clamp(p[5],0.f,1.25f),ext=clamp(p[6],.25f,1.35f),bal=clamp(p[7],0.f,1.f);
    float pitch=clamp(p[13],.16f,.48f),curve=clamp(p[14],1.f,2.4f),post=clamp(p[15],.09f,.27f);
    float foot=p[9]? .32f:0.f;
    float height=clamp(p[2],floors*2.8f+1.75f,26.f);
    float cap=height-max(.4f+.23f*lift,(style==2||style==4)?.43f:0.f);
    float rise=clamp(height-foot-2.66f*floors-.4f-.23f*lift, .75f,style==4?2.5f:1.90f);
    float h=(cap-foot-rise)/floors;
    Builder b;
    b.rng=uint32_t(clamp(p[12],0.f,1000000.f));
    if(foot){
        b.begin(Base);
        b.box({0,.14f,0},width-.05f,.28f,depth-.05f,Stone);
        b.box({0,.291f,0},width,.058f,depth,Pale);
        int rows=int(width/.66f);
        for(float side:{-1.f,1.f})for(int i=0;i<rows;i++){
            float step=width/rows;
            b.box({(i+.5f)*step-width/2,.137f,side*(depth/2-.026f)},step-.015f,.225f,.052f,i%3?Stone:Pale);
        }
    }
    float w=width-.72f,d=depth-1.86f;
    for(int k=0;k<floors;k++){
        float y=foot+k*h,top=y+h,f=d/2;
        for(int face=0;face<4;face++)
            facade(b,k,face<2?w:d,face<2?d:w,face<2?bays:(d>6?5:3),y,h,face,post,style);
        b.begin(Beam,k);
        b.box({0,top-.075f,0},w+.38f,.15f,d+.38f,Dark);
        if(k&&bal>.01f){
            float z=f+bal;
            b.begin(Deck,k);
            b.box({0,y+.145f,f+bal/2},w+.38f,.17f,bal+.18f,Wood);
            for(int i=0;i<bays;i++){
                b.begin(Rail,k);
                float span=w/bays,x=(i+.5f)*span-w/2;
                for(int j=0;j<5;j++)b.box({x+span*(j/5.f-.5f),y+.554f,z},.058f,.69f,.07f,Wood);
                b.box({x,y+.88f,z},span,.094f,.127f,Dark);
                b.box({x,y+.715f,z},span,.064f,.084f,Jade);
                b.box({x,y+.37f,z},span,.062f,.08f,Dark);
            }
            for(float s:{-1.f,1.f}){
                b.begin(Rail,k);
                b.box({s*w/2,y+.55f,z},.11f,.76f,.11f,Wood);
                b.box({s*w/2,y+.88f,f+bal/2},.105f,.096f,bal,Dark);
                b.box({s*w/2,y+.968f,z},.13f,.08f,.13f,Gold);
            }
        }
        if(!k){
            for(int i=0;i<=bays;i++){
                float x=(float(i)/bays-.5f)*w;
                b.begin(Post,k);
                b.box({x,y+h/2,f+.65f},post,h,post,style==4?Red:Wood);
                b.box({x,y+.17f,f+.65f},post+.11f,.34f,post+.11f,Stone);
                b.box({x,y+.36f,f+.65f},post+.055f,.05f,post+.055f,Gold);
                b.begin(Bracket,k);
                for(float s:{-1.f,1.f})if(i+s>=0&&i+s<=bays)
                    b.bar({x,top-.47f,f+.65f},{x+s*min(.48f,.42f*w/bays),top-.17f,f+.65f},.113f,.106f,Wood);
            }
            b.begin(Beam);
            b.box({0,top-.14f,f+.65f},w+.52f,.2f,.24f,Dark);
            b.box({0,top-.22f,f+.78f},w+.42f,.047f,.038f,Jade);
            if(p[11]){
                b.begin(Sign);
                float sw=min(3.12f,w*.56f);
                b.box({0,top-.552f,f+.806f},sw,.67f,.11f,Gold);
                b.box({0,top-.552f,f+.866f},sw-.058f,.61f,.035f,Dark);
                for(float s:{-1.f,1.f}){
                    b.box({0,top-.552f+s*.262f,f+.89f},sw-.13f,.018f,.015f,Gold);
                    b.box({s*(sw/2-.07f),top-.552f,f+.89f},.018f,.54f,.016f,Gold);
                }
            }
        }

        for(float s:{-1.f,1.f}){
            if(p[10]&&(!k || style!=3)){
                float x=(k?.404f:.34f)*w,z=f+(k?.4f:.65f);
                b.begin(Beam,k);
                b.box({s*x,top-.11f,(z+f)/2},.088f,.086f,z-f+.12f,Dark);
                lantern(b,{s*x,top-.586f,z},k);
            }
            if(k)continue;
            float x=s*w*.365f,z=f+.39f;
            if(style==1){
                b.begin(Awning);
                float span=w*.208f;
                for(int i=0;i<5;i++){
                    float xx=x+(i-2)*span/5;
                    b.box({xx,top-.826f,z},span/5-.007f,.43f,.042f,i%2?Red:0xc4552c);
                    b.box({xx,top-1.01f,z+.026f},span/5-.007f,.029f,.025f,Gold);
                }
                b.box({x,top-.605f,z},span+.14f,.05f,.06f,Wood);
            }
            b.begin(Pot);
            if(style==2 || style==4){
                b.box({x,y+.10f,z},.45f,.20f,.45f,Stone);
                b.box({x,y+.42f,z},.19f,.57f,.19f,Pale);
                b.box({x,y+.77f,z},.325f,.32f,.325f,Paper);
                b.box({x,y+.96f,z},.486f,.089f,.486f,Slate);
                b.ring({x,y+1,z},.23f,.024f,.2f,Lead);
            }else{
                b.ring({x,y,z},.13f,.23f,.32f,style==0?Red:Jade);
                b.ring({x,y+.32f,z},.23f,.126f,.15f,Wood);
                b.box({x,y+.48f,z},.256f,.066f,.256f,Dark);
                if(style!=0)for(int i=-2;i<=2;i++){
                    V a{x,y+.49f,z},c{x+i*.104f,y+.89f-.057f*std::abs(i),z+.077f*(i%2)};
                    b.bar(a,c,.085f,.083f,Leaf);
                    b.box(c,.105f,.126f,.106f,i%2?Gold:Red);
                }
            }
        }
        bool last=k==floors-1;
        roof(b,k,w,d,top,last?rise:.34f,last?lift:lift*.46f,ext+.15f,pitch,curve,last,style);
        float step=style==2?1.06f:style==3?.32f:.63f;
        w=max(w-step,min(w,max(3.45f,bays*.85f)));
        d=max(d-.275f,2.61f);
    }
    b.flush();
    return std::move(b.stream);
}
} // namespace

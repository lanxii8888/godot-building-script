// Included after Builder so both families share the mesh stream and primitive helpers.
constexpr float PI = 3.14159265358979323846f;
struct EuroFace {
    Builder &b;
    float w,d,y;
    int face,level;
    V pt(float x,float h,float z) const {
        float t=d/2+z;
        if(face==0)return {x,y+h,t};
        if(face==1)return {-x,y+h,-t};
        if(face==2)return {t,y+h,-x};
        return {-t,y+h,x};
    }
    void box(float x,float h,float z,float a,float c,float e,int color) {
        b.box(pt(x,h,z),face<2?a:e,c,face<2?e:a,color);
    }
    void quad(float x1,float y1,float x2,float y2,float x3,float y3,float x4,float y4,float z,int c) {
        b.quad(pt(x1,y1,z),pt(x2,y2,z),pt(x3,y3,z),pt(x4,y4,z),c);
    }
    void line(float x1,float y1,float x2,float y2,float z,float width,int c) {
        b.bar(pt(x1,y1,z),pt(x2,y2,z),width,width,c);
    }
};
void euro_band(Builder &b,Part part,int level,float w,float d,float y,float h,float e,int c) {
    b.begin(part,level);
    for(float s:{-1.f,1.f}){
        b.box({0,y,s*(d/2)},w+2*e,h,2*e,c);
        b.box({s*w/2,y,0},2*e,h,d,c);
    }
}
void euro_triangle(Builder &b,V a,V c,V d,int paint) {
    V n=(c-a).cross(d-a).unit();
    float k=b.jitter()/255;
    b.vert(a,n,0,0,paint,k);b.vert(d,n,0,1,paint,k);b.vert(c,n,1,0,paint,k);
}
void euro_pediment(EuroFace f,float x,float y,float w,float rise,int c) {
    f.b.begin(Pediment,f.level);
    // Extruded triangular front, with a real sloping cornice.
    V a=f.pt(x-w/2,y,.26f),v=f.pt(x+w/2,y,.26f),t=f.pt(x,y+rise,.26f);
    euro_triangle(f.b,a,v,t,c);
    f.line(x-w/2,y,x,y+rise,.32f,.12f,c);
    f.line(x,y+rise,x+w/2,y,.32f,.12f,c);
    f.box(x,y-.04f,.29f,w+.20f,.14f,.38f,c);
}
float arch_rise(float x,float r,int shape) {
    if(shape==0)return 0;
    if(shape==1)return std::sqrt(max(0.f,r*r-x*x));
    // A cusped Gothic profile rises at the center and closes at both spring points.
    return r*std::pow(max(0.f,1.f-std::abs(x)/max(.0001f,r)),.72f);
}
void euro_opening(EuroFace f,float x,float bottom,float width,float height,int shape,int trim,int frame,int glass,bool door,int ornament) {
    float r=width/2, crown=shape==0?0:arch_rise(0,r,shape);
    // Keep the requested height independent of arch type.
    float spring=bottom+height-crown;
    if(shape) {
        f.b.begin(Glass,f.level);
        f.quad(x-r,bottom,x+r,bottom,x+r,spring,x-r,spring,.012f,glass);
        for(int i=0;i<16;i++) {
            float u=-r+2*r*i/16,v=-r+2*r*(i+1)/16;
            V a=f.pt(x+u,spring,.012f),c=f.pt(x+v,spring,.012f),t=f.pt(x+v,spring+arch_rise(v,r,shape),.012f),q=f.pt(x+u,spring+arch_rise(u,r,shape),.012f);
            if(i==0)euro_triangle(f.b,a,c,t,glass);
            else if(i==15)euro_triangle(f.b,a,c,q,glass);
            else f.b.quad(a,c,t,q,glass);
        }
        f.b.begin(Arch,f.level);
        float thick=.13f;
        for(int i=0;i<18;i++) {
            float a=-r+2*r*i/18,c=-r+2*r*(i+1)/18;
            float ya=spring+arch_rise(a,r,shape),yc=spring+arch_rise(c,r,shape);
            // Masonry voussoirs retain joints and a recessed glass surface.
            f.line(x+a,ya,x+c,yc,.10f,thick,trim);
        }
        f.box(x,bottom+height+.08f,.14f,.22f,.30f,.26f,trim);
    } else {
        f.b.begin(Glass,f.level);
        f.box(x,bottom+height/2,.0f,width,height,.035f,glass);
        f.b.begin(Arch,f.level);
        f.box(x,bottom+height+.06f,.10f,width+.30f,.18f,.26f,trim);
    }
    f.b.begin(door?Door:Window,f.level);
    for(float s:{-1.f,1.f}) {
        f.box(x+s*(r+.065f),(bottom+spring)/2+.065f,.09f,.13f,spring-bottom+.13f,.23f,trim);
        f.box(x+s*(r-.035f),(bottom+spring)/2,.055f,.065f,spring-bottom,.10f,frame);
    }
    f.box(x,bottom+.075f,.12f,width+.36f,.15f,.40f,trim);
    f.box(x,(bottom+spring)/2,.05f,.06f,spring-bottom,.09f,frame);
    if(!door) {
        f.box(x,bottom+(spring-bottom)*.52f,.055f,width,.055f,.10f,frame);
        if(shape)f.box(x,spring,.055f,width,.055f,.10f,frame);
        if(width>1.1f) for(float s:{-1.f,1.f}) f.box(x+s*width*.25f,(bottom+spring)/2,.055f,.035f,spring-bottom,.08f,frame);
    } else {
        f.box(x,bottom+(spring-bottom)*.35f,.06f,width*.92f,(spring-bottom)*.7f,.095f,frame);
        for(float s:{-1.f,1.f}){
            f.box(x+s*width*.24f,bottom+(spring-bottom)*.33f,.12f,width*.35f,(spring-bottom)*.48f,.04f,0x39312b);
            f.box(x+s*.075f,bottom+.90f,.16f,.035f,.15f,.06f,Gold);
        }
    }
    if(ornament>0&&!door) {
        f.b.begin(Trim,f.level);
        f.box(x,bottom-.23f,.07f,width+.18f,.08f,.22f,trim);
        if(ornament==2)for(float s:{-1.f,1.f}) f.box(x+s*width*.32f,bottom-.28f,.06f,.12f,.22f,.25f,trim);
    }
}
void euro_facade(Builder &b,int level,float w,float d,int bays,float base,float h,int face,const float *p) {
    EuroFace f{b,w,d,base,face,level};
    int wall=int(p[23]),trim=int(p[25]),shape=int(p[17]),orn=int(p[21]),column=int(p[30]);
    float span=w/bays, ww=span*clamp(p[22],.30f,.68f);
    float sill=h*.20f,wh=h*.59f;
    // Each bay has separate masonry piers and spandrels. Openings are not painted on a solid wall.
    for(int j=0;j<bays;j++) {
        float x=(j+.5f)*span-w/2;
        bool door=!level&&!face&&j==bays/2;
        float bw=door?min(ww*1.18f,span*.75f):ww;
        float bottom=door?0.f:sill, height=door?h*.78f:wh;
        float r=bw/2,spring=bottom+height-arch_rise(0,r,shape);
        b.begin(Wall,level);
        float pier=(span-bw)/2;
        for(float s:{-1.f,1.f}) f.box(x+s*(bw/2+pier/2),h/2,-.16f,pier,h,.32f,wall);
        if(bottom>0)f.box(x,bottom/2,-.16f,bw,bottom,.32f,wall);
        f.box(x,(bottom+height+h)/2,-.16f,bw,h-bottom-height,.32f,wall);
        if(shape)for(int i=0;i<16;i++) {
            float a=-r+bw*i/16,c=-r+bw*(i+1)/16;
            float ya=spring+arch_rise(a,r,shape),yc=spring+arch_rise(c,r,shape);
            if(std::abs(ya-bottom-height)<.0001f)
                euro_triangle(b,f.pt(x+a,ya,0),f.pt(x+c,yc,0),f.pt(x+c,bottom+height,0),wall);
            else if(std::abs(yc-bottom-height)<.0001f)
                euro_triangle(b,f.pt(x+a,ya,0),f.pt(x+c,yc,0),f.pt(x+a,bottom+height,0),wall);
            else f.quad(x+a,ya,x+c,yc,x+c,bottom+height,x+a,bottom+height,0,wall);
        }
        euro_opening(f,x,bottom,bw,height,shape,trim,0x383832,door?0x202a2b:0x253e48,door,orn);
        if(orn>0&&level==1&&j%2==0&&shape==0)euro_pediment(f,x,bottom+height+.20f,bw+.38f,.30f,trim);
        // Rusticated stone joints on the ground storey are confined to the piers.
        if(!level&&orn>0) {
            b.begin(Trim,level);
            for(float yy=.37f;yy<h-.18f;yy+=.40f)for(float s:{-1.f,1.f})
                f.box(x+s*(bw/2+pier/2),yy,.012f,max(.05f,pier-.04f),.025f,.025f,0x877d6b);
        }
    }
    if(orn>0)for(int j=0;j<=bays;j++) {
        float x=span*j-w/2;
        float cw=min(.34f,span*.17f),z=.08f+clamp(p[29],0.f,.8f)*.3f;
        b.begin(Column,level);
        if(column==0)f.box(x,h*.49f,z,cw,h*.93f,.20f,trim);
        else {
            // Faceted circular column, with separately editable shaft/base/capital mesh group.
            V p0=f.pt(x,.20f,z+.06f);
            b.ring(p0,cw*.48f,cw*.40f,h-.55f,trim);
            if(column==2)for(float s:{-1.f,1.f}) {
                f.box(x+s*cw*.40f,h-.31f,z,.12f,.14f,.27f,trim);
                f.box(x+s*cw*.25f,h-.43f,z,.09f,.15f,.23f,trim);
            }
        }
        f.box(x,.12f,z,cw+.16f,.22f,.36f,trim);
        f.box(x,h-.19f,z,cw+.21f,.18f,.39f,trim);
        f.box(x,h-.32f,z,cw+.10f,.10f,.31f,trim);
    }
}
void euro_balustrade(Builder &b,float w,float d,float y,int trim,int level=0) {
    euro_band(b,Baluster,level,w,d,y+.05f,.13f,.13f,trim);
    euro_band(b,Baluster,level,w,d,y+.65f,.13f,.16f,trim);
    for(int face=0;face<4;face++) {
        float length=face<2?w:d,depth=face<2?d:w;
        EuroFace f{b,length,depth,y,face,level};
        int n=max(2,int(length/.48f));
        for(int i=0;i<=n;i++) {
            float x=length*(float(i)/n-.5f);
            b.begin(Baluster,level);
            V at=f.pt(x,.13f,0);
            b.ring(at,.055f,.085f,.18f,trim);
            b.ring(at+V{0,.18f,0},.085f,.042f,.20f,trim);
            b.ring(at+V{0,.38f,0},.042f,.075f,.10f,trim);
        }
    }
}
void euro_roof(Builder &b,float w,float d,float y,float rise,int form,int color,int trim,float pitch,bool dormers,bool chimney,int orn) {
    if(form==3) {
        b.begin(Roof);
        b.box({0,y+rise/2,0},w,rise,d,color);
        return;
    }
    // A roof profile records half-width, height and half-depth at each cross-section.
    auto profile=[&](float t) {
        if(form==2)return V{w/2,rise*t,(d/2)*(1-t)};
        if(form==1) {
            constexpr float knee=.58f;
            float lower=min(d*.06f,w/2-.20f),upper=min(d*.40f,max(.01f,w/2-lower-.10f));
            float lowerZ=min(d*.06f,d/2-.20f),upperZ=min(d*.42f,max(.01f,d/2-lowerZ-.10f));
            float a=clamp(t/knee,0.f,1.f),c=clamp((t-knee)/(1.f-knee),0.f,1.f);
            return V{max(.10f,w/2-lower*a-upper*c),rise*t,max(.10f,d/2-lowerZ*a-upperZ*c)};
        }
        return V{max(.10f,w/2-min(d*.40f,w/2-.10f)*t),rise*t,max(.10f,d/2-min(d*.48f,d/2-.10f)*t)};
    };
    std::vector<float> cuts=form==1?std::vector<float>{0.f,.15f,.30f,.45f,.58f,.68f,.78f,.90f,1.f}:std::vector<float>{0.f,.125f,.25f,.375f,.50f,.625f,.75f,.875f,1.f};
    if(form==2) {
        // The ridge follows the building depth so both gable ends face the streets.
        for(float side:{-1.f,1.f}) {
            b.begin(Roof);
            V a{side*w/2,y,-d/2},c{side*w/2,y,d/2},q{0,y+rise,d/2},r{0,y+rise,-d/2};
            if(side>0)b.quad(c,a,r,q,color);else b.quad(a,c,q,r,color);
        }
        // End walls close the roof at the front and rear building elevations.
        for(float side:{-1.f,1.f}) {
            b.begin(Gable);
            V a{-w/2,y,side*d/2},c{w/2,y,side*d/2},t{0,y+rise,side*d/2};
            if(side>0)euro_triangle(b,a,c,t,trim);else euro_triangle(b,c,a,t,trim);
        }
    } else {
        for(int face=0;face<4;face++) {
            b.begin(Roof);
            for(size_t i=0;i+1<cuts.size();i++) {
                V a=profile(cuts[i]),c=profile(cuts[i+1]);
                V p0,p1,p2,p3;
                if(face<2) {
                    float side=face==0?1.f:-1.f;
                    p0={-a.x,y+a.y,side*a.z};p1={a.x,y+a.y,side*a.z};
                    p2={c.x,y+c.y,side*c.z};p3={-c.x,y+c.y,side*c.z};
                    if(side<0)std::swap(p0,p1),std::swap(p2,p3);
                } else {
                    float side=face==2?1.f:-1.f;
                    p0={side*a.x,y+a.y,-a.z};p1={side*a.x,y+a.y,a.z};
                    p2={side*c.x,y+c.y,c.z};p3={side*c.x,y+c.y,-c.z};
                    if(side>0)std::swap(p0,p1),std::swap(p2,p3);
                }
                b.quad(p0,p1,p2,p3,color);
            }
        }
    }
    V top=profile(1);
    b.begin(Ridge);
    b.box({0,y+rise,0},form==2?.14f:top.x*2,.15f,form==2?d:max(.14f,top.z*2),color);
    // Raised seams remain individually editable on each sloped roof plane.
    if(form==2) {
        int seams=max(2,int(d/clamp(pitch,.16f,.48f)/2));
        for(float side:{-1.f,1.f})for(int j=1;j<seams;j++) {
            b.begin(Tile);
            float z=d*(float(j)/seams-.5f);
            for(int i=0;i<8;i++) {
                float t=float(i)/8,T=float(i+1)/8;
                b.bar({side*w*.5f*(1-t),y+rise*t+.025f,z},{side*w*.5f*(1-T),y+rise*T+.025f,z},.035f,.035f,color);
            }
        }
    } else {
        int seams=max(2,int(w/clamp(pitch,.16f,.48f)/2));
        for(float side:{-1.f,1.f})for(int j=1;j<seams;j++) {
            b.begin(Tile);
            float u=2.f*j/seams-1;
            for(size_t i=0;i+1<cuts.size();i++) {
                V a=profile(cuts[i]),c=profile(cuts[i+1]);
                b.bar({a.x*u,y+a.y+.025f,side*a.z},{c.x*u,y+c.y+.025f,side*c.z},.035f,.035f,color);
            }
        }
    }
    if(dormers&&rise>1.2f)for(float s:{-1.f,1.f})for(int j=-1;j<=1;j+=2) {
        float x=form==2?s*w*.38f:j*w*.26f,dy=y+rise*(form==2?.18f:.16f),z=form==2?j*d*.26f:s*d*.39f;
        b.begin(Dormer);
        if(form==2) {
            b.box({x,dy+.38f,z},.52f,.76f,.80f,trim);
            b.box({x+s*.27f,dy+.38f,z},.04f,.53f,.48f,0x253e48);
            b.box({x+s*.30f,dy+.38f,z},.06f,.53f,.038f,trim);
            b.box({x+s*.30f,dy+.38f,z},.06f,.035f,.50f,trim);
            for(float side:{-1.f,1.f})b.bar({x,dy+.94f,z},{x,dy+.74f,z+side*.49f},.68f,.07f,color);
        } else {
            b.box({x,dy+.38f,z},.80f,.76f,.52f,trim);
            b.box({x,dy+.38f,z+s*.27f},.48f,.53f,.04f,0x253e48);
            b.box({x,dy+.38f,z+s*.30f},.038f,.53f,.06f,trim);
            b.box({x,dy+.38f,z+s*.30f},.50f,.035f,.06f,trim);
            for(float side:{-1.f,1.f})b.bar({x,dy+.94f,z},{x+side*.49f,dy+.74f,z},.68f,.07f,color);
        }
    }
    if(chimney)for(float s:{-1.f,1.f}) {
        b.begin(Chimney);
        // Locate each stack outside the ridge and cap it above its local roof plane.
        float z=d*.23f,x=s*w*.33f,capH=min(.12f,rise*.12f),openingH=min(.012f,rise*.04f);
        float planeY;
        if(form==2)planeY=y+rise*(1-2*std::abs(x)/w);
        else {
            float lo=0,hi=1;
            for(int i=0;i<16;i++) {
                float t=(lo+hi)/2;
                V section=profile(t);
                if(std::abs(x)<section.x&&std::abs(z)<section.z)lo=t;else hi=t;
            }
            planeY=y+rise*lo;
        }
        float shaftBottom=planeY-min(.23f,rise*.32f);
        float shaftTop=min(planeY+min(.42f,rise*.23f),y+rise-capH-openingH);
        b.box({x,(shaftBottom+shaftTop)/2,z},.48f,shaftTop-shaftBottom,.56f,trim);
        b.box({x,shaftTop+capH*.5f,z},.62f,capH,.70f,trim);
        b.box({x,shaftTop+capH+openingH*.5f,z},.29f,openingH,.32f,0x282c2a);
    }
}
void euro_dome(Builder &b,float r,float y,float h,int roof,int trim,int ornament) {
    float drum=h*.29f,cap=h*.57f,lantern=h*.14f;
    b.begin(Dome);
    b.ring({0,y,0},r*.92f,r*.92f,drum,trim);
    for(int i=0;i<16;i++) {
        float a=2*PI*i/16;
        V p{std::cos(a)*r*.925f,y+drum*.45f,std::sin(a)*r*.925f};
        b.begin(Column);
        b.ring(p-V{0,drum*.32f,0},.075f,.060f,drum*.80f,trim);
    }
    // Latitude rings stop short of the pole and end at a lantern base.
    for(int i=0;i<32;i++) {
        b.begin(Dome);
        float a=2*PI*i/32,c=2*PI*(i+1)/32;
        auto pt=[&](float angle,float t){return V{std::cos(angle)*r*std::cos(t),y+drum+cap*std::sin(t),std::sin(angle)*r*std::cos(t)};};
        for(int j=0;j<12;j++) {
            float t=j/12.f*1.46f,T=(j+1)/12.f*1.46f;
            b.quad(pt(a,t),pt(a,T),pt(c,T),pt(c,t),roof);
        }
        if(i%4==0&&ornament>0) {
            b.begin(Trim);
            for(int j=0;j<12;j++)b.bar(pt(a,j/12.f*1.46f),pt(a,(j+1)/12.f*1.46f),.055f,.055f,trim);
        }
    }
    b.begin(Finial);
    float base=y+drum+cap*.994f;
    b.ring({0,base,0},r*.15f,r*.13f,lantern*.55f,trim);
    b.ring({0,base+lantern*.55f,0},r*.18f,.018f,max(.02f,y+h-base-lantern*.55f),roof);
}
void euro_gothic_tower(Builder &b,float w,float d,float base,float h,int wall,int roof,int trim,int ornament) {
    float tw=min(w*.22f,d*.42f);
    float shaft=h*.56f;
    for(int face=0;face<4;face++) {
        EuroFace f{b,tw,tw,base,face,0};
        b.begin(Wall);
        f.box(0,shaft/2,-.12f,tw,shaft,.24f,wall);
        euro_opening(f,0,shaft*.34f,tw*.40f,shaft*.53f,2,trim,0x363b38,0x1b3038,false,ornament);
    }
    b.begin(Spire);
    b.box({0,base+shaft+.08f,0},tw*1.12f,.16f,tw*1.12f,roof);
    euro_band(b,Cornice,0,tw,tw,base+shaft+.17f,.14f,.15f,trim);
    b.begin(Spire);
    for(int i=0;i<8;i++) {
        float a=2*PI*i/8,c=2*PI*(i+1)/8;
        euro_triangle(b,{std::cos(a)*tw*.69f,base+shaft, std::sin(a)*tw*.69f},{std::cos(c)*tw*.69f,base+shaft,std::sin(c)*tw*.69f},{0,base+h,0},roof);
    }
    if(ornament>0)for(float sx:{-1.f,1.f})for(float sz:{-1.f,1.f}) {
        b.begin(Spire);
        b.ring({sx*tw*.51f,base+shaft*.85f,sz*tw*.51f},.13f,.13f,h*.13f,trim);
        b.ring({sx*tw*.51f,base+shaft*.98f,sz*tw*.51f},.20f,.01f,h*.17f,roof);
    }
}
std::vector<float> european(const float *p) {
    float width=clamp(p[0],5.f,24.f),depth=clamp(p[1],5.f,22.f),height=clamp(p[2],4.f,80.f);
    int floors=int(clamp(p[3],1.f,5.f)),bays=int(clamp(p[4],3.f,9.f))|1,style=int(p[8]);
    float foot=p[9]?.45f:0.f,w=width-1.05f,d=depth-1.05f;
    float tower=clamp(p[19],0.f,.65f);
    if(style==6)tower=max(.25f,tower);
    float roofH=height*clamp(p[18],.08f,.32f);
    float roofReservation=max(tower>.01f?height*tower:roofH,(p[27]?.90f:.175f));
    float top=height-roofReservation-.075f;
    float h=(top-foot)/floors;
    int wall=int(p[23]),roof=int(p[24]),trim=int(p[25]),orn=int(p[21]);
    Builder b;b.rng=uint32_t(p[12]);
    if(foot) {
        b.begin(Base);
        b.box({0,foot/2,0},width,foot,depth,trim);
        for(int i=0;i<3;i++)b.box({0,(i+.5f)*foot/3,depth/2-.43f+i*.11f},min(3.f,w*.40f),foot/3,.65f,trim);
    }
    for(int k=0;k<floors;k++) {
        float y=foot+k*h;
        for(int face=0;face<4;face++) {
            int sideBays=max(3,int(bays*d/w))|1;
            euro_facade(b,k,face<2?w:d,face<2?d:w,face<2?bays:sideBays,y,h,face,p);
        }
        euro_band(b,Cornice,k,w,d,y+.10f,.18f,.13f,trim);
        euro_band(b,Cornice,k,w,d,y+h-.12f,.16f,.20f,trim);
        euro_band(b,Cornice,k,w,d,y+h-.015f,.08f,.27f,trim);
        if(orn==2)for(int face=0;face<4;face++) {
            float fw=face<2?w:d,fd=face<2?d:w;
            EuroFace f{b,fw,fd,y,face,k};
            b.begin(Trim,k);
            for(float xx=-fw/2+.15f;xx<fw/2;xx+=.30f)f.box(xx,h-.26f,.16f,.10f,.15f,.22f,trim);
        }
    }
    // A slightly projecting central entrance with classical columns.
    float projection=clamp(p[29],0.f,.8f),entranceW=w*.34f;
    if(projection>.01f) {
        b.begin(Deck);
        b.box({0,foot+.08f,d/2+projection/2},entranceW+.45f,.16f,projection+.35f,trim);
        for(float s:{-1.f,1.f}) {
            b.begin(Column);
            V at{s*entranceW*.48f,foot+.16f,d/2+projection};
            b.ring(at,.17f,.14f,h-.37f,trim);
            b.box(at+V{0,.02f,0},.46f,.16f,.46f,trim);
            b.box(at+V{0,h-.40f,0},.47f,.18f,.47f,trim);
        }
        b.begin(Cornice);
        b.box({0,foot+h-.08f,d/2+projection/2},entranceW+.60f,.20f,projection+.55f,trim);
    }
    if(p[28]&&style!=7) {
        EuroFace f{b,w,d+projection,top,0,0};
        euro_pediment(f,0,.05f,entranceW+.48f,min(.65f,roofH*.35f),trim);
    }
    bool bal=p[27]!=0;
    if(bal)euro_balustrade(b,w+.05f,d+.05f,top,trim);
    float roofY=top+(bal?.72f:0.f);
    float roofPeak=(tower>.01f?min(min(roofH,height*tower*.30f),height-roofY-.075f):height-roofY-.075f);
    euro_roof(b,w+.32f,d+.32f,roofY,max(.10f,roofPeak),int(p[16]),roof,trim,p[13],p[26]!=0,p[31]!=0,orn);
    if(tower>.01f) {
        float base=top+.08f,extra=height-base;
        if(style==7)euro_gothic_tower(b,w,d,base,extra,wall,roof,trim,orn);
        else euro_dome(b,min(w,d)*clamp(p[20],.12f,.28f),base,extra,roof,trim,orn);
    }
    if(p[11]) {
        b.begin(Sign);
        b.box({0,foot+h-.43f,d/2+.30f},min(w*.3f,3.f),.42f,.10f,trim);
    }
    if(p[10])for(float s:{-1.f,1.f}) {
        b.begin(Lantern);
        V at{s*min(w*.25f,w/2-.3f),foot+1.9f,d/2+.32f};
        b.box(at,.22f,.34f,.22f,0xffd995);
        for(float x:{-1.f,1.f})for(float z:{-1.f,1.f})b.box(at+V{x*.11f,0,z*.11f},.025f,.38f,.025f,0x303836);
        b.box(at+V{0,.20f,0},.32f,.08f,.32f,0x303836);
        b.box(at-V{0,.20f,0},.29f,.07f,.29f,0x303836);
    }
    b.flush();
    return std::move(b.stream);
}

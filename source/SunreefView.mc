import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Math;
import Toybox.Timer;
import Toybox.Application;

function label(dc as Graphics.Dc,x as Number,y as Number,s as String) as Void {
    dc.setColor(0x102337,-1);
    dc.drawText(x+2,y+2,Graphics.FONT_XTINY,s,Graphics.TEXT_JUSTIFY_CENTER);
    dc.setColor(0xffffff,-1);
    dc.drawText(x,y,Graphics.FONT_XTINY,s,Graphics.TEXT_JUSTIFY_CENTER);
}
function button(dc as Graphics.Dc,x as Number,y as Number,w as Number,h as Number,s as String) as Void {
    dc.setColor(0x102337,-1);dc.fillRoundedRectangle(x,y,w,h,11);
    dc.setColor(0x1c4660,-1);dc.fillRoundedRectangle(x+3,y+3,w-6,h-6,8);
    dc.setColor(0x34718f,-1);dc.fillRoundedRectangle(x+3,y+3,w-6,h-11,8);
    dc.setColor(0xffffff,-1);
    dc.drawText(x+w/2,y+h/2-3,Graphics.FONT_XTINY,s,Graphics.TEXT_JUSTIFY_CENTER|Graphics.TEXT_JUSTIFY_VCENTER);
}

class SunreefView extends WatchUi.View {
    const W=17;
    const PLANE=289;
    const HEIGHT=10;
    const AIR=0;
    const ROCK=5;
    const BASE=6;
    var blocks as Array<Number> = new [2890] as Array<Number>;
    var stock as Array<Number> = [];
    var edits as Dictionary<Number,Number> = {};
    var saved=false;
    var unsaved=false;
    var menu=new Menu();
    var sound=new Sound();
    var names as Array<String> = ["Air","Cedar","Sand","Moss","Crystal","Slate","Bedrock"];
    var top as Array<Number> = [0,0xf6b475,0xffdb94,0xa4d952,0x88fff2,0x8799be,0x485a7c];
    var wall as Array<Number> = [0,0xc36a42,0xdb9957,0x69ac48,0x29cfd8,0x536a94,0x32415c];
    var edge as Array<Number> = [0,0x8d4533,0xa16345,0x407c46,0x168baf,0x344669,0x1e2d4b];
    var pos=144;
    var feet=5;
    var yaw=0;
    var turning=0;
    const TURN_RADIUS=5;
    const LAST_RING=14;
    var ring=0;
    var turnEnd=0;
    var rotating=false;
    var slope=0;
    var selected=1;
    var hit=-1;
    var beside=-1;
    var blocked=false;
    var mined=0;
    var built=0;
    var meadow=new Meadow();
    var scenery as BufferedBitmap;
    var cached=false;
    var heartbeat=new Timer.Timer();
    var running=false;
    var notice="";
    var timer=new Timer.Timer();
    var dirs as Array<Number> = [17,18,1,-16,-17,-18,-1,16];
    var oldX=0;
    var oldZ=0;
    var oldY=0;
    var motion=0;
    var scene as Array<Number> = [];
    var dirty=true;
    var header as BufferedBitmap;
    var headings as Array<String> = ["North","North-east","East","South-east","South","South-west","West","North-west"];
    var bar as BufferedBitmap;
    const ALL_SLOTS=62;
    var staleSlots=ALL_SLOTS;
    var focus=-1;
    // How much of the scene is still to be drawn into scenery, or -1 when the view isn't settled.
    var bakeFrom=-1;
    const BAKE_SLICE=130;
    var sine=0;
    var cosine=1024;
    var qU as Array<[Numeric,Numeric]> = [[0,0],[0,0],[0,0],[0,0]];


    function outline(dc as Dc,points as Array<[Numeric,Numeric]>) as Void {
        dc.setColor(0xfff5b7,-1);
        dc.setPenWidth(3);
        var prev=points.size()-1;
        for(var i=0;i<points.size();i+=1) {
            dc.drawLine(points[prev][0],points[prev][1],points[i][0],points[i][1]);
            prev=i;
        }
        dc.setPenWidth(1);
    }

    function initialize() {
        View.initialize();
        scenery=Graphics.createBufferedBitmap({:width=>466,:height=>466}).get();
        header=Graphics.createBufferedBitmap({:width=>244,:height=>42}).get();
        bar=Graphics.createBufferedBitmap({:width=>346,:height=>109}).get();
        generate();
    }
    function generate() as Void {
        stock=[0,12,12,12,4,0,0];
        for(var z=0;z<W;z+=1) {
            for(var x=0;x<W;x+=1) {
                var cell=z*W+x;
                for(var y=0;y<HEIGHT;y+=1) {
                    var t=AIR;
                    if(y==0) { t=BASE; }
                    else if(y<=2) { t=(cell+y)%7==0 ? 4 : ROCK; }
                    else if(y==3) { t=2; }
                    else if(y==4) { t=x==8 ? 2 : 3; }
                    if(y>=1 && y<=3 && ((z>=10 && z<=14 && x>=6 && x<=11) || (z==12 && x>3 && x<15))) { t=AIR; }
                    if(y==1 && z==13 && (x==6 || x==10)) { t=4; }
                    if(z==12 && x==7 && y>=1 && y<=2) { t=ROCK; }
                    blocks[cell+y*PLANE]=t;
                }
            }
        }
        tree(5,12); tree(11,13); tree(10,5); tree(4,6);
        blocks[10*W+6+5*PLANE]=4;
        blocks[11*W+10+5*PLANE]=2;
        blocks[11*W+11+5*PLANE]=3;
        blocks[9*W+8+2*PLANE]=4;
    }
    function restart() as Void {
        edits={};
        pos=144;feet=5;yaw=0;slope=0;selected=1;
        meadow.pats=[0,0,0];
        generate();
        ready=0;dirty=true;staleSlots=ALL_SLOTS;saved=false;
        Application.Storage.deleteValue(SAVE_KEY);
        WatchUi.requestUpdate();
    }
    const SAVE_KEY="island";
    const SAVE_VERSION=1;
    function save() as Void {
        if(ready<PLANE) { return; }
        unsaved=false;saved=true;
        Application.Storage.setValue(SAVE_KEY,[SAVE_VERSION,edits,stock,pos,feet,yaw,selected,meadow.pats] as Array<Application.PropertyValueType>);
    }
    function restore() as Void {
        var data=Application.Storage.getValue(SAVE_KEY) as [Number,Dictionary<Number,Number>,Array<Number>,Number,Number,Number,Number,Array<Number>]?;
        if(data==null || data[0]!=SAVE_VERSION) { return; }
        saved=true;
        edits=data[1];stock=data[2];pos=data[3];feet=data[4];yaw=data[5];selected=data[6];meadow.pats=data[7];
        var cells=edits.keys(), kinds=edits.values(), grid=blocks;
        for(var i=0;i<cells.size();i+=1) { grid[cells[i]]=kinds[i]; }
    }
    function tree(x as Number,z as Number) as Void {
        var i=x+W*z+5*PLANE;
        blocks[i]=1;blocks[i+PLANE]=1;
        for(var n=-1;n<=1;n+=1) {
            blocks[i+2*PLANE+n]=3;
            blocks[i+2*PLANE+n*W]=3;
        }
        blocks[i+3*PLANE]=3;
    }
    function tell(s as String) as Void {
        notice=s;
        timer.stop();
        timer.start(method(:clearNotice),850,false);
        WatchUi.requestUpdate();
    }
    function refuse(s as String) as Void { sound.play(SOUND_THUD); tell(s); }
    function clearNotice() as Void {
        notice="";
        if(unsaved) { save(); }
        WatchUi.requestUpdate();
    }
    function animate() as Void {
        if(!dragging && motion==0 && turning==0) {
            if(!cached && bakeFrom>=0) { bake(); }
            if(bakeFrom>0) { return; }
            meadow.advance();
            WatchUi.requestUpdate();
        }
    }
    function bake() as Void {
        var target=scenery.getDc();
        if(bakeFrom==scene.size()) { backdrop(target); }
        bakeFrom=world(target,sine,cosine,bakeFrom,bakeFrom-BAKE_SLICE);
        cached=bakeFrom==0;
    }
    function onShow() as Void { sound.start(); }
    function onHide() as Void {
        dragging=false;timer.stop(); heartbeat.stop(); running=false;
        notice="";
        save();
        sound.stop();
    }
    function busy() as Boolean {
        return ready<PLANE || menu.screen!=PLAYING || dragging || motion!=0 || turning!=0;
    }
    function leave() as Void {
        dragging=false;turning=0;
        save();
        menu.show(TITLE);
    }
    function free(cell as Number) as Boolean {
        var i=cell+feet*PLANE;
        return blocks[i]==AIR && blocks[i+PLANE]==AIR;
    }
    function settle(previous as Number,height as Number) as Void {
        while(feet>1 && blocks[pos+(feet-1)*PLANE]==AIR) { feet-=1; }
        oldX=previous%W-pos%W; oldZ=previous/W-pos/W; oldY=height-feet;
        motion=4;
        dirty=true;
        WatchUi.requestUpdate();
    }
    function walk(sign as Number) as Void {
        if(busy()) { return; }
        var oct=((yaw+22)/45)%8;
        var d=dirs[oct]*sign, next=pos+d;
        blocked=true;
        if(next%W<1 || next%W>15 || next/W<1 || next/W>15) { refuse("Island edge"); return; }
        if(oct%2==1) {
            var dx=next%W-pos%W;
            if(!free(pos+dx) || !free(next-dx)) { refuse("Tight corner"); return; }
        }
        if(!free(next)) { refuse("Blocked"); return; }
        blocked=false;
        var previous=pos;
        pos=next;
        sound.play(SOUND_STEP);
        settle(previous,feet);
    }
    var dragging=false;
    function look(angle as Number,released as Boolean) as Void {
        if(ready<PLANE || menu.screen!=PLAYING || motion!=0) { return; }
        dragging=!released;
        var heading=(angle+360)%360;
        turning=(heading-yaw+540)%360-180;
        if(turning!=0 || released) { WatchUi.requestUpdate(); }
    }
    function rotate(deg as Number) as Void {
        if(ready<PLANE || motion!=0) { return; }
        turning+=deg;
        WatchUi.requestUpdate();
    }
    function aim(sn as Number,cs as Number) as Void {
        var x=pos%W,z=pos/W,y=feet+1;
        var sx=sn<0 ? -1 : 1, sz=cs<0 ? -1 : 1, sy=slope<0 ? -1 : 1;
        var rx=sn==0 ? 999999 : 1024000/sn.abs();
        var rz=cs==0 ? 999999 : 1024000/cs.abs();
        var ry=slope==0 ? 999999 : 150000/slope.abs();
        var tx=rx/2, tz=rz/2, ty=ry*(sy<0 ? 35 : 65)/100;
        hit=-1; beside=-1;
        var cell=pos+y*PLANE;
        while(true) {
            var distance=0;
            if(tx<tz && tx<ty) { x+=sx; distance=tx;tx+=rx; }
            else if(tz<ty) { z+=sz; distance=tz;tz+=rz; }
            else { y+=sy; distance=ty;ty+=ry; }
            if(x<0 || x>=W || z<0 || z>=W || y<0 || y>=HEIGHT || distance>4800 || distance*slope.abs()>720000) { return; }
            beside=cell;
            cell=x+W*z+y*PLANE;
            if(blocks[cell]!=AIR) { hit=cell; return; }
        }
    }
    function change(i as Number,remove as Boolean) as Void {
        if(i<0) { refuse("Out of reach"); return; }
        var t=blocks[i];
        if(remove) {
            if(t==BASE || t==AIR) { refuse(t==BASE ? "Bedrock" : "Air"); return; }
            blocks[i]=AIR;edits[i]=AIR;stock[t]+=1;mined+=1;
            sound.play(SOUND_MINE);
            tell("+1 "+names[t]);
        } else {
            if(t!=AIR || (i%PLANE==pos && (i/PLANE==feet || i/PLANE==feet+1))) { refuse("No space"); return; }
            if(stock[selected]==0) { refuse("Need "+names[selected]); return; }
            blocks[i]=selected;edits[i]=selected;stock[selected]-=1;built+=1;
            sound.play(SOUND_BUILD);
            tell(names[selected]+" placed");
        }
        refresh(i%PLANE);dirty=true;staleSlots|=1<<(remove ? t : selected);unsaved=true;
    }
    function edit(remove as Boolean) as Void {
        if(busy()) { return; }
        if(hit<0) { refuse("Out of reach"); return; }
        change(remove ? hit : beside,remove);
    }
    function tap(x as Number,y as Number) as Void {
        if(busy()) { return; }
        if(y>=130 && y<290) {
            var greeting=meadow.pet(x,y);
            if(!greeting.equals("")) { sound.play(SOUND_PAT);unsaved=true;tell(greeting);return; }
        }
        if(y<80) {
            if(x<233) {
                if(feet==1) { refuse("Bedrock"); return; }
                change(pos+(feet-1)*PLANE,true);
                settle(pos,feet);
            } else {
                if(feet+2>=HEIGHT || blocks[pos+(feet+2)*PLANE]!=AIR || stock[selected]==0) { refuse("No room to climb"); return; }
                var h=feet;
                feet+=1;
                change(pos+h*PLANE,false);
                settle(pos,h);
            }
        } else if(y<130) { rotate(x-233); }
        else if(y>=355 && x>=83 && x<383) {
            staleSlots|=1<<selected;selected=1+(x-83)/60;staleSlots|=1<<selected;tell(names[selected]);
        } else if(y>=290) {
            if(x<170) { edit(true); }
            else if(x>296) { edit(false); }
            else { cached=false; bakeFrom=-1; slope=slope==0 ? -165 : (slope==-165 ? -30 : (slope==-30 ? 120 : 0)); }
        } else if(x<108 || x>358) { rotate(x<108 ? -15 : 15); }
        else { walk(1); }
        WatchUi.requestUpdate();
    }
    var q as Array<[Numeric,Numeric]> = [[0,0],[0,0],[0,0],[0,0]];
    var cornersX as Array<Number> = [0,0,0,0];
    var cornersZ as Array<Number> = [0,0,0,0];
    var screenX as Array<Number> = [0,0,0,0];
    var focal as Array<Number> = [0,0,0,0];
    var horizon=180;
    var eye=0;
    var openBits as Array<Number> = new [289] as Array<Number>;
    var visibleAir as Array<Number> = new [289] as Array<Number>;
    var ready=0;
    function refresh(cell as Number) as Void {
        var bits=0;
        for(var h=0;h<HEIGHT;h+=1) {
            if(blocks[cell+h*PLANE]==AIR) { bits|=1<<h; }
        }
        openBits[cell]=bits;
    }
    // Adds the blocks in view to the scene, ring by ring, as far as the given ring.
    function collect(last as Number) as Void {
        var out=scene;
        var air=openBits, seen=visibleAir, grid=blocks;
        var center=pos, base=feet;
        var low=(1<<(base+1))-1;
        for(var radius=ring;radius<=last;radius+=1) {
            for(var dx=-radius;dx<=radius;dx+=1) {
                var dz=radius-dx.abs();
                if(dx.abs()>7 || dz>7 || center%17+dx<0 || center%17+dx>=17) { continue; }
                for(var side=1;side>=-1;side-=2) {
                    if(side<0 && dz==0) { continue; }
                    var z=dz*side;
                    var cell=center+dx+z*17;
                    if(cell<0 || cell>=289) { continue; }
                    var across=dx==0 ? 0 : seen[cell+(dx>0 ? -1 : 1)];
                    var ahead=z==0 ? 0 : seen[cell+(z>0 ? -17 : 17)];
                    var incoming=radius==0 ? 1<<base : across|ahead;
                    if(incoming==0) { seen[cell]=0; continue; }
                    var empty=air[cell];
                    var path=incoming&empty;
                    if(path!=0 && path!=empty) {
                        var prior=0;
                        while(prior!=path) {
                            prior=path;
                            path=(prior|(prior<<1)|(prior>>1))&empty;
                        }
                    }
                    seen[cell]=path;
                    var upper=(path>>1)&low;
                    var lower=(path<<1)&~low;
                    var exposed=(across|ahead|upper|lower)&~empty&1023;
                    if(exposed==0) { continue; }
                    var count=out.size();
                    for(var y=0;exposed!=0;y+=1) {
                        var bit=1<<y;
                        if((exposed&bit)==0) { continue; }
                        exposed-=bit;
                        var flags=0;
                        if((across&bit)!=0) { flags|=dx>0 ? 1 : 2; }
                        if((ahead&bit)!=0) { flags|=z>0 ? 4 : 8; }
                        if((upper&bit)!=0) { flags|=16; }
                        if((lower&bit)!=0) { flags|=32; }
                        out.add(y|(flags<<4)|(grid[cell+289*y]<<10));
                    }
                    out.add((dx+8)|((z+8)<<4)|(count<<8));
                }
            }
        }
        if(last==TURN_RADIUS) { turnEnd=out.size(); }
        ring=last+1;
    }
    function upright(dc as Dc,a as Number,b as Number,off as Number,col as Number) as Void {
        var za=cornersZ[a],zb=cornersZ[b];
        if(za<=100 && zb<=100) { return; }
        var xa=screenX[a], xb=screenX[b], fa=focal[a], fb=focal[b];
        if(za<100) { xa=233+(cornersX[a]+(cornersX[b]-cornersX[a])*(100-za)/(zb-za))*150/100; }
        if(zb<100) { xb=233+(cornersX[b]+(cornersX[a]-cornersX[b])*(100-zb)/(za-zb))*150/100; }
        if((xa<0 && xb<0) || (xa>466 && xb>466)) { return; }
        var ya=horizon+off*fa/100,yb=horizon+off*fb/100;
        if((ya>466 && yb>466) || (ya+fa<0 && yb+fb<0)) { return; }
        var p=qU, p0=p[0], p1=p[1], p2=p[2], p3=p[3];
        p0[0]=xa;p0[1]=ya;p1[0]=xb;p1[1]=yb;
        p2[0]=xb;p2[1]=yb+fb;p3[0]=xa;p3[1]=ya+fa;
        dc.setColor(col,-1);dc.fillPolygon(p);
        if(focus==(a==0 && b==1 || a==3 ? 17 : 1)) { outline(dc,p); }
    }
    function cap(dc as Dc,off as Number,col as Number) as Void {
        var xs=screenX, fs=focal, zs=cornersZ;
        dc.setColor(col,-1);
        var poly=[] as Array<[Numeric,Numeric]>;
        for(var i=0;i<4;i+=1) {
            var prev=(i+3)%4;
            if((zs[i]<100)!=(zs[prev]<100)) {
                var vx=cornersX[i]+(cornersX[prev]-cornersX[i])*(100-zs[i])/(zs[prev]-zs[i]);
                poly.add([233+vx*150/100,horizon+off*1536/100]);
            }
            if(zs[i]>=100) { poly.add([xs[i],horizon+off*fs[i]/100]); }
        }
        if(poly.size()>=3) { dc.fillPolygon(poly); if(focus==2) { outline(dc,poly); } }
    }
    // Draws the scene back to front, from one place in it down to another. Returns where it stopped.
    function world(dc as Dc,sn as Number,cs as Number,from as Number,stop as Number) as Number {
        var data=scene, at=from;
        if(stop<0) { stop=0; }
        var target=hit<0 || motion>0 || rotating ? -999 : hit%PLANE-pos;
        var layer=hit/PLANE;
        var face=beside-hit;
        var hitFace=face.abs()==PLANE ? 2 : face.abs();
        var xx=cornersX, zz=cornersZ, xs=screenX, fs=focal;
        var a=(cs-sn)/2,b=(cs+sn)/2;
        var ox=(oldX*cs-oldZ*sn)*motion/5, oz=(oldX*sn+oldZ*cs)*motion/5;
        var light=top,front=wall,dark=edge;
        var hor=horizon, eyeY=eye, pPos=pos;
        var p=q, p0=p[0], p1=p[1], p2=p[2], p3=p[3];
        var lastCol=-1;
        dc.setAntiAlias(true);
        while(at>stop) {
            var hdr=data[at-1];
            var dx=(hdr&15)-8, dz=((hdr>>4)&15)-8, end=hdr>>8;
            var limit=at-1;
            at=end;
            var x=dx*cs-dz*sn-ox,z=dx*sn+dz*cs-oz;
            if(z< -625 || x.abs()*10>z*16+13300) { continue; }
            var z0=z-b, z1=z-a, z2=z+b, z3=z+a;
            var allIn=z>=825 || (z0>=100 && z1>=100 && z2>=100 && z3>=100);
            var x0,x1,x2,x3,f0,f1,f2,f3;
            var arraysReady=false;
            if(allIn) {
                x0=233+(x-a)*150/z0; x1=233+(x+b)*150/z1;
                x2=233+(x+a)*150/z2; x3=233+(x-b)*150/z3;
                if((x0< -2 && x1< -2 && x2< -2 && x3< -2) || (x0>468 && x1>468 && x2>468 && x3>468)) { continue; }
                f0=153600/z0; f1=153600/z1; f2=153600/z2; f3=153600/z3;
            } else {
                var d0=z0<100 ? 100 : z0, d1=z1<100 ? 100 : z1, d2=z2<100 ? 100 : z2, d3=z3<100 ? 100 : z3;
                xx[0]=x-a;xx[1]=x+b;xx[2]=x+a;xx[3]=x-b;
                zz[0]=z0;zz[1]=z1;zz[2]=z2;zz[3]=z3;
                x0=233+(x-a)*150/d0; x1=233+(x+b)*150/d1;
                x2=233+(x+a)*150/d2; x3=233+(x-b)*150/d3;
                f0=153600/d0; f1=153600/d1; f2=153600/d2; f3=153600/d3;
                xs[0]=x0;xs[1]=x1;xs[2]=x2;xs[3]=x3;
                fs[0]=f0;fs[1]=f1;fs[2]=f2;fs[3]=f3;
                arraysReady=true;
            }
            var capXSet=false;
            var hitCol=(dx+17*dz==target);
            var colParity=dx+dz+pPos;
            var zBound=z+730;
            var botBound=(466-hor)*zBound;
            var topBound=hor*zBound;
            for(var cursor=end;cursor<limit;cursor+=1) {
                var blk=data[cursor];
                var h=blk&15, mask=(blk>>4)&63, t=blk>>10;
                var off=eyeY-100*(h+1);
                if(off>0 && off*1536>botBound) { continue; }
                if(off< -100 && (-off-100)*1536>topBound) { continue; }
                var blockFocus=(hitCol && h==layer) ? hitFace : 0;
                var tint=((colParity+h)&1)==0 ? 0 : 0x0a0906;
                if((mask&15)!=0) {
                    if(!arraysReady) {
                        xx[0]=x-a;xx[1]=x+b;xx[2]=x+a;xx[3]=x-b;
                        zz[0]=z0;zz[1]=z1;zz[2]=z2;zz[3]=z3;
                        xs[0]=x0;xs[1]=x1;xs[2]=x2;xs[3]=x3;
                        fs[0]=f0;fs[1]=f1;fs[2]=f2;fs[3]=f3;
                        arraysReady=true;
                    }
                    focus=blockFocus;
                    if((mask&1)!=0) { upright(dc,0,3,off,dark[t]-tint); lastCol=-1; }
                    if((mask&2)!=0) { upright(dc,1,2,off,dark[t]-tint); lastCol=-1; }
                    if((mask&4)!=0) { upright(dc,0,1,off,front[t]-tint); lastCol=-1; }
                    if((mask&8)!=0) { upright(dc,3,2,off,front[t]-tint); lastCol=-1; }
                }
                var col;
                if((mask&16)!=0 && off>0) { col=light[t]-tint; }
                else if((mask&32)!=0 && off< -100) { col=dark[t]-tint; off+=100; }
                else { continue; }
                if(allIn) {
                    var y0=hor+off*f0/100, y1=hor+off*f1/100, y2=hor+off*f2/100, y3=hor+off*f3/100;
                    if(!((y0>468 && y1>468 && y2>468 && y3>468) || (y0< -2 && y1< -2 && y2< -2 && y3< -2))) {
                        if(!capXSet) { p0[0]=x0;p1[0]=x1;p2[0]=x2;p3[0]=x3; capXSet=true; }
                        p0[1]=y0;p1[1]=y1;p2[1]=y2;p3[1]=y3;
                        if(col!=lastCol) { dc.setColor(col,-1); lastCol=col; }
                        dc.fillPolygon(p);
                        if(blockFocus==2) { outline(dc,p); lastCol=-1; }
                    }
                } else {
                    focus=blockFocus; cap(dc,off,col); lastCol=-1;
                }
            }
        }
        dc.setAntiAlias(false);
        return at;
    }
    function drawButtons() as Void {
        var d=header.getDc();
        d.setColor(0xffffff,-1);d.clear();
        button(d,0,0,118,42,"    Dig");button(d,126,0,118,42,"   Climb");
        d.fillPolygon([[13,14],[27,14],[20,24]]);
        d.fillPolygon([[137,24],[151,24],[144,14]]);
        d=bar.getDc();
        d.setColor(0xffffff,-1);d.clear();
        button(d,0,0,108,47,"Mine");button(d,119,0,108,47,"Aim");button(d,238,0,108,47,"Build");
    }
    function backdrop(dc as Dc) as Void {
        var outside=(openBits[pos]>>feet)==((1<<(HEIGHT-feet))-1);
        dc.setColor(0xfff4ab,outside ? 0x80d6f5 : 0x1e2d4b);
        dc.clear();
        if(outside) { dc.fillRectangle(302-sine/7,horizon-94,40,40); }
        dc.setColor(outside ? 0x42778a : 0x1e2d4b,-1);
        dc.fillRectangle(0,horizon,466,466-horizon);
    }
    function hud(dc as Dc) as Void {
        dc.drawBitmap(111,34,header);
        var line=notice;
        if(line.equals("")) {
            line=headings[((yaw+22)/45)%8];
            if(feet!=5) { line+="   "+(feet-5).abs()+(feet<5 ? " down" : " up"); }
        }
        label(dc,233,78,line);
        if(staleSlots!=0) {
            var d=bar.getDc();
            for(var i=1;i<=5;i+=1) {
                if((staleSlots&(1<<i))==0) { continue; }
                var x=23+(i-1)*60;
                d.setColor(selected==i ? 0xfff3bb : 0x132e41,-1);
                d.fillRoundedRectangle(x,52,56,55,9);
                d.setColor(top[i],-1);d.fillRectangle(x+5,57,46,45);
                d.setColor(wall[i],-1);d.fillRectangle(x+5,93,46,9);
                d.setColor(0x13273b,-1);
                d.drawText(x+28,60,Graphics.FONT_XTINY,stock[i].toString(),Graphics.TEXT_JUSTIFY_CENTER);
            }
            staleSlots=0;
        }
        dc.drawBitmap(60,294,bar);
        if(rotating || hit<0) { return; }
        dc.setColor(0x182534,-1);dc.fillRectangle(222,207,23,5);dc.fillRectangle(231,198,5,23);
        dc.setColor(0xffffff,-1);dc.fillRectangle(223,208,21,3);dc.fillRectangle(232,199,3,21);
    }
    function onUpdate(dc as Dc) as Void {
        if(ready<PLANE) {
            dc.setColor(0xfff4ab,0x80d6f5);dc.clear();
            if(ready==0) { restore(); menu.drawLogo(top,wall); drawButtons(); }
            if(ready<135 && meadow.frames.size()<3) { meadow.bake(ready/45); }
            for(var i=0;i<45 && ready<PLANE;i+=1) { refresh(ready); ready+=1; }
            dc.setColor(0x152b42,-1);dc.fillRectangle(90,230,ready,8);
            WatchUi.requestUpdate();return;
        }
        if(menu.screen>=HELP) { menu.draw(dc,self); return; }
        if(dirty || motion!=0 || turning!=0) { cached=false; bakeFrom=-1; }
        rotating=dragging || turning!=0;
        var near=rotating || (motion>0 && oldY!=0);
        if(dirty) {
            scene=[];ring=0;dirty=false;
            collect(TURN_RADIUS);
        } else if(near && ring<=LAST_RING) { collect(ring<9 ? ring+1 : LAST_RING); }
        if(!near && ring<=LAST_RING) { collect(LAST_RING); }
        if(rotating) {
            var delta=dragging ? turning : (turning>15 ? 15 : (turning< -15 ? -15 : turning));
            yaw=(yaw+delta+360)%360;turning-=delta;
        }
        horizon=209+slope;
        eye=feet*100+135+oldY*motion*20;
        var theta=yaw*0.017453293;
        var sn=(Math.sin(theta)*1024).toNumber(),cs=(Math.cos(theta)*1024).toNumber();
        sine=sn;cosine=cs;
        if(cached) { dc.drawBitmap(0,0,scenery); }
        else {
            backdrop(dc);
            if(!dragging && turning==0) { aim(sn,cs); }
            world(dc,sn,cs,near ? turnEnd : scene.size(),0);
            if(!rotating && motion==0 && bakeFrom<0) { bakeFrom=scene.size(); }
        }
        meadow.draw(dc,blocks,pos,eye,horizon,sn,cs,near ? TURN_RADIUS : 0,(oldX*cs-oldZ*sn)*motion/5,(oldX*sn+oldZ*cs)*motion/5);
        var beat=meadow.visible || !cached;
        if(beat!=running) {
            running=beat;
            if(running) { heartbeat.start(method(:animate),130,true); }
            else { heartbeat.stop(); }
        }
        if(menu.screen==TITLE) { menu.draw(dc,self); } else { hud(dc); }
        if(motion>0 || (rotating && !dragging)) {
            if(motion>0) { motion-=1; }
            WatchUi.requestUpdate();
        }
    }
}

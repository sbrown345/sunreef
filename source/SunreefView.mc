import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;
import Toybox.Math;
import Toybox.Timer;

class SunreefView extends WatchUi.View {
    const W=17;
    const PLANE=289;
    const HEIGHT=10;
    const AIR=0;
    const ROCK=5;
    const BASE=6;
    var blocks as Array<Number> = new [2890] as Array<Number>;
    var stock as Array<Number> = [0,12,12,12,4,0,0];
    var names as Array<String> = ["Air","Cedar","Sand","Moss","Crystal","Slate","Bedrock"];
    var top as Array<Number> = [0,0xf6b475,0xffdb94,0xa4d952,0x88fff2,0x8799be,0x485a7c];
    var wall as Array<Number> = [0,0xc36a42,0xdb9957,0x69ac48,0x29cfd8,0x536a94,0x32415c];
    var edge as Array<Number> = [0,0x8d4533,0xa16345,0x407c46,0x168baf,0x344669,0x1e2d4b];
    var pos=144;
    var feet=5;
    var yaw=0;
    var turning=0;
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
    var lastNotice="";
    var lastYaw=-1;
    var lastFeet=-1;
    var bar as BufferedBitmap;
    var refreshBar=true;
    var focus=-1;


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
        header=Graphics.createBufferedBitmap({:width=>300,:height=>86}).get();
        bar=Graphics.createBufferedBitmap({:width=>346,:height=>109}).get();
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
    function clearNotice() as Void { notice=""; WatchUi.requestUpdate(); }
    function animate() as Void {
        if(motion==0 && turning==0) {
            meadow.advance();
            WatchUi.requestUpdate();
        }
    }
    function onHide() as Void { timer.stop(); heartbeat.stop(); running=false; }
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
        if(ready<PLANE || motion!=0 || turning!=0) { return; }
        var oct=((yaw+22)/45)%8;
        var d=dirs[oct]*sign, next=pos+d;
        blocked=true;
        if(next%W<1 || next%W>15 || next/W<1 || next/W>15) { tell("Island edge"); return; }
        if(oct%2==1) {
            var dx=next%W-pos%W;
            if(!free(pos+dx) || !free(next-dx)) { tell("Tight corner"); return; }
        }
        if(!free(next)) { tell("Blocked"); return; }
        blocked=false;
        var previous=pos;
        pos=next;
        settle(previous,feet);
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
        if(i<0) { tell("Out of reach"); return; }
        var t=blocks[i];
        if(remove) {
            if(t==BASE || t==AIR) { tell(t==BASE ? "Bedrock" : "Air"); return; }
            blocks[i]=AIR;stock[t]+=1;mined+=1;
            tell("+1 "+names[t]);
        } else {
            if(t!=AIR || (i%PLANE==pos && (i/PLANE==feet || i/PLANE==feet+1))) { tell("No space"); return; }
            if(stock[selected]==0) { tell("Need "+names[selected]); return; }
            blocks[i]=selected;stock[selected]-=1;built+=1;
            tell(names[selected]+" placed");
        }
        refresh(i%PLANE);dirty=true;refreshBar=true;
    }
    function edit(remove as Boolean) as Void {
        if(ready<PLANE || motion!=0 || turning!=0) { return; }
        if(hit<0) { tell("Out of reach"); return; }
        change(remove ? hit : beside,remove);
    }
    function tap(x as Number,y as Number) as Void {
        if(ready<PLANE || motion!=0 || turning!=0) { return; }
        if(y>=130 && y<290) {
            var greeting=meadow.pet(x,y);
            if(!greeting.equals("")) { tell(greeting);return; }
        }
        if(y<80) {
            if(x<210) {
                if(feet==1) { tell("Bedrock"); return; }
                change(pos+(feet-1)*PLANE,true);
                settle(pos,feet);
            } else {
                if(feet+2>=HEIGHT || blocks[pos+(feet+2)*PLANE]!=AIR || stock[selected]==0) { tell("Cannot pillar"); return; }
                var h=feet;
                feet+=1;
                change(pos+h*PLANE,false);
                settle(pos,h);
            }
        } else if(y<130) { rotate(x-233); }
        else if(y>=355 && x>=83 && x<383) {
            selected=1+(x-83)/60;refreshBar=true;tell(names[selected]);
        } else if(y>=290) {
            if(x<170) { edit(true); }
            else if(x>296) { edit(false); }
            else { cached=false; slope=slope==0 ? -165 : (slope==-165 ? -30 : (slope==-30 ? 120 : 0)); }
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
    function collect() as Void {
        var out=[] as Array<Number>;
        var air=openBits, seen=visibleAir, grid=blocks;
        var center=pos, base=feet;
        var low=(1<<(base+1))-1;
        for(var radius=0;radius<=14;radius+=1) {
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
                        out.add(y);out.add(flags);out.add(grid[cell+289*y]);
                    }
                    out.add(dx);out.add(z);out.add(count);
                }
            }
        }
        scene=out; dirty=false;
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
        var p=q;
        p[0][0]=xa;p[0][1]=ya;p[1][0]=xb;p[1][1]=yb;
        p[2][0]=xb;p[2][1]=yb+fb;p[3][0]=xa;p[3][1]=ya+fa;
        dc.setColor(col,-1);dc.fillPolygon(p);
        if(focus==(a==0 && b==1 || a==3 ? 17 : 1)) { outline(dc,p); }
    }
    function cap(dc as Dc,off as Number,col as Number) as Void {
        var p=q, xs=screenX, fs=focal, zs=cornersZ;
        if(zs[0]>=100 && zs[1]>=100 && zs[2]>=100 && zs[3]>=100) {
            var p0=p[0],p1=p[1],p2=p[2],p3=p[3];
            p0[0]=xs[0];p0[1]=horizon+off*fs[0]/100;
            p1[0]=xs[1];p1[1]=horizon+off*fs[1]/100;
            p2[0]=xs[2];p2[1]=horizon+off*fs[2]/100;
            p3[0]=xs[3];p3[1]=horizon+off*fs[3]/100;
            dc.setColor(col,-1);
            dc.fillPolygon(p);
            if(focus==2) { outline(dc,p); }
            return;
        }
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
    function world(dc as Dc,sn as Number,cs as Number) as Void {
        var data=scene, at=data.size();
        var target=hit<0 || motion>0 || turning!=0 ? -999 : hit%PLANE-pos;
        var layer=hit/PLANE;
        var face=beside-hit;
        var xx=cornersX, zz=cornersZ, xs=screenX, fs=focal;
        var a=(cs-sn)/2,b=(cs+sn)/2;
        var ox=(oldX*cs-oldZ*sn)*motion/5, oz=(oldX*sn+oldZ*cs)*motion/5;
        var light=top,front=wall,dark=edge;
        dc.setAntiAlias(true);
        while(at>0) {
            var dx=data[at-3],dz=data[at-2],end=data[at-1];
            var limit=at-3;
            var x=dx*cs-dz*sn-ox,z=dx*sn+dz*cs-oz;
            if(z< -625 || x.abs()*10>z*16+13300) { at=end;continue; }
            xx[0]=x-a;xx[1]=x+b;xx[2]=x+a;xx[3]=x-b;
            zz[0]=z-b;zz[1]=z-a;zz[2]=z+b;zz[3]=z+a;
            for(var n=0;n<4;n+=1) {
                var depth=zz[n]<100 ? 100 : zz[n];
                xs[n]=233+xx[n]*150/depth;
                fs[n]=153600/depth;
            }
            at=end;
            for(var cursor=end;cursor<limit;cursor+=3) {
                var h=data[cursor], mask=data[cursor+1], t=data[cursor+2];
                var off=eye-100*(h+1);
                if(off>0 && off*1536>(466-horizon)*(z+730)) { continue; }
                if(off< -100 && (-off-100)*1536>horizon*(z+730)) { continue; }
                focus=0;
                if(h==layer && dx+17*dz==target) { focus=face.abs()==PLANE ? 2 : face.abs(); }
                var tint=((dx+dz+pos+h)&1)==0 ? 0 : 0x0a0906;
                if((mask&1)!=0) { upright(dc,0,3,off,dark[t]-tint); }
                if((mask&2)!=0) { upright(dc,1,2,off,dark[t]-tint); }
                if((mask&4)!=0) { upright(dc,0,1,off,front[t]-tint); }
                if((mask&8)!=0) { upright(dc,3,2,off,front[t]-tint); }
                if((mask&16)!=0 && off>0) { cap(dc,off,light[t]-tint); }
                if((mask&32)!=0 && off< -100) { cap(dc,off+100,dark[t]-tint); }
            }
        }
        dc.setAntiAlias(false);
    }
    function label(dc as Dc,x as Number,y as Number,s as String) as Void {
        dc.setColor(0x102337,-1);
        dc.drawText(x+2,y+2,Graphics.FONT_XTINY,s,Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(0xffffff,-1);
        dc.drawText(x,y,Graphics.FONT_XTINY,s,Graphics.TEXT_JUSTIFY_CENTER);
    }
    function hud(dc as Dc) as Void {
        if(lastYaw!=yaw || lastFeet!=feet || !lastNotice.equals(notice)) {
            var h=header.getDc();
            h.setColor(0xffffff,-1);h.clear();
            if(notice.equals("")) {
                label(h,87,0,"Dig");label(h,210,0,"Pillar");
            } else { label(h,150,0,notice); }
            label(h,150,38,yaw+"°   "+(feet-5)+"m");
            lastYaw=yaw;lastFeet=feet;lastNotice=notice;
        }
        dc.drawBitmap(83,34,header);
        if(refreshBar) {
            var d=bar.getDc();
            d.setColor(0x122b3b,-1);d.clear();
            label(d,56,4,"Mine");label(d,173,4,"Aim");label(d,288,4,"Build");
            for(var i=1;i<=5;i+=1) {
                var x=23+(i-1)*60;
                d.setColor(selected==i ? 0xfff3bb : 0x132e41,-1);
                d.fillRoundedRectangle(x,52,56,55,9);
                d.setColor(top[i],-1);d.fillRectangle(x+5,57,46,45);
                d.setColor(wall[i],-1);d.fillRectangle(x+5,93,46,9);
                d.setColor(0x13273b,-1);
                d.drawText(x+28,60,Graphics.FONT_XTINY,stock[i].toString(),Graphics.TEXT_JUSTIFY_CENTER);
            }
            refreshBar=false;
        }
        dc.drawBitmap(60,294,bar);
        if(hit<0) { return; }
        dc.setColor(0x182534,-1);dc.fillRectangle(222,207,23,5);dc.fillRectangle(231,198,5,23);
        dc.setColor(0xffffff,-1);dc.fillRectangle(223,208,21,3);dc.fillRectangle(232,199,3,21);
    }
    function onUpdate(dc as Dc) as Void {
        var outside=ready<PLANE || (openBits[pos]>>feet)==((1<<(HEIGHT-feet))-1);
        if(ready<PLANE) {
            dc.setColor(0xfff4ab,0x80d6f5);dc.clear();
            if(ready<135) { meadow.bake(ready/45); }
            for(var i=0;i<45 && ready<PLANE;i+=1) { refresh(ready); ready+=1; }
            dc.setColor(0x152b42,-1);dc.fillRectangle(90,230,ready,8);
            WatchUi.requestUpdate();return;
        }
        if(dirty || motion!=0 || turning!=0) { cached=false; }
        if(dirty) { collect(); }
        if(turning!=0) {
            var delta=turning>15 ? 15 : (turning< -15 ? -15 : turning);
            yaw=(yaw+delta+360)%360;turning-=delta;
        }
        horizon=209+slope;
        eye=feet*100+135+oldY*motion*20;
        var theta=yaw*0.017453293;
        var sn=(Math.sin(theta)*1024).toNumber(),cs=(Math.cos(theta)*1024).toNumber();
        var still=motion==0 && turning==0 && feet==5;
        if(!cached) {
            var target=still ? scenery.getDc() : dc;
            target.setColor(0xfff4ab,outside ? 0x80d6f5 : 0x1e2d4b);
            target.clear();
            if(outside) { target.fillRectangle(302-sn/7,horizon-94,40,40); }
            target.setColor(outside ? 0x42778a : 0x1e2d4b,-1);
            target.fillRectangle(0,horizon,466,466-horizon);
            aim(sn,cs);
            world(target,sn,cs);
            cached=still;
        }
        if(cached) { dc.drawBitmap(0,0,scenery); }
        meadow.draw(dc,blocks,pos,eye,horizon,sn,cs,(oldX*cs-oldZ*sn)*motion/5,(oldX*sn+oldZ*cs)*motion/5);
        if(meadow.visible!=running) {
            running=meadow.visible;
            if(running) { heartbeat.start(method(:animate),130,true); }
            else { heartbeat.stop(); }
        }
        hud(dc);
        if(motion>0 || turning!=0) {
            if(motion>0) { motion-=1; }
            WatchUi.requestUpdate();
        }
    }
}

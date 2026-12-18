import Toybox.Graphics;
import Toybox.Lang;

class Meadow {
    var names as Array<String> = ["Pip","Cloud","Bean"];
    var pats as Array<Number> = [0,0,0];
    var joy as Array<Number> = [0,0,0];
    var frames as Array<BufferedBitmap> = [];
    var hearts as BufferedBitmap;
    var flowers as BufferedBitmap;
    var homes as Array<Number> = [194,196,195];
    var paths as Array<Number> = [-17,-17,17];
    var phase as Array<Number> = [0,8,16];
    var center as Array<Number> = [0,0,0];
    var middle as Array<Number> = [0,0,0];
    var half as Array<Number> = [0,0,0];
    var visible=false;

    function canvas(w as Number,h as Number) as BufferedBitmap {
        var img=Graphics.createBufferedBitmap({:width=>w,:height=>h}).get();
        var d=img.getDc();
        d.setColor(0,-1);
        d.clear();
        return img;
    }
    function initialize() {
        hearts=canvas(11,10);
        var d=hearts.getDc();
        d.setColor(0xff476a,-1);
        d.fillRectangle(1,1,4,5);d.fillRectangle(6,1,4,5);
        d.fillRectangle(0,2,11,3);d.fillRectangle(2,5,7,2);
        d.fillRectangle(3,7,5,1);d.fillRectangle(4,8,3,1);d.fillRectangle(5,9,1,1);
        d.setColor(0xfff1ec,-1);d.fillRectangle(2,2,2,1);
        flowers=canvas(21,7);
        d=flowers.getDc();
        d.setColor(0x459350,-1);d.fillRectangle(0,4,21,3);
        for(var x=3;x<=17;x+=7) {
            d.setColor(x==10 ? 0xff7899 : 0xfff4bf,-1);
            d.fillRectangle(x-1,0,3,7);d.fillRectangle(x-3,2,7,3);
            d.setColor(0xffad23,-1);d.fillRectangle(x-1,2,3,3);
        }
    }
    function bake(i as Number) as Void {
        var img=canvas(32,32);
        var d=img.getDc();
        var rabbit=i==2;
        var wool=i==0 ? 0xfff9e3 : (rabbit ? 0xffcf9a : 0xd8c4ff);
        var shadow=i==0 ? 0xd8bda5 : (rabbit ? 0xd98763 : 0x9986cb);
        var face=rabbit ? 0xffdcaa : (i==0 ? 0x774939 : 0x504269);
        d.setColor(rabbit ? shadow : 0x54333e,-1);
        d.fillRectangle(8,26,5,5);d.fillRectangle(19,26,5,5);
        if(rabbit) {
            d.setColor(wool,-1);
            d.fillRectangle(7,1,6,15);d.fillRectangle(19,1,6,15);
            d.setColor(0xff8f91,-1);
            d.fillRectangle(9,3,3,10);d.fillRectangle(20,3,3,10);
        }
        d.setColor(shadow,-1);
        d.fillRectangle(5,13,22,15);d.fillRectangle(8,10,16,19);
        d.setColor(wool,-1);
        d.fillRectangle(4,13,24,12);d.fillRectangle(7,10,18,17);
        if(!rabbit) {
            d.fillRectangle(10,7,12,5);d.fillRectangle(2,16,28,6);
            d.setColor(face,-1);d.fillRectangle(1,12,30,5);
            d.setColor(0xff9999,-1);d.fillRectangle(2,14,28,2);
        }
        d.setColor(face,-1);
        d.fillRectangle(7,13,18,10);d.fillRectangle(10,14,12,11);
        d.setColor(wool,-1);
        d.fillRectangle(8,10,16,4);d.fillRectangle(12,12,6,3);
        for(var x=10;x<24;x+=10) {
            d.setColor(0x251d39,-1);d.fillRectangle(x,16,3,4);
            d.setColor(0xffffff,-1);d.fillRectangle(x,16,2,1);
            d.setColor(0xff9399,-1);d.fillRectangle(x-1,20,4,1);
        }
        d.setColor(0xffeee0,-1);d.fillRectangle(13,20,6,4);
        d.setColor(0xbc606b,-1);d.fillRectangle(15,20,2,2);
        d.setColor(0x593747,-1);d.fillRectangle(15,23,2,1);
        frames.add(img);
    }
    function pet(x as Number,y as Number) as String {
        for(var i=2;i>=0;i-=1) {
            if(half[i]>0 && (x-center[i]).abs()<=half[i] && (y-middle[i]).abs()<=half[i]) {
                pats[i]+=1; joy[i]=6;
                return names[i]+(pats[i]>=3 ? "  in bloom!" : "   "+pats[i]+" / 3");
            }
        }
        return "";
    }
    function advance() as Void {
        for(var i=0;i<3;i+=1) {
            if(joy[i]>0) { joy[i]-=1; }
            else { phase[i]=(phase[i]+1)%24; }
        }
    }
    function draw(dc as Dc,grid as Array<Number>,pos as Number,eye as Number,horizon as Number,sn as Number,cs as Number,radius as Number,ox as Number,oz as Number) as Void {
        visible=false;
        for(var i=0;i<3;i+=1) {
            half[i]=0;
            var home=homes[i], dest=home+paths[i];
            var p=phase[i], step=p<6 ? 0 : (p<12 ? p-6 : (p<18 ? 6 : 24-p));
            var safe=grid[home+1156]!=0 && grid[home+1445]==0 && home!=pos;
            var away=grid[dest+1156]!=0 && grid[dest+1445]==0 && dest!=pos;
            if(!safe && !away) { continue; }
            if(!safe) { step=6; } else if(!away) { step=0; }
            var dx=(home%17-pos%17)*1024+(dest%17-home%17)*step*1024/6;
            var dz=(home/17-pos/17)*1024+(dest/17-home/17)*step*1024/6;
            if(radius!=0 && dx.abs()+dz.abs()>radius*1024) { continue; }
            var z=(dx*sn+dz*cs)/1024-oz;
            if(z<820 || z>7300) { continue; }
            var x=233+((dx*cs-dz*sn)/1024-ox)*150/z;
            var size=(i==2 ? 166000 : 192000)/z;
            var base=horizon+(eye-500)*1536/z;
            if(x+size/2<0 || x-size/2>466 || base<0 || base-size>466) { continue; }
            var clear=true;
            var steps=(dx.abs()+dz.abs())/128+1;
            for(var j=1;j<steps;j+=1) {
                var a=(pos%17*1024+512+dx*j/steps)/1024;
                var b=(pos/17*1024+512+dz*j/steps)/1024;
                var y=(eye+(554-eye)*j/steps)/100;
                if(grid[a+b*17+y*289]!=0) { clear=false;break; }
            }
            if(!clear) { continue; }
            visible=true;
            var lift=joy[i]>0 ? joy[i]*(7-joy[i])*size/36 : step*(6-step)*size/(i==2 ? 28 : 70);
            var left=x-size/2, top=base-size-lift;
            dc.setColor(0x527445,-1);dc.fillRectangle(x-size/3,base-size/16,2*size/3,size/14+1);
            dc.drawScaledBitmap(left,top,size,size,frames[i]);
            if(pats[i]>=3) { dc.drawScaledBitmap(x-size/3,top+size/5,size*2/3,size/5,flowers); }
            if(joy[i]>0) { dc.drawScaledBitmap(x-size/5,top-size*(10-joy[i])/14,size*2/5,size*2/5,hearts); }
            center[i]=x;middle[i]=top+size/2;half[i]=size*2/5;
        }
    }
}

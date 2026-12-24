import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

enum { PLAYING, TITLE, HELP, HELP_BUTTONS }

class Menu {
    var screen=TITLE;
    var erasing=false;
    var logo as BufferedBitmap;

    function initialize() {
        logo=Graphics.createBufferedBitmap({:width=>336,:height=>88}).get();
    }
    function drawLogo(top as Array<Number>,wall as Array<Number>) as Void {
        var letters=[[15,16,14,1,30],[17,17,17,17,14],[17,25,21,19,17],[30,17,30,18,17],[31,16,30,16,31],[31,16,30,16,31],[31,16,30,16,16]];
        var d=logo.getDc();
        d.setColor(0xffffff,-1);d.clear();
        for(var pass=0;pass<2;pass+=1) {
            for(var i=0;i<letters.size();i+=1) {
                var kind=1+i%4;
                d.setColor(pass==0 ? 0x102337 : top[kind],-1);
                for(var row=0;row<5;row+=1) {
                    for(var bit=0;bit<5;bit+=1) {
                        if((letters[i][row]&(16>>bit))!=0) { 
                            if(pass==0) { d.fillRectangle(i*48+bit*8,row*8,14,16); }
                            else { d.fillRectangle(i*48+bit*8+3,row*8+3,8,8); }
                         }
                    }
                }
            }
        }
        label(d,166,52,"A tiny block island");
    }
    function show(next as Number) as Void {
        screen=next;erasing=false;
        WatchUi.requestUpdate();
    }
    function next(view as SunreefView) as Void {
        if(view.ready<view.PLANE) { return; }
        if(screen==TITLE) { show(view.saved ? PLAYING : HELP); }
        else { show(screen==HELP ? HELP_BUTTONS : PLAYING); }
    }
    function tap(x as Number,y as Number,view as SunreefView) as Void {
        if(view.ready<view.PLANE) { return; }
        if(screen!=TITLE || (y>=270 && y<340)) { next(view); return; }
        var wasErasing=erasing;
        erasing=false;
        if(y>=340 && y<388) {
            if(x<233) { show(HELP); return; }
            view.sound.turn();
        } else if(y>=388 && view.saved) {
            if(wasErasing) { view.restart();show(PLAYING); return; }
            erasing=true;
        }
        WatchUi.requestUpdate();
    }
    function draw(dc as Dc,view as SunreefView) as Void {
        if(screen==TITLE) {
            dc.drawBitmap(67,76,logo);
            button(dc,133,286,200,52,view.saved ? "Continue" : "Play");
            button(dc,74,341,156,45,"Help");
            button(dc,236,341,156,45,view.sound.on ? "Sound: on" : "Sound: off");
            if(view.saved) { button(dc,143,389,180,45,erasing ? "Erase it?" : "New island"); }
            return;
        }
        dc.setColor(0xffffff,0x122b3b);dc.clear();
        if(screen==HELP) {
            var lines=["Slide sideways","to turn round","Tap ahead","to walk","Swipe up or down","to walk or back away","Tap an animal","to pat it"];
            for(var i=0;i<lines.size();i+=1) {
                dc.setColor(i%2==0 ? 0xffdb94 : 0xffffff,-1);
                dc.drawText(233,60+i/2*76+i%2*32,Graphics.FONT_XTINY,lines[i],Graphics.TEXT_JUSTIFY_CENTER);
            }
        } else {
            var names=["Aim","Mine","Build","Dig","Climb"];
            var does=["look up or down","break outlined block","place picked block","drop one block","rise on a block"];
            for(var i=0;i<5;i+=1) {
                button(dc,50,86+i*56,100,46,names[i]);
                dc.drawText(162,83+i*56+23,Graphics.FONT_XTINY,does[i],Graphics.TEXT_JUSTIFY_LEFT|Graphics.TEXT_JUSTIFY_VCENTER);
            }
        }
        button(dc,163,380,140,50,screen==HELP ? "Next" : "Play");
    }
}

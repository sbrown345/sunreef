import Toybox.Application;
import Toybox.Audio;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;

enum { SOUND_STEP, SOUND_MINE, SOUND_BUILD, SOUND_THUD, SOUND_PAT }

class Sound {
    const KEY="sound";
    // The first clip after facts.audioColdAfterMs of quiet stops the app for Audio.play.first.
    const KEEP_WARM_MS=1500;
    var on=false;
    var works=false;
    var clips as Array<Audio.AudioResource> = [];
    var last as Audio.AudioResource?;
    var silence as Audio.AudioResource?;
    var warmer=new Timer.Timer();

    function initialize() {
        if(!(Toybox has :Audio) || !(Audio has :Output)) { return; }
        var ids=[Rez.Audios.Step,Rez.Audios.Mine,Rez.Audios.Build,Rez.Audios.Thud,Rez.Audios.Pat];
        for(var i=0;i<ids.size();i+=1) { clips.add(Application.loadResource(ids[i]) as Audio.AudioResource); }
        silence=Application.loadResource(Rez.Audios.Silence) as Audio.AudioResource;
        works=true;
        var kept=Application.Storage.getValue(KEY) as Boolean?;
        on=kept==null ? System.getDeviceSettings().tonesOn : kept;
    }
    function start() as Void {
        if(!works || !on) { return; }
        warm();
        warmer.start(method(:warm),KEEP_WARM_MS,true);
    }
    function stop() as Void {
        warmer.stop();
        if(works && on) { Audio.Output.stop(); }
    }
    function turn() as Void {
        if(on) { stop(); }
        on=!on;
        Application.Storage.setValue(KEY,on);
        start();
        play(SOUND_PAT);
    }
    function warm() as Void { put(silence); }
    function play(which as Number) as Void {
        if(works && on) { put(clips[which]); }
    }
    // Playing a clip that is still playing stops it (facts.audioReplayStops).
    function put(clip as Audio.AudioResource) as Void {
        var playing=Audio.Output.getState()==Audio.Output.PLAYBACK_PLAYING;
        if(playing && (clip==last || clip==silence)) { return; }
        try {
            Audio.Output.play(clip,0);
            last=clip;
        } catch(e) { works=false; }
    }
}

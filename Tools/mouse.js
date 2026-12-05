// Mouse helper for recordings (osascript -l JavaScript). Exposes post/mv/click/wait.
ObjC.import('CoreGraphics'); ObjC.import('Foundation');
function post(t,x,y){var e=$.CGEventCreateMouseEvent(null,t,$.CGPointMake(x,y),0);$.CGEventPost($.kCGHIDEventTap,e);}
var cur={x:700,y:150};
function mv(x,y,dur){var n=Math.max(2,Math.round(dur*60)),sx=cur.x,sy=cur.y;for(var i=1;i<=n;i++){var k=i/n,e=k<.5?2*k*k:1-Math.pow(-2*k+2,2)/2;post($.kCGEventMouseMoved,sx+(x-sx)*e,sy+(y-sy)*e);$.NSThread.sleepForTimeInterval(1/60);}cur={x:x,y:y};}
function click(){post($.kCGEventLeftMouseDown,cur.x,cur.y);$.NSThread.sleepForTimeInterval(0.07);post($.kCGEventLeftMouseUp,cur.x,cur.y);}
function wait(s){$.NSThread.sleepForTimeInterval(s);}
function at(x,y){cur={x:x,y:y};post($.kCGEventMouseMoved,x,y);}

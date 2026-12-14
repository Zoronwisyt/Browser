#import "AdBlocker.h"

@implementation LiteAdBlocker

+ (NSSet<NSString *> *)blockedDomains {
    static NSSet<NSString *> *domains = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        domains = [NSSet setWithArray:@[
            // Google / DoubleClick / YouTube Ads
            @"doubleclick.net", @"googlesyndication.com", @"googleadservices.com",
            @"adservice.google.com", @"pagead2.googlesyndication.com", @"tpc.googlesyndication.com",
            @"googletagmanager.com", @"google-analytics.com", @"googletagservices.com",
            @"2mdn.net", @"admeld.com", @"admob.com",
            // Major DSPs / SSPs / Ad Exchanges
            @"adnxs.com", @"appnexus.com", @"pubmatic.com", @"rubiconproject.com",
            @"openx.net", @"casalemedia.com", @"indexww.com", @"criteo.com", @"criteo.net",
            @"amazon-adsystem.com", @"media.net", @"adroll.com", @"bidswitch.net",
            @"smartadserver.com", @"advertising.com", @"adtech.de", @"adtechus.com",
            @"zedo.com", @"sovrn.com", @"lijit.com", @"33across.com", @"triplelift.com",
            @"gumgum.com", @"sharethrough.com", @"yieldmo.com", @"kargo.com",
            @"undertone.com", @"conversantmedia.com", @"fastclick.net", @"tribalfusion.com",
            @"exponential.com", @"contextweb.com", @"pulsepoint.com", @"rhythmone.com",
            @"sonobi.com", @"districtm.io", @"emxdgt.com", @"lkqd.net", @"spotxchange.com",
            @"spotx.tv", @"springserve.com", @"fwmrm.net", @"freewheel.tv", @"teads.tv",
            @"connatix.com", @"primis.tech", @"vidazoo.com", @"aniview.com", @"brid.tv",
            @"vidoomy.com", @"unruly.co", @"tremorhub.com", @"innovid.com", @"flashtalking.com",
            @"sizmek.com", @"serving-sys.com", @"adform.net", @"eyeota.net", @"demdex.net",
            @"omtrdc.net", @"krxd.net", @"bluekai.com", @"rlcdn.com", @"tapad.com",
            @"exelator.com", @"crwdcntrl.net", @"lotame.com", @"permutive.com",
            // Native / Content Recommendation Ads
            @"taboola.com", @"taboolasyndication.com", @"outbrain.com", @"outbrainimg.com",
            @"mgid.com", @"revcontent.com", @"zergnet.com", @"dianomi.com", @"nativo.com",
            @"plista.com", @"ligatus.com", @"content.ad", @"adblade.com", @"ayboll.com",
            // Popunders / Redirect / Aggressive Ad Networks
            @"popads.net", @"popcash.net", @"propellerads.com", @"propellerclick.com",
            @"exoclick.com", @"exosrv.com", @"realsrv.com", @"adsterra.com",
            @"highperformanceformat.com", @"effectivegatecpm.com", @"profitablegatecpm.com",
            @"juicyads.com", @"trafficjunky.net", @"trafficstars.com", @"hilltopads.net",
            @"clickadu.com", @"monetag.com", @"ad-maven.com", @"admaven.com",
            @"bidvertiser.com", @"infolinks.com", @"skimresources.com", @"viglink.com",
            @"adf.ly", @"bc.vc", @"sh.st", @"ouo.io", @"linkvertise.com",
            @"ero-advertising.com", @"plugrush.com", @"adxpansion.com", @"tsyndicate.com",
            @"onclkds.com", @"onclickads.net", @"deloplen.com", @"dolohen.com",
            @"pushame.com", @"pushlum.com", @"pushwhy.com", @"alwingulla.com",
            // Trackers / Analytics / Fingerprinting / Push Spam
            @"scorecardresearch.com", @"quantserve.com", @"quantcount.com",
            @"moatads.com", @"adsafeprotected.com", @"doubleverify.com", @"integralads.com",
            @"connect.facebook.net", @"bat.bing.com", @"ads.yahoo.com", @"analytics.yahoo.com",
            @"ads.twitter.com", @"static.ads-twitter.com", @"ads.linkedin.com",
            @"px.ads.linkedin.com", @"analytics.tiktok.com", @"tr.snapchat.com",
            @"sc-static.net", @"ct.pinterest.com", @"hotjar.com", @"fullstory.com",
            @"clarity.ms", @"mouseflow.com", @"crazyegg.com", @"luckyorange.com",
            @"mixpanel.com", @"amplitude.com", @"segment.io", @"segment.com",
            @"optimizely.com", @"visualwebsiteoptimizer.com", @"chartbeat.com",
            @"chartbeat.net", @"parsely.com", @"newrelic.com", @"nr-data.net",
            @"sentry.io", @"bugsnag.com", @"intercom.io", @"intercomcdn.com",
            @"onesignal.com", @"pushwoosh.com", @"pushengage.com", @"clevertap.com",
            @"branch.io", @"app.link", @"appsflyer.com", @"adjust.com", @"kochava.com",
            @"sharethis.com", @"addthis.com", @"addtoany.com"
        ]];
    });
    return domains;
}

+ (BOOL)isBlockedURL:(NSURL *)url mainFrameHost:(NSString *)mainFrameHost {
    if (!url) return NO;
    NSString *host = url.host.lowercaseString;
    if (host.length == 0) return NO;

    NSSet<NSString *> *domains = [self blockedDomains];
    // Walk host labels right-to-left for O(1) suffix matching (e.g. a.b.doubleclick.net)
    NSString *candidate = host;
    while (candidate.length > 0) {
        if ([domains containsObject:candidate]) {
            return YES;
        }
        NSRange dot = [candidate rangeOfString:@"."];
        if (dot.location == NSNotFound) break;
        candidate = [candidate substringFromIndex:(dot.location + 1)];
    }

    // Heuristic subdomain & URL path blocking for third-party ad servers
    NSString *mainLower = mainFrameHost.lowercaseString ?: @"";
    BOOL isSameHost = (mainLower.length > 0 && [host isEqualToString:mainLower]);
    if (!isSameHost) {
        static NSArray<NSString *> *adPrefixes = nil;
        if (!adPrefixes) {
            adPrefixes = @[
                @"ads.", @"ad.", @"adserver.", @"adservice.", @"adsystem.",
                @"adtech.", @"pagead.", @"popads.", @"popunder.", @"banners.",
                @"tracker.", @"tracking.", @"telemetry.", @"pixel.", @"beacon."
            ];
        }
        for (NSString *prefix in adPrefixes) {
            if ([host hasPrefix:prefix]) {
                return YES;
            }
        }
    }

    NSString *pathLower = url.path.lowercaseString ?: @"";
    if (pathLower.length > 0) {
        static NSArray<NSString *> *adPaths = nil;
        if (!adPaths) {
            adPaths = @[
                @"/pagead/", @"/adserver/", @"/adsbygoogle", @"/gpt/pubads",
                @"/prebid", @"/popunder", @"/vast.xml", @"/vpaid", @"/adsystem/"
            ];
        }
        for (NSString *pat in adPaths) {
            if ([pathLower rangeOfString:pat].location != NSNotFound) {
                return YES;
            }
        }
    }

    return NO;
}

+ (NSString *)userScriptSource {
    return
    @"(function(){try{"
    // 1. Brave/EasyList-style universal cosmetic CSS filter
    "var css="
    "'ins.adsbygoogle,.adsbygoogle,[id^=\"google_ads_\"],[id^=\"div-gpt-ad\"],[data-google-query-id],[data-ad-slot],[data-ad-client],[data-ad-unit],[data-ad-region],[data-adsbygoogle-status],'"
    "+'.ad-banner,.ad-slot,.ad-container,.ad-wrapper,.ad-box,.ad-unit,.ad-placeholder,.ad-leaderboard,.ad-sidebar,.ad-footer,.ad-sticky,.sticky-ad,.floating-ad,.interstitial-ad,.banner-ad,.sponsored-content,.sponsored-post,[aria-label=\"Advertisement\"],[aria-label=\"Ads\"],[title=\"Advertisement\"],'"
    "+'.taboola,[id^=\"taboola-\"],.OUTBRAIN,[data-widget-id*=\"outbrain\"],[id^=\"mgid\"],.mgbox,[id^=\"rc-widget\"],.revcontent,.zergnet,.connatix,.primis,'"
    "+'iframe[src*=\"doubleclick\"],iframe[src*=\"googlesyndication\"],iframe[src*=\"adnxs\"],iframe[src*=\"amazon-adsystem\"],iframe[src*=\"criteo\"],iframe[src*=\"taboola\"],iframe[src*=\"outbrain\"],iframe[src*=\"rubicon\"],iframe[src*=\"pubmatic\"],iframe[src*=\"openx\"],iframe[src*=\"popads\"],iframe[src*=\"exoclick\"],iframe[src*=\"adsterra\"],iframe[src*=\"propeller\"],iframe[id^=\"google_ads\"],iframe[name^=\"google_ads\"],'"
    "+'.ytp-ad-module,.ytp-ad-overlay-container,.ytp-ad-player-overlay,.video-ads,.ytd-ad-slot-renderer,ytm-promoted-sparkles-web-renderer,ytm-promoted-sparkles-text-search-renderer'"
    "+'{display:none!important;visibility:hidden!important;height:0!important;min-height:0!important;max-height:0!important;overflow:hidden!important;}';"
    "var st=document.createElement('style');st.type='text/css';st.appendChild(document.createTextNode(css));"
    "(document.head||document.documentElement).appendChild(st);"

    // 2. Host + subdomain + path matcher (ES5)
    "var hostRx=/(^|\\.)(doubleclick\\.net|googlesyndication\\.com|googleadservices\\.com|adservice\\.google\\.com|googletagmanager\\.com|google-analytics\\.com|googletagservices\\.com|2mdn\\.net|admob\\.com|adnxs\\.com|appnexus\\.com|pubmatic\\.com|rubiconproject\\.com|openx\\.net|casalemedia\\.com|indexww\\.com|criteo\\.(com|net)|amazon-adsystem\\.com|media\\.net|adroll\\.com|bidswitch\\.net|smartadserver\\.com|advertising\\.com|adtech\\.de|adtechus\\.com|zedo\\.com|sovrn\\.com|lijit\\.com|33across\\.com|triplelift\\.com|gumgum\\.com|sharethrough\\.com|yieldmo\\.com|kargo\\.com|undertone\\.com|conversantmedia\\.com|contextweb\\.com|pulsepoint\\.com|rhythmone\\.com|sonobi\\.com|spotxchange\\.com|spotx\\.tv|springserve\\.com|fwmrm\\.net|teads\\.tv|connatix\\.com|primis\\.tech|vidazoo\\.com|aniview\\.com|innovid\\.com|flashtalking\\.com|sizmek\\.com|serving-sys\\.com|adform\\.net|demdex\\.net|krxd\\.net|bluekai\\.com|rlcdn\\.com|tapad\\.com|lotame\\.com|permutive\\.com|taboola\\.com|taboolasyndication\\.com|outbrain\\.com|mgid\\.com|revcontent\\.com|zergnet\\.com|dianomi\\.com|nativo\\.com|popads\\.net|popcash\\.net|propellerads\\.com|propellerclick\\.com|exoclick\\.com|exosrv\\.com|realsrv\\.com|adsterra\\.com|highperformanceformat\\.com|effectivegatecpm\\.com|profitablegatecpm\\.com|juicyads\\.com|trafficjunky\\.net|trafficstars\\.com|hilltopads\\.net|clickadu\\.com|monetag\\.com|ad-maven\\.com|admaven\\.com|bidvertiser\\.com|infolinks\\.com|skimresources\\.com|viglink\\.com|onclkds\\.com|onclickads\\.net|deloplen\\.com|dolohen\\.com|scorecardresearch\\.com|quantserve\\.com|moatads\\.com|adsafeprotected\\.com|doubleverify\\.com|connect\\.facebook\\.net|bat\\.bing\\.com|ads\\.yahoo\\.com|ads\\.twitter\\.com|ads\\.linkedin\\.com|analytics\\.tiktok\\.com|tr\\.snapchat\\.com|hotjar\\.com|fullstory\\.com|clarity\\.ms|mouseflow\\.com|crazyegg\\.com|luckyorange\\.com|mixpanel\\.com|amplitude\\.com|segment\\.(io|com)|optimizely\\.com|chartbeat\\.(com|net)|parsely\\.com|newrelic\\.com|nr-data\\.net|sentry\\.io|bugsnag\\.com|intercom\\.io|onesignal\\.com|pushwoosh\\.com|pushengage\\.com|branch\\.io|appsflyer\\.com|adjust\\.com|sharethis\\.com|addthis\\.com)$/i;"
    "var subRx=/^(ads|ad|adserver|adservice|adsystem|adtech|pagead|popads|popunder|banners|tracker|tracking|telemetry|pixel|beacon)\\./i;"
    "var pathRx=/(\\/pagead\\/|\\/adserver\\/|\\/adsbygoogle|\\/gpt\\/pubads|\\/prebid|\\/popunder|\\/vast\\.xml|\\/vpaid|\\/adsystem\\/)/i;"
    "function blk(u){try{if(!u)return false;var s=String(u);if(s.indexOf('data:')===0||s.indexOf('blob:')===0)return false;var a=document.createElement('a');a.href=s;var h=(a.hostname||'').toLowerCase();if(!h)return false;if(hostRx.test(h))return true;if(h!==location.hostname.toLowerCase()&&subRx.test(h))return true;if(pathRx.test(a.pathname||''))return true;return false;}catch(e){return false;}}"

    // 3. Intercept fetch, XHR, sendBeacon, window.open
    "if(window.fetch){var nf=window.fetch;window.fetch=function(i,o){var u=(typeof i==='string')?i:(i&&i.url);if(u&&blk(u)){return Promise.resolve(new Response('',{status:204}));}return nf.apply(this,arguments);};}"
    "if(window.XMLHttpRequest){var xo=XMLHttpRequest.prototype.open;XMLHttpRequest.prototype.open=function(m,u){this._lbBlk=blk(u);return xo.apply(this,arguments);};var xs=XMLHttpRequest.prototype.send;XMLHttpRequest.prototype.send=function(){if(this._lbBlk){return;}return xs.apply(this,arguments);};}"
    "if(navigator.sendBeacon){var sb=navigator.sendBeacon;navigator.sendBeacon=function(u){if(blk(u))return true;return sb.apply(this,arguments);};}"
    "var wo=window.open;window.open=function(u){if(!u||blk(u))return null;return wo?wo.apply(this,arguments):null;};"

    // 4. Block dynamic <script> & <iframe> ad loader injection before network fetch
    "function shouldDropEl(el){try{if(!el||el.nodeType!==1)return false;var t=(el.tagName||'').toUpperCase();if(t==='SCRIPT'||t==='IFRAME'){var src=el.src||(el.getAttribute&&el.getAttribute('src'));if(src&&blk(src))return true;}}catch(e){}return false;}"
    "var ac=Node.prototype.appendChild;Node.prototype.appendChild=function(n){if(shouldDropEl(n))return n;return ac.call(this,n);};"
    "var ib=Node.prototype.insertBefore;Node.prototype.insertBefore=function(n,r){if(shouldDropEl(n))return n;return ib.call(this,n,r);};"

    // 5. Brave-style ad-script stubs so sites don't stall waiting for blocked ad SDKs
    "if(!window.adsbygoogle){window.adsbygoogle={loaded:true,push:function(){}};}"
    "if(!window.googletag){var noopSlot={addService:function(){return this;},defineSizeMapping:function(){return this;},setTargeting:function(){return this;},setCollapseEmptyDiv:function(){return this;}};window.googletag={cmd:[],apiReady:true,pubads:function(){return{addEventListener:function(){},enableSingleRequest:function(){},setTargeting:function(){},collapseEmptyDivs:function(){},refresh:function(){},disableInitialLoad:function(){}};},enableServices:function(){},defineSlot:function(){return noopSlot;},defineOutOfPageSlot:function(){return noopSlot;},display:function(){},destroySlots:function(){}};}"

    // 6. One-shot DOM cleanup (no heavy MutationObserver on iPad 4) + lightweight YouTube ad skipper
    "document.addEventListener('DOMContentLoaded',function(){try{var els=document.querySelectorAll('iframe[src],script[src]');for(var i=0;i<els.length;i++){var src=els[i].getAttribute('src');if(src&&blk(src)&&els[i].parentNode){els[i].parentNode.removeChild(els[i]);}}}catch(e){}});"
    "if(/(^|\\.)youtube\\.com$/i.test(location.hostname)){setInterval(function(){try{var sk=document.querySelector('.ytp-ad-skip-button,.ytp-ad-skip-button-modern');if(sk)sk.click();var ad=document.querySelector('.ad-showing video');if(ad&&isFinite(ad.duration)&&ad.duration>0){ad.currentTime=ad.duration;ad.muted=true;}}catch(e){}},1000);}"
    "}catch(e){}})();";
}

+ (NSString *)ios10CompatScriptSourceLowRAM:(BOOL)lowRAM {
    NSString *lowRAMJS = lowRAM
        ? @"try{Object.defineProperty(window,'devicePixelRatio',{get:function(){return 1;},configurable:true});}catch(e){}"
          @"if(/(^|\\.)youtube\\.com$/i.test(location.hostname)){"
          @"var ys=document.createElement('style');ys.type='text/css';"
          @"ys.appendChild(document.createTextNode('ytm-video-preview,.video-preview-container,ytd-moving-thumbnail-renderer{display:none!important;}'));"
          @"(document.head||document.documentElement).appendChild(ys);"
          @"var _sa=Element.prototype.setAttribute;Element.prototype.setAttribute=function(k,v){"
          @"if(k==='src'&&this.tagName==='IMG'&&typeof v==='string'&&v.indexOf('ytimg.com')!==-1){"
          @"v=v.replace(/\\/(maxresdefault|hq720|sddefault)\\.(jpg|webp)/,'/mqdefault.jpg');"
          @"}return _sa.call(this,k,v);};"
          @"}"
        : @"";

    return [NSString stringWithFormat:
    @"(function(){try{"
    "%@"
    // ES5 polyfills for APIs missing in iOS 10.3.3 WebKit (used by aniwatchtv/megacloud/jwplayer/videojs)
    "if(typeof window.globalThis==='undefined'){window.globalThis=window;}"
    "if(typeof window.queueMicrotask!=='function'){window.queueMicrotask=function(fn){Promise.resolve().then(fn);};}"
    "if(!Object.fromEntries){Object.fromEntries=function(it){var o={};if(!it)return o;for(var i=0;i<it.length;i++){o[it[i][0]]=it[i][1];}return o;};}"
    "if(!Object.hasOwn){Object.hasOwn=function(o,k){return Object.prototype.hasOwnProperty.call(o,k);};}"
    "if(!Array.prototype.flat){Array.prototype.flat=function(d){var dp=d===undefined?1:Number(d);return dp>0?this.reduce(function(a,v){return a.concat(Array.isArray(v)?v.flat(dp-1):v);},[]):this.slice();};}"
    "if(!Array.prototype.flatMap){Array.prototype.flatMap=function(fn,t){return this.map(fn,t).flat(1);};}"
    "if(!Array.prototype.at){Array.prototype.at=function(n){n=Math.trunc(n)||0;if(n<0)n+=this.length;return(n<0||n>=this.length)?undefined:this[n];};}"
    "if(!String.prototype.replaceAll){String.prototype.replaceAll=function(s,r){return(s instanceof RegExp)?this.replace(s,r):this.split(String(s)).join(String(r));};}"
    "if(!String.prototype.trimStart){String.prototype.trimStart=function(){return this.replace(/^\\s+/,'');};}"
    "if(!String.prototype.trimEnd){String.prototype.trimEnd=function(){return this.replace(/\\s+$/,'');};}"
    "if(!String.prototype.at){String.prototype.at=function(n){n=Math.trunc(n)||0;if(n<0)n+=this.length;return(n<0||n>=this.length)?undefined:this.charAt(n);};}"
    "if(typeof Promise!=='undefined'&&!Promise.prototype.finally){Promise.prototype.finally=function(cb){var P=this.constructor;return this.then(function(v){return P.resolve(cb()).then(function(){return v;});},function(r){return P.resolve(cb()).then(function(){throw r;});});};}"
    "if(typeof Promise!=='undefined'&&!Promise.allSettled){Promise.allSettled=function(ps){return Promise.all(Array.prototype.slice.call(ps).map(function(p){return Promise.resolve(p).then(function(v){return{status:'fulfilled',value:v};},function(r){return{status:'rejected',reason:r};});}));};}"
    "if(typeof NodeList!=='undefined'&&!NodeList.prototype.forEach){NodeList.prototype.forEach=Array.prototype.forEach;}"
    "if(typeof Element!=='undefined'&&!Element.prototype.replaceChildren){Element.prototype.replaceChildren=function(){while(this.firstChild)this.removeChild(this.firstChild);for(var i=0;i<arguments.length;i++){var n=arguments[i];this.appendChild(typeof n==='string'?document.createTextNode(n):n);}};}"
    "if(typeof window.AbortController==='undefined'){window.AbortController=function(){this.signal={aborted:false,addEventListener:function(){},removeEventListener:function(){}};};window.AbortController.prototype.abort=function(){this.signal.aborted=true;};}"
    "if(typeof window.ResizeObserver==='undefined'){window.ResizeObserver=function(cb){this._cb=cb;};window.ResizeObserver.prototype.observe=function(el){var self=this;setTimeout(function(){try{if(self._cb&&el)self._cb([{target:el,contentRect:el.getBoundingClientRect()}]);}catch(e){}},50);};window.ResizeObserver.prototype.unobserve=function(){};window.ResizeObserver.prototype.disconnect=function(){};}"
    // Viewport-checked IntersectionObserver (prevents infinite-scroll OOM on YouTube/feed sites)
    "if(typeof window.IntersectionObserver==='undefined'){"
    "var _ioList=[];var _ioTimer=null;"
    "function _ioCheck(){_ioTimer=null;var vh=window.innerHeight||768;for(var i=0;i<_ioList.length;i++){var o=_ioList[i];var entries=[];for(var j=0;j<o._els.length;j++){var item=o._els[j];if(!item||item.seen)continue;try{var r=item.el.getBoundingClientRect();if((r.width>0||r.height>0)&&r.top<vh+120&&r.bottom>-120){item.seen=true;entries.push({target:item.el,isIntersecting:true,intersectionRatio:1,boundingClientRect:r});}}catch(e){}}if(entries.length&&o._cb){try{o._cb(entries,o);}catch(e){}}}}"
    "function _ioSched(){if(!_ioTimer){_ioTimer=setTimeout(_ioCheck,250);}}"
    "window.addEventListener('scroll',_ioSched,true);window.addEventListener('resize',_ioSched,false);"
    "window.IntersectionObserver=function(cb){this._cb=cb;this._els=[];_ioList.push(this);};"
    "window.IntersectionObserver.prototype.observe=function(el){if(!el)return;this._els.push({el:el,seen:false});_ioSched();};"
    "window.IntersectionObserver.prototype.unobserve=function(el){this._els=this._els.filter(function(x){return x.el!==el;});};"
    "window.IntersectionObserver.prototype.disconnect=function(){this._els=[];};"
    "}"
    // Native HLS (.m3u8) fallback for iOS 10 (no MediaSource / hls.js)
    "function attachHLS(u){try{if(!u||typeof u!=='string'||u.indexOf('.m3u8')===-1)return;setTimeout(function(){try{var v=document.querySelector('video');if(v&&(!v.src||v.src.indexOf('blob:')===0)){v.setAttribute('playsinline','');v.setAttribute('webkit-playsinline','');v.setAttribute('controls','');v.src=u;v.load();}}catch(e){}},250);}catch(e){}}"
    "if(!window.MediaSource){"
    "if(window.fetch){var _cf=window.fetch;window.fetch=function(i,o){var u=(typeof i==='string')?i:(i&&i.url);if(u)attachHLS(u);return _cf.apply(this,arguments);};}"
    "if(window.XMLHttpRequest){var _cx=XMLHttpRequest.prototype.open;XMLHttpRequest.prototype.open=function(m,u){if(u)attachHLS(String(u));return _cx.apply(this,arguments);};}"
    "}"
    "}catch(e){}})();", lowRAMJS];
}

@end

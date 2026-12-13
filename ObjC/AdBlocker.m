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

@end

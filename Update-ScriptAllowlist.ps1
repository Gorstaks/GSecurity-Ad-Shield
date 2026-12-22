<#
.SYNOPSIS
  Regenerates allowlist.js (third-party script allowlist) from the third-party-web dataset.

.DESCRIPTION
  Source: https://github.com/patrickhulce/third-party-web (data/entities.js), the dataset behind
  the HTTP Archive Web Almanac "Third Parties" chapter. It names the companies behind third-party
  script hosts and puts each in a category.

  Kept: categories cdn, video, hosting, utility (library CDNs, fonts, video players, site builders,
  payments, captcha, sign-in, maps, search, error reporting, certificate seals), plus the curated
  list below (asset hosts of large sites).
  Dropped: ad, analytics, social, tag-manager, marketing, customer-success, consent-provider,
  content, other.
  Then removed (see $ExcludedEntities / $ExcludedDomains): any host where an arbitrary person can
  publish JavaScript (npm/GitHub CDNs, cloud storage buckets, generic customer CDNs, user uploads),
  IP/geolocation lookups, ad-fraud fingerprinting, session replay and push-notification spam.

  Scripts served by the page's own site are never affected; this list only governs third-party
  scripts. Block rules in rules.json / threats.json / adlist.json still win over this list.

.EXAMPLE
  ./Update-ScriptAllowlist.ps1
#>
[CmdletBinding()]
param(
    [string]$SourceUrl = 'https://raw.githubusercontent.com/patrickhulce/third-party-web/master/data/entities.js',
    [string]$OutFile
)
$ErrorActionPreference = 'Stop'
if (-not $OutFile) { $OutFile = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'allowlist.js' }

$KeepCategories = @('cdn', 'video', 'hosting', 'utility')

# Whole entities removed, with the reason.
$ExcludedEntities = @{
    # Anyone can publish code here (npm packages, GitHub repos, user uploads, storage buckets)
    'JSDelivr CDN' = 'serves any npm package or GitHub repo'
    'Unpkg' = 'serves any npm package'
    'ESM>CDN' = 'serves any npm package'
    'JSPM' = 'serves any npm package'
    'GitHub' = 'github.io pages, raw user content'
    'Imgur' = 'user uploads'
    'Dropbox' = 'user uploads'
    'Box' = 'user uploads'
    'Netlify' = 'anyone can deploy a site'
    'Builder' = 'user-built content'
    'Framer CDN' = 'user-built content'
    'Blogger' = 'anyone can create a blogspot site'
    'Firebase' = 'per-project storage, anyone can create one'
    # Generic CDN / hosting customer domains: any paying customer shares the domain
    'Akamai' = 'generic customer CDN domains'
    'Azure Web Services' = 'azurewebsites.net / blob storage, anyone can create one'
    'Amazon CloudFront' = 'generic customer CDN domain'
    'Fastly' = 'generic customer CDN domain'
    'Key CDN' = 'generic customer CDN domain'
    'Highwinds' = 'generic customer CDN domain'
    'Level 3 Communications' = 'generic customer CDN domain'
    'Cachefly' = 'generic customer CDN domain'
    'Verizon Digital Media CDN' = 'generic customer CDN domain'
    'LeaseWeb' = 'generic customer CDN domain'
    'Layer0' = 'generic customer CDN domain'
    'Rackspace' = 'generic customer CDN domain'
    'Elastic Load Balancing' = 'generic hosting'
    'Contabo' = 'generic hosting (raw IP)'
    'RapidAPI' = 'proxies arbitrary third-party APIs'
    # IP address / geolocation lookup
    'Ipify' = 'IP lookup'
    'Geoplugin' = 'IP geolocation'
    'freegeoip.net' = 'IP geolocation'
    'ipinfo.io' = 'IP geolocation'
    'MaxMind' = 'IP geolocation'
    'Pointpin' = 'IP geolocation'
    'Debenhams Geo Location' = 'IP geolocation'
    # Ad tech / ad-fraud fingerprinting filed under utility
    'Pixalate' = 'ad-fraud fingerprinting'
    'White Ops' = 'ad-fraud fingerprinting'
    'Forensiq' = 'ad-fraud fingerprinting'
    'Fraudlogix' = 'ad-fraud fingerprinting'
    'Adledge' = 'ad verification'
    'Advolution' = 'advertising'
    'European Interactive Digital ad Alli' = 'advertising'
    'prebid.org' = 'header bidding (advertising)'
    'Optimise Media Group' = 'affiliate advertising'
    'AdMan Media' = 'video advertising'
    # Tracking, session replay, push spam, pop-ups
    'Clarity' = 'session replay'
    'Noibu' = 'session replay'
    'mParticle' = 'customer data / tracking'
    'Coherent Path' = 'marketing'
    'Revlifter' = 'marketing'
    'G2' = 'marketing widget'
    'OneSignal' = 'push notifications'
    'Firepush' = 'push notifications'
    'Roost' = 'push notifications'
    'GetSiteControl' = 'pop-ups'
    'WisePops' = 'pop-ups'
    # URL shorteners / placeholder generators: no reason to serve scripts
    'Bitly' = 'URL shortener'
    'TinyURL' = 'URL shortener'
    'placehold.it' = 'placeholder images'
    'Dynamic Dummy Image Generator' = 'placeholder images'
    'rss2json' = 'proxies arbitrary feeds'
}

# Single domains removed from otherwise kept entities.
$ExcludedDomains = @(
    'storage.googleapis.com',        # Google Cloud Storage buckets (anyone)
    'commondatastorage.googleapis.com',
    'lh3.googleusercontent.com',     # user content
    'static.cloudflareinsights.com', # analytics
    'nel.cloudflare.com',            # network error logging beacon
    'wordpress.com',                 # anyone can create a wordpress.com site (wp.com asset hosts stay)
    'i0.wp.com', 'i1.wp.com', 'i2.wp.com', # image proxy for arbitrary URLs
    'googleapis.com',                # parent of storage/firebase buckets; specific Google API hosts are curated
    'firebasestorage.googleapis.com',
    'wixstatic.com',                 # Wix user uploads (platform code is static.parastorage.com)
    'squarespace.com',               # anyone can create a *.squarespace.com site (asset hosts are curated)
    'wpengine.com', 'typepad.com', 'ipage.com', 'ehosts.net', 'peer1.com', 'onmodulus.net', # customer hosting
    'cdn77.org', 'netdna-cdn.com', 'netdna-ssl.com', 'turbobytes.net', 'warpcache.net', 'gccdn.net',
    'hiberniacdn.com', 'nexcesscdn.net', 'insnw.net', 'squixa.net', # generic customer CDN domains
    'creative-serving.com', 'goadservices.com', 'audienceiq.com', 'experianmarketingservices.digital' # ad / marketing
)

# Asset hosts of large sites that serve their own code from another site, plus core infrastructure
# the dataset files under categories that are dropped above. Same exclusion rules apply.
$CuratedHosts = @(
    # Library CDNs (curated, not open publish)
    'cdnjs.cloudflare.com', 'ajax.cloudflare.com', 'ajax.googleapis.com', 'code.jquery.com',
    'ajax.aspnetcdn.com', 'stackpath.bootstrapcdn.com', 'maxcdn.bootstrapcdn.com', 'netdna.bootstrapcdn.com',
    'cdn.tailwindcss.com', 'use.fontawesome.com', 'kit.fontawesome.com', 'use.typekit.net',
    'cdn.datatables.net', 'cdn.plot.ly', 'cdn.ckeditor.com', 'cdn.tiny.cloud', 'cdn.quilljs.com',
    'vjs.zencdn.net', 'polyfill-fastly.io', 'cdn.ampproject.org',
    # Google infrastructure (not ads or analytics)
    'gstatic.com', 'gstatic.cn', 'apis.google.com', 'accounts.google.com', 'www.google.com',
    'maps.googleapis.com', 'maps.gstatic.com', 'translate.googleapis.com', 'translate.google.com',
    'www.recaptcha.net', 'recaptcha.net', 'pay.google.com',
    # Captcha and bot checks
    'challenges.cloudflare.com', 'hcaptcha.com', 'arkoselabs.com', 'funcaptcha.com', 'geetest.com',
    # Payments and identity
    'js.stripe.com', 'm.stripe.network', 'js.braintreegateway.com', 'assets.braintreegateway.com',
    'paypal.com', 'paypalobjects.com', 'checkout.razorpay.com', 'checkoutshopper-live.adyen.com',
    'js.squareup.com', 'web.squarecdn.com', 'applepay.cdn-apple.com', 'appleid.cdn-apple.com',
    'login.microsoftonline.com', 'alcdn.msauth.net', 'aadcdn.msauth.net', 'cdn.auth0.com', 'login.live.com',
    # Video and audio embeds
    'youtube.com', 'youtube-nocookie.com', 'ytimg.com', 'player.vimeo.com', 'vimeocdn.com',
    'w.soundcloud.com', 'widget.mixcloud.com', 'open.spotify.com', 'twitch.tv', 'jwpcdn.com',
    'players.brightcove.net', 'dailymotion.com', 'dmcdn.net', 'fast.wistia.com', 'fast.wistia.net',
    # Maps
    'api.mapbox.com', 'api.tiles.mapbox.com', 'cdn.maptiler.com',
    # Site builders (platform code)
    's0.wp.com', 's1.wp.com', 's2.wp.com', 'c0.wp.com', 'widgets.wp.com', 'static.parastorage.com',
    'static1.squarespace.com', 'assets.squarespace.com', 'cdn.prod.website-files.com',
    'assets.website-files.com', 'd3e54v103j8qbb.cloudfront.net', 'cdn.shopify.com',
    # Asset hosts of large sites
    'fbcdn.net', 'redditstatic.com', 'twimg.com', 'licdn.com', 'pinimg.com', 'githubassets.com',
    'gitlab-static.net', 'microsoft.com', 'live.com', 'office.net', 'sfx.ms', 'steamstatic.com',
    'wikimedia.org', 'wikipedia.org', 'sstatic.net', 'cloudflare.com', 'amazon.com',
    'ssl-images-amazon.com', 'media-amazon.com', 'ebaystatic.com', 'tiktokcdn.com', 'tiktokcdn-us.com',
    'ibytedtos.com', 'byteoversea.com', 'yastatic.net', 'vk.com', 'bdstatic.com', 'alicdn.com',
    'qpic.cn', 'gtimg.com', 'gtimg.cn', 'qq.com', 'algolia.net', 'algolianet.com', 'cdn.embedly.com'
)

# Hosts that rules.json blocks outright at priority 1 but that are allowed here for scripts.
$Override = @('cdn.prod.website-files.com')

function ConvertTo-DnrDomain([string]$d) {
    $d = $d.Trim().ToLowerInvariant()
    if ($d.StartsWith('*.')) { $d = $d.Substring(2) }
    if ($d -match '^\d{1,3}(\.\d{1,3}){3}$') { return $null }       # raw IPs
    if ($d -notmatch '^[a-z0-9]([a-z0-9-]*[a-z0-9])?(\.[a-z0-9]([a-z0-9-]*[a-z0-9])?)+$') { return $null }
    return $d
}

Write-Host "Fetching $SourceUrl"
$text = (Invoke-WebRequest -UseBasicParsing -Uri $SourceUrl -TimeoutSec 60).Content
$lines = $text -split "`r?`n"

# entities.js is a module.exports array; parse the top-level name / category / domains fields.
$entities = New-Object System.Collections.Generic.List[object]
$cur = $null; $inDomains = $false
foreach ($ln in $lines) {
    if ($ln -match '^  \{\s*$') {
        $cur = [pscustomobject]@{ Name = ''; Category = ''; Domains = New-Object System.Collections.Generic.List[string] }
        $entities.Add($cur); $inDomains = $false; continue
    }
    if ($null -eq $cur) { continue }
    if ($ln -match "^    name: ['""](.+)['""],") { $cur.Name = $Matches[1]; continue }
    if ($ln -match "^    category: '([^']+)'") { $cur.Category = $Matches[1]; continue }
    if ($ln -match '^    domains: \[(.*)\],?\s*$') {
        foreach ($m in [regex]::Matches($Matches[1], "'([^']+)'")) { $cur.Domains.Add($m.Groups[1].Value) }
        continue
    }
    if ($ln -match '^    domains: \[\s*$') { $inDomains = $true; continue }
    if ($inDomains) {
        if ($ln -match '^    \]') { $inDomains = $false; continue }
        foreach ($m in [regex]::Matches($ln, "'([^']+)'")) { $cur.Domains.Add($m.Groups[1].Value) }
    }
}
if ($entities.Count -lt 1000) { throw "Parsed only $($entities.Count) entities; the source format may have changed." }

# Domains of every excluded entity are removed from the curated list too.
$denied = New-Object 'System.Collections.Generic.HashSet[string]'
foreach ($d in $ExcludedDomains) { [void]$denied.Add($d) }
foreach ($e in $entities | Where-Object { $ExcludedEntities.ContainsKey($_.Name) }) {
    foreach ($d in $e.Domains) { $n = ConvertTo-DnrDomain $d; if ($n) { [void]$denied.Add($n) } }
}
$missing = $ExcludedEntities.Keys | Where-Object { $n = $_; -not ($entities | Where-Object Name -eq $n) }
if ($missing) { Write-Warning ("Excluded entities not found in source: " + ($missing -join ', ')) }

# An allowed domain covers all its subdomains, so a parent of a denied host would re-allow it.
function Test-CoversDenied([string]$d) {
    foreach ($x in $denied) { if ($x -ne $d -and $x.EndsWith('.' + $d)) { return $true } }
    return $false
}
$generated = New-Object 'System.Collections.Generic.SortedSet[string]'
$kept = 0
foreach ($e in $entities) {
    if ($KeepCategories -notcontains $e.Category) { continue }
    if ($ExcludedEntities.ContainsKey($e.Name)) { continue }
    $kept++
    foreach ($d in $e.Domains) {
        $n = ConvertTo-DnrDomain $d
        if ($n -and -not $denied.Contains($n) -and -not (Test-CoversDenied $n)) { [void]$generated.Add($n) }
    }
}
$curated = New-Object 'System.Collections.Generic.SortedSet[string]'
foreach ($d in $CuratedHosts) { $n = ConvertTo-DnrDomain $d; if ($n -and -not $denied.Contains($n) -and -not (Test-CoversDenied $n)) { [void]$curated.Add($n) } }
foreach ($d in $curated) { [void]$generated.Remove($d) }

function Format-JsList($items) { ($items | ForEach-Object { "  `"$_`"," }) -join "`n" }

$date = (Get-Date).ToString('yyyy-MM-dd')
$js = @"
/**
 * GSecurity Ad Shield - third-party script allowlist.
 * GENERATED by Update-ScriptAllowlist.ps1 on $date. Do not edit by hand; edit the script and rerun it.
 *
 * Policy: a script loaded from a different site than the page is blocked unless its host is listed
 * here. Scripts served by the page's own site are never affected, so every site keeps working.
 * Matching is by request domain, so "typekit.net" also covers "use.typekit.net".
 *
 * Source: patrickhulce/third-party-web data/entities.js ($($entities.Count) entities; $kept kept from
 * categories $($KeepCategories -join ', ')), plus a curated list of asset hosts of large sites.
 * Removed: ads, analytics, tag managers, social trackers, marketing, and every host where an
 * arbitrary person can publish JavaScript (npm/GitHub CDNs such as jsdelivr and unpkg, cloud storage
 * buckets, generic customer CDN domains, user uploads such as cdn.discordapp.com), IP lookups,
 * ad-fraud fingerprinting, session replay and push-notification services.
 *
 * Existing block rules (rules.json, threats.json, adlist.json, background.js) still win: the
 * allowlist is an exclusion on one low-priority block rule, never an allow rule.
 */
const SCRIPT_ALLOWLIST_ENABLED = true;

/**
 * Hosts that rules.json blocks outright at priority 1 but that are on the allowlist.
 * Third-party scripts from these hosts get an allow rule at priority 2.
 */
const SCRIPT_ALLOWLIST_OVERRIDE = [
$(Format-JsList $Override)
];

const SCRIPT_ALLOWLIST = [
  /* Curated: core infrastructure and asset hosts of large sites ($($curated.Count)) */
$(Format-JsList $curated)

  /* third-party-web: $($KeepCategories -join ', ') ($($generated.Count)) */
$(Format-JsList $generated)
];
"@
[System.IO.File]::WriteAllText($OutFile, $js.Replace("`r`n", "`n") + "`n", (New-Object System.Text.UTF8Encoding($false)))
Write-Host "Wrote $OutFile : $($curated.Count) curated + $($generated.Count) generated hosts; $($denied.Count) hosts denied."

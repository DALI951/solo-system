<?php
declare(strict_types=1);

$code = strtoupper(preg_replace('/[^A-Za-z0-9_-]/', '', (string)($_GET['code'] ?? '')) ?: '');
$inviterName = 'a Solo System athlete';
$inviterHandle = '';

$primaryStore = __DIR__ . '/../data/invites.json';
$storePath = is_file($primaryStore) ? $primaryStore : (sys_get_temp_dir() . '/solosystem_invites.json');
if ($code !== '' && is_file($storePath)) {
    $dec = json_decode((string)@file_get_contents($storePath), true);
    $entry = is_array($dec['friends'][$code] ?? null) ? $dec['friends'][$code] : null;
    if ($entry) {
        if (!empty($entry['name'])) {
            $inviterName = (string)$entry['name'];
        }
        if (!empty($entry['username'])) {
            $inviterHandle = '@' . (string)$entry['username'];
        }
    }
}

$safeCode = htmlspecialchars($code !== '' ? $code : 'SOLOSYSTEM', ENT_QUOTES, 'UTF-8');
$safeName = htmlspecialchars($inviterName, ENT_QUOTES, 'UTF-8');
$safeHandle = htmlspecialchars($inviterHandle, ENT_QUOTES, 'UTF-8');
$deepLink = 'solosystem://invite/' . rawurlencode($code);
$canonical = 'https://modali.powerpme.com/solo-system/invite/' . rawurlencode($code);
?>
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Join <?= $safeName ?> on Solo System</title>
  <meta name="description" content="Train with 3D sculpted muscular anatomy, grounded calisthenics form demos, PR trials &amp; monthly/yearly friend challenges on Solo System. 100% free &amp; zero ads." />
  <link rel="canonical" href="<?= htmlspecialchars($canonical, ENT_QUOTES, 'UTF-8') ?>" />
  <meta property="og:type" content="website" />
  <meta property="og:site_name" content="Solo System" />
  <meta property="og:title" content="⚡ Join <?= $safeName ?> on Solo System" />
  <meta property="og:description" content="Add <?= $safeHandle !== '' ? $safeHandle : $safeName ?> with code <?= $safeCode ?> to track PR breakthroughs and battle in Monthly &amp; Yearly bodyweight challenges." />
  <meta property="og:url" content="<?= htmlspecialchars($canonical, ENT_QUOTES, 'UTF-8') ?>" />
  <meta property="og:image" content="https://modali.powerpme.com/solo-system/og-image.png" />
  <meta property="og:image:width" content="1200" />
  <meta property="og:image:height" content="630" />
  <meta name="twitter:card" content="summary_large_image" />
  <meta name="twitter:title" content="⚡ Join <?= $safeName ?> on Solo System" />
  <meta name="twitter:description" content="Train with 3D muscles, AI progression &amp; real friend PR alerts. Free Android app." />
  <meta name="twitter:image" content="https://modali.powerpme.com/solo-system/og-image.png" />
  <link rel="icon" type="image/svg+xml" href="/solo-system/favicon.svg" />
  <meta name="theme-color" content="#00e5ff" />
  <style>
    body { margin:0; font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif; background:radial-gradient(circle at top,#0a1f36 0%,#05070d 58%); color:#f1f5f9; display:flex; align-items:center; justify-content:center; min-height:100vh; padding:24px; }
    .card { max-width:430px; width:100%; background:#0c1220; border:1px solid rgba(0,229,255,0.32); border-radius:26px; padding:34px 28px; text-align:center; box-shadow:0 28px 80px rgba(0,0,0,0.65); }
    .badge { display:inline-block; background:linear-gradient(135deg,#00e5ff,#38bdf8); color:#040812; font-weight:800; padding:6px 14px; border-radius:999px; font-size:11px; letter-spacing:0.12em; text-transform:uppercase; }
    h1 { margin:18px 0 8px; font-size:24px; letter-spacing:-0.02em; }
    p { color:#94a3b8; line-height:1.55; margin:0 0 22px; font-size:14px; }
    .code { font-family:monospace; font-size:22px; font-weight:900; letter-spacing:0.16em; background:#060a14; border:1px dashed #00e5ff; color:#00e5ff; padding:14px 18px; border-radius:14px; margin-bottom:20px; user-select:all; }
    .btn { display:block; width:100%; box-sizing:border-box; padding:14px 18px; border-radius:14px; background:linear-gradient(135deg,#00e5ff,#0ea5e9); color:#040812; font-weight:800; text-decoration:none; font-size:15px; margin-bottom:10px; border:none; cursor:pointer; }
    .btn-dl { background:rgba(0,229,255,0.12); color:#00e5ff; border:1px solid rgba(0,229,255,0.42); }
    .btn-ghost { background:#131c2e; color:#f1f5f9; border:1px solid #24324d; }
    .back { display:inline-block; margin-top:12px; color:#7c8da8; font-size:12px; text-decoration:none; }
    .back:hover { color:#00e5ff; }
  </style>
</head>
<body>
  <div class="card">
    <span class="badge">Solo System Invite</span>
    <h1>Join <?= $safeName ?> on Solo System</h1>
    <p><?= $safeHandle !== '' ? '<strong>' . $safeHandle . '</strong> invited you ' : 'You were invited ' ?>to train with 3D muscular anatomy, beat personal records, and compete in bodyweight challenges.</p>
    <div class="code" id="codeBox"><?= $safeCode ?></div>
    <a class="btn" href="<?= htmlspecialchars($deepLink, ENT_QUOTES, 'UTF-8') ?>">Open in Android App</a>
    <a class="btn btn-dl" href="/solo-system/download?ref=friend_invite">Download Free Android APK</a>
    <button class="btn btn-ghost" onclick="navigator.clipboard?.writeText(document.getElementById('codeBox').textContent.trim()).then(()=>this.textContent='Friend Code Copied!')">Copy Friend Code</button>
    <a class="back" href="/solo-system/?ref=friend_invite">Explore Solo System &rarr;</a>
  </div>
</body>
</html>

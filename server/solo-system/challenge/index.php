<?php
declare(strict_types=1);

$code = strtoupper(preg_replace('/[^A-Za-z0-9_-]/', '', (string)($_GET['code'] ?? '')) ?: '');
$found = false;
$title = 'Solo System Challenge';
$creator = 'A Solo System Hunter';
$exercise = 'Push-Ups';
$duration = 'MONTHLY';
$scoring = 'Total Volume';
$members = 1;

$primaryStore = __DIR__ . '/../data/invites.json';
$storePath = is_file($primaryStore) ? $primaryStore : (sys_get_temp_dir() . '/solosystem_invites.json');
if ($code !== '' && is_file($storePath)) {
    $dec = json_decode((string)@file_get_contents($storePath), true);
    $c = is_array($dec['challenges'][$code] ?? null) ? $dec['challenges'][$code] : null;
    if ($c) {
        $found = true;
        $title = (string)($c['title'] ?? $title);
        $creator = (string)($c['creator'] ?? $creator);
        $exercise = (string)($c['exercise'] ?? $exercise);
        $duration = (string)($c['duration'] ?? $duration);
        $scoring = (string)($c['scoring'] ?? $scoring);
        $members = max(1, (int)($c['members'] ?? 1));
    }
}

$safeCode = htmlspecialchars($code !== '' ? $code : 'CHALLENGE', ENT_QUOTES, 'UTF-8');
$safeTitle = htmlspecialchars($title, ENT_QUOTES, 'UTF-8');
$safeCreator = htmlspecialchars($creator, ENT_QUOTES, 'UTF-8');
$safeEx = htmlspecialchars($exercise, ENT_QUOTES, 'UTF-8');
$safeDur = htmlspecialchars($duration, ENT_QUOTES, 'UTF-8');
$safeScore = htmlspecialchars($scoring, ENT_QUOTES, 'UTF-8');

$ogTitle = $found
    ? htmlspecialchars("🏆 {$creator} challenged you: {$title}", ENT_QUOTES, 'UTF-8')
    : '🏆 Join a Solo System Fitness Challenge';
$ogDesc = $found
    ? htmlspecialchars("Join {$members} athlete" . ($members === 1 ? '' : 's') . " in {$duration} {$exercise} ({$scoring}) on Solo System. Live PR alerts · 100% Free & Zero Ads.", ENT_QUOTES, 'UTF-8')
    : 'Compete with friends in Weekly, Monthly & Yearly Push-Up, Pull-Up, Squat & Plank battles on Solo System.';
$canonical = htmlspecialchars('https://modali.powerpme.com/solo-system/c/' . rawurlencode($code), ENT_QUOTES, 'UTF-8');
$deepLink = htmlspecialchars('solosystem://challenge/' . rawurlencode($code), ENT_QUOTES, 'UTF-8');
?>
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title><?= $ogTitle ?></title>
  <meta name="description" content="<?= $ogDesc ?>" />
  <link rel="canonical" href="<?= $canonical ?>" />
  <meta property="og:type" content="website" />
  <meta property="og:site_name" content="Solo System" />
  <meta property="og:title" content="<?= $ogTitle ?>" />
  <meta property="og:description" content="<?= $ogDesc ?>" />
  <meta property="og:url" content="<?= $canonical ?>" />
  <meta property="og:image" content="https://modali.powerpme.com/solo-system/og-image.png" />
  <meta property="og:image:width" content="1200" />
  <meta property="og:image:height" content="630" />
  <meta name="twitter:card" content="summary_large_image" />
  <meta name="twitter:title" content="<?= $ogTitle ?>" />
  <meta name="twitter:description" content="<?= $ogDesc ?>" />
  <meta name="twitter:image" content="https://modali.powerpme.com/solo-system/og-image.png" />
  <link rel="icon" type="image/svg+xml" href="/solo-system/favicon.svg" />
  <meta name="theme-color" content="#00e5ff" />
  <style>
    body { margin:0; font-family:-apple-system,BlinkMacSystemFont,'Segoe UI',Roboto,sans-serif; background:radial-gradient(circle at top,#1c1038 0%,#05070d 58%); color:#f1f5f9; display:flex; align-items:center; justify-content:center; min-height:100vh; padding:24px; }
    .card { max-width:440px; width:100%; background:#0c1220; border:1px solid rgba(168,85,247,0.42); border-radius:26px; padding:32px 26px; text-align:center; box-shadow:0 28px 80px rgba(0,0,0,0.65); }
    .badge { display:inline-block; background:linear-gradient(135deg,#00e5ff,#a855f7); color:#040812; font-weight:800; padding:6px 14px; border-radius:999px; font-size:11px; letter-spacing:0.12em; text-transform:uppercase; }
    h1 { margin:16px 0 8px; font-size:25px; line-height:1.25; }
    .sub { color:#94a3b8; font-size:14px; line-height:1.5; margin:0 0 18px; }
    .chips { display:flex; gap:8px; justify-content:center; flex-wrap:wrap; margin-bottom:20px; }
    .chip { background:#131c2e; border:1px solid #263552; color:#dbeafe; font-size:12px; font-weight:700; padding:6px 11px; border-radius:999px; }
    .code { font-family:monospace; font-size:22px; font-weight:900; letter-spacing:0.18em; background:#060a14; border:1px dashed #00e5ff; color:#00e5ff; padding:13px 16px; border-radius:14px; margin-bottom:18px; user-select:all; }
    .btn { display:block; width:100%; box-sizing:border-box; padding:14px 18px; border-radius:14px; background:linear-gradient(135deg,#00e5ff,#38bdf8); color:#040812; font-weight:800; text-decoration:none; font-size:15px; margin-bottom:10px; border:none; cursor:pointer; }
    .btn-dl { background:rgba(168,85,247,0.16); color:#e9d5ff; border:1px solid rgba(168,85,247,0.48); }
    .btn-ghost { background:#131c2e; color:#f1f5f9; border:1px solid #24324d; }
    .foot { margin-top:14px; font-size:12px; color:#7c8da8; }
    .foot a { color:#00e5ff; text-decoration:none; font-weight:700; }
  </style>
</head>
<body>
  <div class="card">
    <span class="badge">Solo System Challenge</span>
    <?php if ($found): ?>
      <h1><?= $safeTitle ?></h1>
      <p class="sub">
        <strong><?= $safeCreator ?></strong> challenged you to compete on Solo System — train your personalized plan, shatter PRs, and climb the live leaderboard!
      </p>
      <div class="chips">
        <span class="chip">👥 <?= $members ?> athlete<?= $members === 1 ? '' : 's' ?></span>
        <span class="chip">⚡ <?= $safeEx ?></span>
        <span class="chip">🗓️ <?= $safeDur ?></span>
        <span class="chip">🎯 <?= $safeScore ?></span>
      </div>
    <?php else: ?>
      <h1>Challenge Invite</h1>
      <p class="sub">Open Solo System to join this challenge and battle your friends on the live leaderboard.</p>
    <?php endif; ?>

    <div class="code" id="codeBox"><?= $safeCode ?></div>
    <a class="btn" href="<?= $deepLink ?>">Open &amp; Join in Android App</a>
    <a class="btn btn-dl" href="/solo-system/download?ref=challenge_invite">Download Free Android APK</a>
    <button class="btn btn-ghost" onclick="navigator.clipboard?.writeText(document.getElementById('codeBox').textContent.trim()).then(()=>this.textContent='Challenge Code Copied!')">Copy Challenge Code</button>
    <div class="foot">100% Free · Zero Ads · <a href="/solo-system/?ref=challenge_invite">Explore Solo System &rarr;</a></div>
  </div>
</body>
</html>

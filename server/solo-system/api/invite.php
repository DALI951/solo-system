<?php
declare(strict_types=1);

/**
 * Lightweight public invite-card preview cache for Solo System.
 * Stores strictly non-PII public preview labels (code, display name, @username,
 * or challenge title/exercise/duration) so WhatsApp/Discord/Web invite pages
 * show rich personalized details without exposing any private user data.
 */

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type');

if (($_SERVER['REQUEST_METHOD'] ?? 'GET') === 'OPTIONS') {
    http_response_code(204);
    exit;
}

$dataDir = __DIR__ . '/../data';
if (!is_dir($dataDir)) {
    @mkdir($dataDir, 0777, true);
}
$storePath = is_writable($dataDir)
    ? ($dataDir . '/invites.json')
    : (sys_get_temp_dir() . '/solosystem_invites.json');

function loadStore(string $path): array
{
    if (!is_file($path)) {
        return ['friends' => [], 'challenges' => []];
    }
    $raw = @file_get_contents($path);
    $dec = is_string($raw) ? json_decode($raw, true) : null;
    if (!is_array($dec)) {
        return ['friends' => [], 'challenges' => []];
    }
    return [
        'friends' => is_array($dec['friends'] ?? null) ? $dec['friends'] : [],
        'challenges' => is_array($dec['challenges'] ?? null) ? $dec['challenges'] : [],
    ];
}

function saveStore(string $path, array $store): void
{
    // Cap store cleanly so it never grows unbounded
    if (count($store['friends']) > 2000) {
        $store['friends'] = array_slice($store['friends'], -1500, null, true);
    }
    if (count($store['challenges']) > 2000) {
        $store['challenges'] = array_slice($store['challenges'], -1500, null, true);
    }
    @file_put_contents($path, json_encode($store, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES), LOCK_EX);
}

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';

if ($method === 'GET') {
    $type = (string)($_GET['type'] ?? 'friend');
    $code = strtoupper(preg_replace('/[^A-Za-z0-9_-]/', '', (string)($_GET['code'] ?? '')) ?: '');
    $store = loadStore($storePath);
    $bucket = $type === 'challenge' ? 'challenges' : 'friends';
    $entry = $code !== '' ? ($store[$bucket][$code] ?? null) : null;
    echo json_encode(['found' => $entry !== null, 'data' => $entry], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
    exit;
}

if ($method !== 'POST') {
    http_response_code(405);
    echo json_encode(['error' => 'Method not allowed']);
    exit;
}

$rawBody = (string)file_get_contents('php://input');
if (strlen($rawBody) > 4096) {
    http_response_code(413);
    echo json_encode(['error' => 'Payload too large']);
    exit;
}

$body = json_decode($rawBody, true);
if (!is_array($body)) {
    http_response_code(400);
    echo json_encode(['error' => 'Invalid JSON']);
    exit;
}

$type = (string)($body['type'] ?? '');
$code = strtoupper(preg_replace('/[^A-Za-z0-9_-]/', '', (string)($body['code'] ?? '')) ?: '');
if (strlen($code) < 4 || strlen($code) > 20) {
    http_response_code(400);
    echo json_encode(['error' => 'Invalid invite code']);
    exit;
}

$store = loadStore($storePath);

if ($type === 'friend') {
    $name = trim(mb_substr(strip_tags((string)($body['name'] ?? 'A Solo System Hunter')), 0, 50));
    $username = strtolower(preg_replace('/[^a-z0-9_]/', '', (string)($body['username'] ?? '')) ?: '');
    $store['friends'][$code] = [
        'code' => $code,
        'name' => $name !== '' ? $name : 'A Solo System Hunter',
        'username' => substr($username, 0, 24),
        'updatedAt' => time(),
    ];
    saveStore($storePath, $store);
    echo json_encode(['ok' => true]);
    exit;
}

if ($type === 'challenge') {
    $title = trim(mb_substr(strip_tags((string)($body['title'] ?? 'Solo System Challenge')), 0, 80));
    $creator = trim(mb_substr(strip_tags((string)($body['creator'] ?? 'A Solo System Hunter')), 0, 50));
    $exercise = trim(mb_substr(strip_tags((string)($body['exercise'] ?? 'Push-Ups')), 0, 40));
    $duration = trim(mb_substr(strip_tags((string)($body['duration'] ?? 'MONTHLY')), 0, 20));
    $scoring = trim(mb_substr(strip_tags((string)($body['scoring'] ?? 'Total Volume')), 0, 40));
    $members = max(1, min(50, (int)($body['members'] ?? 1)));
    $store['challenges'][$code] = [
        'code' => $code,
        'title' => $title !== '' ? $title : 'Solo System Challenge',
        'creator' => $creator !== '' ? $creator : 'A Solo System Hunter',
        'exercise' => $exercise !== '' ? $exercise : 'Push-Ups',
        'duration' => $duration !== '' ? $duration : 'MONTHLY',
        'scoring' => $scoring !== '' ? $scoring : 'Total Volume',
        'members' => $members,
        'updatedAt' => time(),
    ];
    saveStore($storePath, $store);
    echo json_encode(['ok' => true]);
    exit;
}

http_response_code(400);
echo json_encode(['error' => 'Unsupported invite type']);

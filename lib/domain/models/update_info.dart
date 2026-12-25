enum UpdateStatus {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  readyToInstall,
  cancelled,
  error,
}

class GitHubReleaseInfo {
  const GitHubReleaseInfo({
    required this.tagName,
    required this.version,
    required this.releaseNotes,
    required this.apkUrl,
    required this.apkName,
    required this.apkSizeBytes,
    required this.publishedAt,
  });

  final String tagName;
  final String version;
  final String releaseNotes;
  final String apkUrl;
  final String apkName;
  final int apkSizeBytes;
  final String publishedAt;
}

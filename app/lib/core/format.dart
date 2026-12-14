String compactCount(int n) {
  if (n < 1000) return '$n';
  if (n < 100000) return '${(n / 1000).toStringAsFixed(n < 10000 ? 1 : 0)}K'.replaceAll('.0K', 'K');
  if (n < 10000000) return '${(n / 100000).toStringAsFixed(1)}L'.replaceAll('.0L', 'L');
  return '${(n / 10000000).toStringAsFixed(1)}Cr'.replaceAll('.0Cr', 'Cr');
}

String mmss(Duration d) {
  final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
}

String coinReason(String reason) => switch (reason) {
      'ad_reward' => 'Rewarded ad',
      'checkin' => 'Daily check-in',
      'unlock' => 'Episode unlocked',
      'admin_grant' => 'From Cliffhang support',
      'refund' => 'Refund',
      _ => reason,
    };

import 'package:flutter/services.dart';

/// Opens a UPI app (Google Pay, PhonePe, Paytm, BHIM...) with a payment request and
/// returns what the UPI app said. That answer is NOT trusted: the server only marks
/// the order "submitted", and an admin confirms the money before the pass starts.
class Upi {
  static const _ch = MethodChannel('cliffhang/upi');

  static Uri buildUri({
    required String payeeVpa,
    required String payeeName,
    required num amount,
    required String note,
    required String ref,
  }) =>
      Uri(scheme: 'upi', host: 'pay', queryParameters: {
        'pa': payeeVpa,
        'pn': payeeName,
        'am': amount.toStringAsFixed(2),
        'cu': 'INR',
        'tn': note,
        'tr': ref,
      });

  /// Returns (result, txnId, raw). result: SUCCESS | SUBMITTED | FAILURE | CANCELLED | NO_APP
  static Future<UpiResult> pay(Uri uri) async {
    try {
      final r = await _ch.invokeMapMethod<String, dynamic>('pay', {'uri': uri.toString()});
      final raw = (r?['response'] ?? '') as String;
      if (r?['status'] == 'no_app') return const UpiResult('NO_APP', null, '');
      if (raw.isEmpty) return const UpiResult('CANCELLED', null, '');
      final parts = <String, String>{};
      for (final kv in raw.split('&')) {
        final i = kv.indexOf('=');
        if (i > 0) parts[kv.substring(0, i).toLowerCase()] = Uri.decodeComponent(kv.substring(i + 1));
      }
      final status = (parts['status'] ?? '').toUpperCase();
      return UpiResult(
        status.startsWith('SUCC') ? 'SUCCESS' : (status.startsWith('SUBMIT') ? 'SUBMITTED' : (status.isEmpty ? 'CANCELLED' : 'FAILURE')),
        parts['txnid'] ?? parts['txnref'],
        raw,
      );
    } on PlatformException {
      return const UpiResult('NO_APP', null, '');
    } on MissingPluginException {
      return const UpiResult('NO_APP', null, '');
    }
  }
}

class UpiResult {
  const UpiResult(this.result, this.txnId, this.raw);
  final String result;
  final String? txnId;
  final String raw;
}

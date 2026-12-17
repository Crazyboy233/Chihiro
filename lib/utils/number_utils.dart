class NumberUtils {
  static String formatCurrency(double amount) {
    return amount.toStringAsFixed(2);
  }

  /// 带千分位的金额，如 12,024.43（不含货币符号）
  static String formatThousands(double amount, {bool showSign = false}) {
    final negative = amount < 0;
    final abs = amount.abs().toStringAsFixed(2);
    final parts = abs.split('.');
    final intPart = parts[0];
    final buf = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
      buf.write(intPart[i]);
    }
    final body = '$buf.${parts[1]}';
    if (showSign) {
      return negative ? '-$body' : '+$body';
    }
    return negative ? '-$body' : body;
  }

  static String formatAmount(double amount, {bool showSign = false}) {
    if (showSign) {
      return amount >= 0 ? '+${formatCurrency(amount)}' : '-${formatCurrency(amount.abs())}';
    }
    return formatCurrency(amount);
  }
}

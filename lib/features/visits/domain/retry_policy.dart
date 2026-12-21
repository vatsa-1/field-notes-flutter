/// Bounded exponential retry schedule, independently testable without timers.
class RetryPolicy {
  const RetryPolicy({
    this.base = const Duration(seconds: 5),
    this.maximum = const Duration(minutes: 5),
  });
  final Duration base;
  final Duration maximum;

  Duration delayAfter(int previousFailures) {
    final exponent = previousFailures.clamp(0, 20);
    final milliseconds = base.inMilliseconds * (1 << exponent);
    return Duration(
      milliseconds: milliseconds.clamp(0, maximum.inMilliseconds),
    );
  }
}

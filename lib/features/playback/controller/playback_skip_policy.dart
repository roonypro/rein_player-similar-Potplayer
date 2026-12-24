bool shouldSkipOutro({
  required Duration position,
  required Duration? duration,
  required int skipSeconds,
}) {
  if (duration == null || duration <= Duration.zero || skipSeconds <= 0) {
    return false;
  }

  return position >= duration - Duration(seconds: skipSeconds);
}

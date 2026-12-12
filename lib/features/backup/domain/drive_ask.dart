/// Whether Home asks, once, if the person wants a copy in their own Google
/// Drive.
///
/// Asked when there is at least one entry (something to lose), the backup to
/// Google Drive is off, and the question was not answered or put away before.
/// The question is never asked twice: a person who said "Not now", or who
/// turned the backup on and off again, is left alone (Settings keeps the
/// switch).
bool driveAskDue({
  required int entryCount,
  required bool driveOn,
  required bool asked,
}) => entryCount >= 1 && !driveOn && !asked;

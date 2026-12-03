/// What became of a request to share the PDF file.
enum SummaryShareResult {
  /// The share sheet took the file.
  shared,

  /// The user closed the share sheet.
  cancelled,

  /// The browser only opens the sheet straight from a tap, and that tap is too old.
  needsTap,

  /// This browser can't share files.
  unsupported,
}

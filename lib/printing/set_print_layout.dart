import 'package:pdf/pdf.dart';

import '../domain/models.dart';

/// Physical geometry shared by the print settings and PDF exporter.
class SetPrintLayout {
  SetPrintLayout(this.config)
    : format = pageFormat(config),
      columns = config.orientation == 'landscape' ? 3 : 2,
      rows = config.orientation == 'landscape' ? 2 : 3,
      margin = _length(config.margin, config.unit),
      gutter = _length(config.gutter, config.unit);

  final PrintLayoutConfig config;
  final PdfPageFormat format;
  final int columns;
  final int rows;
  final double margin;
  final double gutter;

  double get autoWidth =>
      (format.width - 2 * margin - (columns - 1) * gutter) / columns;
  double get autoHeight =>
      (format.height - 2 * margin - (rows - 1) * gutter) / rows;
  double get cardWidth =>
      config.exactSize ? _length(config.cardWidth, config.unit) : autoWidth;
  double get cardHeight =>
      config.exactSize ? _length(config.cardHeight, config.unit) : autoHeight;

  bool get canAutoFit =>
      margin.isFinite &&
      gutter.isFinite &&
      margin >= 0 &&
      gutter >= 0 &&
      autoWidth > 0 &&
      autoHeight > 0;

  bool get fits =>
      canAutoFit &&
      cardWidth.isFinite &&
      cardHeight.isFinite &&
      cardWidth > 0 &&
      cardHeight > 0 &&
      cardWidth <= autoWidth + 1e-7 &&
      cardHeight <= autoHeight + 1e-7;

  String? get error => fits
      ? null
      : !canAutoFit
      ? 'Margins and gutters leave no room for six cards. Edit the print settings.'
      : 'Six cards at the exact dimensions cannot fit on one page.';

  static PdfPageFormat pageFormat(PrintLayoutConfig config) {
    final format = config.paper == 'Letter'
        ? PdfPageFormat.letter
        : PdfPageFormat.a4;
    return config.orientation == 'landscape' ? format.landscape : format;
  }

  static double _length(double value, String unit) =>
      value * (unit == 'in' ? PdfPageFormat.inch : PdfPageFormat.mm);

  static int expectedPageCount(int cardCount) => (cardCount + 5) ~/ 6;

  static List<List<BingoCard>> groupCards(List<BingoCard> cards) {
    final groups = <int, List<BingoCard>>{};
    for (final card in cards) {
      (groups[card.setIndex] ??= []).add(card);
    }
    final indices = groups.keys.toList()..sort();
    return [
      for (final index in indices)
        groups[index]!..sort((a, b) => a.cardIndex.compareTo(b.cardIndex)),
    ];
  }
}

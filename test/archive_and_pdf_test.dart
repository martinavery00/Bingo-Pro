import 'dart:convert';

import 'package:bingo_pro/data/project_archive_service.dart';
import 'package:bingo_pro/domain/coverage_card_generator.dart';
import 'package:bingo_pro/domain/models.dart';
import 'package:bingo_pro/printing/bingo_pdf_exporter.dart';
import 'package:bingo_pro/printing/set_print_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('project archive round trips and rejects tampering', () {
    final project = _project();
    const service = ProjectArchiveService();
    final archive = service.export(project);
    expect(service.import(archive).name, project.name);

    final decoded = jsonDecode(archive) as Map<String, dynamic>;
    (decoded['payload'] as Map<String, dynamic>)['name'] = 'Changed';
    expect(() => service.import(jsonEncode(decoded)), throwsFormatException);
  });

  test('PDF exporter produces a vector PDF and calibration page', () async {
    final project = _project();
    const exporter = BingoPdfExporter();
    final pdf = await exporter.build(project);
    final calibration = await exporter.buildCalibrationPage(
      project.printLayout,
    );
    expect(ascii.decode(pdf.take(4).toList()), '%PDF');
    expect(ascii.decode(calibration.take(4).toList()), '%PDF');
    expect(pdf.length, greaterThan(1000));
  });

  test('all bundled font choices embed successfully', () async {
    const exporter = BingoPdfExporter();
    for (final family in [
      'Atkinson Hyperlegible',
      'Noto Sans',
      'Roboto Slab',
    ]) {
      for (var size = 3; size <= 7; size++) {
        final project = _project(
          rules: RuleSet.custom(rows: size, columns: size),
        );
        final pdf = await exporter.build(
          project.copyWith(theme: project.theme.copyWith(fontFamily: family)),
        );
        expect(pdf.length, greaterThan(1000), reason: '$family $size×$size');
      }
    }
  });

  test('all card counts keep sets on separate PDF pages', () async {
    const exporter = BingoPdfExporter();
    for (var count = 1; count <= 18; count++) {
      final project = _project(count: count);
      final shuffled = project.copyWith(cards: project.cards.reversed.toList());
      final groups = SetPrintLayout.groupCards(shuffled.cards);
      expect(groups.length, (count + 5) ~/ 6);
      expect(
        groups.expand((group) => group).map((card) => card.id),
        project.cards.map((card) => card.id),
      );
      final pdf = await exporter.build(shuffled);
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(pdf)).length,
        groups.length,
        reason: '$count cards',
      );
    }
  });

  test('six-card geometry and exact-size conflicts on A4 and Letter', () async {
    const exporter = BingoPdfExporter();
    for (final paper in ['A4', 'Letter']) {
      for (final orientation in ['portrait', 'landscape']) {
        final config = PrintLayoutConfig(
          paper: paper,
          orientation: orientation,
          columns: 1,
          rows: 1,
          margin: 10,
          gutter: 4,
        );
        final geometry = SetPrintLayout(config);
        expect(geometry.columns, orientation == 'portrait' ? 2 : 3);
        expect(geometry.rows, orientation == 'portrait' ? 3 : 2);
        expect(geometry.fits, isTrue);
        expect(
          geometry.cardWidth * geometry.columns +
              geometry.gutter * (geometry.columns - 1) +
              2 * geometry.margin,
          closeTo(geometry.format.width, 1e-6),
        );
        expect(
          geometry.cardHeight * geometry.rows +
              geometry.gutter * (geometry.rows - 1) +
              2 * geometry.margin,
          closeTo(geometry.format.height, 1e-6),
        );
        final exact = config.copyWith(
          exactSize: true,
          cardWidth: 50,
          cardHeight: 50,
        );
        expect(SetPrintLayout(exact).fits, isTrue);
        final project = _project().copyWith(printLayout: exact);
        expect(await exporter.build(project), isNotEmpty);
        final oversized = exact.copyWith(cardWidth: 120, cardHeight: 120);
        expect(SetPrintLayout(oversized).fits, isFalse);
        await expectLater(
          exporter.build(project.copyWith(printLayout: oversized)),
          throwsStateError,
        );
        expect(
          await exporter.build(
            project.copyWith(printLayout: oversized.copyWith(exactSize: false)),
          ),
          isNotEmpty,
        );
      }
    }
  });
}

BingoProject _project({int count = 6, RuleSet? rules}) {
  rules ??= RuleSet.standard75();
  final pattern = PatternDefinition(
    id: 'row',
    name: 'Row',
    cells: {
      for (var column = 0; column < rules.columns; column++)
        CellPosition(0, column),
    },
  );
  final generated = const CoverageCardGenerator(optimizationIterations: 20)
      .generate(rules: rules, patterns: [pattern], cardCount: count, seed: 5);
  final now = DateTime.utc(2026, 1, 1);
  return BingoProject(
    id: 'project',
    name: 'Test project',
    rules: rules,
    patterns: [pattern],
    theme: CardThemeConfig.comfort(),
    printLayout: const PrintLayoutConfig(),
    cardCount: count,
    seed: 5,
    cards: generated.cards,
    report: generated.report,
    createdAt: now,
    updatedAt: now,
  );
}

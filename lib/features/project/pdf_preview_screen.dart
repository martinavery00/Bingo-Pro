import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../app/providers.dart';
import '../../domain/models.dart';
import '../../printing/set_print_layout.dart';

class PdfPreviewScreen extends ConsumerStatefulWidget {
  const PdfPreviewScreen({required this.project, super.key});

  final BingoProject project;

  @override
  ConsumerState<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends ConsumerState<PdfPreviewScreen> {
  bool _autoFit = false;

  @override
  Widget build(BuildContext context) {
    final project = _autoFit
        ? widget.project.copyWith(
            printLayout: widget.project.printLayout.copyWith(exactSize: false),
          )
        : widget.project;
    final geometry = SetPrintLayout(project.printLayout);
    final exporter = ref.watch(pdfExporterProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Print preview'),
        actions: [
          IconButton(
            tooltip: 'Print calibration page',
            icon: const Icon(Icons.square_foot),
            onPressed: () => Printing.layoutPdf(
              name: 'Bingo Pro calibration',
              onLayout: (_) =>
                  exporter.buildCalibrationPage(project.printLayout),
            ),
          ),
        ],
      ),
      body: !geometry.fits
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(geometry.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    if (geometry.canAutoFit)
                      FilledButton(
                        onPressed: () => setState(() => _autoFit = true),
                        child: const Text('Auto-fit'),
                      ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Edit dimensions'),
                    ),
                  ],
                ),
              ),
            )
          : PdfPreview(
              initialPageFormat: geometry.format,
              dynamicLayout: false,
              pdfFileName: '${project.name}.pdf',
              canChangeOrientation: false,
              canChangePageFormat: false,
              canDebug: false,
              build: (_) => exporter.build(project),
            ),
    );
  }
}

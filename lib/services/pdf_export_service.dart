// lib/services/pdf_export_service.dart
//
// Generates a 1-page "Vaidya Health Summary Report" PDF and hands it off
// to the native share/print sheet via the `printing` package.
//
// Setup required in pubspec.yaml:
//   dependencies:
//     pdf: ^3.11.1
//     printing: ^5.13.4
//
// No storage permission is required — Printing.sharePdf() writes to a
// temporary sandboxed file and hands it to the OS share sheet directly.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

/// Vaidya's brand color used across the app's PDF headers.
const PdfColor _kDeepTeal = PdfColor.fromInt(0xFF004D40);
const PdfColor _kLightTeal = PdfColor.fromInt(0xFFE0F2F1);
const PdfColor _kSlateGrey = PdfColor.fromInt(0xFF37474F);

/// Simple data holders so the caller doesn't have to pass a dozen
/// loose positional/named strings around.
class PatientProfile {
  final String name;
  final String age;
  final String bloodGroup;

  const PatientProfile({
    required this.name,
    required this.age,
    required this.bloodGroup,
  });
}

class StepData {
  final int todaySteps;
  final int weeklyAverage;
  final double distanceKm;
  final int caloriesBurned;

  const StepData({
    required this.todaySteps,
    required this.weeklyAverage,
    required this.distanceKm,
    required this.caloriesBurned,
  });
}

class VitalReading {
  final String label;
  final String value;
  final String unit;

  const VitalReading({
    required this.label,
    required this.value,
    required this.unit,
  });
}

class EmergencyContact {
  final String name;
  final String relation;
  final String phone;

  const EmergencyContact({
    required this.name,
    required this.relation,
    required this.phone,
  });
}

class PdfExportService {
  PdfExportService._();

  /// Builds the health summary PDF and opens the native share/print sheet.
  ///
  /// Wrap the caller's button handler around this — any failure (PDF build
  /// error, share-sheet cancellation, missing font, etc.) is caught here
  /// and surfaced through [onError] instead of throwing, so the UI never
  /// crashes on export.
  static Future<void> exportHealthSummary({
    required BuildContext context,
    required PatientProfile patient,
    required StepData steps,
    required List<VitalReading> vitals,
    required EmergencyContact emergencyContact,
    void Function(String message)? onError,
    void Function()? onSuccess,
  }) async {
    try {
      final Uint8List pdfBytes = await _buildPdf(
        patient: patient,
        steps: steps,
        vitals: vitals,
        emergencyContact: emergencyContact,
      );

      final bool shared = await Printing.sharePdf(
        bytes: pdfBytes,
        filename:
            'Vaidya_Health_Summary_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );

      if (shared) {
        onSuccess?.call();
      }
      // If `shared` is false the user simply dismissed the share sheet —
      // that's not an error, so we stay silent.
    } on Exception catch (e) {
      final message = _friendlyErrorMessage(e);
      if (onError != null) {
        onError(message);
      } else if (context.mounted) {
        _showToast(context, message, isError: true);
      }
    } catch (e) {
      const message = 'Could not export the report. Please try again.';
      if (onError != null) {
        onError(message);
      } else if (context.mounted) {
        _showToast(context, message, isError: true);
      }
    }
  }

  static String _friendlyErrorMessage(Exception e) {
    final raw = e.toString().toLowerCase();
    if (raw.contains('permission')) {
      return 'Storage permission is needed to export the report.';
    }
    if (raw.contains('font') || raw.contains('asset')) {
      return 'Could not load report resources. Please reinstall the app.';
    }
    return 'Something went wrong while generating the PDF.';
  }

  static void _showToast(BuildContext context, String message,
      {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade700 : _kDeepTealMaterial,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  static const Color _kDeepTealMaterial = Color(0xFF004D40);

  // ---------------------------------------------------------------------
  // PDF document construction
  // ---------------------------------------------------------------------

  static Future<Uint8List> _buildPdf({
    required PatientProfile patient,
    required StepData steps,
    required List<VitalReading> vitals,
    required EmergencyContact emergencyContact,
  }) async {
    final pw.Document doc = pw.Document();

    final DateTime now = DateTime.now();
    final String generatedOn =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}  '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              _buildHeader(generatedOn),
              pw.SizedBox(height: 18),
              _buildPatientProfileCard(patient),
              pw.SizedBox(height: 14),
              _buildStepTrackingCard(steps),
              pw.SizedBox(height: 14),
              _buildVitalsCard(vitals),
              pw.SizedBox(height: 14),
              _buildEmergencyContactCard(emergencyContact),
              pw.Spacer(),
              _buildFooter(),
            ],
          );
        },
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildHeader(String generatedOn) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: pw.BoxDecoration(
        color: _kDeepTeal,
        borderRadius: pw.BorderRadius.circular(10),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'VAIDYA',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 22,
                  fontWeight: pw.FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Health Summary Report',
                style: const pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text(
                'Generated on',
                style: pw.TextStyle(
                  color: PdfColors.white,
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                generatedOn,
                style: const pw.TextStyle(color: PdfColors.white, fontSize: 9),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _sectionCard({
    required String title,
    required pw.Widget child,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: _kLightTeal,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: _kDeepTeal, width: 0.6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            title,
            style: pw.TextStyle(
              color: _kDeepTeal,
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 8),
          child,
        ],
      ),
    );
  }

  static pw.Widget _kvRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 130,
            child: pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 10,
                color: _kSlateGrey,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Text(
              value,
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.black),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPatientProfileCard(PatientProfile patient) {
    return _sectionCard(
      title: 'Patient Profile',
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _kvRow('Name', patient.name),
          _kvRow('Age', patient.age),
          _kvRow('Blood Group', patient.bloodGroup),
        ],
      ),
    );
  }

  static pw.Widget _buildStepTrackingCard(StepData steps) {
    return _sectionCard(
      title: 'Daily Step Tracking',
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          _statBlock('${steps.todaySteps}', 'Steps Today'),
          _statBlock('${steps.weeklyAverage}', 'Weekly Avg'),
          _statBlock('${steps.distanceKm.toStringAsFixed(1)} km', 'Distance'),
          _statBlock('${steps.caloriesBurned} kcal', 'Calories'),
        ],
      ),
    );
  }

  static pw.Widget _statBlock(String value, String label) {
    return pw.Column(
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 13,
            fontWeight: pw.FontWeight.bold,
            color: _kDeepTeal,
          ),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 8, color: _kSlateGrey),
        ),
      ],
    );
  }

  static pw.Widget _buildVitalsCard(List<VitalReading> vitals) {
    return _sectionCard(
      title: 'Recent Vitals',
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: vitals.isEmpty
            ? [
                pw.Text(
                  'No recent vitals recorded.',
                  style: const pw.TextStyle(fontSize: 10, color: _kSlateGrey),
                ),
              ]
            : vitals
                .map((v) => _kvRow(v.label, '${v.value} ${v.unit}'))
                .toList(),
      ),
    );
  }

  static pw.Widget _buildEmergencyContactCard(EmergencyContact contact) {
    return _sectionCard(
      title: 'Emergency Contact',
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _kvRow('Name', contact.name),
          _kvRow('Relation', contact.relation),
          _kvRow('Phone', contact.phone),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter() {
    return pw.Column(
      children: [
        pw.Divider(color: _kDeepTeal, thickness: 0.5),
        pw.SizedBox(height: 4),
        pw.Text(
          'This report was generated by the Vaidya app and is intended for '
          'general reference only. It does not replace professional medical advice.',
          style: const pw.TextStyle(fontSize: 7, color: _kSlateGrey),
          textAlign: pw.TextAlign.center,
        ),
      ],
    );
  }
}
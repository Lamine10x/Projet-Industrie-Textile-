import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../models/recu.dart';
import 'site_service.dart';

/// Reçu en PDF (format ticket 80 mm, imprimable), créé sur le téléphone sans internet.
class RecuService {
  RecuService._();

  static const _encre = PdfColor.fromInt(0xFF031636);
  static const _ocre = PdfColor.fromInt(0xFF99460A);
  static const _gris = PdfColor.fromInt(0xFF5A5A62);

  /// La police intégrée au PDF ne connaît que l'alphabet latin de base.
  static String _latin(String s) {
    final t = s
        .replaceAll(RegExp('[  ]'), ' ')
        .replaceAll(RegExp('[‘’]'), "'")
        .replaceAll(RegExp('[“”]'), '"')
        .replaceAll(RegExp('[–—]'), '-')
        .replaceAll('…', '...')
        .replaceAll('œ', 'oe')
        .replaceAll('Œ', 'OE');
    return String.fromCharCodes([for (final c in t.runes) c <= 0xFF ? c : 0x3F]);
  }

  static Future<Uint8List> pdf(Recu r) async {
    final logo = pw.MemoryImage((await rootBundle.load('assets/images/logo_recu.jpg')).buffer.asUint8List());
    final doc = pw.Document(title: _latin('${r.titre} ${r.numero}'), author: 'J.COCO Atelier Batik');

    pw.Widget texte(String s, {double taille = 8.5, bool gras = false, PdfColor couleur = _encre, pw.TextAlign? align}) => pw.Text(
          _latin(s),
          textAlign: align,
          style: pw.TextStyle(fontSize: taille, fontWeight: gras ? pw.FontWeight.bold : null, color: couleur),
        );
    pw.Widget ligne(String l, String v, {double taille = 8.5, bool gras = false, PdfColor couleur = _encre}) => pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
          child: pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(child: texte(l, taille: taille, gras: gras, couleur: couleur == _encre && !gras ? _gris : couleur)),
              pw.SizedBox(width: 6),
              texte(v, taille: taille, gras: true, couleur: couleur),
            ],
          ),
        );
    pw.Widget trait() => pw.Divider(height: 12, thickness: 0.6, color: PdfColors.grey400, borderStyle: pw.BorderStyle.dashed);

    final couleurStatut = r.statut == StatutRecu.paye ? const PdfColor.fromInt(0xFF047857) : _ocre;
    doc.addPage(pw.Page(
      pageFormat: const PdfPageFormat(80 * PdfPageFormat.mm, double.infinity, marginAll: 6 * PdfPageFormat.mm),
      build: (_) => pw.Column(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Center(child: pw.Image(logo, height: 46)),
          pw.SizedBox(height: 5),
          texte('J.COCO ATELIER BATIK', taille: 12, gras: true, align: pw.TextAlign.center),
          texte("Grand-Bassam, Côte d'Ivoire", couleur: _gris, align: pw.TextAlign.center),
          texte('Tél. ${Recu.telephoneAtelier}', couleur: _gris, align: pw.TextAlign.center),
          trait(),
          ligne(r.titre, 'N° ${r.numero}', gras: true),
          if (r.date != null) ligne(r.statut == StatutRecu.aVerifier ? 'Date' : 'Payé le', r.dateTexte),
          if (r.client.isNotEmpty) ligne('Client', r.client),
          if (r.telephone.isNotEmpty) ligne('Téléphone', r.telephone),
          if (r.objet.isNotEmpty) texte(r.objet, couleur: _gris),
          trait(),
          for (final l in r.lignes)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  texte(l.libelle, gras: true),
                  ligne('${l.quantite} × ${montantFcfa(l.prixUnitaire)}', montantFcfa(l.total)),
                ],
              ),
            ),
          trait(),
          if (r.remise > 0) ...[
            ligne('Sous-total', montantFcfa(r.sousTotal)),
            ligne(r.libelleRemise, '- ${montantFcfa(r.remise)}'),
          ],
          ligne('TOTAL', montantFcfa(r.total), taille: 12, gras: true, couleur: _ocre),
          for (final (l, v) in r.details) ligne(l, v),
          pw.SizedBox(height: 6),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 4),
            decoration: pw.BoxDecoration(border: pw.Border.all(color: couleurStatut, width: 1), borderRadius: pw.BorderRadius.circular(4)),
            child: texte(r.statut.libelle, taille: 10, gras: true, couleur: couleurStatut, align: pw.TextAlign.center),
          ),
          trait(),
          texte('Merci pour votre confiance !', align: pw.TextAlign.center),
          texte(SiteService.adresse, couleur: _ocre, align: pw.TextAlign.center),
        ],
      ),
    ));
    return doc.save();
  }

  /// Crée le PDF et ouvre le partage du téléphone (WhatsApp, mail, imprimante…).
  static Future<void> partager(Recu r) async {
    final dossier = await getTemporaryDirectory();
    final f = File(p.join(dossier.path, 'JCOCO_${r.numero.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '_')}.pdf'));
    await f.writeAsBytes(await pdf(r), flush: true);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(f.path, mimeType: 'application/pdf')],
      subject: '${r.titre} J.COCO ${r.numero}',
      text: '${r.titre} N° ${r.numero}, J.COCO Atelier Batik',
    ));
  }
}

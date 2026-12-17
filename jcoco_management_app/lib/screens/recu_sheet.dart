import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../data/depot_atelier.dart';
import '../models/recu.dart';
import '../models/reservation_atelier.dart';
import '../services/app_state.dart';
import '../services/recu_service.dart';
import '../services/site_service.dart';
import '../services/whatsapp_service.dart';
import '../widgets/jcoco_visuels.dart';
import 'paiement_mobile_sheet.dart';

const Color _vert = Color(0xFF047857);

Future<void> ouvrirRecuVente(BuildContext context, Vente v) => _ouvrir(
      context,
      creer: () => Recu.vente(v),
      completer: (c) async {
        final ref = await showPaiementMobileSheet(c, mode: v.mode, montant: v.total, dejaVendu: true);
        if (ref != null && ref.isNotEmpty) AppState.instance.confirmerPaiementVente(v, ref);
      },
    );

Future<void> ouvrirRecuAtelier(BuildContext context, ReservationAtelier r) => _ouvrir(
      context,
      creer: () => Recu.atelier(r),
      completer: (c) async {
        final mode = libellesModesPaiement.entries.firstWhere((e) => e.value == r.modePaiement).key;
        final ref = await showPaiementMobileSheet(c, mode: mode, montant: r.montantEncaisse, dejaVendu: true);
        if (ref == null || ref.isEmpty) return;
        r.referencePaiement = ref;
        AppState.instance.majReservation(r);
      },
    );

/// Dernières ventes, pour revoir ou renvoyer un reçu ; les paiements à vérifier d'abord.
Future<void> ouvrirListeRecus(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => ListenableBuilder(
        listenable: AppState.instance,
        builder: (context, _) {
          final aVerifier = AppState.instance.ventesAVerifier;
          final autres = AppState.instance.ventes.where((v) => !v.aVerifier).take(100).toList();
          const titre = TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.primary);
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.8,
            maxChildSize: 0.95,
            builder: (_, defilement) => ListView(
              controller: defilement,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                const Text('Reçus', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.primary)),
                if (aVerifier.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text('Paiements à vérifier (${aVerifier.length})', style: titre),
                  for (final v in aVerifier) LigneRecuVente(vente: v),
                ],
                const SizedBox(height: 16),
                const Text('Ventes réglées', style: titre),
                if (autres.isEmpty) const Padding(padding: EdgeInsets.only(top: 8), child: Text('Aucune vente réglée pour le moment.')),
                for (final v in autres) LigneRecuVente(vente: v),
              ],
            ),
          );
        },
      ),
    );

class LigneRecuVente extends StatelessWidget {
  final Vente vente;
  final VoidCallback? surRetour;
  const LigneRecuVente({super.key, required this.vente, this.surRetour});

  @override
  Widget build(BuildContext context) {
    final r = Recu.vente(vente);
    return InkWell(
      onTap: () async {
        await ouvrirRecuVente(context, vente);
        surRetour?.call();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vente.lignes.map((l) => '${l.quantite} × ${l.libelle}').join(', '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
                  ),
                  Text(
                    '${r.numero} · ${r.dateTexte}\n${[r.mode, vente.regime == 'gros' ? 'Gros' : 'Détail', if (r.client.isNotEmpty) r.client].join(' · ')}',
                    style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(montantFcfa(r.total), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary)),
                if (vente.aVerifier) const Text('À vérifier', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.secondary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _ouvrir(BuildContext context, {required Recu Function() creer, required Future<void> Function(BuildContext) completer}) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF1EDE8),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _FeuilleRecu(creer: creer, completer: completer),
    );

class _FeuilleRecu extends StatefulWidget {
  final Recu Function() creer;
  final Future<void> Function(BuildContext) completer;
  const _FeuilleRecu({required this.creer, required this.completer});

  @override
  State<_FeuilleRecu> createState() => _FeuilleRecuState();
}

class _FeuilleRecuState extends State<_FeuilleRecu> {
  bool _occupe = false;

  Future<void> _pdf() async {
    setState(() => _occupe = true);
    try {
      await RecuService.partager(widget.creer());
    } catch (_) {
      if (mounted) afficherNotification(context, 'Le PDF n’a pas pu être créé. Réessayez.', erreur: true);
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  Future<void> _whatsApp() async {
    final r = widget.creer();
    final numero = WhatsAppService.estValide(r.telephone) ? r.telephone : await _demanderNumero();
    if (numero == null) return;
    final ok = await WhatsAppService.ouvrirConversation(numero, message: r.message);
    if (!ok && mounted) afficherNotification(context, 'Impossible d’ouvrir WhatsApp sur ce téléphone.', erreur: true);
  }

  Future<String?> _demanderNumero() {
    final ctrl = TextEditingController();
    String? erreur;
    return showDialog<String>(
      context: context,
      builder: (d) => StatefulBuilder(
        builder: (d, maj) => AlertDialog(
          title: const Text('Numéro WhatsApp du client', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary)),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(labelText: 'Numéro', hintText: '07 00 00 00 00', errorText: erreur),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annuler')),
            TextButton(
              onPressed: () {
                if (WhatsAppService.estValide(ctrl.text)) {
                  Navigator.pop(d, ctrl.text.trim());
                } else {
                  maj(() => erreur = 'Entrez un numéro à 10 chiffres');
                }
              },
              child: const Text('Ouvrir WhatsApp'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.creer();
    final forme = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.96,
      expand: false,
      builder: (_, defilement) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
            child: Row(
              children: [
                Expanded(child: Text(r.titre, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary))),
                IconButton(tooltip: 'Fermer', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
              ],
            ),
          ),
          Expanded(
            child: ListView(controller: defilement, padding: const EdgeInsets.fromLTRB(20, 4, 20, 16), children: [TicketRecu(recu: r)]),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (r.statut == StatutRecu.aVerifier)
                    TextButton.icon(
                      onPressed: () async {
                        await widget.completer(context);
                        if (mounted) setState(() {});
                      },
                      icon: const Icon(Icons.verified_outlined, size: 18),
                      label: const Text('Ajouter la référence du paiement', style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary, foregroundColor: Colors.white, minimumSize: const Size(0, 50), shape: forme),
                          onPressed: _occupe ? null : _pdf,
                          icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                          label: const Text('Envoyer PDF', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(foregroundColor: AppColors.primary, minimumSize: const Size(0, 50), shape: forme),
                          onPressed: _whatsApp,
                          icon: const Icon(Icons.chat_outlined, size: 18),
                          label: const Text('WhatsApp', style: TextStyle(fontWeight: FontWeight.w800)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Le reçu tel que le client le voit (même contenu que le PDF).
class TicketRecu extends StatelessWidget {
  final Recu recu;
  const TicketRecu({super.key, required this.recu});

  @override
  Widget build(BuildContext context) {
    final r = recu;
    Widget ligne(String l, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l, style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(v, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
              ),
            ],
          ),
        );
    const trait = Divider(height: 24, color: Color(0xFFE0D8CF));
    const centre = TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant, height: 1.45);
    final couleur = r.statut == StatutRecu.paye ? _vert : AppColors.secondary;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: JcocoLogo(taille: 52)),
          const SizedBox(height: 8),
          const Text('J.COCO Atelier Batik', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppColors.primary)),
          const Text('Grand-Bassam, Côte d’Ivoire\nTél. ${Recu.telephoneAtelier}', textAlign: TextAlign.center, style: centre),
          trait,
          ligne('Numéro', r.numero),
          if (r.date != null) ligne(r.statut == StatutRecu.aVerifier ? 'Date' : 'Payé le', r.dateTexte),
          if (r.client.isNotEmpty) ligne('Client', r.client),
          if (r.telephone.isNotEmpty) ligne('Téléphone', r.telephone),
          if (r.objet.isNotEmpty) ligne('Objet', r.objet),
          trait,
          for (final l in r.lignes)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.libelle, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.primary)),
                        Text('${l.quantite} × ${montantFcfa(l.prixUnitaire)}', style: const TextStyle(fontSize: 12.5, color: AppColors.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(montantFcfa(l.total), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                ],
              ),
            ),
          trait,
          if (r.remise > 0) ...[
            ligne('Sous-total', montantFcfa(r.sousTotal)),
            ligne(r.libelleRemise, '- ${montantFcfa(r.remise)}'),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                const Expanded(child: Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.primary))),
                Text(montantFcfa(r.total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.secondary)),
              ],
            ),
          ),
          for (final (l, v) in r.details) ligne(l, v),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(border: Border.all(color: couleur, width: 1.5), borderRadius: BorderRadius.circular(8)),
            child: Text(r.statut.libelle, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: couleur)),
          ),
          const SizedBox(height: 16),
          const Text('Merci pour votre confiance !\n${SiteService.adresse}', textAlign: TextAlign.center, style: centre),
        ],
      ),
    );
  }
}

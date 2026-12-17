import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/constants/app_colors.dart';
import '../services/app_state.dart';
import '../services/photos_service.dart';
import '../widgets/jcoco_visuels.dart';

Widget _titreSection(String t) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(t, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.7, color: AppColors.onSurfaceVariant)),
    );

Widget _poignee() => Center(
      child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(2))),
    );

Future<bool> _confirmerSuppression(BuildContext context, String quoi) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (d) => AlertDialog(
      title: Text('Supprimer $quoi ?'),
      content: const Text('Cette action est définitive. Les ventes déjà enregistrées sont conservées.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Garder')),
        TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Supprimer', style: TextStyle(color: AppColors.error))),
      ],
    ),
  );
  return ok == true;
}

// =============================================================================
// PIÈCE FINIE
// =============================================================================

/// [stockInitial] : 0 pour une pièce qui reste à fabriquer.
Future<void> ouvrirFormulairePiece(BuildContext context, AppState s, {PieceBatik? existante, int stockInitial = 1}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFFF7F2ED),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => _FormulairePiece(s: s, existante: existante, stockInitial: stockInitial),
  );
}

class _FormulairePiece extends StatefulWidget {
  final AppState s;
  final PieceBatik? existante;
  final int stockInitial;
  const _FormulairePiece({required this.s, this.existante, required this.stockInitial});

  @override
  State<_FormulairePiece> createState() => _FormulairePieceState();
}

class _FormulairePieceState extends State<_FormulairePiece> {
  final _cle = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.existante?.nom ?? '');
  late final _motif = TextEditingController(text: widget.existante?.motif ?? '');
  late final _prix = TextEditingController(text: widget.existante == null ? '' : '${widget.existante!.prixUnitaire}');
  late final _stock = TextEditingController(text: '${widget.existante?.stock ?? widget.stockInitial}');
  late final _seuil = TextEditingController(text: '${widget.existante?.seuilAlerte ?? 5}');
  late String _longueur = widget.existante?.longueur ?? '4 yards';
  late String _etiquette = widget.existante?.etiquette ?? 'Artisanat';
  late String _image = widget.existante?.imageUri ?? AppImages.pontonIndigoOcre;
  late final String _id = widget.existante?.id ?? widget.s.nouvelId('BTK');

  static const _longueurs = ['2 yards', '4 yards', '6 yards', '8 yards', 'Rouleau'];
  static const _etiquettes = ['Bestseller', 'Artisanat', 'Édition', 'Prestige', 'Couture', 'Nouveauté'];

  @override
  void dispose() {
    for (final c in [_nom, _motif, _prix, _stock, _seuil]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _photo(bool camera) async {
    final chemin = await PhotosService.choisir(camera: camera, idPiece: _id);
    if (chemin != null && mounted) setState(() => _image = chemin);
  }

  void _choisirImageIntegree() {
    showModalBottomSheet(
      context: context,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(16),
        child: GridView.count(
          shrinkWrap: true,
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: AppImages.galerie
              .map((img) => GestureDetector(
                    onTap: () {
                      setState(() => _image = img);
                      Navigator.pop(c);
                    },
                    child: ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset(img, fit: BoxFit.cover)),
                  ))
              .toList(),
        ),
      ),
    );
  }

  void _valider() {
    if (!_cle.currentState!.validate()) return;
    final ancienne = widget.existante?.imageUri;
    final stockAvant = widget.existante?.stock ?? 0;
    final p = widget.existante ??
        PieceBatik(id: _id, nom: '', motif: '', longueur: _longueur, stock: 0, prixUnitaire: 0, imageUri: _image);
    p
      ..nom = _nom.text.trim()
      ..motif = _motif.text.trim()
      ..longueur = _longueur
      ..prixUnitaire = int.parse(_prix.text)
      ..stock = int.parse(_stock.text)
      ..seuilAlerte = int.parse(_seuil.text)
      ..etiquette = _etiquette
      ..imageUri = _image;
    widget.s.enregistrerPiece(p, stockAvant: stockAvant);
    if (ancienne != null && ancienne != _image) PhotosService.supprimer(ancienne);
    Navigator.pop(context);
    afficherNotification(context, widget.existante == null ? '« ${p.nom} » ajoutée au catalogue' : '« ${p.nom} » mise à jour');
  }

  Future<void> _supprimer() async {
    final p = widget.existante!;
    if (!await _confirmerSuppression(context, '« ${p.nom} »')) return;
    widget.s.supprimerPiece(p);
    PhotosService.supprimer(p.imageUri);
    if (!mounted) return;
    Navigator.pop(context);
    afficherNotification(context, '« ${p.nom} » retirée du catalogue');
  }

  String? _entier(String? v, {int min = 0}) {
    final n = int.tryParse(v ?? '');
    if (n == null || n < min) return min > 0 ? 'Nombre ≥ $min' : 'Nombre requis';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final chiffres = [FilteringTextInputFormatter.digitsOnly];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.92,
        maxChildSize: 0.96,
        builder: (ctx, scroll) => Form(
          key: _cle,
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: [
              _poignee(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(widget.existante == null ? 'Nouvelle pièce' : 'Modifier la pièce',
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.primary)),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              _titreSection('PHOTO'),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: AspectRatio(aspectRatio: 16 / 10, child: ImagePiece(_image)),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _photo(true),
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: const Text('Photo'),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.secondary, padding: const EdgeInsets.symmetric(vertical: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _photo(false),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: const Text('Galerie'),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.secondary, padding: const EdgeInsets.symmetric(vertical: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _choisirImageIntegree,
                      icon: const Icon(Icons.collections_outlined, size: 18),
                      label: const Text('Atelier'),
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.secondary, padding: const EdgeInsets.symmetric(vertical: 12)),
                    ),
                  ),
                ],
              ),
              _titreSection('DESCRIPTION'),
              TextFormField(
                controller: _nom,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: 'Nom de la pièce', prefixIcon: iconeChamp(Icons.sell_outlined)),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _motif,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: 'Motif / technique', hintText: 'Ex : Tampons Adinkra sur indigo', prefixIcon: iconeChamp(Icons.brush_outlined)),
              ),
              _titreSection('LONGUEUR'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _longueurs.map((l) {
                  final sel = l == _longueur;
                  return ChoiceChip(
                    label: Text(l),
                    selected: sel,
                    onSelected: (_) => setState(() => _longueur = l),
                    selectedColor: AppColors.secondary,
                    showCheckmark: false,
                    labelStyle: TextStyle(color: sel ? Colors.white : AppColors.primary, fontWeight: FontWeight.w700),
                  );
                }).toList(),
              ),
              _titreSection('PRIX & STOCK'),
              TextFormField(
                controller: _prix,
                keyboardType: TextInputType.number,
                inputFormatters: chiffres,
                decoration: InputDecoration(labelText: 'Prix de vente (FCFA)', prefixIcon: iconeChamp(Icons.payments_outlined)),
                validator: (v) => _entier(v, min: 1),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _stock,
                      keyboardType: TextInputType.number,
                      inputFormatters: chiffres,
                      decoration: const InputDecoration(labelText: 'En stock'),
                      validator: (v) => _entier(v),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _seuil,
                      keyboardType: TextInputType.number,
                      inputFormatters: chiffres,
                      decoration: const InputDecoration(labelText: 'Alerte si ≤', helperText: 'Seuil d’alerte'),
                      validator: (v) => _entier(v),
                    ),
                  ),
                ],
              ),
              _titreSection('ÉTIQUETTE'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _etiquettes.map((e) {
                  final sel = e == _etiquette;
                  return ChoiceChip(
                    label: Text(e),
                    selected: sel,
                    onSelected: (_) => setState(() => _etiquette = e),
                    selectedColor: AppColors.primary,
                    showCheckmark: false,
                    labelStyle: TextStyle(color: sel ? Colors.white : AppColors.primary, fontWeight: FontWeight.w700),
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _valider,
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(widget.existante == null ? 'AJOUTER AU CATALOGUE' : 'ENREGISTRER',
                      style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                ),
              ),
              if (widget.existante != null)
                TextButton.icon(
                  onPressed: _supprimer,
                  icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                  label: const Text('Retirer du catalogue', style: TextStyle(color: AppColors.error)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// MATIÈRE PREMIÈRE
// =============================================================================

Future<void> ouvrirFormulaireMatiere(BuildContext context, AppState s, {MatierePremiere? existante}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFFF7F2ED),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => _FormulaireMatiere(s: s, existante: existante),
  );
}

class _FormulaireMatiere extends StatefulWidget {
  final AppState s;
  final MatierePremiere? existante;
  const _FormulaireMatiere({required this.s, this.existante});

  @override
  State<_FormulaireMatiere> createState() => _FormulaireMatiereState();
}

class _FormulaireMatiereState extends State<_FormulaireMatiere> {
  final _cle = GlobalKey<FormState>();
  late final _nom = TextEditingController(text: widget.existante?.nom ?? '');
  late final _unite = TextEditingController(text: widget.existante?.unite ?? 'yards');
  late final _quantite = TextEditingController(text: widget.existante == null ? '' : widget.existante!.formater(widget.existante!.quantite));
  late final _seuil = TextEditingController(text: widget.existante == null ? '' : widget.existante!.formater(widget.existante!.seuil));
  late final _fournisseur = TextEditingController(text: widget.existante?.fournisseur ?? 'Adjamé / Bassam');
  late String _categorie = widget.existante?.categorie ?? 'tissu';

  @override
  void dispose() {
    for (final c in [_nom, _unite, _quantite, _seuil, _fournisseur]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _nombre(String v) => double.tryParse(v.replaceAll(',', '.').trim());

  void _valider() {
    if (!_cle.currentState!.validate()) return;
    final quantiteAvant = widget.existante?.quantite ?? 0;
    final m = widget.existante ??
        MatierePremiere(id: widget.s.nouvelId('MAT'), nom: '', unite: '', seuil: 1, fournisseur: '', quantite: 0);
    m
      ..nom = _nom.text.trim()
      ..unite = _unite.text.trim()
      ..quantite = _nombre(_quantite.text)!
      ..seuil = _nombre(_seuil.text)!
      ..fournisseur = _fournisseur.text.trim()
      ..categorie = _categorie;
    widget.s.enregistrerMatiere(m, quantiteAvant: quantiteAvant);
    Navigator.pop(context);
    afficherNotification(context, widget.existante == null ? '« ${m.nom} » ajoutée aux matières' : '« ${m.nom} » mise à jour');
  }

  Future<void> _supprimer() async {
    final m = widget.existante!;
    if (!await _confirmerSuppression(context, '« ${m.nom} »')) return;
    widget.s.supprimerMatiere(m);
    if (!mounted) return;
    Navigator.pop(context);
    afficherNotification(context, '« ${m.nom} » supprimée');
  }

  @override
  Widget build(BuildContext context) {
    String? requis(String? v) => (v == null || v.trim().isEmpty) ? 'Champ requis' : null;
    String? positif(String? v) {
      final n = _nombre(v ?? '');
      return (n == null || n < 0) ? 'Nombre requis' : null;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.86,
        maxChildSize: 0.96,
        builder: (ctx, scroll) => Form(
          key: _cle,
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: [
              _poignee(),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(widget.existante == null ? 'Nouvelle matière première' : 'Modifier la matière',
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.primary)),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
                ],
              ),
              _titreSection('CATÉGORIE'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: CategorieMatiere.toutes.map((c) {
                  final sel = c.id == _categorie;
                  return ChoiceChip(
                    avatar: Icon(c.icone, size: 16, color: sel ? Colors.white : c.couleur),
                    label: Text(c.libelle),
                    selected: sel,
                    onSelected: (_) => setState(() => _categorie = c.id),
                    selectedColor: c.couleur,
                    showCheckmark: false,
                    labelStyle: TextStyle(color: sel ? Colors.white : AppColors.primary, fontWeight: FontWeight.w700),
                  );
                }).toList(),
              ),
              _titreSection('DESCRIPTION'),
              TextFormField(
                controller: _nom,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: 'Nom', hintText: 'Ex : Pigment ocre latérite', prefixIcon: iconeChamp(Icons.inventory_2_outlined)),
                validator: requis,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _fournisseur,
                decoration: InputDecoration(labelText: 'Fournisseur', prefixIcon: iconeChamp(Icons.local_shipping_outlined)),
              ),
              _titreSection('QUANTITÉS'),
              TextFormField(
                controller: _unite,
                decoration: InputDecoration(labelText: 'Unité', hintText: 'yards, kg, flacons, litres…', prefixIcon: iconeChamp(Icons.straighten)),
                validator: requis,
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantite,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'En stock'),
                      validator: positif,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _seuil,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(labelText: 'Seuil de sécurité', helperText: 'Alerte en dessous'),
                      validator: positif,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.secondary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _valider,
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(widget.existante == null ? 'AJOUTER' : 'ENREGISTRER', style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.5)),
                ),
              ),
              if (widget.existante != null)
                TextButton.icon(
                  onPressed: _supprimer,
                  icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                  label: const Text('Supprimer cette matière', style: TextStyle(color: AppColors.error)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

# Site vitrine J.COCO Atelier Batik

Site statique (HTML, CSS, JavaScript), sans serveur ni base de données, hébergé gratuitement sur GitHub Pages.

## Sections

1. **Accueil et l'atelier** : l'atelier producteur et vendeur, les 5 étapes de fabrication.
2. **Créations** : galerie filtrable (indigo, couleurs, atelier), photo agrandie, demande de la pièce sur WhatsApp.
3. **Ateliers découverte** : les 3 formules et un formulaire de réservation qui ouvre WhatsApp avec le message déjà rédigé.
4. **Pros et collaborations** : commandes en gros, collaborations mode, hôtels ; Instagram, itinéraire et carte.

## Modifier le contenu

Tout le contenu qui change se trouve dans [`js/config.js`](js/config.js) :

| Pour changer… | Modifier |
| :--- | :--- |
| le numéro WhatsApp | `whatsapp` (chiffres seuls, avec 225) et `whatsappAffiche` |
| le compte Instagram | `instagram` |
| la position de l'atelier | `gps` (latitude,longitude), `plusCode` et `ficheGoogle` (nom de la fiche Google Maps) |
| une création de la galerie | la liste `creations` (titre, détail, photo, catégorie, étiquette) |
| une formule d'atelier ou son prix | la liste `formules` |

Après une modification de `config.js`, `main.js` ou `style.css`, augmenter le numéro `?v=` correspondant dans `index.html` : les navigateurs des visiteurs prendront ainsi la nouvelle version au lieu de leur copie en cache.

Les photos vont dans le dossier `img/` (format JPG, 1 200 px de large au maximum pour un chargement rapide sur téléphone).

## Voir le site sur l'ordinateur

```bash
cd site_vitrine
python -m http.server 5600
```

Puis ouvrir <http://127.0.0.1:5600>.

## Mise en ligne

Le workflow [`.github/workflows/site-vitrine.yml`](../.github/workflows/site-vitrine.yml) publie le dossier à chaque modification poussée sur `main`.

À faire une seule fois sur GitHub : **Settings › Pages › Source : GitHub Actions**. Le site sera alors disponible à l'adresse `https://lamine10x.github.io/Projet-Industrie-Textile-/`, puis sur le nom de domaine choisi (par exemple `www.jcoco-batik.ci`) une fois celui-ci acheté et branché dans **Settings › Pages › Custom domain**.

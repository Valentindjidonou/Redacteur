// ============================================================
// VUE : RedacteurInterface  (VERSION CORRIGÉE)
// ============================================================
// Corrections apportées :
//  1. Tous les textes sont en français.
//  2. Indicateur de chargement pendant le chargement initial.
//  3. Vérification "if (mounted)" après chaque opération async
//     pour éviter les erreurs si le widget a été fermé entre-
//     temps.
//  4. Affichage d'un message quand la liste est vide.
//  5. Gestion d'erreur avec try/catch et affichage dans console.
// ============================================================

import 'package:flutter/material.dart';
import '../modele/redacteur.dart';
import '../services/database_manager.dart';

class RedacteurInterface extends StatefulWidget {
  const RedacteurInterface({super.key});

  @override
  State<RedacteurInterface> createState() => _RedacteurInterfaceState();
}

class _RedacteurInterfaceState extends State<RedacteurInterface> {
  final DatabaseManager _dbManager = DatabaseManager();

  // Contrôleurs pour le formulaire d'ajout
  final TextEditingController _nomController     = TextEditingController();
  final TextEditingController _prenomController  = TextEditingController();
  final TextEditingController _courrielController = TextEditingController();

  // Liste des rédacteurs affichée à l'écran
  List<Redacteur> _redacteurs = [];

  // true pendant le chargement initial → affiche un spinner
  bool _chargement = true;

  // --------------------------------------------------------
  // initState : appelée UNE SEULE FOIS à la création du widget
  // --------------------------------------------------------
  @override
  void initState() {
    super.initState();
    _chargerRedacteurs(); // charge les données dès l'ouverture
  }

  // --------------------------------------------------------
  // Charger / recharger la liste depuis la base de données
  // --------------------------------------------------------
  Future<void> _chargerRedacteurs() async {
    try {
      final liste = await _dbManager.getAllRedacteurs();
      // mounted vérifie que le widget existe encore avant setState
      if (mounted) {
        setState(() {
          _redacteurs = liste;
          _chargement = false;
        });
      }
    } catch (e) {
      // Affiche l'erreur dans la console pour le débogage
      print('ERREUR chargement : $e');
      if (mounted) setState(() => _chargement = false);
    }
  }

  // --------------------------------------------------------
  // AJOUTER un rédacteur
  // --------------------------------------------------------
  Future<void> _ajouterRedacteur() async {
    final nom     = _nomController.text.trim();
    final prenom  = _prenomController.text.trim();
    final courriel = _courrielController.text.trim();

    // Validation : aucun champ ne doit être vide
    if (nom.isEmpty || prenom.isEmpty || courriel.isEmpty) {
      _afficherMessage('Veuillez remplir tous les champs.');
      return;
    }

    try {
      // Redacteur.sansId = pas d'id fourni → SQLite le génère
      final nouveauRedacteur = Redacteur.sansId(
        nom:     nom,
        prenom:  prenom,
        email:   courriel,
      );

      await _dbManager.insertRedacteur(nouveauRedacteur);

      // Vider les champs après succès
      _nomController.clear();
      _prenomController.clear();
      _courrielController.clear();

      // Recharger la liste → l'écran se met à jour
      await _chargerRedacteurs();

      _afficherMessage('Rédacteur ajouté avec succès !');
    } catch (e) {
      print('ERREUR insertion : $e');
      _afficherMessage('Erreur lors de l\'ajout : $e');
    }
  }

  // --------------------------------------------------------
  // MODIFIER un rédacteur (boîte de dialogue)
  // --------------------------------------------------------
  void _ouvrirDialogueModification(Redacteur redacteur) {
    // Nouveaux contrôleurs pré-remplis avec les valeurs existantes
    final nomCtrl      = TextEditingController(text: redacteur.nom);
    final prenomCtrl   = TextEditingController(text: redacteur.prenom);
    final courrielCtrl = TextEditingController(text: redacteur.email);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Modifier le rédacteur'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nomCtrl,
                decoration: const InputDecoration(labelText: 'Nouveau nom'),
              ),
              TextField(
                controller: prenomCtrl,
                decoration: const InputDecoration(labelText: 'Nouveau prénom'),
              ),
              TextField(
                controller: courrielCtrl,
                decoration:
                    const InputDecoration(labelText: 'Nouvelle adresse courriel'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () async {
                // On garde le MÊME id pour cibler la bonne ligne
                final modifie = Redacteur(
                  id:     redacteur.id,
                  nom:    nomCtrl.text.trim(),
                  prenom: prenomCtrl.text.trim(),
                  email:  courrielCtrl.text.trim(),
                );

                try {
                  await _dbManager.updateRedacteur(modifie);
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  await _chargerRedacteurs();
                  _afficherMessage('Rédacteur modifié avec succès !');
                } catch (e) {
                  print('ERREUR modification : $e');
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        );
      },
    );
  }

  // --------------------------------------------------------
  // SUPPRIMER un rédacteur (avec confirmation)
  // --------------------------------------------------------
  void _confirmerSuppression(Redacteur redacteur) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Confirmer la suppression'),
          content: Text(
            'Voulez-vous vraiment supprimer '
            '${redacteur.prenom} ${redacteur.nom} ?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Annuler'),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () async {
                try {
                  await _dbManager.deleteRedacteur(redacteur.id!);
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  await _chargerRedacteurs();
                  _afficherMessage('Rédacteur supprimé.');
                } catch (e) {
                  print('ERREUR suppression : $e');
                }
              },
              child: const Text('Supprimer'),
            ),
          ],
        );
      },
    );
  }

  // --------------------------------------------------------
  // Afficher un message en bas de l'écran (SnackBar)
  // --------------------------------------------------------
  void _afficherMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // --------------------------------------------------------
  // Construction de l'interface
  // --------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () {}, // menu non implémenté dans cette activité
        ),
        title: const Text('Gestion des rédacteurs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            // ---- Formulaire d'ajout ----
            TextField(
              controller: _nomController,
              decoration: const InputDecoration(labelText: 'Nom'),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _prenomController,
              decoration: const InputDecoration(labelText: 'Prénom'),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _courrielController,
              // keyboardType adapté aux adresses courriel
              keyboardType: TextInputType.emailAddress,
              decoration:
                  const InputDecoration(labelText: 'Adresse courriel'),
            ),
            const SizedBox(height: 12),

            // ---- Bouton Ajouter ----
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: _ajouterRedacteur,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter un Rédacteur'),
              ),
            ),
            const SizedBox(height: 16),

            // ---- Zone de liste ----
            Expanded(
              child: _chargement
                  // Pendant le chargement initial : spinner
                  ? const Center(child: CircularProgressIndicator())
                  // Après chargement : liste ou message vide
                  : _redacteurs.isEmpty
                      ? const Center(
                          child: Text(
                            'Aucun rédacteur enregistré.\n'
                            'Ajoutez-en un avec le formulaire ci-dessus.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _redacteurs.length,
                          itemBuilder: (context, index) {
                            final r = _redacteurs[index];
                            return Card(
                              child: ListTile(
                                title: Text(
                                  '${r.nom} ${r.prenom}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                subtitle: Text(r.email),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Icône supprimer
                                    IconButton(
                                      icon: const Icon(Icons.delete,
                                          color: Colors.grey),
                                      onPressed: () =>
                                          _confirmerSuppression(r),
                                    ),
                                    // Icône modifier
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          color: Colors.grey),
                                      onPressed: () =>
                                          _ouvrirDialogueModification(r),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  // Libère les contrôleurs pour éviter les fuites mémoire
  @override
  void dispose() {
    _nomController.dispose();
    _prenomController.dispose();
    _courrielController.dispose();
    super.dispose();
  }
}
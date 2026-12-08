# Commandes

Depuis la racine du dépôt :

```powershell
# Installer ou réparer
.\scripts\Install.ps1

# Mettre à jour depuis Git
.\scripts\Update.ps1

# Restaurer la dernière sauvegarde
.\scripts\Restore.ps1

# Vérifier les fichiers et la syntaxe
.\scripts\Validate.ps1

# Activer les diagnostics
.\scripts\Install.ps1 -Diagnostics
python .\tools\read-diagnostics.py
```

Les sauvegardes sont dans `%APPDATA%\spicetify\ManagedBackups`.

Le raccourci Spotify du bureau et du menu Démarrer passe par `scripts/Launch.ps1`. Une version incompatible est remplacée par la version signée indiquée dans `manifest.json`, puis le pack est réappliqué. Le profil et les réglages sont conservés. Le client précédent est sauvegardé dans `%LOCALAPPDATA%\spotify-mods\ClientBackups`.

Ces lancements désactivent les mises à jour automatiques de Spotify avec ses options `--update-endpoint-override` et `--disable-update-restarts`. Le pack garde sa version compatible jusqu'à une mise à jour vérifiée du dépôt.

Spotify réécrit sa clé de démarrage Windows sans ces options et supprime un dossier `Update` verrouillé. `scripts/BlockUpdates.ps1` occupe donc `%LOCALAPPDATA%\Spotify\Update` avec un fichier en lecture seule protégé par une ACL de refus : Spotify ne peut plus y préparer de mise à jour. Aucun binaire n'est modifié. Le script est appelé à l'installation et à chaque lancement géré, avec `SetLauncher.ps1`. Pour lever le blocage : `icacls "%LOCALAPPDATA%\Spotify\Update" /remove:d %USERNAME%`, retirer l'attribut lecture seule, puis supprimer le fichier.

L'installateur est téléchargé depuis une archive tierce ; son empreinte SHA-256 et sa signature Spotify AB sont vérifiées avant extraction. Aucun exécutable n'est modifié par un patch.

Pour les diagnostics, attendre environ 20 secondes après l'ouverture de Spotify. Relancer `Repair.cmd` pour les désactiver.

Les autres versions de Spotify et Spicetify doivent être vérifiées avant de modifier `manifest.json`. Certaines statistiques et paroles dépendent de la disponibilité des services utilisés.

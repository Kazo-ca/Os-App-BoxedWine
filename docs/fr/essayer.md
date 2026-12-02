> [English version](../en/try.md)

# Essayer BoxedWine

L'hôte de développement `src/BoxedWine.Os` (question 327 A) est un Kazo OS 3.6.1 complet dans le
navigateur, avec la Feature Os-x86 (`ca.kazo.x86`, sous-module `external/Os-x86`), BoxedWine et les
apps de base de Kazo. Il sert les images d'Os-x86 construites en local. C'est l'hôte des essais de
bout en bout décrits dans [BoxedWine au jalon 0](boxedwine.md).

Il n'est pas dans la solution et ne se construit qu'en **Release** : en Debug, BoxedWine et Os-x86
construiraient chacun Kazo OS depuis les sources de leur propre sous-module, deux copies des mêmes
projets dans un même hôte. Un build Debug s'arrête avec un message qui le dit. La CI le construit en
Release, sans images, pour qu'il continue de compiler.

## Prérequis

- Le SDK .NET de `global.json`, et un clone avec ses sous-modules :
  `git clone --recurse-submodules https://github.com/Kazo-ca/Os-App-BoxedWine.git`.
- Pour construire les images : Docker (conteneurs `linux/386`) et Python 3.14, lancé avec `-I`.
- Un navigateur Chromium récent (OPFS, Web Workers).

## 1. Construire les images d'Os-x86

Les recettes sont celles d'Os-x86, dans le sous-module (voir `docs/fr/images.md` d'Os-x86) :

```text
cd external/Os-x86
python -I images/agent/build-agent.py
python -I images/linux-base/build-linux-base.py
python -I images/wine/build-wine.py
```

Elles écrivent `images/build/wine/pack/` (le pack Wine, environ 350 Mio en morceaux de 32 Mio) et
`images/build/wine/osx86-hello.exe`, le programme console de test. Ces dossiers sont ignorés par
git. Il faut environ 2,5 Go d'images Docker et de la place pour la construction.

L'hôte sert tous les packs trouvés dans `external/Os-x86/images/build/<image>/pack/`. Pour en prendre
ailleurs : `-p:BoxedWineDevPacksRoot=<dossier qui contient images/build>` ; pour n'en servir
aucun : `-p:BoxedWineDevImages=false`.

## 2. Lancer l'hôte

```text
dotnet run -c Release --project src/BoxedWine.Os --urls http://localhost:5290
```

Ouvrir `http://localhost:5290`, puis choisir « Start as a Guest » (aucun compte à créer).

## 3. Lancer un programme Windows

1. Dans l'Explorateur de fichiers, **Importer** `osx86-hello.exe` (de `images/build/wine/`) dans le
   dossier personnel.
2. **Double-cliquer** le fichier : BoxedWine s'ouvre, avec le tutoriel au premier lancement. Puis
   Os-x86 crée la VM `windows`, télécharge le pack la première fois et lance Wine. La fenêtre
   affiche `osx86-hello windows=C:\windows user=osx86-default args=0`, puis « s'est terminé avec le
   code 7 ». Compter une minute la première fois.
3. Au Terminal :
   - `boxedwine /home/guest/osx86-hello.exe --wait`, puis le bouton **Ctrl+C** de la fenêtre : le
     programme s'arrête avec le code 58 ;
   - `boxedwine /home/guest/osx86-hello.exe --read` : une ligne tapée dans la fenêtre arrive au
     programme ;
   - `xdg-open ./osx86-hello.exe` ouvre aussi BoxedWine ;
   - `./osx86-hello.exe` rend 126 tant que Kazo n'a pas la route du shell (ADR 0251) ;
   - `x86 vm list` : la VM `windows` s'arrête quand toutes les fenêtres de BoxedWine sont fermées.

## Bon à savoir

- **Sous Windows**, le build réécrit en LF les manifestes générés d'Os-x86 :
  `git -C external/Os-x86 status` les montre modifiés, pour les fins de ligne seulement, et
  `.github/scripts/check-os-x86-submodule.sh` refuse alors le sous-module.
  `git -C external/Os-x86 checkout -- src/OsX86.Feature` les remet.
- **Repartir de zéro** : effacer les données du site `localhost:5290` dans le navigateur (OPFS et
  IndexedDB) ; le tutoriel, les VM et le pack téléchargé disparaissent avec.
- **Réseau** : les VM sortent par le relais de test d'Os-x86, qui ne répond qu'à `203.0.113.9:80`
  (aucun accès réel à Internet).
- **Essai automatisé** : il viendra plus tard (question 329 A, issue
  [#4](https://github.com/Kazo-ca/Os-App-BoxedWine/issues/4)).

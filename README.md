# Kokiri Forest — Projet natif Godot Engine 4.8

Recréation 3D stylisée de la zone de départ inspirée de la **forêt Kokiri** (*The Legend of Zelda: Ocarina of Time*), développée nativement pour **Godot Engine 4.8** en **GDScript** avec le renderer **GL Compatibility**, optimisée pour **Android** (objectif 30–60 FPS sur **Google Pixel 4a**).

## Structure du projet

```text
res://
  project.godot
  icon.svg
  scenes/
    main.tscn
    player/
      player.tscn
    maps/
      kokiri_forest.tscn
    buildings/
      links_house.tscn
      kokiri_house.tscn
    environment/
      giant_tree.tscn
      mossy_rock.tscn
      wooden_fence.tscn
      wooden_stairs.tscn
      signpost.tscn
    ui/
      mobile_controls.tscn
  scripts/
    main.gd
    player/
      player.gd
      player_mesh_builder.gd
      player_animator.gd
      player_camera.gd
    environment/
      mesh_utils.gd
      interactable.gd
      kokiri_terrain_builder.gd
      links_house_builder.gd
      kokiri_house_builder.gd
      tree_builder.gd
      rock_builder.gd
      fence_builder.gd
      stairs_builder.gd
      signpost_builder.gd
    ui/
      virtual_joystick.gd
      mobile_controls.gd
    world/
      lod_manager.gd
  materials/
  shaders/
  models/
  textures/
  animations/
  audio/
```

## Ouvrir le projet dans Godot 4.8

1. Ouvrez **Godot Engine 4.8**.
2. Cliquez sur **Importer** et sélectionnez `project.godot`.
3. Appuyez sur **F5** (Play) pour démarrer sur le balcon de la maison de Link.

## Commandes

- **PC** : `ZQSD` / `WASD` (déplacement), `Espace` (saut), `Maj` ou `C` (roulade), `E` (action / lire / examiner), `R` (recentrer la caméra), clic droit ou flèches (rotation caméra).
- **Android** : joystick virtuel à gauche, glissement tactile pour la caméra, boutons contextuel **Action**, **Saut**, **Roulade** et **Caméra** à droite.

## Déploiement automatique GitHub Releases

Le workflow `.github/workflows/release-source.yml` génère automatiquement des archives `.zip` et `.tar.gz` du code source Godot natif (ainsi que `SHA256SUMS.txt`) et les publie dans les **Releases GitHub** à chaque `push` sur `main`/`master`, chaque tag `v*`, ou lancement manuel.

## Dépannage Android / Godot Mobile 4.8

Si vous voyez **`Unable to setup the Godot engine! Aborting...`** sur Android :

1. **Vider le cache d'import** : supprimez le dossier `.godot/` du projet, puis rouvrez `project.godot` et laissez Godot terminer l'import complet avant d'appuyer sur Play.
2. **Renderer Compatibility** : vérifiez dans *Project Settings → Rendering → Renderer* que **Rendering Method** et **Rendering Method.mobile** sont bien sur **`gl_compatibility`** (OpenGL ES 3.0).
3. **Export APK** : vérifiez que vos *Export Templates* correspondent exactement à votre version de Godot (4.8), que l'architecture **`arm64-v8a`** est cochée et que **`Main Scene`** pointe sur `res://scenes/main.tscn`. Désinstallez toute ancienne version de l'app signée avec une autre clé avant de réinstaller.
4. **Diagnostic précis** : avec le débogage USB actif, lancez `adb logcat -s godot AndroidRuntime` pour lire l'erreur exacte juste avant l'arrêt.

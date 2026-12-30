/**
 * @license
 * SPDX-License-Identifier: Apache-2.0
 */

const PROJECT_TREE = [
  { path: 'project.godot', note: 'Configuration Godot 4.8 (GL Compatibility, Android / Pixel 4a)' },
  { path: 'icon.svg', note: 'Emblème du projet référencé par project.godot' },
  { path: 'scenes/main.tscn', note: 'Scène principale reliant la carte, le joueur et l’interface tactile' },
  { path: 'scenes/maps/kokiri_forest.tscn', note: 'Forêt Kokiri : relief, chemins, maisons, arbres, rochers, ruisseau, éclairage' },
  { path: 'scenes/buildings/', note: 'links_house.tscn · kokiri_house.tscn' },
  { path: 'scenes/environment/', note: 'giant_tree.tscn · mossy_rock.tscn · wooden_fence.tscn · wooden_stairs.tscn · signpost.tscn' },
  { path: 'scripts/environment/procedural_textures.gd', note: 'Textures peintes procédurales sans fichiers externes (écorce, planches, toit, porte, pierre)' },
  { path: 'scripts/player/', note: 'Rig articulé (genoux, coudes, bonnet 2 segments, clignement yeux) et caméra SpringArm3D' },
  { path: 'scenes/ui/mobile_controls.tscn', note: 'Joystick virtuel multi-touch, glissement caméra, Action / Saut / Roulade' },
  { path: 'materials/ & shaders/', note: 'Terrain détaillé, feuillage tacheté animé, eau caustique, CPUParticles3D' },
  { path: '.github/workflows/release-source.yml', note: 'Automatisation GitHub Actions -> Release ZIP & TAR.GZ du code source' },
];

export default function App() {
  return (
    <main className="min-h-screen bg-[#0d1c13] px-6 py-12 text-[#eef3e6]">
      <div className="mx-auto max-w-3xl">
        <header className="mb-8 border-b border-[#3a6345] pb-6">
          <p className="text-xs font-semibold tracking-[0.2em] text-[#e5c967] uppercase">
            Godot Engine 4.8 · GDScript · GL Compatibility
          </p>
          <h1 className="mt-2 text-3xl font-bold text-[#f7f4e8]">
            Forêt Kokiri — Projet natif Godot
          </h1>
          <p className="mt-3 text-sm leading-relaxed text-[#bdd4c0]">
            Ce dépôt contient de véritables fichiers natifs Godot (<code>.godot</code>, <code>.tscn</code>, <code>.gd</code>, <code>.tres</code>, <code>.gdshader</code>). Aucun moteur Web ni Three.js n’est utilisé pour le jeu : ouvrez directement <code>project.godot</code> dans Godot Engine 4.8.
          </p>
        </header>

        <section className="rounded-xl border border-[#2d5238] bg-[#13291b] p-5">
          <h2 className="mb-4 text-sm font-semibold tracking-wider text-[#e5c967] uppercase">
            Fichiers générés (Étape 1 — Zone de départ)
          </h2>
          <ul className="divide-y divide-[#24442e]">
            {PROJECT_TREE.map((item) => (
              <li key={item.path} className="flex flex-col gap-1 py-2.5 sm:flex-row sm:items-baseline sm:justify-between">
                <code className="font-mono text-sm text-[#8be39c]">{item.path}</code>
                <span className="text-xs text-[#b7cdb9] sm:text-right">{item.note}</span>
              </li>
            ))}
          </ul>
        </section>

        <footer className="mt-6 text-xs text-[#8cab91]">
          Poussez sur <code>main</code> ou créez un tag <code>v*</code> pour publier automatiquement l’archive source dans les GitHub Releases.
        </footer>
      </div>
    </main>
  );
}

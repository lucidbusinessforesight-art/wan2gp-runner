# wan2gp-runner

Outillage d'installation reproductible de **Wan2GP (WanGP)** et workflow
GitHub Actions pour l'installer/tester sur un **runner GPU**.

Dépôt amont : <https://github.com/deepbeepmeep/Wan2GP>

Wan2GP (« WAN for the GPU Poor ») est une interface web (Gradio) de génération
vidéo/image par IA optimisée pour les GPU à faible VRAM. Ce dépôt ne vendore
pas Wan2GP : `install-wan2gp.sh` le clone à l'exécution dans `./Wan2GP/`
(ignoré par git) puis délègue à l'installeur officiel du projet.

---

## ⚠️ Prérequis matériel — Wan2GP nécessite un GPU

Wan2GP est un outil d'inférence de modèles de diffusion vidéo. Il **n'a aucun
chemin d'exécution CPU** : l'installeur officiel (`setup.py`) ne propose que des
builds torch **CUDA** (NVIDIA), **ROCm** (AMD) ou **MPS** (Apple Silicon).

| Composant | Exigence |
|-----------|----------|
| GPU       | NVIDIA RTX 10xx–50xx, AMD RDNA 2/3/3.5/4, ou Apple Silicon (MPS) |
| VRAM      | 6 Go minimum (selon le modèle) |
| Python    | 3.11.14 recommandé (3.10.9 pour les GTX 10xx) |
| OS        | Linux, Windows, macOS |
| Disque    | Plusieurs Go (dépendances) + les poids des modèles (téléchargés au 1er lancement) |

Sans GPU compatible détecté, l'installeur officiel retombe sur le profil
`RTX_40` et tente d'installer torch CUDA puis de **compiler SageAttention**
(nécessite le compilateur `nvcc` du CUDA Toolkit) — ce qui échoue sur une
machine sans GPU/CUDA.

---

## Installation sur un runner GPU (GitHub Actions) — recommandé

Le workflow **`.github/workflows/wan2gp-install.yml`** installe et teste Wan2GP
directement sur un runner GPU.

- Déclenchement **manuel** : onglet *Actions* → *Wan2GP install (GPU runner)*
  → *Run workflow*.
- Renseignez l'input **`runner`** avec le label de votre runner GPU
  (ex. `gpu` pour un runner self-hosted ; pour plusieurs labels comme
  `[self-hosted, gpu]`, éditez `runs-on` dans le workflow).
- Input optionnel **`ref`** : branche/tag Wan2GP à installer (défaut `main`).
- Le job exécute `install-wan2gp.sh` puis un smoke-test
  (`torch.cuda.is_available()` + démarrage borné de `wgp.py`).

> **Prérequis runner** : un runner GPU doit être enregistré sur ce dépôt (ou
> son org) — un runner **self-hosted** avec GPU, ou un **larger runner** GitHub
> avec GPU. Les runners GitHub-hébergés standards (`ubuntu-latest`, …) **n'ont
> pas de GPU** et feront échouer le job. Le dépôt du code n'a pas besoin de
> GPU ; seul le runner qui exécute le job en a besoin.

### Enregistrer un runner self-hosted GPU (rappel)

Sur la machine GPU (Linux avec pilotes NVIDIA + CUDA) :
*Settings → Actions → Runners → New self-hosted runner*, suivez les commandes
fournies, et **ajoutez le label `gpu`** lors de la configuration (`--labels gpu`).

---

## Installation locale (sans CI)

Sur une machine disposant d'un GPU compatible :

```bash
./install-wan2gp.sh
```

Le script :

1. vérifie Python 3.11+ ;
2. détecte le GPU (informatif) ;
3. clone Wan2GP dans `./Wan2GP/` ;
4. lance l'installeur officiel : `python3 setup.py install --env venv --auto`
   (crée un venv `env_venv/`, installe torch selon le GPU, `requirements.txt`,
   et les kernels d'attention).

Variables d'environnement optionnelles :

| Variable        | Rôle | Défaut |
|-----------------|------|--------|
| `WAN2GP_DIR`    | Répertoire cible du clone | `./Wan2GP` |
| `WAN2GP_REF`    | Branche/tag à cloner | `main` |
| `WAN2GP_REPO`   | URL du dépôt | dépôt officiel |
| `WAN2GP_FORCE`  | `1` pour tenter l'install sans GPU détecté | `0` (abandon) |

### Installation manuelle (équivalent, sans le script)

```bash
git clone https://github.com/deepbeepmeep/Wan2GP.git
cd Wan2GP

python3 -m venv env_venv
source env_venv/bin/activate

# torch selon le GPU (voir setup_config.json du projet) — NVIDIA CUDA 12.8 :
pip install torch==2.7.1 torchvision==0.22.1 torchaudio==2.7.1 \
    --index-url https://download.pytorch.org/whl/cu128
pip install -r requirements.txt
```

L'installeur officiel interactif reste disponible via `./scripts/install.sh`
(menu venv/uv/conda). Voir aussi `Wan2GP/docs/AMD-INSTALLATION.md` (ROCm) et le
README amont (MPS/Apple).

---

## Lancement

```bash
cd Wan2GP
./scripts/run.sh                       # active l'env et lance wgp.py
# ou :
source env_venv/bin/activate && python wgp.py
```

L'UI Gradio s'ouvre dans le navigateur. Flags utiles de `wgp.py`
(cf. `Wan2GP/docs/CLI.md`) :

| Flag | Effet |
|------|-------|
| `--listen` | écoute sur toutes les interfaces réseau |
| `--server-port <n>` | port du serveur (défaut Gradio : 7860) |
| `--share` | crée un lien public Gradio temporaire |
| `--profile <1-5>` | profil mémoire (1 = VRAM max / rapide … 5 = VRAM min) |
| `--attention <mode>` | `sdpa`, `sage`, `sage2`, `flash` … |
| `--lora-dir <path>` | dossier des LoRA |
| `--verbose` | logs détaillés |

Les poids des modèles sont téléchargés automatiquement depuis Hugging Face au
premier usage de chaque modèle.

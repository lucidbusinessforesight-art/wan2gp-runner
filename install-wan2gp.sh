#!/usr/bin/env bash
#
# install-wan2gp.sh — Reproducible installer for Wan2GP (WanGP)
# https://github.com/deepbeepmeep/Wan2GP
#
# Ce script clone Wan2GP dans ./Wan2GP (à côté de ce fichier) puis délègue à
# l'installeur officiel du projet (`setup.py`), qui gère le venv/uv/conda et
# l'auto-détection du GPU.
#
# ⚠️ Wan2GP est un outil de génération vidéo qui NÉCESSITE un GPU (NVIDIA RTX
#    10xx-50xx, AMD RDNA 2/3/4, ou Apple Silicon/MPS). L'installeur du projet
#    n'offre AUCUN chemin torch CPU : sans GPU détecté, il retombe sur le profil
#    RTX_40 et tente d'installer torch CUDA + de compiler SageAttention (nvcc).
#    Voir README.md pour les détails et le comportement en environnement sans GPU.
#
# Usage :
#   ./install-wan2gp.sh              # clone + installe (auto, venv, auto-détection GPU)
#   WAN2GP_DIR=/opt/Wan2GP ./install-wan2gp.sh
#   WAN2GP_REF=main ./install-wan2gp.sh
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

WAN2GP_REPO="${WAN2GP_REPO:-https://github.com/deepbeepmeep/Wan2GP.git}"
WAN2GP_DIR="${WAN2GP_DIR:-${SCRIPT_DIR}/Wan2GP}"
WAN2GP_REF="${WAN2GP_REF:-main}"

log() { printf '\033[1;36m[wan2gp]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[wan2gp][!]\033[0m %s\n' "$*" >&2; }
die() { printf '\033[1;31m[wan2gp][x]\033[0m %s\n' "$*" >&2; exit 1; }

# --- 1. Prérequis -----------------------------------------------------------
command -v git >/dev/null 2>&1 || die "git est requis mais introuvable."
command -v python3 >/dev/null 2>&1 || die "python3 est requis mais introuvable."

# Python 3.11+ requis (3.11.14 recommandé par le projet).
if ! python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)'; then
    die "Python 3.11+ requis. Version détectée : $(python3 --version 2>&1)."
fi
log "Python OK : $(python3 --version 2>&1)"

# --- 2. Détection GPU (informatif) ------------------------------------------
if command -v nvidia-smi >/dev/null 2>&1 && nvidia-smi >/dev/null 2>&1; then
    GPU_NAME="$(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | head -1)"
    log "GPU NVIDIA détecté : ${GPU_NAME}"
elif [ "$(uname -s)" = "Darwin" ]; then
    log "macOS détecté — l'installeur ciblera MPS (Apple Silicon) si applicable."
else
    warn "Aucun GPU NVIDIA détecté (nvidia-smi absent ou sans device)."
    warn "L'installeur officiel va retomber sur le profil RTX_40 et tenter"
    warn "torch CUDA + la compilation de SageAttention (nvcc requis) : cela"
    warn "échouera sur une machine sans GPU/toolkit CUDA. Voir README.md."
    if [ "${WAN2GP_FORCE:-0}" != "1" ]; then
        die "Abandon. Relancez avec WAN2GP_FORCE=1 pour tenter malgré tout."
    fi
    warn "WAN2GP_FORCE=1 — poursuite malgré l'absence de GPU."
fi

# --- 3. Clone / mise à jour -------------------------------------------------
if [ -d "${WAN2GP_DIR}/.git" ]; then
    log "Dépôt déjà présent dans ${WAN2GP_DIR} — mise à jour (git pull)."
    git -C "${WAN2GP_DIR}" fetch --depth 1 origin "${WAN2GP_REF}"
    git -C "${WAN2GP_DIR}" checkout "${WAN2GP_REF}"
    git -C "${WAN2GP_DIR}" pull --ff-only origin "${WAN2GP_REF}" || true
else
    log "Clone de ${WAN2GP_REPO} (ref ${WAN2GP_REF}) → ${WAN2GP_DIR}"
    git clone --depth 1 --branch "${WAN2GP_REF}" "${WAN2GP_REPO}" "${WAN2GP_DIR}" 2>/dev/null \
        || git clone --depth 1 "${WAN2GP_REPO}" "${WAN2GP_DIR}"
fi

# --- 4. Installation via l'installeur officiel ------------------------------
# setup.py crée le venv (./env_venv), installe torch selon le GPU détecté,
# puis requirements.txt et les kernels d'attention.
log "Lancement de l'installeur officiel : python3 setup.py install --env venv --auto"
cd "${WAN2GP_DIR}"
python3 setup.py install --env venv --auto

log "Installation terminée."
log "Pour lancer l'application :  cd ${WAN2GP_DIR} && ./scripts/run.sh"
log "(ou :  source env_venv/bin/activate && python wgp.py)"

"""Envoi vers le jeu de données privé. `essai` : prouve l'écriture avant de capturer."""
import os, sys
from huggingface_hub import HfApi

api = HfApi(token=os.environ["HF_TOKEN"])
repo, prefixe = os.environ["CORPUS_REPO"], os.environ["PREFIXE"]
try:
    if not api.repo_info(repo, repo_type="dataset").private:
        sys.exit("dépôt cible non privé : envoi refusé")
    if sys.argv[1] == "essai":
        api.upload_file(path_or_fileobj=b"{}", path_in_repo=f"{prefixe}/.ecriture.json",
                        repo_id=repo, repo_type="dataset", commit_message="essai d'écriture")
        print("écriture confirmée")
    else:
        dossier = os.environ["DOSSIER"]
        deja = set(api.list_repo_files(repo, repo_type="dataset"))
        noms = [n for n in os.listdir(dossier) if n.endswith((".opus", ".mp3", ".html", ".json"))]
        if any(f"{prefixe}/{n}" in deja for n in noms):
            sys.exit("des fichiers existent déjà sous ce préfixe : rien n'est écrasé")
        api.upload_folder(folder_path=dossier, path_in_repo=prefixe, repo_id=repo,
                          repo_type="dataset", allow_patterns=["*.opus", "*.mp3", "*.html", "*.json"],
                          commit_message="dépôt privé")
        present = set(api.list_repo_files(repo, repo_type="dataset"))
        print(sum(f"{prefixe}/{n}" in present for n in noms), "fichier(s) vérifié(s) sur", len(noms))
except SystemExit:
    raise
except Exception as exc:  # jamais le détail : journal public
    sys.exit(f"échec Hugging Face : {type(exc).__name__} {getattr(getattr(exc, 'response', None), 'status_code', '')}")

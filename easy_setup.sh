#!/usr/bin/env bash
# ONE command for the whole VM setup. Put the zips in your home folder, then run:
#     bash easy_setup.sh
# It asks for your Azure settings once, then installs everything, unpacks the labs and checks the VM.
set -euo pipefail
cd "$HOME"

echo "=== Azure OpenAI settings (asked once, saved to ~/labs/.env) ==="
read -rp  "Endpoint (https://<resource>.openai.azure.com/openai/v1/): " EP
read -rsp "API key (hidden): " KEY; echo
read -rp  "Deployment name [gpt-5.2-1]: " DEP; DEP=${DEP:-gpt-5.2-1}
case "$EP" in */openai/v1/) ;; */openai/v1) EP="$EP/" ;; *) EP="${EP%/}/openai/v1/" ;; esac

mkdir -p "$HOME/labs"
cat > "$HOME/labs/.env" <<ENV
AZURE_AI_ENDPOINT=$EP
AZURE_AI_API_KEY=$KEY
AZURE_AI_API_VERSION=2025-12-11
AZURE_AI_DEPLOYMENT=$DEP
LITELLM_PROXY_URL=http://localhost:4000
LITELLM_MASTER_KEY=sk-train-1234
REDIS_URL=redis://localhost:6379/0
ENV
chmod 600 "$HOME/labs/.env"

echo "=== Unpacking zips ==="
sudo apt-get update -qq && sudo apt-get install -y -qq unzip >/dev/null
[ -d "$HOME/VM_Setup" ] || unzip -oq "$HOME/VM_Setup.zip" -d "$HOME"
for z in "$HOME"/Day*_Labs.zip "$HOME"/Capstone_Solution.zip; do
  [ -f "$z" ] && unzip -oq "$z" -d "$HOME/labs" && echo "  $(basename "$z")"
done

echo "=== Installing everything (15-25 min, mostly downloads) ==="
bash "$HOME/VM_Setup/setup_vm.sh"

for d in "$HOME"/labs/Day*_Labs "$HOME"/labs/Capstone_Solution; do
  [ -d "$d" ] && cp "$HOME/labs/.env" "$d/"
done
[ -d "$HOME/labs/Day3_Labs/milestone" ] && cp "$HOME/labs/.env" "$HOME/labs/Day3_Labs/milestone/"

echo "=== Checking the VM ==="
sg docker -c "bash $HOME/VM_Setup/verify_vm.sh"     # docker group works without reconnecting

cat <<'DONE'

All done. To start a lab:
    cd ~/labs/Day1_Labs && source ~/labs/.venv/bin/activate && python module1_first_call.py
In VS Code: F1 -> "Python: Select Interpreter" -> ~/labs/.venv/bin/python
(Close and reopen the remote connection once, so docker works in new terminals too.)
DONE

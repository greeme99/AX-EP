#!/usr/bin/env bash
export PATH="$HOME/.local/share/fnm:$HOME/.cargo/bin:$HOME/miniconda3/bin:$PATH"
if command -v fnm >/dev/null 2>&1; then
  eval "$(fnm env --shell bash)"
fi

cd /home/summm1/workspace/AX-EP

if [ -x ./start-wsl-all.sh ]; then
  ./start-wsl-all.sh </dev/null
else
  ./start-all-servers.sh </dev/null
fi

{ lib, pkgs, ... }:
{
  programs.zsh.enable = true;
  users.defaultUserShell = pkgs.zsh;
  users.users.noha.shell = pkgs.zsh;
  users.users.noha.packages = [ pkgs.fzf pkgs.tree pkgs.libnotify ];

  programs.zsh.promptInit = lib.mkAfter ''
    if [[ $USERNAME == noha ]]; then
      export ZSH=${pkgs.oh-my-zsh}/share/oh-my-zsh
      ZSH_THEME=robbyrussell
      ZSH_CACHE_DIR="''${XDG_CACHE_HOME:-$HOME/.cache}/oh-my-zsh"
      mkdir -p -- "$ZSH_CACHE_DIR/completions"
      ZSH_COMPDUMP="$ZSH_CACHE_DIR/zcompdump-$ZSH_VERSION"
      ZSH_DISABLE_COMPFIX=true
      zstyle ':omz:update' mode disabled
      plugins=(sudo git colored-man-pages bgnotify)
      fpath=(${./completions} $fpath)
      source "$ZSH/oh-my-zsh.sh"

      HISTFILE="$HOME/.zsh_history"
      HISTSIZE=10000
      SAVEHIST=10000
      setopt SHARE_HISTORY HIST_IGNORE_DUPS
      export NPM_CONFIG_PREFIX="$HOME/.npm-global"
      typeset -U path
      path=("$NPM_CONFIG_PREFIX/bin" "$HOME/bin" "$HOME/.local/bin" $path "$HOME/go/bin")

      source <(${pkgs.fzf}/bin/fzf --zsh)
      source ${pkgs.zsh-fzf-tab}/share/fzf-tab/fzf-tab.plugin.zsh
      zstyle ':completion:*:git-checkout:*' sort false
      zstyle ':completion:*:descriptions' format '[%d]'
      zstyle ':completion:*' list-colors ''${(s.:.)LS_COLORS}
      zstyle ':completion:*' menu no
      zstyle ':fzf-tab:complete:cd:*' fzf-preview '${pkgs.tree}/bin/tree -C -- "$realpath" | head -n 20'
      zstyle ':fzf-tab:*' switch-group ',' '.'

      # Family desktop configuration lives in ~/nixos (git@github.com:m-amir-gomaa/family_nixos.git).
      # Neovim repo lives in ~/nvim (linked from ~/.config/nvim).
      alias n=nvim l='ls -lt --human-readable' o=xdg-open gpl='git pull'
      alias vs='cd ~/nixos && nvim'
      alias vc='cd ~/nvim && nvim'
      alias nr="sudo nixos-rebuild switch --flake 'path:/home/noha/nixos#nixos'"
      alias nrb="sudo nixos-rebuild boot --flake 'path:/home/noha/nixos#nixos'"
      alias vl='cd ~/Learning && nvim' study='python3 ~/Learning/study.py'
      alias manuals='cd ~/Projects/freelance/portfolio && nvim'
      alias cf='wl-copy < ~/nixos/flake.nix' cb='wl-copy < ~/buffer.md'
      alias copyconfig='wl-copy < ~/nixos/configuration.nix'

      [[ -r ~/.zshrc_secrets ]] && source ~/.zshrc_secrets
      deepseek() {
        [[ -n $DEEPSEEK_API_KEY ]] || { print -u2 'Set DEEPSEEK_API_KEY first.'; return 1; }
        export ANTHROPIC_BASE_URL=https://api.deepseek.com/anthropic
        export ANTHROPIC_AUTH_TOKEN="$DEEPSEEK_API_KEY" ANTHROPIC_API_KEY="$DEEPSEEK_API_KEY"
        unset ANTHROPIC_MODEL
        export ANTHROPIC_DEFAULT_OPUS_MODEL=deepseek-v4-pro
        export ANTHROPIC_DEFAULT_SONNET_MODEL=deepseek-v4-flash
        export ANTHROPIC_DEFAULT_HAIKU_MODEL=deepseek-v4-flash
        export CLAUDE_CODE_SUBAGENT_MODEL=deepseek-v4-flash
      }
      [[ -n ''${DEEPSEEK_API_KEY:-} ]] && deepseek
      alias clf='deepseek && claude --model deepseek-v4-flash'

      # Clean absent terminfo paths injected by generic Nix profile hooks.
      typeset -a _noha_terminfo_dirs=()
      for _noha_terminfo_dir in ''${(s.:.)TERMINFO_DIRS}; do
        [[ -d "$_noha_terminfo_dir" ]] && _noha_terminfo_dirs+=("$_noha_terminfo_dir")
      done
      if (( ''${#_noha_terminfo_dirs} )); then
        export TERMINFO_DIRS="''${(j.:.)_noha_terminfo_dirs}"
      fi
      unset _noha_terminfo_dir _noha_terminfo_dirs

      source ${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions/zsh-autosuggestions.zsh
      source ${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
    fi
  '';
}

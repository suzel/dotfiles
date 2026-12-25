# Navigation
alias ..='cd ..'
alias ...='cd ../../'
alias dl='cd ~/Downloads'
alias dt='cd ~/Desktop'
alias p='cd $PROJECTS_DIR'
alias cds='cd $SCRIPTS_DIR'
alias ic='cd $ICLOUD_DIR'
alias icf='open $ICLOUD_DIR'
alias ls='eza'
alias ll='eza -la --icons --git'
alias lt='eza -laT --icons --git -L 2'

# Shortcuts
alias c='clear'
alias h='history'
alias f='open -a Finder ./'
alias cat='bat --paging=never'
alias reload='exec zsh'
alias dotfiles='$PROJECTS_DIR/dotfiles/setup.zsh'
alias top='top -o cpu'
alias numFiles='find . -maxdepth 1 -type f | wc -l'
alias path='print -l $path'
alias today="date +'%d-%m-%Y'"
alias aliases="alias | sed 's/=.*//'"
alias count='find . -type f | wc -l'

# System
alias edit='code'
alias flushDNS='sudo dscacheutil -flushcache && sudo killall -HUP mDNSResponder'
alias ip='dig +short TXT o-o.myaddr.l.google.com @8.8.8.8 | tr -d "\""'
alias localip='ipconfig getifaddr en0'
alias ping='ping -c 5'
alias ports='lsof -i -P -n | grep LISTEN'
alias gen_pwd="LC_ALL=C tr -dc '[:alnum:]' < /dev/urandom | head -c 20 | pbcopy"
alias pskill='pkill -f'
alias extract='tar -xf'

# Quick Edit
alias zshrc='${=EDITOR} $ZDOTDIR/.zshrc'
alias aliasedit='${=EDITOR} $ZDOTDIR/aliases.zsh'

# Brew
alias bup='brew upgrade'
alias bout='brew outdated'
alias bclean='brew cleanup -s --prune=all && brew autoremove'
alias bdiff='brew bundle cleanup'

# Docker
alias dstop='docker ps -q | xargs docker stop'
alias drm='docker ps -aq | xargs docker rm -f'
alias dclean='docker system prune -af'

# PNPM
alias pni='pnpm i'
alias pna='pnpm add'
alias pnad='pnpm add -D'
alias pnrm='pnpm remove'
alias pns='pnpm start'
alias pnr='pnpm run'
alias pnd='pnpm dev'
alias pnb='pnpm build'
alias pnt='pnpm test'
alias pnl='pnpm lint'
alias pnup='pnpm up -L'

# Claude
alias cc='claude'
alias ccv='claude --dangerously-skip-permissions "/voice call"'
alias ccvo='cd "$(obsidian vault info=path)" && claude --dangerously-skip-permissions "/voice call"'
alias claude-yolo='claude --dangerously-skip-permissions'
alias ccr='claude --resume'
alias ccc='claude --continue'

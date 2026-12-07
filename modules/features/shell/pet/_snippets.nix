# Snippets use pet's <name=default> placeholder syntax. Each attribute
# below becomes a tag group; pet shows the tags and searches them.
{
  mk,
  repo,
  resticRepo,
  bucketRepo,
}:
{
  core = [
    (mk "NixOS rebuild current host" "nh os switch" [
      "nix"
      "system"
      "rebuild"
    ])
    (mk "Nix flake update all inputs" "cd ${repo} && nix flake update" [
      "nix"
      "flake"
      "update"
    ])
    (mk "Nix clean old generations" "nh clean all --keep <n=10>" [
      "nix"
      "cleanup"
      "gc"
    ])
    (mk "Nix update and rebuild (jj fetch + nh switch)" "cd ${repo} && jj git fetch && nh os switch" [
      "nix"
      "jj"
      "rebuild"
    ])
  ];

  # Everything else is grouped by topic. Pet only needs the tags; the group
  # names keep this file readable.
  snippets = {
    nix = [
      (mk "Nix flake update single input" "cd ${repo} && nix flake update <input=nixpkgs-unstable>" [
        "nix"
        "flake"
        "update"
      ])
      (mk "Nix flake check" "cd ${repo} && nix flake check" [
        "nix"
        "flake"
        "check"
      ])
      (mk "Nix eval host system toplevel"
        "cd ${repo} && nix eval .#nixosConfigurations.<host=desktop>.config.system.build.toplevel"
        [
          "nix"
          "debug"
          "eval"
        ]
      )
      (mk "Nix why-depends check"
        "cd ${repo} && nix why-depends .#nixosConfigurations.$(hostname).config.system.build.toplevel 'nixpkgs#<package=neovim>'"
        [
          "nix"
          "debug"
          "dependency"
        ]
      )
      (mk "Nix compare two generations"
        "nvd diff <old=/nix/var/nix/profiles/system-1-link> <new=/run/current-system>"
        [
          "nix"
          "generation"
          "diff"
        ]
      )
      (mk "Nix browse the current closure" "nix-tree /run/current-system" [
        "nix"
        "store"
        "closure"
      ])
      (mk "Nix show store usage for the system"
        "nix-du -r /run/current-system/sw -s <size=500MB> | dot -Tsvg > /tmp/nix-store.svg"
        [
          "nix"
          "store"
          "usage"
        ]
      )
      (mk "Nix build package without installing"
        "nix build nixpkgs#<package=neovim> --no-link --print-out-paths"
        [
          "nix"
          "build"
          "package"
        ]
      )
      (mk "Nix search package by name" "nix search nixpkgs <query=neovim>" [
        "nix"
        "search"
        "package"
      ])
      (mk "Nix locate binary in nixpkgs (nix-index)" "nix-locate --whole-name bin/<name=neovim>" [
        "nix"
        "search"
        "nix-index"
      ])
      (mk "Enter dev shell for a flake" "nix develop <path=.>" [
        "nix"
        "dev"
        "shell"
      ])
      (mk "Run a package without installing" "nix run nixpkgs#<package=cowsay>" [
        "nix"
        "run"
        "on-demand"
      ])
      (mk "Nix format the config repo" "cd ${repo} && nix fmt" [
        "nix"
        "format"
      ])
      (mk "Nix show the flake inputs" "cd ${repo} && nix flake metadata" [
        "nix"
        "flake"
        "inputs"
      ])
      (mk "Nix build the system without switching" "cd ${repo} && nh os build" [
        "nix"
        "build"
        "system"
      ])
      (mk "Nix open a repl with nixpkgs" "nix repl nixpkgs" [
        "nix"
        "repl"
        "debug"
      ])
      (mk "Nix hash a file as SRI" "nix hash file --sri --type sha256 <file=path/to/file>" [
        "nix"
        "hash"
      ])
      (mk "Nix fetch a URL into the store" "nix store prefetch-file <url=https://example.com/file.tar.gz>"
        [
          "nix"
          "fetch"
          "store"
        ]
      )
      (mk "Nix list the biggest paths in the closure"
        "nix path-info -rSh /run/current-system | sort -k2 -h | tail -n <n=20>"
        [
          "nix"
          "store"
          "size"
        ]
      )
      (mk "Nix list system generations" "sudo nix-env -p /nix/var/nix/profiles/system --list-generations"
        [
          "nix"
          "generation"
          "history"
        ]
      )
    ];

    git = [
      (mk "Git clean branch from latest main"
        "git fetch origin && git switch main && git pull --ff-only && git switch -c <branch=feat/my-change>"
        [
          "git"
          "workflow"
        ]
      )
      (mk "Git open pull request with body" "gh pr create --fill --base <base=main>" [
        "git"
        "github"
        "pr"
      ])
      (mk "Git find commit introducing line" "git blame -L <start=1>,<end=1> <file=path/to/file>" [
        "git"
        "debug"
      ])
      (mk "Git clone via SSH" "git clone git@github.com:<username>/<repo>.git" [
        "git"
        "ssh"
        "clone"
      ])
      (mk "Set remote origin to SSH" "git remote set-url origin \"git@github.com:<username>/<repo>.git\""
        [
          "git"
          "ssh"
        ]
      )
      (mk "Git interactive rebase last N commits" "git rebase -i HEAD~<n=5>" [
        "git"
        "rebase"
      ])
      (mk "Git log graph all branches" "git log --all --oneline --graph --decorate -n <n=30>" [
        "git"
        "log"
      ])
      (mk "Git diff between branches" "git diff <base=main>..<head=HEAD> --stat" [
        "git"
        "diff"
      ])
      (mk "Git stash with message" "git stash push -m '<message=WIP>'" [
        "git"
        "stash"
      ])
      (mk "Git switch to previous branch" "git switch -" [
        "git"
        "workflow"
      ])
      (mk "Git fixup then autosquash"
        "git commit --fixup=<target=HEAD~1> && git rebase -i --autosquash <base=main>"
        [
          "git"
          "rebase"
          "workflow"
        ]
      )
      (mk "Git add worktree" "git worktree add <path=../worktree> -b <branch=feat/wt>" [
        "git"
        "worktree"
      ])
      (mk "GitHub checkout pull request" "gh pr checkout <number=1>" [
        "git"
        "github"
        "pr"
      ])
      (mk "GitHub watch latest workflow run" "gh run watch" [
        "git"
        "github"
        "ci"
      ])
      (mk "Git search history for a string" "git log -S'<string=old_text>' --oneline -- <path=.>" [
        "git"
        "search"
        "history"
      ])
      (mk "Git start a bisect" "git bisect start <bad=HEAD> <good=v1.0.0>" [
        "git"
        "bisect"
        "debug"
      ])
      (mk "Git list untracked files (dry run)" "git clean -nd" [
        "git"
        "cleanup"
      ])
      (mk "Git restore a file from HEAD" "git restore <file=path/to/file>" [
        "git"
        "restore"
      ])
      (mk "Git revert a commit" "git revert <commit=HEAD>" [
        "git"
        "revert"
      ])
      (mk "Git cherry-pick a commit" "git cherry-pick <commit=abc123>" [
        "git"
        "cherry-pick"
      ])
      (mk "Git tag and push a release"
        "git tag -a <tag=v1.0.0> -m '<message=Release>' && git push origin <tag=v1.0.0>"
        [
          "git"
          "tag"
          "release"
        ]
      )
      (mk "Git list branches by recency" "git branch --sort=-committerdate | head -n <n=10>" [
        "git"
        "branch"
      ])
      (mk "Git structural diff of two files" "difft <old=old.py> <new=new.py>" [
        "git"
        "diff"
        "difft"
      ])
    ];

    jj = [
      (mk "jj commit with current date" "jj commit -m \"$(date)\"" [
        "jj"
        "commit"
      ])
      (mk "jj new on trunk" "jj new 'trunk()'" [
        "jj"
        "workflow"
      ])
      (mk "jj log recent changes" "jj log -n <n=20>" [
        "jj"
        "log"
      ])
      (mk "jj describe current change" "jj describe -m '<message=WIP>'" [
        "jj"
        "describe"
      ])
      (mk "jj rebase onto destination" "jj rebase -d <destination=main>" [
        "jj"
        "rebase"
      ])
      (mk "jj undo last operation" "jj undo" [
        "jj"
        "undo"
      ])
      (mk "jj git push" "jj git push" [
        "jj"
        "git"
        "push"
      ])
      (mk "jj abandon current change" "jj abandon" [
        "jj"
        "cleanup"
      ])
      (mk "jj squash into the parent change" "jj squash" [
        "jj"
        "squash"
      ])
      (mk "jj squash selected hunks" "jj squash -i" [
        "jj"
        "squash"
        "interactive"
      ])
      (mk "jj split a change by file" "jj split <path=path/to/file>" [
        "jj"
        "split"
      ])
      (mk "jj new with a description" "jj new -m '<message=WIP>'" [
        "jj"
        "new"
      ])
      (mk "jj create a bookmark on the current change" "jj bookmark create <name=feat/x>" [
        "jj"
        "bookmark"
      ])
      (mk "jj move a bookmark" "jj bookmark move <name=main> --to <rev=@->" [
        "jj"
        "bookmark"
      ])
      (mk "jj push a new remote bookmark" "jj git push --bookmark <name=feat/x> --allow-new" [
        "jj"
        "git"
        "push"
      ])
      (mk "jj fetch and rebase onto trunk" "jj git fetch && jj rebase -d 'trunk()'" [
        "jj"
        "rebase"
        "workflow"
      ])
      (mk "jj show the operation log" "jj op log -n <n=10>" [
        "jj"
        "undo"
        "debug"
      ])
      (mk "jj diff summary" "jj diff --stat" [
        "jj"
        "diff"
      ])
    ];

    tmux = [
      (mk "Start new named tmux session" "tmux new -s <session=dev>" [
        "tmux"
        "session"
      ])
      (mk "Tmux attach to session (fuzzy select)"
        "tmux attach -t $(tmux list-sessions -F '#{session_name}' | fzf)"
        [
          "tmux"
          "session"
          "fzf"
        ]
      )
      (mk "Tmux switch to session (fuzzy select)"
        "tmux switch-client -t $(tmux list-sessions -F '#{session_name}' | fzf)"
        [
          "tmux"
          "session"
          "fzf"
        ]
      )
      (mk "Tmux kill all sessions except current"
        "tmux kill-session -a -t $(tmux display-message -p '#{session_name}')"
        [
          "tmux"
          "session"
          "cleanup"
        ]
      )
      (mk "Tmux reload config" "tmux source-file ~/.config/tmux/tmux.conf" [
        "tmux"
        "config"
        "reload"
      ])
      (mk "Tmux capture pane to file"
        "tmux capture-pane -t <pane=0> -p -S -<lines=500> > <output=pane.txt>"
        [
          "tmux"
          "capture"
          "log"
        ]
      )
      (mk "Tmux move pane to new window" "tmux break-pane -t <session=dev> -s <pane=0>" [
        "tmux"
        "pane"
        "window"
      ])
      (mk "Sesh session picker" "sesh picker" [
        "tmux"
        "session"
        "sesh"
      ])
      (mk "Tmux new window in the current directory"
        "tmux new-window -c '#{pane_current_path}' -n <name=shell>"
        [
          "tmux"
          "window"
        ]
      )
      (mk "Tmux split pane left and right" "tmux split-window -h -c '#{pane_current_path}'" [
        "tmux"
        "pane"
      ])
      (mk "Tmux split pane top and bottom" "tmux split-window -v -c '#{pane_current_path}'" [
        "tmux"
        "pane"
      ])
      (mk "Tmux zoom the current pane" "tmux resize-pane -Z" [
        "tmux"
        "pane"
      ])
      (mk "Tmux detach every other client" "tmux detach-client -a" [
        "tmux"
        "client"
      ])
      (mk "Tmux list windows across sessions"
        "tmux list-windows -a -F '#{session_name}:#{window_index} #{window_name}'"
        [
          "tmux"
          "window"
        ]
      )
      (mk "Tmux kill the whole server" "tmux kill-server" [
        "tmux"
        "cleanup"
      ])
    ];

    files = [
      (mk "Search TODO/FIXME excluding .git"
        "rg -n --hidden --glob '!.git' '<query=TODO|FIXME|HACK>' <path=.>"
        [
          "files"
          "search"
          "ripgrep"
        ]
      )
      (mk "Find file then preview with bat"
        "fd <name=default.nix> <path=.> | fzf | xargs -r bat --style=plain --paging=never"
        [
          "files"
          "fd"
          "fzf"
        ]
      )
      (mk "Open file in nvim (fuzzy select)" "rg --files | fzf | xargs -r nvim" [
        "files"
        "fzf"
        "nvim"
      ])
      (mk "List top 20 largest files" "du -ah <path=.> | sort -hr | head -n <n=20>" [
        "files"
        "disk"
        "debug"
      ])
      (mk "Extract archive (auto-detect format)" "tar -xf <archive=archive.tar.gz>" [
        "files"
        "archive"
      ])
      (mk "Compress directory to tar.gz" "tar -czf <output=archive.tar.gz> -C <dir=.> ." [
        "files"
        "archive"
        "compress"
      ])
      (mk "Zip a directory (recursive)" "zip -r <output=archive.zip> <target=.>" [
        "files"
        "archive"
        "zip"
      ])
      (mk "Unzip an archive" "unzip <archive=archive.zip> -d <dest=.>" [
        "files"
        "archive"
        "unzip"
      ])
      (mk "List zip contents" "unzip -l <archive=archive.zip>" [
        "files"
        "archive"
        "unzip"
      ])
      (mk "Extract a single file from a zip"
        "unzip <archive=archive.zip> <member=path/in/zip> -d <dest=.>"
        [
          "files"
          "archive"
          "unzip"
        ]
      )
      (mk "Find and replace in files"
        "rg -l '<search=old_text>' <path=.> | xargs sed -i 's/<search=old_text>/<replace=new_text>/g'"
        [
          "files"
          "search"
          "replace"
        ]
      )
      (mk "Copy files modified today"
        "fd -e <ext=jpg> --changed-after \"$(date +%F)\" <dir=.> -x cp -t <dest=~/Pictures/Car\\ Show>"
        [
          "files"
          "fd"
          "copy"
        ]
      )
      (mk "Copy files modified within date range"
        "fd -e <ext=jpg> --changed-after '<after=2026-09-01>' --changed-before '<before=2026-09-20>' <dir=.> -x cp -t <dest=~/Pictures/Car\\ Show>"
        [
          "files"
          "fd"
          "copy"
        ]
      )
      (mk "Copy files modified on a custom day"
        "next=$(date -I -d '<date=2026-09-15> + 1 day'); fd -e <ext=jpg> --changed-after '<date=2026-09-15>' --changed-before $next <dir=.> -x cp -t <dest=~/Pictures/Car\\ Show>"
        [
          "files"
          "fd"
          "copy"
        ]
      )
      (mk "Curl JSON API with jq pretty print"
        "curl -sS <url=https://api.github.com/repos/NixOS/nixpkgs> | jq ."
        [
          "files"
          "http"
          "json"
        ]
      )
      (mk "Quick HTTP file server (localhost)"
        "python3 -m http.server <port=8080> --bind 127.0.0.1 -d <dir=.>"
        [
          "files"
          "http"
          "server"
        ]
      )
      (mk "Count lines of code (tokei)" "nix shell nixpkgs#tokei -c tokei <path=.>" [
        "files"
        "code"
        "stats"
      ])
      (mk "Yazi in directory" "yazi <dir=.>" [
        "files"
        "yazi"
      ])
      (mk "Copy music to exFAT drive (rsync, merge)"
        "rsync -av --no-perms --no-owner --no-group --modify-window=2 --info=progress2 <source=/data/Media/Music-converted/> <destination=/run/media/josh/Music/>"
        [
          "music"
          "copy"
          "rsync"
        ]
      )
      (mk "Copy music to exFAT drive (rclone, no overwrite)"
        "rclone --config ~/.config/rclone/exfat.conf copy --ignore-existing --modify-window=2s -P <source=/data/Media/Music-converted> exfat:<destination=/run/media/josh/Music>"
        [
          "music"
          "copy"
          "rclone"
        ]
      )
      (mk "Music: mount card on server (read-only)"
        "ssh <host=192.168.0.223> 'sudo mkdir -p /mnt/usb && sudo mount -o ro <device=/dev/sdb1> /mnt/usb && findmnt /mnt/usb'"
        [
          "music"
          "server"
          "mount"
        ]
      )
      (mk "Music: copy mounted card into server library"
        "ssh <host=192.168.0.223> 'sudo rsync -av --chown=<owner=admin:users> --chmod=D755,F644 --info=progress2 /mnt/usb/ /var/lib/music/'"
        [
          "music"
          "server"
          "copy"
        ]
      )
      (mk "Music: unmount card on server" "ssh <host=192.168.0.223> 'sync && sudo umount /mnt/usb'" [
        "music"
        "server"
        "mount"
      ])
      (mk "Replace text in place with sd" "sd '<search=old_text>' '<replace=new_text>' <path=.>" [
        "files"
        "replace"
        "sd"
      ])
      (mk "Decompress any archive with ouch" "ouch decompress <archive=archive.tar.zst> -d <dest=.>" [
        "files"
        "archive"
        "ouch"
      ])
      (mk "Compress with ouch" "ouch compress <path=.> <output=archive.tar.gz>" [
        "files"
        "archive"
        "ouch"
      ])
      (mk "Disk usage by directory depth (dust)" "dust -d <depth=2> <path=.>" [
        "files"
        "disk"
        "dust"
      ])
      (mk "Free space per mount (duf)" "duf" [
        "files"
        "disk"
        "duf"
      ])
      (mk "Watch a command with history (viddy)" "viddy -n <interval=2> free -h" [
        "files"
        "watch"
        "viddy"
      ])
      (mk "Find duplicate files (czkawka)"
        "nix shell nixpkgs#czkawka -c czkawka_cli dup -d \"$(realpath <dir=.>)\""
        [
          "files"
          "duplicates"
          "czkawka"
        ]
      )
    ];

    # Document work runs through on-demand shells so nothing heavy lands in the
    # system profile. Typst is already installed and covers most PDF output.
    pandoc = [
      (mk "Pandoc: markdown to docx"
        "nix shell nixpkgs#pandoc -c pandoc <input=notes.md> -o <output=notes.docx> --toc --number-sections"
        [
          "pandoc"
          "docx"
          "convert"
        ]
      )
      (mk "Pandoc: markdown to PDF with Typst"
        "nix shell nixpkgs#{pandoc,typst} -c pandoc <input=notes.md> -o <output=notes.pdf> --pdf-engine=typst --toc --number-sections"
        [
          "pandoc"
          "pdf"
          "typst"
        ]
      )
      (mk "Pandoc: markdown to PDF with LaTeX"
        "nix shell nixpkgs#{pandoc,tectonic} -c pandoc <input=notes.md> -o <output=notes.pdf> --pdf-engine=tectonic --toc --number-sections"
        [
          "pandoc"
          "pdf"
          "latex"
        ]
      )
      (mk "Pandoc: markdown to standalone HTML"
        "nix shell nixpkgs#pandoc -c pandoc <input=notes.md> -s --css=<css=style.css> -o <output=notes.html>"
        [
          "pandoc"
          "html"
          "convert"
        ]
      )
      (mk "Pandoc: markdown to reveal.js slides"
        "nix shell nixpkgs#pandoc -c pandoc <input=slides.md> -t revealjs -s -V theme=<theme=white> -o <output=slides.html>"
        [
          "pandoc"
          "slides"
          "revealjs"
        ]
      )
      (mk "Pandoc: markdown to Beamer slides"
        "nix shell nixpkgs#{pandoc,tectonic} -c pandoc <input=slides.md> -t beamer -o <output=slides.pdf> --pdf-engine=tectonic"
        [
          "pandoc"
          "slides"
          "beamer"
        ]
      )
      (mk "Pandoc: docx to markdown, media extracted"
        "nix shell nixpkgs#pandoc -c pandoc <input=report.docx> -t gfm --wrap=none --extract-media=<dir=./media> -o <output=report.md>"
        [
          "pandoc"
          "docx"
          "markdown"
        ]
      )
      (mk "Pandoc: markdown to EPUB"
        "nix shell nixpkgs#pandoc -c pandoc <input=notes.md> --toc --metadata title='<title=Notes>' -o <output=notes.epub>"
        [
          "pandoc"
          "epub"
          "convert"
        ]
      )
      (mk "Pandoc: markdown to Typst source"
        "nix shell nixpkgs#pandoc -c pandoc <input=notes.md> -t typst -o <output=notes.typ>"
        [
          "pandoc"
          "typst"
          "convert"
        ]
      )
      (mk "Pandoc: HTML page to markdown"
        "nix shell nixpkgs#pandoc -c pandoc -f html -t gfm --wrap=none <input=page.html> -o <output=page.md>"
        [
          "pandoc"
          "html"
          "markdown"
        ]
      )
      (mk "Pandoc: Jupyter notebook to markdown"
        "nix shell nixpkgs#pandoc -c pandoc -f ipynb -t gfm --extract-media=<dir=./media> <input=notebook.ipynb> -o <output=notebook.md>"
        [
          "pandoc"
          "notebook"
          "markdown"
        ]
      )
      (mk "Pandoc: PDF text to markdown"
        "nix shell nixpkgs#{pandoc,poppler-utils} -c sh -c 'pdftotext -layout <input=document.pdf> - | pandoc -f markdown -t gfm --wrap=none -o <output=document.md>'"
        [
          "pandoc"
          "pdf"
          "markdown"
        ]
      )
      (mk "Pandoc: write a reference.docx template"
        "nix shell nixpkgs#pandoc -c sh -c 'pandoc --print-default-data-file reference.docx > <output=reference.docx>'"
        [
          "pandoc"
          "docx"
          "style"
        ]
      )
      (mk "Pandoc: docx using a reference style"
        "nix shell nixpkgs#pandoc -c pandoc <input=notes.md> --reference-doc=<reference=reference.docx> -o <output=notes.docx>"
        [
          "pandoc"
          "docx"
          "style"
        ]
      )
      (mk "Pandoc: citations with a CSL style"
        "nix shell nixpkgs#pandoc -c pandoc <input=essay.md> --citeproc --bibliography=<bib=refs.bib> --csl=<style=ieee.csl> -o <output=essay.docx>"
        [
          "pandoc"
          "citation"
          "academic"
        ]
      )
      (mk "Pandoc: merge markdown chapters into one PDF"
        "nix shell nixpkgs#{pandoc,typst} -c pandoc <dir=./chapters>/*.md -o <output=book.pdf> --pdf-engine=typst --toc --number-sections"
        [
          "pandoc"
          "pdf"
          "merge"
        ]
      )
      (mk "Pandoc: extract the media from a docx"
        "unzip -o <input=report.docx> 'word/media/*' -d <dir=media>"
        [
          "pandoc"
          "docx"
          "media"
        ]
      )
      (mk "Pandoc: batch convert docx to markdown"
        ''
          nix shell nixpkgs#pandoc -c sh -c 'for f in <dir=./briefs>/*.docx; do pandoc "$f" -t gfm --wrap=none --extract-media="''${f%.docx}-media" -o "''${f%.docx}.md"; done'
        ''
        [
          "pandoc"
          "docx"
          "batch"
        ]
      )
      (mk "Pandoc: read a docx with tracked changes"
        "nix shell nixpkgs#pandoc -c pandoc <input=report.docx> -t markdown --track-changes=all -o <output=changes.md>"
        [
          "pandoc"
          "docx"
          "review"
        ]
      )
      (mk "Pandoc: convert between any two formats"
        "nix shell nixpkgs#pandoc -c pandoc -f <from=docx> -t <to=gfm> <input=input.docx> -o <output=output.md>"
        [
          "pandoc"
          "convert"
        ]
      )
      (mk "Pandoc: list the formats it can write"
        "nix shell nixpkgs#pandoc -c pandoc --list-output-formats"
        [
          "pandoc"
          "reference"
        ]
      )
    ];

    pdf = [
      (mk "PDF: merge two files"
        "nix shell nixpkgs#qpdf -c qpdf --empty --pages <first=one.pdf> <second=two.pdf> -- <output=merged.pdf>"
        [
          "pdf"
          "merge"
        ]
      )
      (mk "PDF: split into single pages"
        "nix shell nixpkgs#qpdf -c qpdf <input=document.pdf> --split-pages <output=page-%d.pdf>"
        [
          "pdf"
          "split"
        ]
      )
      (mk "PDF: extract a page range"
        "nix shell nixpkgs#qpdf -c qpdf <input=document.pdf> --pages . <first=1>-<last=3> -- <output=excerpt.pdf>"
        [
          "pdf"
          "pages"
        ]
      )
      (mk "PDF: compress a file"
        "nix shell nixpkgs#ghostscript -c gs -sDEVICE=pdfwrite -dPDFSETTINGS=/<quality=ebook> -dNOPAUSE -dQUIET -dBATCH -sOutputFile=<output=small.pdf> <input=document.pdf>"
        [
          "pdf"
          "compress"
        ]
      )
      (mk "PDF: extract text keeping the layout"
        "nix shell nixpkgs#poppler-utils -c pdftotext -layout <input=document.pdf> <output=document.txt>"
        [
          "pdf"
          "text"
        ]
      )
      (mk "PDF: render pages to PNG"
        "nix shell nixpkgs#poppler-utils -c pdftoppm -png -r <dpi=150> <input=document.pdf> <prefix=page>"
        [
          "pdf"
          "image"
        ]
      )
      (mk "PDF: show the page count and metadata"
        "nix shell nixpkgs#poppler-utils -c pdfinfo <input=document.pdf>"
        [
          "pdf"
          "info"
        ]
      )
      (mk "PDF: add a text layer to a scan"
        "nix shell nixpkgs#ocrmypdf -c ocrmypdf --skip-text <input=scan.pdf> <output=searchable.pdf>"
        [
          "pdf"
          "ocr"
        ]
      )
      (mk "PDF: remove a password"
        "nix shell nixpkgs#qpdf -c qpdf --password=<password=secret> --decrypt <input=locked.pdf> <output=unlocked.pdf>"
        [
          "pdf"
          "password"
        ]
      )
      (mk "PDF: images to one file without quality loss"
        "nix shell nixpkgs#img2pdf -c img2pdf <glob=*.jpg> -o <output=album.pdf>"
        [
          "pdf"
          "images"
          "img2pdf"
        ]
      )
    ];

    # ffmpeg, flac and ImageMagick (via Quickshell) are already on the system
    # path. Everything else runs on demand. Prefer the purpose-built tool when
    # it gives better output than magick.
    convert = [
      (mk "Convert an image to another format"
        "nix shell nixpkgs#imagemagick -c magick <input=image.png> <output=image.jpg>"
        [
          "convert"
          "image"
          "imagemagick"
        ]
      )
      (mk "Convert every image in a folder"
        "nix shell nixpkgs#imagemagick -c mogrify -format <format=jpg> <glob=*.png>"
        [
          "convert"
          "image"
          "imagemagick"
          "batch"
        ]
      )
      (mk "Resize every image in place"
        "nix shell nixpkgs#imagemagick -c mogrify -resize <size=1920x1080> <glob=*.png>"
        [
          "convert"
          "image"
          "resize"
        ]
      )
      (mk "Shrink PNGs losslessly" "nix shell nixpkgs#oxipng -c oxipng -o max --strip safe <glob=*.png>" [
        "convert"
        "image"
        "compress"
      ])
      (mk "Convert images to WebP"
        "nix shell nixpkgs#libwebp -c cwebp -q <quality=85> <input=image.png> -o <output=image.webp>"
        [
          "convert"
          "image"
          "webp"
        ]
      )
      (mk "Convert images to AVIF"
        "nix shell nixpkgs#libavif -c avifenc -q <quality=60> <input=image.png> <output=image.avif>"
        [
          "convert"
          "image"
          "avif"
        ]
      )
      (mk "Convert images to JPEG XL"
        "nix shell nixpkgs#libjxl -c cjxl <input=image.png> <output=image.jxl> -q <quality=90>"
        [
          "convert"
          "image"
          "jpegxl"
        ]
      )
      (mk "Rasterise an SVG"
        "nix shell nixpkgs#librsvg -c rsvg-convert -w <width=1920> <input=image.svg> -o <output=image.png>"
        [
          "convert"
          "image"
          "svg"
        ]
      )
      (mk "Resize one image with vips"
        "nix shell nixpkgs#vips -c vips thumbnail <input=image.jpg> <output=small.jpg> <size=800>"
        [
          "convert"
          "image"
          "resize"
          "vips"
        ]
      )
      (mk "Convert a PDF page to SVG"
        "nix shell nixpkgs#poppler-utils -c pdftocairo -svg <input=document.pdf> <output=page.svg>"
        [
          "convert"
          "pdf"
          "svg"
        ]
      )
      (mk "Convert audio to Opus"
        "ffmpeg -i <input=song.flac> -c:a libopus -b:a <bitrate=160k> <output=song.opus>"
        [
          "convert"
          "audio"
          "opus"
        ]
      )
      (mk "Convert audio to MP3"
        "ffmpeg -i <input=song.flac> -c:a libmp3lame -q:a <quality=2> <output=song.mp3>"
        [
          "convert"
          "audio"
          "mp3"
        ]
      )
      (mk "Convert a folder of audio to Opus"
        ''
          for f in <dir=.>/*.flac; do ffmpeg -i "$f" -c:a libopus -b:a <bitrate=160k> "''${f%.flac}.opus"; done
        ''
        [
          "convert"
          "audio"
          "opus"
          "batch"
        ]
      )
      (mk "Normalise audio loudness"
        "ffmpeg -i <input=song.m4a> -af loudnorm=I=-16:TP=-1.5:LRA=11 -c:a aac <output=song-normalised.m4a>"
        [
          "convert"
          "audio"
          "loudness"
        ]
      )
      (mk "Convert a video with a HandBrake preset"
        "nix shell nixpkgs#handbrake -c HandBrakeCLI -i <input=clip.mkv> -o <output=clip.mp4> --preset '<preset=Fast 1080p30>'"
        [
          "convert"
          "video"
          "handbrake"
        ]
      )
      (mk "Convert a video to H.264 MP4"
        "ffmpeg -i <input=clip.mkv> -c:v libx264 -crf <crf=23> -c:a aac <output=clip.mp4>"
        [
          "convert"
          "video"
          "h264"
        ]
      )
      (mk "Trim a video without re-encoding"
        "ffmpeg -ss <start=00:00:10> -to <end=00:01:00> -i <input=clip.mkv> -c copy <output=cut.mkv>"
        [
          "convert"
          "video"
          "trim"
        ]
      )
      (mk "Extract a video's audio track" "ffmpeg -i <input=clip.mp4> -vn -c:a copy <output=audio.m4a>" [
        "convert"
        "video"
        "audio"
      ])
      (mk "Make a GIF from a video"
        "ffmpeg -i <input=clip.mkv> -vf \"fps=<fps=15>,scale=<width=640>:-1:flags=lanczos\" -loop 0 <output=clip.gif>"
        [
          "convert"
          "video"
          "gif"
        ]
      )
      (mk "Burn subtitles into a video"
        "ffmpeg -i <input=clip.mkv> -vf \"subtitles=<subs=clip.srt>\" -c:a copy <output=clip-subbed.mp4>"
        [
          "convert"
          "video"
          "subtitles"
        ]
      )
      (mk "Convert subtitles to WebVTT" "ffmpeg -i <input=subs.srt> <output=subs.vtt>" [
        "convert"
        "subtitles"
        "webvtt"
      ])
      (mk "Strip metadata from a media file"
        "ffmpeg -i <input=clip.mp4> -map_metadata -1 -c copy <output=clean.mp4>"
        [
          "convert"
          "video"
          "metadata"
        ]
      )
      (mk "Convert an office file with LibreOffice"
        "nix shell nixpkgs#libreoffice-fresh -c soffice --headless --convert-to <format=pdf> <input=document.docx> --outdir <dir=.>"
        [
          "convert"
          "office"
          "libreoffice"
        ]
      )
      (mk "Convert a folder of office files to PDF"
        "nix shell nixpkgs#libreoffice-fresh -c soffice --headless --convert-to pdf <glob=*.docx> --outdir <dir=.>"
        [
          "convert"
          "office"
          "libreoffice"
          "batch"
        ]
      )
      (mk "Convert an ebook with Calibre"
        "nix shell nixpkgs#calibre -c ebook-convert <input=book.epub> <output=book.azw3>"
        [
          "convert"
          "ebook"
          "calibre"
        ]
      )
      (mk "Convert an EPUB to Kobo kepub"
        "nix shell nixpkgs#kepubify -c kepubify -o <dir=.> <input=book.epub>"
        [
          "convert"
          "ebook"
          "kobo"
        ]
      )
      (mk "Convert a spreadsheet to CSV, every sheet"
        "nix shell nixpkgs#xlsx2csv -c xlsx2csv -a <input=sheet.xlsx> <dir=./csv>"
        [
          "convert"
          "spreadsheet"
          "csv"
        ]
      )
      (mk "Convert CSV to JSON"
        "nix shell nixpkgs#miller -c mlr --icsv --ojson cat <input=table.csv> > <output=table.json>"
        [
          "convert"
          "csv"
          "json"
          "miller"
        ]
      )
      (mk "Convert an old Word .doc to text" "nix shell nixpkgs#antiword -c antiword <input=old.doc>" [
        "convert"
        "docx"
        "text"
      ])
      (mk "Extract any archive with 7z"
        "nix shell nixpkgs#p7zip -c 7z x <archive=archive.rar> -o<dir=./out>"
        [
          "convert"
          "archive"
          "7z"
        ]
      )
    ];

    media = [
      (mk "Show media stream details" "nix shell nixpkgs#mediainfo -c mediainfo <input=clip.mkv>" [
        "media"
        "inspect"
      ])
      (mk "Read a file's EXIF metadata" "nix shell nixpkgs#exiftool -c exiftool <glob=*.jpg>" [
        "media"
        "metadata"
        "exif"
      ])
      (mk "Strip metadata from photos"
        "nix shell nixpkgs#exiftool -c exiftool -all= -overwrite_original <glob=*.jpg>"
        [
          "media"
          "metadata"
          "exif"
        ]
      )
      (mk "OCR an image to text"
        "nix shell nixpkgs#tesseract -c tesseract <input=scan.png> stdout -l <lang=eng>"
        [
          "media"
          "ocr"
          "text"
        ]
      )
      (mk "Read a QR code or barcode" "nix shell nixpkgs#zbar -c zbarimg <image=qr.png>" [
        "media"
        "qr"
        "scan"
      ])
      (mk "Generate a QR code"
        "nix shell nixpkgs#qrencode -c qrencode -o <output=qr.png> '<text=https://example.com>'"
        [
          "media"
          "qr"
          "generate"
        ]
      )
    ];

    downloads = [
      (mk "Download a video with yt-dlp"
        "nix shell nixpkgs#yt-dlp -c yt-dlp -f 'bv*+ba/b' -o '<template=%(title)s.%(ext)s>' <url=https://example.com/video>"
        [
          "downloads"
          "video"
          "yt-dlp"
        ]
      )
      (mk "Download audio only with yt-dlp"
        "nix shell nixpkgs#yt-dlp -c yt-dlp -x --audio-format <format=opus> --audio-quality 0 <url=https://example.com/video>"
        [
          "downloads"
          "audio"
          "yt-dlp"
        ]
      )
      (mk "List the formats a video offers"
        "nix shell nixpkgs#yt-dlp -c yt-dlp -F <url=https://example.com/video>"
        [
          "downloads"
          "yt-dlp"
          "reference"
        ]
      )
      (mk "Download a gallery with gallery-dl"
        "nix shell nixpkgs#gallery-dl -c gallery-dl -d <dir=./downloads> <url=https://example.com/gallery>"
        [
          "downloads"
          "images"
          "gallery-dl"
        ]
      )
    ];

    # Restic keeps its own password file, so the repo URL is the only thing to
    # change when the bucket arrives. Swap the sftp default for an s3 or rclone
    # backend and the rest of the commands keep working.
    backup = [
      (mk "Restic: create the password file"
        "mkdir -p ~/.config/restic && head -c 32 /dev/urandom | base64 > ~/.config/restic/password && chmod 600 ~/.config/restic/password"
        [
          "backup"
          "restic"
          "setup"
        ]
      )
      (mk "Restic: init a repository over SFTP"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password init"
        [
          "backup"
          "restic"
          "setup"
        ]
      )
      (mk "Restic: init a bucket on S3-compatible storage"
        "AWS_ACCESS_KEY_ID='<key=ACCESS_KEY>' AWS_SECRET_ACCESS_KEY='<secret=SECRET_KEY>' nix shell nixpkgs#restic -c restic -r <repo=${bucketRepo}> --password-file $HOME/.config/restic/password init"
        [
          "backup"
          "restic"
          "setup"
          "s3"
        ]
      )
      (mk "Restic: init a repository through rclone"
        "nix shell nixpkgs#{restic,rclone} -c restic -r <repo=rclone:backup:restic/desktop> --password-file $HOME/.config/restic/password init"
        [
          "backup"
          "restic"
          "setup"
          "rclone"
        ]
      )
      (mk "Restic: back up a directory"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password backup <path=$HOME/Documents> --exclude-caches --tag <tag=daily>"
        [
          "backup"
          "restic"
          "snapshot"
        ]
      )
      (mk "Restic: back up the paths in a list file"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password backup --files-from <file=$HOME/.config/restic/include.txt> --exclude-file <excludes=$HOME/.config/restic/exclude.txt> --exclude-caches --tag <tag=daily>"
        [
          "backup"
          "restic"
          "snapshot"
        ]
      )
      (mk "Restic: test a backup without writing it"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password backup <path=$HOME> --dry-run -v"
        [
          "backup"
          "restic"
          "dry-run"
        ]
      )
      (mk "Restic: list snapshots"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password snapshots --compact"
        [
          "backup"
          "restic"
          "history"
        ]
      )
      (mk "Restic: show repository statistics"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password stats"
        [
          "backup"
          "restic"
          "stats"
        ]
      )
      (mk "Restic: browse the latest snapshot"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password ls latest | fzf"
        [
          "backup"
          "restic"
          "browse"
        ]
      )
      (mk "Restic: find a file across snapshots"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password find '<pattern=*.pdf>'"
        [
          "backup"
          "restic"
          "search"
        ]
      )
      (mk "Restic: print a file from a snapshot"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password dump latest <path=/home/josh/Documents/notes.md> > <output=recovered.md>"
        [
          "backup"
          "restic"
          "restore"
        ]
      )
      (mk "Restic: restore the latest snapshot"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password restore latest --target <target=/tmp/restore>"
        [
          "backup"
          "restic"
          "restore"
        ]
      )
      (mk "Restic: restore one folder only"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password restore latest --target <target=/tmp/restore> --include <path=/Documents>"
        [
          "backup"
          "restic"
          "restore"
        ]
      )
      (mk "Restic: compare an older snapshot with the latest"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password diff <older=abcd1234> <newer=latest>"
        [
          "backup"
          "restic"
          "diff"
        ]
      )
      (mk "Restic: keep a retention policy and prune"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password forget --keep-daily <daily=7> --keep-weekly <weekly=4> --keep-monthly <monthly=12> --prune"
        [
          "backup"
          "restic"
          "cleanup"
        ]
      )
      (mk "Restic: check repository integrity"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password check --read-data-subset=<subset=5%>"
        [
          "backup"
          "restic"
          "verify"
        ]
      )
      (mk "Restic: remove stale locks"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password unlock"
        [
          "backup"
          "restic"
          "debug"
        ]
      )
      (mk "Restic: list the repository keys"
        "nix shell nixpkgs#restic -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password key list"
        [
          "backup"
          "restic"
          "keys"
        ]
      )
      (mk "Restic: copy snapshots to another repository"
        "nix shell nixpkgs#restic -c restic -r <repo=${bucketRepo}> --password-file $HOME/.config/restic/password copy --from-repo <source=${resticRepo}> --from-password-file $HOME/.config/restic/password"
        [
          "backup"
          "restic"
          "copy"
        ]
      )
      (mk "Restic: mount a repository read-only"
        "nix shell nixpkgs#{restic,fuse} -c restic -r <repo=${resticRepo}> --password-file $HOME/.config/restic/password mount <mountpoint=/tmp/restic>"
        [
          "backup"
          "restic"
          "mount"
        ]
      )
    ];

    system = [
      (mk "Find process using port" "ss -tlnp | grep ':<port=8080>'" [
        "system"
        "network"
        "port"
      ])
      (mk "Journalctl for service since boot" "journalctl -u <service=ssh> -b --no-pager -n <lines=50>" [
        "system"
        "systemd"
        "log"
      ])
      (mk "Restart service and follow logs"
        "sudo systemctl restart <unit=ssh> && journalctl -u <unit=ssh> -f"
        [
          "system"
          "systemd"
          "debug"
        ]
      )
      (mk "Generate SSH key ed25519"
        "ssh-keygen -t ed25519 -C '<email=you@example.com>' -f ~/.ssh/<name=id_ed25519>"
        [
          "system"
          "ssh"
          "security"
        ]
      )
      # Tilde does not expand after --flag=, so the paths use $HOME.
      (mk "Mount a server over SFTP with rclone"
        ''rclone mount ":sftp:<remote=/home/admin/>" ~/mnt/<mount=home-server> --sftp-host=<host=192.168.0.223> --sftp-user=<user=admin> --sftp-port=<port=22> --sftp-key-file=$HOME/.ssh/<key=desktop> --vfs-cache-mode writes --dir-cache-time 5m --transfers 4 --checkers 8 --no-checksum --daemon --log-file=$HOME/.cache/sshinator/rclone/<mount>.log --sftp-shell-type=unix --sftp-set-modtime=false --sftp-md5sum-command=none --sftp-sha1sum-command=none''
        [
          "system"
          "ssh"
          "rclone"
        ]
      )
      (mk "Copy a directory to a server with rsync"
        "rsync -av --progress <source=~/data/Media/Music-converted/> <user=admin>@<host=192.168.0.223>:<dest=/var/lib/music/>"
        [
          "system"
          "ssh"
          "rsync"
        ]
      )
      (mk "Restart the Quickshell shell" "qs-restart" [
        "system"
        "quickshell"
        "restart"
      ])
      (mk "Allow direnv in current directory" "direnv allow" [
        "system"
        "direnv"
      ])
      (mk "Show the busiest processes" "procs --sortd cpu | head -n <n=15>" [
        "system"
        "process"
      ])
      (mk "Show a unit's status with logs" "systemctl status <unit=ssh> --no-pager -l" [
        "system"
        "systemd"
        "status"
      ])
      (mk "List failed units" "systemctl --failed" [
        "system"
        "systemd"
        "debug"
      ])
      (mk "Reload systemd after editing a unit" "sudo systemctl daemon-reload" [
        "system"
        "systemd"
        "reload"
      ])
      (mk "Show this boot's kernel errors" "journalctl -k -p err -b --no-pager -n <lines=50>" [
        "system"
        "kernel"
        "log"
      ])
      (mk "Show the previous boot's errors" "journalctl -b -1 -p err --no-pager" [
        "system"
        "log"
        "debug"
      ])
      (mk "Inspect a crash dump" "coredumpctl info <program=firefox>" [
        "system"
        "crash"
        "debug"
      ])
      (mk "Show IP addresses per interface" "ip -brief addr" [
        "system"
        "network"
        "ip"
      ])
      (mk "Graph latency to a host" "gping <host=1.1.1.1>" [
        "system"
        "network"
        "latency"
      ])
      (mk "Test a TCP port" "nix shell nixpkgs#netcat-gnu -c nc -vz <host=192.168.0.223> <port=22>" [
        "system"
        "network"
        "port"
      ])
      (mk "Forward a remote port over SSH"
        "ssh -N -L <local=8080>:<host=localhost>:<remote=80> <user=admin>@<server=192.168.0.223>"
        [
          "system"
          "ssh"
          "tunnel"
        ]
      )
    ];

    mango = [
      (mk "Mango get all clients" "mmsg get all-clients | nix shell nixpkgs#jq -c jq" [
        "mango"
        "api"
        "clients"
      ])
      (mk "Mango get all layers" "mmsg get all-layers | nix shell nixpkgs#jq -c jq" [
        "mango"
        "api"
        "layers"
      ])
    ];

    on-demand = [
      (mk "Fortune from Darth Vader, in colour"
        "nix shell nixpkgs#{fortune,cowsay,lolcat} -c bash -c \"fortune | cowsay -f vader | lolcat\""
        [
          "on-demand"
          "nix"
          "fun"
          "fortune"
        ]
      )
      (mk "Flash a USB/ISO image (on-demand)" "nix shell nixpkgs#caligula -c caligula" [
        "on-demand"
        "nix"
        "usb"
        "flash"
      ])
      (mk "Send files between machines (croc)" "nix shell nixpkgs#croc -c croc" [
        "on-demand"
        "nix"
        "file"
        "transfer"
      ])
      (mk "Render mermaid diagrams (mmdc)" "nix shell nixpkgs#mermaid-cli -c mmdc" [
        "on-demand"
        "nix"
        "diagram"
        "mermaid"
      ])
      (mk "Convert wallpaper image format (gowall)" "nix shell nixpkgs#gowall -c gowall" [
        "on-demand"
        "nix"
        "wallpaper"
        "image"
      ])
      (mk "Update/install Proton-GE for Steam (protonup)" "nix shell nixpkgs#protonup-ng -c protonup" [
        "on-demand"
        "nix"
        "gaming"
        "steam"
        "proton"
      ])
      (mk "Flash/query USB DFU device firmware (dfu-util)"
        "nix shell nixpkgs#dfu-util -c dfu-util <args=-l>"
        [
          "on-demand"
          "nix"
          "firmware"
          "usb"
          "flash"
        ]
      )
      (mk "Run a package on-demand with args (nix shell)"
        "nix shell nixpkgs#<package=dust> -c <command> <args=./>"
        [
          "on-demand"
          "nix"
          "run"
        ]
      )
      (mk "Run a package's default command (nix run)" "nix run nixpkgs#<package=dust> -- <args=./>" [
        "on-demand"
        "nix"
        "run"
      ])
    ];
  };
}

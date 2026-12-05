function fish_prompt
    set -l last_status $status

    # Línea en blanco entre comandos para que respire (no en el primer prompt)
    if set -q __prompt_shown
        echo
    else
        set -g __prompt_shown 1
    end

    # Carpeta actual, abreviada (~/P/trunixarch)
    set_color 7aa2f7
    echo -n (prompt_pwd --dir-length 1 --full-length-dirs 1)

    # Rama de git + punto si hay cambios sin commitear
    if command git rev-parse --is-inside-work-tree &>/dev/null
        set -l branch (command git symbolic-ref --short HEAD 2>/dev/null; or command git rev-parse --short HEAD 2>/dev/null)
        set_color 444b6a
        echo -n " on "
        set_color ad8ee6
        echo -n "$branch"
        if test -n "$(command git status --porcelain 2>/dev/null)"
            set_color e0af68
            echo -n " •"
        end
    end

    # Flecha: verde si el último comando salió bien, rojo si falló
    echo
    if test $last_status -eq 0
        set_color 9ece6a
    else
        set_color f7768e
    end
    echo -n "❯ "
    set_color normal
end

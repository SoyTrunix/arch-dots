function clear --description 'Limpia la pantalla sin dejar línea en blanco arriba del prompt'
    set -e __prompt_shown
    command clear $argv
end
